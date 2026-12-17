using System;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

namespace LanTest {
    // No input desktop access, activation, global input or system cursor calls.
    public sealed class PrivateMouse {
        const string Position = "LanTest.Mouse.Client", Ack = "LanTest.Mouse.Read";
        readonly string desktop;
        readonly uint pid;
        IntPtr window;
        int width, height;
        delegate bool EnumProc(IntPtr h, IntPtr arg);
        [StructLayout(LayoutKind.Sequential)] struct Rect { public int left, top, right, bottom; }
        [StructLayout(LayoutKind.Sequential)] struct Gui {
            public int size, flags;
            public IntPtr active, focus, capture, menu, move, caret;
            public Rect bounds;
        }
        [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern IntPtr OpenDesktopW(string name,uint flags,bool inherit,uint access);
        [DllImport("user32.dll")] static extern bool SetThreadDesktop(IntPtr desk);
        [DllImport("user32.dll")] static extern bool CloseDesktop(IntPtr desk);
        [DllImport("user32.dll")] static extern bool GetUserObjectInformationW(IntPtr desk,int index,out int input,int size,out int needed);
        [DllImport("user32.dll")] static extern bool EnumDesktopWindows(IntPtr desk,EnumProc callback,IntPtr arg);
        [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h,out uint pid);
        [DllImport("user32.dll")] static extern bool GetGUIThreadInfo(uint tid,ref Gui gui);
        [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetClassNameW(IntPtr h,StringBuilder name,int max);
        [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
        [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
        [DllImport("user32.dll")] static extern bool IsHungAppWindow(IntPtr h);
        [DllImport("user32.dll")] static extern bool GetClientRect(IntPtr h,out Rect r);
        [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern bool SetPropW(IntPtr h,string key,IntPtr value);
        [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern IntPtr GetPropW(IntPtr h,string key);
        [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern IntPtr RemovePropW(IntPtr h,string key);
        [DllImport("user32.dll")] static extern bool PostMessageW(IntPtr h,uint msg,IntPtr mask,IntPtr xy);

        public PrivateMouse(string name,uint process) {
            if (!Regex.IsMatch(name, @"\ALanTest-[0-9a-f]{32}\z") || process == 0)
                throw new ArgumentException("Invalid private desktop identity");
            desktop = name;
            pid = process;
        }
        static void Require(bool ok,string message) {
            if (!ok) throw new InvalidOperationException(message);
        }
        void Check(IntPtr desk) {
            Require(GetUserObjectInformationW(desk,6,out int input,4,out _) && input == 0,
                    "Private desktop unavailable or receiving physical input");
            int count = 0;
            IntPtr found = IntPtr.Zero;
            bool ok = EnumDesktopWindows(desk,(h,arg) => {
                GetWindowThreadProcessId(h,out uint owner);
                if (owner != pid || !IsWindowVisible(h)) return true;
                var name = new StringBuilder(128);
                GetClassNameW(h,name,name.Capacity);
                if (name.ToString() == "Warcraft III") { count++; found=h; }
                if (name.ToString() == "#32770") count += 10;
                return true;
            },IntPtr.Zero);
            Require(ok && count == 1 && (window == IntPtr.Zero || found == window),
                    "Missing, ambiguous or replaced private War3 window");
            window = found;
            var gui = new Gui { size=Marshal.SizeOf<Gui>() };
            uint thread = GetWindowThreadProcessId(window,out uint owner);
            Require(owner == pid && thread != 0 && !IsIconic(window) && !IsHungAppWindow(window)
                    && GetGUIThreadInfo(thread,ref gui) && gui.active == window && gui.focus == window
                    && (gui.capture == IntPtr.Zero || gui.capture == window),
                    "Private client inactive, unresponsive or blocked");
            Require(GetClientRect(window,out var r) && r.right > 0 && r.right < 32768 &&
                    r.bottom > 0 && r.bottom < 32768 &&
                    (width == 0 || (width == r.right && height == r.bottom)), "Invalid or changed client size");
            width=r.right;
            height=r.bottom;
        }
        void Send(IntPtr desk,uint msg,int buttons,IntPtr point) {
            Check(desk);
            Require(PostMessageW(window,msg,(IntPtr)buttons,point),"Private mouse message rejected");
        }
        string Run(IntPtr desk,string action,string units,double x,double y) {
            Check(desk);
            if (units == "war3") { x /= 0.8; y = 1.0 - y/0.6; }
            if (units != "pixel") {
                x = Math.Min(width-1,Math.Floor(x*width));
                y = Math.Min(height-1,Math.Floor(y*height));
            }
            Require(x>=0 && y>=0 && x<width && y<height,"Point outside client area");
            var xy=(IntPtr)(((int)y<<16)|(int)x);
            var value=(IntPtr)((((int)y+1)<<16)|((int)x+1));
            RemovePropW(window,Ack);
            Require(SetPropW(window,Position,value),"Could not publish virtual position");
            Send(desk,0x200,0,xy);
            var watch=Stopwatch.StartNew();
            while (GetPropW(window,Ack)!=value) {
                Require(watch.ElapsedMilliseconds < 1500,"Client did not read virtual position");
                Thread.Sleep(15);
            }
            // Let Warcraft update frame focus before delivering the button pair.
            Thread.Sleep(140);
            Check(desk);
            if (action=="left" || action=="right") {
                bool left=action=="left";
                Send(desk,left?0x201u:0x204u,left?1:2,xy);
                Thread.Sleep(100);
                Send(desk,left?0x202u:0x205u,0,xy);
            }
            return $"{width}x{height} pixel={x},{y}";
        }
        public string Execute(string action,string units,double x,double y) {
            string result=null;
            Exception failure=null;
            // Keep the PowerShell thread on its original desktop. Close the handle
            // only after the dedicated thread has detached by exiting.
            IntPtr desk=OpenDesktopW(desktop,0,false,0xC3);
            Require(desk!=IntPtr.Zero,"Cannot open owned desktop");
            try {
                var worker=new Thread(()=>{
                    try {
                        Require(SetThreadDesktop(desk),"Cannot bind private sender");
                        result=Run(desk,action,units,x,y);
                    } catch(Exception e) { failure=e; }
                });
                worker.Start();
                worker.Join();
            } finally { CloseDesktop(desk); }
            if (failure!=null) throw failure;
            return result;
        }
    }
}

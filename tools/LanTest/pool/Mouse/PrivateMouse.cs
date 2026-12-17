using System;
using System.Collections;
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
        long deadline;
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
            Require(Environment.TickCount64 < deadline,"Input plan timed out");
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
        // All messages go to the same verified client. Never release a held
        // button/key into a replacement window after a failure: abort the session.
        [StructLayout(LayoutKind.Sequential)]
        struct Point {
            public int x,y;
            public Point(int x,int y) { this.x=x; this.y=y; }
            public IntPtr Packed => (IntPtr)((y<<16)|(x & 0xffff));
            public override string ToString() => $"{x},{y}";
        }
        [DllImport("user32.dll")] static extern bool ClientToScreen(IntPtr h,ref Point point);
        [DllImport("user32.dll")] static extern uint MapVirtualKeyW(uint code,uint mode);

        void Send(IntPtr desk,uint msg,int parameter,IntPtr data) {
            Check(desk);
            Require(PostMessageW(window,msg,(IntPtr)parameter,data),"Private input message rejected");
        }
        Point ClientPoint(string units,double x,double y) {
            if (units == "war3") { x /= 0.8; y = 1.0 - y/0.6; }
            if (units != "pixel") {
                Require(x>=0 && y>=0 && x<=1 && y<=1,"Invalid relative position");
                x = Math.Min(width-1,Math.Floor(x*width));
                y = Math.Min(height-1,Math.Floor(y*height));
            }
            Require(x>=0 && y>=0 && x<width && y<height,"Point outside client area");
            return new Point((int)x,(int)y);
        }
        void Move(IntPtr desk,Point pixel,bool held=false) {
            Check(desk);
            var value = new Point(pixel.x+1,pixel.y+1).Packed;
            RemovePropW(window,Ack);
            Require(SetPropW(window,Position,value),"Could not publish virtual position");
            Send(desk,0x200,held?1:0,pixel.Packed);
            var watch=Stopwatch.StartNew();
            while (GetPropW(window,Ack)!=value) {
                Require(watch.ElapsedMilliseconds < 1500,"Client did not read virtual position");
                Thread.Sleep(15);
                Check(desk);
            }
        }
        void Drag(IntPtr desk,Point start,Point end,int segments,int duration) {
            Send(desk,0x201,1,start.Packed);
            Thread.Sleep(100);
            var watch=Stopwatch.StartNew();
            for (int i=1;i<=segments;i++) {
                // The requested duration is a minimum. Let slow frames acknowledge
                // each point before advancing rather than flooding the input queue.
                int delay=duration*i/segments-(int)watch.ElapsedMilliseconds;
                if (delay>0) Thread.Sleep(delay);
                var point = new Point(start.x+(end.x-start.x)*i/segments,
                                      start.y+(end.y-start.y)*i/segments);
                Move(desk,point,true);
            }
            Thread.Sleep(80);
            Send(desk,0x202,0,end.Packed);
        }
        void Wheel(IntPtr desk,Point pixel,int ticks,int interval) {
            for (int i=0;i<Math.Abs(ticks);i++) {
                if (i>0) Thread.Sleep(interval);
                // WM_MOUSEWHEEL takes signed screen coordinates on the private desktop.
                Point screen=pixel;
                Require(ClientToScreen(window,ref screen) &&
                    screen.x>=short.MinValue && screen.x<=short.MaxValue &&
                    screen.y>=short.MinValue && screen.y<=short.MaxValue,"Bad wheel position");
                Send(desk,0x20a,(120*Math.Sign(ticks))<<16,screen.Packed);
            }
        }
        void Press(IntPtr desk,string key,int hold) {
            Require(Regex.IsMatch(key,@"\A[A-Za-z0-9]\z"),"Unsupported input key");
            int vk=char.ToUpperInvariant(key[0]);
            uint scan=MapVirtualKeyW((uint)vk,0);
            Require(scan>0 && scan<=0xff,"No ordinary scan code for key");
            int flags=1|((int)scan<<16);
            Send(desk,0x100,vk,(IntPtr)flags);
            Thread.Sleep(hold);
            // Previous state and transition bits both set for WM_KEYUP.
            Send(desk,0x101,vk,(IntPtr)(flags|unchecked((int)0xc0000000)));
        }
        string Run(IntPtr desk,IDictionary step,string units) {
            Check(desk);
            int Number(string field) => Convert.ToInt32(step[field]);
            Point Pixel(string x,string y) => ClientPoint(units,Convert.ToDouble(step[x]),Convert.ToDouble(step[y]));
            string action=(string)step["action"];
            if (action=="key") {
                Press(desk,(string)step["key"],Number("holdMs"));
                return "key pair";
            }
            if (action=="text") {
                var text=(string)step["text"];
                Require(Regex.IsMatch(text,@"\A[ -~]{1,128}\z"),"Unsupported input text");
                for (int i=0;i<text.Length;i++) {
                    if (i>0) Thread.Sleep(Number("intervalMs"));
                    Send(desk,0x102,text[i],(IntPtr)1);
                }
                return $"chars={text.Length}";
            }
            var start=Pixel("x","y");
            // Validate the entire gesture before changing the cursor or pressing.
            var end=action=="drag"?Pixel("toX","toY"):start;
            Require(action!="drag" || start.Packed!=end.Packed,"Drag endpoints resolve to the same pixel");
            Move(desk,start);
            Thread.Sleep(140);
            Check(desk);
            string detail=$"{width}x{height} pixel={start}";
            switch (action) {
                case "move": break;
                case "left":
                case "right":
                    bool left=action=="left";
                    Send(desk,left?0x201u:0x204u,left?1:2,start.Packed);
                    Thread.Sleep(100);
                    Send(desk,left?0x202u:0x205u,0,start.Packed);
                    break;
                case "drag":
                    Drag(desk,start,end,Number("segments"),Number("durationMs"));
                    detail+=$" to={end}";
                    break;
                case "wheel":
                    int ticks=Number("ticks");
                    Wheel(desk,start,ticks,Number("intervalMs"));
                    detail+=$" ticks={ticks}";
                    break;
                default: throw new ArgumentException("Invalid input action");
            }
            return detail;
        }
        public string Execute(IDictionary step,string units,long remainingMs) {
            deadline=Environment.TickCount64+remainingMs;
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
                        result=Run(desk,step,units);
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

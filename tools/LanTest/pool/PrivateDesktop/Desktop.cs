using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
// Desktop rights: read objects, create windows, write objects. No switch access.
using System.Threading;
public sealed class LanTestDesktop : IDisposable {
    [DllImport("user32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
    static extern IntPtr CreateDesktopW(string name,IntPtr device,IntPtr mode,uint flags,uint access,IntPtr security);
    [DllImport("user32.dll",SetLastError=true)] static extern bool CloseDesktop(IntPtr desktop);
    public string Name {get;private set;}
    IntPtr handle;
    public LanTestDesktop(){
        Name="LanTest-"+Guid.NewGuid().ToString("N");
        int error=0;
        var t=new Thread(()=>{
            handle=CreateDesktopW(Name,IntPtr.Zero,IntPtr.Zero,0,0x83,IntPtr.Zero);
            if(handle==IntPtr.Zero)error=Marshal.GetLastWin32Error();
        });
        t.Start();t.Join();
        if(handle==IntPtr.Zero)throw new Win32Exception(error);
    }
    public void Dispose(){
        if(handle!=IntPtr.Zero && !CloseDesktop(handle))throw new Win32Exception(Marshal.GetLastWin32Error());
        handle=IntPtr.Zero;
    }
}

if(!('LanPoolProcessPath' -as [type])){
 Add-Type @'
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class LanPoolProcessPath {
 [DllImport("kernel32.dll", SetLastError=true)] static extern IntPtr OpenProcess(uint access,bool inherit,int pid);
 [DllImport("kernel32.dll", CharSet=CharSet.Unicode,SetLastError=true)] static extern bool QueryFullProcessImageName(IntPtr process,uint flags,StringBuilder path,ref int length);
 [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr handle);
 public static string Read(int pid){var h=OpenProcess(0x1000,false,pid);if(h==IntPtr.Zero)return null;try{var b=new StringBuilder(32768);int n=b.Capacity;return QueryFullProcessImageName(h,0,b,ref n)?b.ToString():null;}finally{CloseHandle(h);}}
 // KKWE can hide both CIM and handle-based paths. Compare the system image
 // name for this PID with the exact DOS path mapped to its device.
 [StructLayout(LayoutKind.Sequential)]
 struct Image { public IntPtr ProcessId; public ushort Length, MaximumLength; public IntPtr Buffer; }
 [DllImport("ntdll.dll")] static extern int NtQuerySystemInformation(int type, ref Image image, int length, IntPtr result);
 [DllImport("kernel32.dll", CharSet=CharSet.Unicode)] static extern uint QueryDosDevice(string name,StringBuilder target,int n);
 public static bool Matches(int pid,string exe){
  const int SystemProcessIdInformation=88;
  if(pid<=0 || string.IsNullOrEmpty(exe) || exe.Length<4 || exe[1]!=':')return false;
  var target=new StringBuilder(32768);
  if(QueryDosDevice(exe.Substring(0,2),target,target.Capacity)==0)return false;
  var data=new Image {ProcessId=(IntPtr)pid, MaximumLength=65534, Buffer=Marshal.AllocHGlobal(65534)};
  var buffer=data.Buffer;
  try{
   if(NtQuerySystemInformation(SystemProcessIdInformation,ref data,Marshal.SizeOf(typeof(Image)),IntPtr.Zero)!=0 ||
      data.Buffer!=buffer || data.Length==0 || data.Length>65534 || (data.Length&1)!=0)return false;
   return String.Equals(Marshal.PtrToStringUni(buffer,data.Length/2),target.ToString()+exe.Substring(2),StringComparison.OrdinalIgnoreCase);
  }finally{Marshal.FreeHGlobal(buffer);}
 }
}
'@
}
# Accept a client only when its own slot recorded this exact live process instance.
function Test-PoolClientIdentity($Process,$Launcher,[string]$Session,[string]$GameExe) {
 if (!$Process -or !$Launcher -or $Launcher.name -cnotmatch '^LanP[1-6]$' -or
     $Process.Name -ine 'war3.exe' -or $Process.ParentProcessId -ne $Launcher.pid) {return $false}
 $ticks=$Process.CreationDate.ToUniversalTime().Ticks
 if ($ticks -lt [long]$Launcher.creationUtcTicks -or ($Process.ExecutablePath -and $Process.ExecutablePath -ine $GameExe)) {return $false}
 $file=Join-Path $Session ("context-"+$Launcher.name+".log")
 if (!(Test-Path -LiteralPath $file -PathType Leaf)) {return $false}
 $pattern='^'+$Process.ProcessId+' [0-9]+ POOL_IDENTITY_V1 '+$ticks+' '+[regex]::Escape($GameExe)+'$'
 return [bool](Select-String -LiteralPath $file -Encoding utf8 -Pattern $pattern -Quiet -ErrorAction SilentlyContinue)
}

# Pin the process handle before comparing times so PID reuse cannot race the stop.
function Stop-PoolRecordedProcess([int]$ProcessId,[long]$CreationTicks,[string]$ExpectedPath) {
 $proc=Get-Process -Id $ProcessId -ErrorAction SilentlyContinue
 if (!$proc) {return}
 try {
  $null=$proc.Handle
  $ticks=$proc.StartTime.ToUniversalTime().Ticks
  if (($ticks-($ticks%10)) -ne $CreationTicks -or $proc.Path -ine $ExpectedPath) {throw 'Process identity changed; preserved.'}
  $proc.Kill()
  if (!$proc.WaitForExit(5000)) {throw 'Owned process did not exit.'}
 } finally {$proc.Dispose()}
}
function Get-PoolGames {
 Get-CimInstance Win32_Process -Filter "Name='war3.exe' OR Name='ydhost.exe' OR Name='YDWEConfig.exe'" -ErrorAction Stop
}

# This exception only affects queue admission. Never return an owned PID here.
function Test-PoolManualGame($Process,[string]$Path) {
 if($Process.Name -ine 'war3.exe' -or !$Process.CreationDate -or !$Process.ProcessId){return $false}
 $expected='D:\Program Files (x86)\Warcraft III Frozen Throne\war3.exe'
 try {
  if($Path){
   if(![string]::Equals($Path,$expected,[StringComparison]::OrdinalIgnoreCase)){return $false}
  }elseif(![LanPoolProcessPath]::Matches($Process.ProcessId,$expected)){return $false}
  # Path lookup and process enumeration are separate operations. Reject PID reuse.
  $current=Get-CimInstance Win32_Process -Filter "ProcessId=$($Process.ProcessId)" -ErrorAction Stop
  return ($current -and $current.Name -ieq 'war3.exe' -and $current.CreationDate -eq $Process.CreationDate -and
          (!$current.ExecutablePath -or $current.ExecutablePath -ieq $expected))
 }catch{return $false}
}

function Get-PoolBusyProcesses([string]$PoolRoot,[string]$EnvironmentRoot,[hashtable]$PrivateRun){
 $games=@(Get-PoolGames)
 foreach($p in $games){
  $path=$p.ExecutablePath
  if(!$path){$path=[LanPoolProcessPath]::Read([int]$p.ProcessId)}
  if($null -ne $PrivateRun -and !$PrivateRun.manual -and (Test-PoolManualGame $p $path)){
   $PrivateRun.manual=$true
   continue
  }
  if($path){
   $other=if((Split-Path $EnvironmentRoot -Leaf) -eq 'A'){'B'}else{'A'}
   $otherRoot=[IO.Path]::GetFullPath((Join-Path $PoolRoot $other))+'\'
   $relative=switch($p.Name){
    'war3.exe' {'Game\war3.exe'}
    'YDWEConfig.exe' {'WE\bin\YDWEConfig.exe'}
    'ydhost.exe' {'bin\ydhost.exe'}
   }
   if(!$relative -or $path -ine ($otherRoot+$relative)){$p}
   continue
  }
  # Some KKWE builds hide image paths. Only exact recorded PID/creation identity
  # can classify such a process as belonging to the other pool; unknown stays busy.
  $knownRoot=$null
  foreach($name in 'A','B'){
   $sessions=Join-Path $PoolRoot "$name/sessions"
   if(!(Test-Path $sessions)){continue}
   foreach($file in Get-ChildItem $sessions -Filter session.json -Recurse){
    try{$m=Get-Content $file.FullName -Raw|ConvertFrom-Json}catch{continue}
    # Historical manifests may predate launcher identities. They cannot prove ownership.
    if (!$m -or !$m.PSObject.Properties['launchers'] -or !$m.PSObject.Properties['clientProcesses']) {continue}
    $slots = @($m.launchers | Where-Object {
     $_ -and $_.PSObject.Properties['name'] -and $_.name -cmatch '^LanP[1-6]$' -and
     $_.PSObject.Properties['pid'] -and $_.PSObject.Properties['creationUtcTicks']
    })
    if ($p.Name -ieq 'war3.exe') {
     $records = $m.clientProcesses
    } elseif ($p.Name -ieq 'YDWEConfig.exe') {
     $records = $slots
    } else {continue}
    foreach($c in $records){
     if(!$c -or !$c.PSObject.Properties['pid'] -or !$c.PSObject.Properties['creationUtcTicks']){continue}
     if($c.pid -ne $p.ProcessId -or $c.creationUtcTicks -ne $p.CreationDate.ToUniversalTime().Ticks.ToString()){continue}
     if($p.Name -ieq 'war3.exe'){
      if(!$c.PSObject.Properties['expectedName']){continue}
      $slot=@($slots | Where-Object name -ceq $c.expectedName)
      if($slot.Count -ne 1 -or !(Test-PoolClientIdentity $p $slot[0] $file.DirectoryName (Join-Path $PoolRoot "$name/Game/war3.exe"))){continue}
     }
     $knownRoot=Join-Path $PoolRoot $name;break
    }
    if($knownRoot){break}
   }
   if($knownRoot){break}
  }
  if(!$knownRoot -or $knownRoot -ieq $EnvironmentRoot){$p}
 }
}

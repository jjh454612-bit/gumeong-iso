# 보이지 않는 별도 바탕 화면에서 실행한다. 대표님이 하고 있는 게임 창이 내려가지 않는다 (2026-12-24)
# 사용법: 환경 변수 HIDDEN_ARGS 에 고도에 넘길 말을 넣고 hidden_run.ps1 <초> <기록 파일>
param([int]$Seconds,[string]$Log)
$Rest = $env:HIDDEN_ARGS
if ($Rest -notmatch "(^| )-s \S+\.gd") { Write-Output "시험 파일이 없어 실행하지 않음 (진짜 게임이 켜지면 안 됨)"; exit 3 }
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class Hidden {
  [StructLayout(LayoutKind.Sequential,CharSet=CharSet.Unicode)] struct SI { public int cb; public string r; public string desktop; public string title; public int x,y,w,h,cx,cy,fill,flags; public short show,r2; public IntPtr r3,i,o,e; }
  [StructLayout(LayoutKind.Sequential)] struct PI { public IntPtr p,t; public int pid,tid; }
  [DllImport("user32.dll",CharSet=CharSet.Unicode,SetLastError=true)] static extern IntPtr CreateDesktopW(string n,IntPtr d,IntPtr m,int f,uint a,IntPtr s);
  [DllImport("user32.dll")] static extern bool CloseDesktop(IntPtr h);
  [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)] static extern bool CreateProcessW(string a,System.Text.StringBuilder c,IntPtr p,IntPtr t,bool inh,uint f,IntPtr e,string dir,ref SI si,out PI pi);
  [DllImport("kernel32.dll")] static extern uint WaitForSingleObject(IntPtr h,uint ms);
  [DllImport("kernel32.dll")] static extern bool GetExitCodeProcess(IntPtr h,out uint c);
  [DllImport("kernel32.dll")] static extern bool TerminateProcess(IntPtr h,uint c);
  public static int Run(string cmd,string dir,int sec) {
    string name="gumeong_shot"; IntPtr d=CreateDesktopW(name,IntPtr.Zero,IntPtr.Zero,0,0x10000000,IntPtr.Zero);
    if(d==IntPtr.Zero) return -1000-Marshal.GetLastWin32Error();
    SI si=new SI(); si.cb=Marshal.SizeOf(typeof(SI)); si.desktop=name; PI pi;
    if(!CreateProcessW(null,new System.Text.StringBuilder(cmd),IntPtr.Zero,IntPtr.Zero,false,0x08000000,IntPtr.Zero,dir,ref si,out pi)) return -2000-Marshal.GetLastWin32Error();
    uint code=124; if(WaitForSingleObject(pi.p,(uint)sec*1000)!=0) TerminateProcess(pi.p,124); else GetExitCodeProcess(pi.p,out code);
    CloseDesktop(d); return (int)code;
  }
}
'@
$godot = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Godot_v4.7.2-stable_win64.exe'
$dir = Split-Path $PSScriptRoot -Parent
$line = '"' + $godot + '" --path "' + $dir + '" --audio-driver Dummy --disable-vsync --log-file "' + $Log + '" ' + $Rest
exit [Hidden]::Run($line,$dir,$Seconds)

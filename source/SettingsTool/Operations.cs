using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;
using System.Threading;
namespace AC8Settings {
 public static class RootOwnership {
  static Mutex current;static string owned;
  public static bool Acquire(string root){
   string canonical=Path.GetFullPath(root).TrimEnd('\\','/').ToLowerInvariant();
   if(current!=null&&owned==canonical)return true;
   bool created;var next=new Mutex(true,"Local\\AC8Gui-"+ConfigStore.Hash(Encoding.UTF8.GetBytes(canonical)),out created);
   if(!created){next.Dispose();return false;}
   Release();current=next;owned=canonical;return true;
  }
  public static void Release(){if(current!=null){current.ReleaseMutex();current.Dispose();current=null;owned=null;}}
 }
 public sealed class OperationRequest {
  public string Action,Root,GamePath,SteamPath,MissileMode;
  public bool ConfirmRecovery;
  public string ExtraPath,ExtraName,ExtraToken,HudConfig;
 }
 public sealed class ExtraModEntry {
  public string Name;public bool Enabled;
  public override string ToString(){return Name+ (Enabled? "  ·  已启用":"  ·  已停用");}
 }
 public sealed class OperationResult {
  public string ExtraToken;public ExtraModEntry[] ExtraMods;
  public bool Success;public string Code,Title,Message,GameRoot,SteamPath,Option;
  public string[] GameCandidates,SteamCandidates;
 }
 public static class Operations {
  const int LogBytes=256*1024;
  static readonly Encoding LogEncoding=new UTF8Encoding(false);
  static readonly Regex OperationFolder=new Regex(@"^workbench-\d{8}-\d{6}-[a-f0-9]{8}$");
  static void PruneOperationLogs(string folder){
   try{
    var parent=new DirectoryInfo(folder).Parent;
    if((parent.Attributes&FileAttributes.ReparsePoint)!=0)return;
    var old=parent.EnumerateDirectories("workbench-*")
     .Where(x=>OperationFolder.IsMatch(x.Name)&&(x.Attributes&FileAttributes.ReparsePoint)==0)
     .Select(x=>new FileInfo(Path.Combine(x.FullName,"operation.log")))
     .Where(x=>x.Exists&&(x.Attributes&FileAttributes.ReparsePoint)==0)
     .OrderByDescending(x=>x.LastWriteTimeUtc).Skip(12);
    foreach(var file in old)if(file.DirectoryName!=folder)file.Delete();
   }catch(IOException){}catch(UnauthorizedAccessException){}
  }
  public static string Quote(string arg){
   if(arg==null)return "\"\"";
   var b=new StringBuilder("\"");int slashes=0;
   foreach(char c in arg){if(c=='\\'){slashes++;continue;}if(c=='"'){b.Append('\\',slashes*2+1);b.Append(c);}else{b.Append('\\',slashes);b.Append(c);}slashes=0;}
   b.Append('\\',slashes*2);b.Append('"');return b.ToString();
  }
  public static OperationResult Run(OperationRequest r,Action<string> output){
   if(!ConfigStore.IsPackage(r.Root))throw new InvalidOperationException("MOD 文件夹不完整，请选择完整解包后的目录。");
   string folder=Path.Combine(r.Root,"diagnostics","workbench-"+DateTime.Now.ToString("yyyyMMdd-HHmmss")+"-"+Guid.NewGuid().ToString("N").Substring(0,8));
   Directory.CreateDirectory(folder);
   string request=Path.Combine(folder,"request.json"),response=Path.Combine(folder,"response.json");
   var json=new JavaScriptSerializer();File.WriteAllText(request,json.Serialize(r),Encoding.UTF8);
   string ps=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System),"WindowsPowerShell","v1.0","powershell.exe");
   var start=new ProcessStartInfo(ps,"-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "+Quote(Path.Combine(r.Root,"Workbench-Worker.ps1"))+" -Request "+Quote(request)+" -Response "+Quote(response));
   start.UseShellExecute=false;start.CreateNoWindow=true;start.WindowStyle=ProcessWindowStyle.Hidden;
   start.RedirectStandardOutput=true;start.RedirectStandardError=true;start.StandardOutputEncoding=Encoding.UTF8;start.StandardErrorEncoding=Encoding.UTF8;
   var log=new Queue<byte[]>();int bytes=0;object gate=new object();
   Action<string> line=s=>{
    if(s==null)return;
    var entry=LogEncoding.GetBytes((s.Length>8192?s.Substring(0,8192):s)+Environment.NewLine);
    lock(gate){
     while(bytes+entry.Length>LogBytes)bytes-=log.Dequeue().Length;
     log.Enqueue(entry);bytes+=entry.Length;
    }
    if(output!=null)output(s);
   };
   using(var p=new Process{StartInfo=start}){
    p.OutputDataReceived+=(s,e)=>line(e.Data);p.ErrorDataReceived+=(s,e)=>line(e.Data);
    p.Start();p.BeginOutputReadLine();p.BeginErrorReadLine();p.WaitForExit();
    using(var file=File.Create(Path.Combine(folder,"operation.log")))
     foreach(var entry in log)file.Write(entry,0,entry.Length);
    PruneOperationLogs(folder);
    if(!File.Exists(response))return new OperationResult{Success=false,Title="操作未完成",Message="后台脚本提前结束。请查看日志："+Path.Combine(folder,"operation.log")};
   }
   return json.Deserialize<OperationResult>(File.ReadAllText(response,Encoding.UTF8));
  }
 }
}

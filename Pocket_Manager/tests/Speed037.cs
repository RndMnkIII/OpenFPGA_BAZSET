using System;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Sockets;
using System.Threading;
using System.Threading.Tasks;
using System.Text;
using System.Reflection;
using System.Diagnostics;
using System.Collections.Generic;
class Speed037 {
 static void Need(bool condition,string error){if(!condition)throw new Exception(error);}
 static bool Range(string url,string path,long total,CancellationToken token){
  var method=typeof(FastAssetDownload).GetMethod("TryFetchCore",BindingFlags.Static|BindingFlags.NonPublic);
  try{return (bool)method.Invoke(null,new object[]{url,path,total,total,null,token,true});}catch(TargetInvocationException e){throw e.InnerException;}
 }
 static byte[] ReadHeaders(NetworkStream s){var bytes=new List<byte>();while(bytes.Count<16384){int b=s.ReadByte();if(b<0)break;bytes.Add((byte)b);int n=bytes.Count;if(n>=4&&bytes[n-4]==13&&bytes[n-3]==10&&bytes[n-2]==13&&bytes[n-1]==10)break;}return bytes.ToArray();}
 static void MockRange(string folder,int mode){
  byte[] data=new byte[9*1024*1024];new Random(123).NextBytes(data);var server=new TcpListener(IPAddress.Loopback,0);server.Start();int requests=0;var gate=new ManualResetEventSlim(false);var workers=new List<Task>();var loop=Task.Run(()=>{try{while(true){var client=server.AcceptTcpClient();workers.Add(Task.Run(()=>{using(client)using(var s=client.GetStream()){try{string headers=Encoding.ASCII.GetString(ReadHeaders(s));var match=System.Text.RegularExpressions.Regex.Match(headers,@"(?im)^Range:\s*bytes=(\d+)-(\d+)");if(!match.Success)return;int a=int.Parse(match.Groups[1].Value),b=int.Parse(match.Groups[2].Value);Interlocked.Increment(ref requests);if(mode==1){var bad=Encoding.ASCII.GetBytes("HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: close\r\n\r\n");s.Write(bad,0,bad.Length);return;}if(mode==2&&b>a){gate.Set();Thread.Sleep(2500);return;}string h="HTTP/1.1 206 Partial Content\r\nContent-Range: bytes "+a+"-"+b+"/"+data.Length+"\r\nContent-Length: "+(b-a+1)+"\r\nConnection: close\r\n\r\n";var head=Encoding.ASCII.GetBytes(h);s.Write(head,0,head.Length);s.Write(data,a,b-a+1);}catch{}}}));}}catch(SocketException){}});
  string file=Path.Combine(folder,"range-"+mode+".part"),url="http://127.0.0.1:"+((IPEndPoint)server.LocalEndpoint).Port+"/asset";try{using(var c=new CancellationTokenSource()){if(mode==2){var cancel=Task.Run(()=>{Need(gate.Wait(4000),"No stalled chunk.");c.Cancel();});var sw=Stopwatch.StartNew();bool stopped=false;try{Range(url,file,data.Length,c.Token);}catch(OperationCanceledException){stopped=true;}Need(stopped&&!File.Exists(file)&&sw.ElapsedMilliseconds<2000,"Range cancellation failed");Console.WriteLine("Stalled range fetch cancelled and temp removed in "+sw.ElapsedMilliseconds+" ms");}
   else{var sw=Stopwatch.StartNew();bool ok=Range(url,file,data.Length,c.Token);if(mode==0){Need(ok&&requests==4&&data.SequenceEqual(File.ReadAllBytes(file)),"Parallel range file mismatch");Console.WriteLine("Parallel range: 9 MiB, 3 chunks + probe, exact bytes, "+sw.ElapsedMilliseconds+" ms");File.Delete(file);}else{Need(!ok&&!File.Exists(file),"Ignored range did not fall back safely");Console.WriteLine("Server without HTTP range support: clean sequential fallback");}}}}finally{server.Stop();}
 }
 static int Main(string[] a){try{Manager.Home=a[0];Manager.Data=Path.Combine(a[1],"speed-data");Directory.CreateDirectory(Manager.Data);MockRange(a[1],0);MockRange(a[1],1);MockRange(a[1],2);
 var entries=LibraryService.Refresh();var c=entries.First(x=>x.identifier=="jotego.jtcommnd");var sd=Path.Combine(a[1],"commando-sd");Directory.CreateDirectory(sd);var p=Path.Combine(sd,@"Presets\jotego.jtcommnd\Interact\jtcommnd\jotego.jtcommnd\Commando (World).json");var settings=Path.Combine(sd,@"Settings\jotego.jtcommnd\Video\_core\video_persist.json");Directory.CreateDirectory(Path.GetDirectoryName(settings));File.WriteAllText(settings,"user settings preserved");LibraryService.Install(c,sd,Console.WriteLine,true,a[2],null,true);Need(File.Exists(p)&&File.ReadAllText(p).Contains("Rotate screen")&&LibraryService.Current(c,sd),"Official presets absent");File.Delete(p);Need(!LibraryService.Current(c,sd),"Missing preset did not trigger repair");LibraryService.Install(c,sd,Console.WriteLine,true,a[2],null,true);Need(File.Exists(p)&&LibraryService.Current(c,sd)&&File.ReadAllText(settings)=="user settings preserved","Repair corrupted user settings");Console.WriteLine("Commando: complete official preset set, missing-preset repair and Settings preservation verified");return 0;
 }catch(Exception ex){Console.WriteLine(ex);return 1;}}
}

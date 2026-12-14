using System;
using System.IO;
using System.Net;
using System.Threading;
using System.Threading.Tasks;
using System.Globalization;
// Independent bounded HTTP range implementation. Only large, known-size assets
// are probed; the caller still verifies the complete source checksum and SD copy.
public static class FastAssetDownload {
 const long Minimum=8L*1024*1024;
 static readonly SemaphoreSlim groupSlot=new SemaphoreSlim(2);
 static HttpWebRequest Request(string url,long from,long to){var req=(HttpWebRequest)WebRequest.Create(url);req.UserAgent="BAZSET-Pocket-Manager/0.3";req.Timeout=25000;req.ReadWriteTimeout=30000;req.ServicePoint.ConnectionLimit=Math.Max(req.ServicePoint.ConnectionLimit,16);req.AddRange(from,to);return req;}
 static bool Secure(HttpWebResponse r,bool loopback){return r.ResponseUri.Scheme=="https"||(loopback&&r.ResponseUri.IsLoopback);}
 static bool Exactly(HttpWebResponse r,long from,long to,long size,bool loopback){return Secure(r,loopback)&&r.StatusCode==HttpStatusCode.PartialContent&&String.Equals(r.Headers["Content-Range"],"bytes "+from+"-"+to+"/"+size,StringComparison.OrdinalIgnoreCase)&&(r.ContentLength==-1||r.ContentLength==to-from+1);}
 public static bool TryFetch(string url,string path,long size,long max,Action<int> progress,CancellationToken token){return TryFetchCore(url,path,size,max,progress,token,false);}
 internal static bool TryFetchCore(string url,string path,long size,long max,Action<int> progress,CancellationToken token,bool loopback){return Tracked(url,path,size,max,progress,token,loopback,null);}
 public static bool TryFetchWithBytes(string url,string path,long size,long max,Action<int> progress,CancellationToken token,Action<long> bytes){return Tracked(url,path,size,max,progress,token,false,bytes);}
 static readonly System.Collections.Concurrent.ConcurrentDictionary<string,DateTime> noRange=new System.Collections.Concurrent.ConcurrentDictionary<string,DateTime>();
 static bool Tracked(string url,string path,long size,long max,Action<int> progress,CancellationToken token,bool loopback,Action<long> counted){
  token.ThrowIfCancellationRequested();DateTime until;string host=new Uri(url).Host;if(!loopback&&noRange.TryGetValue(host,out until)&&until>DateTime.UtcNow)return false;if(size<Minimum||size>max||!groupSlot.Wait(0))return false;bool created=false,complete=false;
  try{
   if(!loopback&&!url.StartsWith("https://",StringComparison.OrdinalIgnoreCase))return false;ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;ServicePointManager.DefaultConnectionLimit=Math.Max(ServicePointManager.DefaultConnectionLimit,12);
   var probe=Request(url,0,0);using(var reg=token.Register(()=>probe.Abort()))using(var response=(HttpWebResponse)probe.GetResponse()){if(!Exactly(response,0,0,size,loopback)){if(!loopback&&response.StatusCode==HttpStatusCode.OK)noRange[host]=DateTime.UtcNow.AddMinutes(5);return false;}}
   token.ThrowIfCancellationRequested();using(var f=new FileStream(path,FileMode.CreateNew,FileAccess.Write,FileShare.None)){created=true;f.SetLength(size);}
   long bytes=0;int last=-1;object meter=new object();
   using(var group=CancellationTokenSource.CreateLinkedTokenSource(token)){
    var jobs=new Task[3];for(int i=0;i<jobs.Length;i++){long start=size*i/jobs.Length,end=size*(i+1)/jobs.Length-1;long begin=start,finish=end;
     jobs[i]=Task.Factory.StartNew(()=>{try{
      group.Token.ThrowIfCancellationRequested();var req=Request(url,begin,finish);using(var reg=group.Token.Register(()=>req.Abort()))using(var response=(HttpWebResponse)req.GetResponse()){
       if(!Exactly(response,begin,finish,size,loopback))throw new IOException("Range response did not match requested offsets.");
       using(var input=response.GetResponseStream())using(var output=new FileStream(path,FileMode.Open,FileAccess.Write,FileShare.ReadWrite)){output.Position=begin;long left=finish-begin+1;byte[] buffer=new byte[65536];while(left>0){group.Token.ThrowIfCancellationRequested();int n=input.Read(buffer,0,(int)Math.Min(buffer.Length,left));if(n<=0)throw new EndOfStreamException("Incomplete range.");output.Write(buffer,0,n);left-=n;long done=Interlocked.Add(ref bytes,n);if(counted!=null)counted(n);if(progress!=null){lock(meter){int pct=(int)(done*100/size);if(pct>last){last=pct;progress(pct);}}}}}
      }
     }catch{try{group.Cancel();}catch{}throw;}},CancellationToken.None,TaskCreationOptions.LongRunning,TaskScheduler.Default);
    }try{Task.WaitAll(jobs);}catch{token.ThrowIfCancellationRequested();return false;}
   }
   token.ThrowIfCancellationRequested();complete=bytes==size;return complete;
  }catch{token.ThrowIfCancellationRequested();return false;}
  finally{if(created&&!complete)try{File.Delete(path);}catch{}groupSlot.Release();}
 }
}

public static class TransferRetry {
 public static void Run(Action work,CancellationToken token,Action<string> log,string label,int attempts=4){
  for(int n=0;;n++){token.ThrowIfCancellationRequested();try{work();return;}catch(Exception ex){token.ThrowIfCancellationRequested();int wait=500*(1<<Math.Min(n,5));var web=ex as WebException;var http=web==null?null:web.Response as HttpWebResponse;bool retry=!(ex is UnauthorizedAccessException||ex is ArgumentException);
   if(http!=null){using(http){int code=(int)http.StatusCode;if(code>=400&&code<500&&code!=408&&code!=429)retry=false;int seconds;if(Int32.TryParse(http.Headers["Retry-After"],out seconds))wait=Math.Max(wait,Math.Min(60,Math.Max(0,seconds))*1000);}}
   if(!retry||n+1>=attempts)throw;wait+=new Random(unchecked(Environment.TickCount+Thread.CurrentThread.ManagedThreadId)).Next(100,400);if(log!=null)log("RETRY | "+label+" | "+(n+1)+"/"+(attempts-1)+" | "+ex.GetType().Name+" | "+ex.Message+" | wait "+wait+" ms");if(token.WaitHandle.WaitOne(wait))token.ThrowIfCancellationRequested();
  }}
 }
}

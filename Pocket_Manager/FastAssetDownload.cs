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
 static readonly SemaphoreSlim groupSlot=new SemaphoreSlim(1);
 static HttpWebRequest Request(string url,long from,long to){var req=(HttpWebRequest)WebRequest.Create(url);req.UserAgent="BAZSET-Pocket-Manager/0.3";req.Timeout=12000;req.ReadWriteTimeout=15000;req.AddRange(from,to);return req;}
 static bool Secure(HttpWebResponse r,bool loopback){return r.ResponseUri.Scheme=="https"||(loopback&&r.ResponseUri.IsLoopback);}
 static bool Exactly(HttpWebResponse r,long from,long to,long size,bool loopback){return Secure(r,loopback)&&r.StatusCode==HttpStatusCode.PartialContent&&String.Equals(r.Headers["Content-Range"],"bytes "+from+"-"+to+"/"+size,StringComparison.OrdinalIgnoreCase)&&(r.ContentLength==-1||r.ContentLength==to-from+1);}
 public static bool TryFetch(string url,string path,long size,long max,Action<int> progress,CancellationToken token){return TryFetchCore(url,path,size,max,progress,token,false);}
 internal static bool TryFetchCore(string url,string path,long size,long max,Action<int> progress,CancellationToken token,bool loopback){
  token.ThrowIfCancellationRequested();if(size<Minimum||size>max||!groupSlot.Wait(0))return false;bool created=false,complete=false;
  try{
   if(!loopback&&!url.StartsWith("https://",StringComparison.OrdinalIgnoreCase))return false;ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;ServicePointManager.DefaultConnectionLimit=Math.Max(ServicePointManager.DefaultConnectionLimit,12);
   var probe=Request(url,0,0);using(var reg=token.Register(()=>probe.Abort()))using(var response=(HttpWebResponse)probe.GetResponse()){if(!Exactly(response,0,0,size,loopback))return false;}
   token.ThrowIfCancellationRequested();using(var f=new FileStream(path,FileMode.CreateNew,FileAccess.Write,FileShare.None)){created=true;f.SetLength(size);}
   long bytes=0;int last=-1;object meter=new object();
   using(var group=CancellationTokenSource.CreateLinkedTokenSource(token)){
    var jobs=new Task[3];for(int i=0;i<jobs.Length;i++){long start=size*i/jobs.Length,end=size*(i+1)/jobs.Length-1;long begin=start,finish=end;
     jobs[i]=Task.Factory.StartNew(()=>{try{
      group.Token.ThrowIfCancellationRequested();var req=Request(url,begin,finish);using(var reg=group.Token.Register(()=>req.Abort()))using(var response=(HttpWebResponse)req.GetResponse()){
       if(!Exactly(response,begin,finish,size,loopback))throw new IOException("Range response did not match requested offsets.");
       using(var input=response.GetResponseStream())using(var output=new FileStream(path,FileMode.Open,FileAccess.Write,FileShare.ReadWrite)){output.Position=begin;long left=finish-begin+1;byte[] buffer=new byte[65536];while(left>0){group.Token.ThrowIfCancellationRequested();int n=input.Read(buffer,0,(int)Math.Min(buffer.Length,left));if(n<=0)throw new EndOfStreamException("Incomplete range.");output.Write(buffer,0,n);left-=n;long done=Interlocked.Add(ref bytes,n);if(progress!=null){lock(meter){int pct=(int)(done*100/size);if(pct>last){last=pct;progress(pct);}}}}}
      }
     }catch{try{group.Cancel();}catch{}throw;}},CancellationToken.None,TaskCreationOptions.LongRunning,TaskScheduler.Default);
    }try{Task.WaitAll(jobs);}catch{token.ThrowIfCancellationRequested();return false;}
   }
   token.ThrowIfCancellationRequested();complete=bytes==size;return complete;
  }catch{token.ThrowIfCancellationRequested();return false;}
  finally{if(created&&!complete)try{File.Delete(path);}catch{}groupSlot.Release();}
 }
}

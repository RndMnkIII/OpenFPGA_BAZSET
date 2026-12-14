// Compile with /define:PACKAGE_TRANSFER_TEST alongside PackageTransfer.cs only.
// The local test server is accepted solely in a build with this explicit define.
#if PACKAGE_TRANSFER_TEST
using System;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
using System.Collections.Generic;

internal class Core {
    public string url, package_sha256;
    public long package_size;
}
internal class Manager {
    public static bool NetworkDisabled;
    public static bool Match(string path, string sha) {
        return File.Exists(path) && PackageTransferTest.Sha(File.ReadAllBytes(path)) == sha;
    }
}
internal class PackageTransferTest {
    static void Assert(bool ok, string reason) { if (!ok) throw new Exception(reason); }
    public static string Sha(byte[] data) {
        using(var sha=SHA256.Create()) return BitConverter.ToString(sha.ComputeHash(data)).Replace("-","").ToLowerInvariant();
    }
    static string tmp;
    static readonly byte[] data = new byte[1024*256];
    static void Run(string mode) {
        var listener = new TcpListener(IPAddress.Loopback,0);
        listener.Start();
        var requests = new List<string>();
        string dest = Path.Combine(tmp,mode+".zip");
        var c = new Core{url="http://127.0.0.1:"+((IPEndPoint)listener.LocalEndpoint).Port+"/test",package_sha256=Sha(data),package_size=data.Length};
        bool resume = mode=="wrongTag" || mode=="resume" || mode=="changed" || mode=="badRange" || mode=="unsatisfied";
        if(resume || mode=="weak") {
            File.WriteAllBytes(dest+".partial",data);
            using(var f = File.OpenWrite(dest+".partial")) f.SetLength(100);
            File.WriteAllText(dest+".partial.etag",mode=="weak"?"W/\"original\"":"\"original\"");
        }
        if(mode=="host") c.url="https://raw.githubusercontent.com/untrusted/release";
        if(mode=="sha" || mode=="replace") File.WriteAllText(dest,"old");
        var server = new Thread(delegate() {
            try { while(true) {
                using(var client=listener.AcceptTcpClient())
                using(var stream=client.GetStream()) {
                    var reader = new StreamReader(stream,Encoding.ASCII);
                    string request="",line;
                    while(!String.IsNullOrEmpty(line=reader.ReadLine())) request+=line+"\n";
                    requests.Add(request);
                    bool first=requests.Count==1;
                    bool ranged = request.Contains("bytes=100-") && mode!="changed" && mode!="unsatisfied";
                    string status=ranged?"206 Partial Content":"200 OK";
                    int start=ranged?100:0, length=data.Length-start;
                    if(mode=="unsatisfied" && first) { status="416 Range Not Satisfiable";length=0; }
                    if(mode=="retry" && first) {status="503 Service Unavailable";length=0;}
                    if(mode=="missing") {status="404 Not Found";length=0;}
                    string header="HTTP/1.1 "+status+"\r\nConnection: close\r\nETag: \""+(mode=="changed"||mode=="wrongTag"?"new":"original")+"\"\r\nContent-Length: "+length+"\r\n";
                    if(ranged) header+="Content-Range: bytes "+(mode=="badRange"?99:100)+"-"+(data.Length-1)+"/"+data.Length+"\r\n";
                    var bytes=Encoding.ASCII.GetBytes(header+"\r\n");
                    stream.Write(bytes,0,bytes.Length);
                    if(mode=="drop" && first) length=100;
                    if(length>0) stream.Write(mode=="sha"?new byte[data.Length]:data,start,length);
                }
            }} catch(SocketException) {} catch(IOException) {} catch(ObjectDisposedException) {}
        });
        server.IsBackground=true; server.Start();
        try {
            using(var cts=new CancellationTokenSource()) {
                long current=-1;
                PackageTransfer.Progress=delegate(long n,long expected) {
                    Assert(n<=expected && expected==data.Length,"progress invalid");
                    current=n;
                    if(mode=="cancel" && n>0) cts.Cancel();
                };
                Manager.NetworkDisabled=mode=="offline";
                Exception problem=null;
                try { PackageTransfer.Fetch(c,dest,delegate{},cts.Token); }
                catch(Exception ex) { problem=ex; }
                if(mode=="host") Assert(problem is InvalidDataException && requests.Count==0,"host rejected before network");
                else if(mode=="offline") Assert(problem is InvalidOperationException && requests.Count==0,"offline");
                else if(mode=="cancel") Assert(problem is OperationCanceledException && !File.Exists(dest),"cancel "+problem);
                else if(mode=="sha") Assert(problem is InvalidDataException && File.ReadAllText(dest)=="old","sha");
                else if(mode=="missing") Assert(problem is WebException && requests.Count==1,"404");
                else {
                    if(problem!=null) throw problem;
                    Assert(Manager.Match(dest,c.package_sha256) && current==data.Length,"final digest");
                    if(resume) Assert(requests[0].Contains("bytes=100-") && requests[0].Contains("If-Range: \"original\""),"range validator");
                    if(mode=="weak") Assert(!requests[0].Contains("Range:"),"weak tag must not resume");
                    if(mode=="wrongTag"||mode=="badRange"||mode=="unsatisfied"||mode=="retry"||mode=="drop") Assert(requests.Count==2,"retry count");
                    if(mode=="drop") Assert(requests[1].Contains("bytes=100-"),"interruption resume");
                    int before=requests.Count;
                    PackageTransfer.Fetch(c,dest,delegate{},cts.Token);
                    Assert(requests.Count==before,"duplicate fetch");
                }
            }
        } finally {listener.Stop(); server.Join(1500); PackageTransfer.Progress=null;Manager.NetworkDisabled=false;}
        Console.WriteLine("PASS "+mode+" ("+requests.Count+" requests)");
    }
    static int Main() {
        tmp=Path.Combine(Path.GetTempPath(),"bpm-network-"+Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(tmp);
        new Random(123).NextBytes(data);
        try {
            foreach(var mode in new[]{"offline","host","replace","weak","wrongTag","plain","resume","changed","badRange","unsatisfied","drop","retry","missing","cancel","sha"}) Run(mode);
            Directory.Delete(tmp,true); return 0;
        } catch(Exception ex) {Console.WriteLine(ex);Console.WriteLine(tmp);return 1;}
    }
}
#endif

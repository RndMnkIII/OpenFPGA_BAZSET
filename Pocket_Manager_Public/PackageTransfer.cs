using System;
using System.Globalization;
using System.IO;
using System.Net;
using System.Text.RegularExpressions;
using System.Threading;

// Only the verified ZIP name is a cache hit. A resumable partial is bound to
// that SHA-256 by its filename and to the remote representation by If-Range.
internal static class PackageTransfer {
    public static volatile Action<long,long> Progress;
    static void Notify(long received, long size) {
        var snapshot = Progress;
        if (snapshot != null) snapshot(received,size);
    }
    static readonly Regex StrongTag = new Regex("\\A\"[!#-~]{1,512}\"\\z");
    public static void Validate(Core c) {
        if (!Regex.IsMatch(c.package_sha256 ?? "", @"\A[0-9A-Fa-f]{64}\z") ||
            c.package_size <= 0 || c.package_size > 4294967295L)
            throw new InvalidDataException("Invalid release checksum or size.");
    }

    internal static void Fetch(Core c, string dest, Action<string> log, CancellationToken cancel) {
        Validate(c);
        var uri = new Uri(c.url, UriKind.Absolute);
        bool allowed = uri.Scheme == "https" && uri.IsDefaultPort && uri.UserInfo.Length == 0 &&
            uri.Host == "raw.githubusercontent.com" &&
            uri.AbsolutePath.StartsWith("/bazset/OpenFPGA_BAZSET/", StringComparison.Ordinal);
#if PACKAGE_TRANSFER_TEST
        allowed |= uri.Scheme == "http" && uri.Host == "127.0.0.1";
#endif
        if (!allowed) throw new InvalidDataException("Unexpected release source.");
        cancel.ThrowIfCancellationRequested();
        Directory.CreateDirectory(Path.GetDirectoryName(dest));
        string part = dest + ".partial", tag = part + ".etag";
        using (var gate = Exclusive(dest + ".lock", cancel)) {
            if (Manager.Match(dest, c.package_sha256)) return;
            ServicePointManager.SecurityProtocol |= SecurityProtocolType.Tls12;
            for (int attempt = 0; ; attempt++) {
                cancel.ThrowIfCancellationRequested();
                if (Manager.NetworkDisabled) throw new InvalidOperationException("Offline mode: download not attempted.");
                int delay = 500 << attempt;
                try {
                    Read(uri, part, tag, c.package_size, log, cancel);
                    break;
                } catch (WebException ex) {
                    using (var response = ex.Response as HttpWebResponse) {
                        cancel.ThrowIfCancellationRequested();
                        if (attempt >= 2) throw;
                        if (response == null) {
                            if (ex.Status != WebExceptionStatus.Timeout && ex.Status != WebExceptionStatus.ConnectionClosed &&
                                ex.Status != WebExceptionStatus.ReceiveFailure && ex.Status != WebExceptionStatus.ConnectFailure &&
                                ex.Status != WebExceptionStatus.NameResolutionFailure && ex.Status != WebExceptionStatus.KeepAliveFailure) throw;
                        } else {
                            int status = (int)response.StatusCode;
                            if (status == 416) Discard(part, tag);
                            else if (status != 408 && status != 429 && status != 500 && status != 502 && status != 503 && status != 504) throw;
                            var after = response.Headers["Retry-After"];
                            if (after != null) {
                                double seconds;
                                int n;
                                DateTimeOffset date;
                                if (int.TryParse(after, NumberStyles.None, CultureInfo.InvariantCulture, out n)) seconds = n;
                                else if (DateTimeOffset.TryParse(after, CultureInfo.InvariantCulture, DateTimeStyles.AssumeUniversal, out date))
                                    seconds = (date - DateTimeOffset.UtcNow).TotalSeconds;
                                else throw;
                                if (seconds > 30) throw;
                                delay = Math.Max(delay, (int)(1000 * Math.Max(0,seconds)));
                            }
                        }
                    }
                }
                log("  Transfer interrupted. Retrying (" + (attempt+1) + "/2)...");
                if (cancel.WaitHandle.WaitOne(delay)) cancel.ThrowIfCancellationRequested();
            }
            cancel.ThrowIfCancellationRequested();
            if (!Manager.Match(part, c.package_sha256)) {
                Discard(part, tag);
                throw new InvalidDataException("Release ZIP failed SHA-256 verification.");
            }
            cancel.ThrowIfCancellationRequested();
            File.Delete(tag);
            if (File.Exists(dest)) File.Replace(part,dest,null);
            else File.Move(part,dest);
        }
    }

    static FileStream Exclusive(string path, CancellationToken cancel) {
        for (int n=0;;n++) {
            cancel.ThrowIfCancellationRequested();
            try { return new FileStream(path,FileMode.OpenOrCreate,FileAccess.ReadWrite,FileShare.None,1,FileOptions.DeleteOnClose); }
            catch (IOException e) {
                if ((e.HResult & 65535) != 32 || n >= 300) throw;
                cancel.WaitHandle.WaitOne(100);
            }
        }
    }
    static void Discard(string part, string tag) {
        File.Delete(tag);
        File.Delete(part);
    }
    static void Read(Uri url, string part, string tag, long size, Action<string> log, CancellationToken cancel) {
        long offset = File.Exists(part) ? new FileInfo(part).Length : 0;
        string validator = File.Exists(tag) && new FileInfo(tag).Length <= 520 ? File.ReadAllText(tag) : "";
        if (offset <= 0 || offset >= size || !StrongTag.IsMatch(validator)) {
            Discard(part, tag);
            offset = 0;
        }
        var request = (HttpWebRequest)WebRequest.Create(url);
        request.UserAgent = "BAZSET-Pocket-Manager/0.4";
        request.Timeout = request.ReadWriteTimeout = 30000;
        request.AllowAutoRedirect = false;
        request.AutomaticDecompression = DecompressionMethods.None;
        if (offset > 0) {
            request.AddRange(offset);
            request.Headers["If-Range"] = validator;
        }
        using (cancel.Register(request.Abort))
        using (var response = (HttpWebResponse)request.GetResponse()) {
            var etag = response.Headers["ETag"] ?? "";
            if (response.StatusCode == HttpStatusCode.OK) {
                Discard(part,tag);
                offset = 0;
            } else if (response.StatusCode != HttpStatusCode.PartialContent || offset == 0 || etag != validator ||
                       response.Headers["Content-Range"] != String.Format(CultureInfo.InvariantCulture,"bytes {0}-{1}/{2}",offset,size-1,size)) {
                Discard(part, tag);
                throw new WebException("Invalid range response. Restarting.", WebExceptionStatus.ReceiveFailure);
            }
            if (response.ContentLength >= 0 && response.ContentLength != size - offset) {
                Discard(part, tag);
                throw new InvalidDataException("Release size differs from catalogue. Refresh the catalogue.");
            }
            if (offset == 0 && StrongTag.IsMatch(etag)) File.WriteAllText(tag, etag);
            if (offset > 0) log("  Resuming verified range at byte " + offset + ".");
            using (var input = response.GetResponseStream())
            using (var output = new FileStream(part,offset==0 ? FileMode.CreateNew : FileMode.Append,FileAccess.Write,FileShare.None)) {
                var buffer = new byte[65536];
                Notify(offset,size);
                while (true) {
                    cancel.ThrowIfCancellationRequested();
                    int count;
                    try { count = input.Read(buffer,0,buffer.Length); }
                    catch (IOException ex) {
                        cancel.ThrowIfCancellationRequested();
                        throw new WebException("Release transfer interrupted.",ex,WebExceptionStatus.ReceiveFailure,null);
                    }
                    if (count == 0) break;
                    cancel.ThrowIfCancellationRequested();
                    if (count > size-offset) throw new InvalidDataException("Release exceeds its declared size.");
                    output.Write(buffer,0,count);
                    offset += count;
                    Notify(offset,size);
                }
                if (offset != size) throw new WebException("Incomplete release download.", WebExceptionStatus.ReceiveFailure);
                output.Flush(true);
            }
        }
    }
}

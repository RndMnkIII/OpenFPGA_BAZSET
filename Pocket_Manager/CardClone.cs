using System;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Collections.Generic;
using System.Security.Cryptography;
using System.Text.RegularExpressions;
using System.Threading;
using System.Web.Script.Serialization;

// Private, self-contained, file-level Pocket backup. Never uploads data.
public sealed class CloneFile {public string path,sha256;public long size,ticks;}
public sealed class CloneManifest {
 public int schema=2;public string name,created;public CloneFile[] files;public string[] directories,installed,excludedBazset,excludedCommunity,selectedBazset;
 public long bytes;public int marquees;
}
public sealed class CardClone {
 const string ManifestName="clone.json",Prefix="card/";const int MaxEntries=1000000,MaxManifest=128*1024*1024;
 static readonly StringComparer Ignore=StringComparer.OrdinalIgnoreCase;
 static readonly HashSet<string> OsRoots=new HashSet<string>(new[]{"System Volume Information","$RECYCLE.BIN","RECYCLER",".Trashes",".Spotlight-V100",".fseventsd"},Ignore);
 static readonly Regex Device=new Regex(@"^(CON|PRN|AUX|NUL|COM[1-9\u00B9\u00B2\u00B3]|LPT[1-9\u00B9\u00B2\u00B3])(?:\.|$)",RegexOptions.IgnoreCase|RegexOptions.CultureInvariant);
 public CloneManifest Manifest{get;private set;}public string FilePath{get;private set;}string fingerprint;
 static JavaScriptSerializer Json(){return new JavaScriptSerializer{MaxJsonLength=MaxManifest,RecursionLimit=32};}
 static string Hex(byte[] b){return BitConverter.ToString(b).Replace("-","").ToLowerInvariant();}
 static string Sha(byte[] b){using(var h=SHA256.Create())return Hex(h.ComputeHash(b));}
 static bool RootExcluded(string p){return OsRoots.Contains(p.Split('/')[0]);}
 static string Relative(string root,string path){return path.Substring(root.TrimEnd('\\').Length+1).Replace('\\','/');}
 static string Safe(string root,string rel){
  if(String.IsNullOrEmpty(rel)||rel.Contains("\\")||rel.Length>1024||RootExcluded(rel)||rel.Split('/').Any(x=>Device.IsMatch(x)))throw new Exception("Invalid clone path: "+rel);
  return Manager.Safe(root,rel);
 }
 static bool Under(string file,string dir){return Path.GetFullPath(file).StartsWith(Path.GetFullPath(dir).TrimEnd('\\')+"\\",StringComparison.OrdinalIgnoreCase);}
 sealed class Inventory{public readonly List<CloneFile> FileList=new List<CloneFile>();public readonly List<string> Dirs=new List<string>();public long Bytes;}
 static Inventory Scan(string root,CancellationToken token){
  root=Path.GetFullPath(root);var inv=new Inventory();var todo=new Stack<string>();todo.Push(root);var seen=new HashSet<string>(Ignore);
  while(todo.Count>0){token.ThrowIfCancellationRequested();var dir=todo.Pop();
   foreach(var path in Directory.EnumerateFileSystemEntries(dir)){
    token.ThrowIfCancellationRequested();string rel=Relative(root,path);if(RootExcluded(rel))continue;
    if(!seen.Add(rel)||seen.Count>MaxEntries)throw new Exception("Duplicate or too many card entries.");
    Safe(root,rel);var attr=File.GetAttributes(path);if((attr&FileAttributes.ReparsePoint)!=0)throw new Exception("Linked file or folder cannot be cloned: "+rel);
    if((attr&FileAttributes.Directory)!=0){inv.Dirs.Add(rel);todo.Push(path);}else{var f=new FileInfo(path);inv.Bytes=checked(inv.Bytes+f.Length);inv.FileList.Add(new CloneFile{path=rel,size=f.Length,ticks=f.LastWriteTimeUtc.Ticks});}
   }
  }
  inv.Dirs.Sort(Ignore);inv.FileList.Sort((a,b)=>Ignore.Compare(a.path,b.path));return inv;
 }
 static string CopyHash(Stream source,Stream dest,long expected,CancellationToken token,Action<long> moved){
  byte[] buffer=new byte[(int)Math.Max(4096,Math.Min(1024*1024,expected))];long done=0;using(var h=SHA256.Create()){
   int n;while((n=source.Read(buffer,0,buffer.Length))!=0){token.ThrowIfCancellationRequested();done=checked(done+n);if(done>expected)throw new Exception("File exceeds recorded size.");h.TransformBlock(buffer,0,n,buffer,0);if(dest!=null)dest.Write(buffer,0,n);if(moved!=null)moved(n);}
   h.TransformFinalBlock(new byte[0],0,0);if(done!=expected)throw new Exception("File size changed or truncated.");return Hex(h.Hash);
  }
 }
 static long Free(string path){return new DriveInfo(Path.GetPathRoot(Path.GetFullPath(path))).AvailableFreeSpace;}
 static void CheckSpace(string path,long bytes){if(Free(path)<bytes)throw new Exception("Not enough free space: "+(bytes/1073741824.0).ToString("0.00")+" GiB required.");}
 static void AssertSnapshotUnchanged(Inventory original,Inventory end){if(!original.Dirs.SequenceEqual(end.Dirs,Ignore)||original.FileList.Count!=end.FileList.Count)throw new Exception("Card contents changed during backup. Please retry.");for(int i=0;i<original.FileList.Count;i++){var a=original.FileList[i];var b=end.FileList[i];if(!Ignore.Equals(a.path,b.path)||a.size!=b.size||a.ticks!=b.ticks)throw new Exception("Card changed during backup: "+a.path);}}
 public static CardClone Capture(string sd,string destination,Catalog cat,LibraryCore[] lib,IEnumerable<string> selected,CancellationToken token,Action<long,long,string> progress,bool sandbox=false){
  LibraryService.ValidateSD(sd,sandbox);sd=Path.GetFullPath(sd);destination=Path.GetFullPath(destination);
  if(Under(destination,sd))throw new Exception("Save the backup on your PC or another drive, not the card being backed up.");
  var inv=Scan(sd,token);if(inv.FileList.Count==0)throw new Exception("There are no files on the source card.");
  CheckSpace(destination,checked(inv.Bytes+Math.Max(8L*1024*1024,inv.FileList.Count*512L)));

  var installed=inv.FileList.Select(x=>x.path.Split('/')).Where(x=>x.Length==3&&Ignore.Equals(x[0],"Cores")&&Ignore.Equals(x[2],"core.json")).Select(x=>x[1]).Distinct(Ignore).OrderBy(x=>x,Ignore).ToArray();
  var installedSet=new HashSet<string>(installed,Ignore);
  var m=new CloneManifest{name=Path.GetFileNameWithoutExtension(destination),created=DateTime.UtcNow.ToString("o"),files=inv.FileList.ToArray(),directories=inv.Dirs.ToArray(),bytes=inv.Bytes,installed=installed,excludedBazset=cat.Entries().Where(c=>!c.core_ids.Any(installedSet.Contains)).Select(c=>c.id).ToArray(),excludedCommunity=lib.Where(c=>c!=null&&!String.IsNullOrEmpty(c.identifier)&&!LibraryService.IsBazset(c)).Select(c=>c.identifier).Where(x=>!String.IsNullOrEmpty(x)&&!installedSet.Contains(x)).Distinct(Ignore).ToArray(),selectedBazset=(selected??new string[0]).Distinct(Ignore).ToArray(),marquees=inv.FileList.Count(f=>f.path.StartsWith("Platforms/_images/",StringComparison.OrdinalIgnoreCase)&&f.path.EndsWith(".bin",StringComparison.OrdinalIgnoreCase))};
  string temp=destination+"."+Guid.NewGuid().ToString("N")+".partial";long done=0;var sw=System.Diagnostics.Stopwatch.StartNew();
  try{
   using(var z=ZipFile.Open(temp,ZipArchiveMode.Create)){
    foreach(var f in m.files){token.ThrowIfCancellationRequested();string path=Safe(sd,f.path);var fi=new FileInfo(path);if(fi.Length!=f.size||fi.LastWriteTimeUtc.Ticks!=f.ticks)throw new Exception("Source file changed: "+f.path);
     using(var src=new FileStream(path,FileMode.Open,FileAccess.Read,FileShare.Read,1024*1024,FileOptions.SequentialScan))using(var output=z.CreateEntry(Prefix+f.path,CompressionLevel.Fastest).Open())f.sha256=CopyHash(src,output,f.size,token,n=>{done+=n;if(sw.ElapsedMilliseconds>=120){progress(done,m.bytes,f.path);sw.Restart();}});
    }
    token.ThrowIfCancellationRequested();AssertSnapshotUnchanged(inv,Scan(sd,token));byte[] json=System.Text.Encoding.UTF8.GetBytes(Json().Serialize(m));if(json.Length>MaxManifest)throw new Exception("Card inventory is too large.");using(var output=z.CreateEntry(ManifestName,CompressionLevel.Optimal).Open())output.Write(json,0,json.Length);
   }
   // Verify each byte of the resulting archive before replacing a saved profile.
   var clone=Open(temp,sd);clone.Verify(token,progress);token.ThrowIfCancellationRequested();
   if(File.Exists(destination))File.Replace(temp,destination,null);else File.Move(temp,destination);
   clone.FilePath=destination;progress(m.bytes,m.bytes,"Complete card profile saved");return clone;
  }finally{if(File.Exists(temp))File.Delete(temp);}
 }
 static byte[] ReadManifest(ZipArchive z){var e=z.GetEntry(ManifestName);if(e==null||e.Length<=0||e.Length>MaxManifest)throw new Exception("Not a complete card profile.");using(var src=e.Open())using(var ms=new MemoryStream()){CopyHash(src,ms,e.Length,CancellationToken.None,null);return ms.ToArray();}}
 static CloneManifest Validate(ZipArchive z,string validationRoot,out string hash){
  byte[] json=ReadManifest(z);hash=Sha(json);var m=Json().Deserialize<CloneManifest>(System.Text.Encoding.UTF8.GetString(json));
  if(m==null||m.schema!=2||m.files==null||m.directories==null||m.installed==null||m.excludedBazset==null||m.excludedCommunity==null||m.selectedBazset==null||m.files.Length+m.directories.Length>MaxEntries||z.Entries.Count!=m.files.Length+1)throw new Exception("Invalid complete profile manifest.");
  var dirs=new HashSet<string>(Ignore);var fs=new HashSet<string>(Ignore);long sum=0;
  foreach(string p in m.directories){Safe(validationRoot,p);if(!dirs.Add(p))throw new Exception("Duplicate directory in profile.");}
  foreach(var f in m.files){if(f==null||f.size<0||f.ticks<0||f.ticks>DateTime.MaxValue.Ticks||f.sha256==null||!Regex.IsMatch(f.sha256,"^[a-f0-9]{64}$"))throw new Exception("Invalid profile file record.");Safe(validationRoot,f.path);if(dirs.Contains(f.path)||!fs.Add(f.path))throw new Exception("Duplicate or conflicting paths in profile.");sum=checked(sum+f.size);var e=z.GetEntry(Prefix+f.path);if(e==null||e.Length!=f.size)throw new Exception("Missing or invalid archive entry: "+f.path);}
  foreach(string p in dirs.Concat(fs)){int i=p.LastIndexOf('/');if(i>=0&&!dirs.Contains(p.Substring(0,i)))throw new Exception("Missing parent directory: "+p);}
  var names=new HashSet<string>(Ignore);foreach(var e in z.Entries)if(!names.Add(e.FullName)||e.FullName!=ManifestName&&(!e.FullName.StartsWith(Prefix,StringComparison.Ordinal)||!fs.Contains(e.FullName.Substring(Prefix.Length))))throw new Exception("Unexpected or duplicate ZIP entry.");
  if(sum!=m.bytes||m.marquees<0)throw new Exception("Profile size mismatch.");return m;
 }
 public static bool IsClone(string path){using(var z=ZipFile.OpenRead(path))return z.GetEntry(ManifestName)!=null;}
 public static CardClone Open(string path,string validationRoot=null){path=Path.GetFullPath(path);using(var z=ZipFile.OpenRead(path)){string hash;var m=Validate(z,validationRoot??Path.GetTempPath(),out hash);return new CardClone{FilePath=path,Manifest=m,fingerprint=hash};}}
 CloneManifest Revalidate(ZipArchive z,string root){string h;var m=Validate(z,root,out h);if(h!=fingerprint)throw new Exception("Profile changed after loading. Reload it before restoring.");return m;}
 public void Verify(CancellationToken token,Action<long,long,string> progress){using(var z=ZipFile.OpenRead(FilePath)){var m=Revalidate(z,Path.GetTempPath());long done=0;var sw=System.Diagnostics.Stopwatch.StartNew();foreach(var f in m.files){token.ThrowIfCancellationRequested();using(var e=z.GetEntry(Prefix+f.path).Open()){if(CopyHash(e,null,f.size,token,n=>{done+=n;if(sw.ElapsedMilliseconds>=120){progress(done,m.bytes,"Verifying backup: "+f.path);sw.Restart();}})!=f.sha256)throw new Exception("Archive checksum mismatch: "+f.path);}}}}
 public string Restore(string sd,CancellationToken token,Action<long,long,string> progress,Action<string> log,bool sandbox=false){
  LibraryService.ValidateSD(sd,sandbox);sd=Path.GetFullPath(sd);if(Under(FilePath,sd))throw new Exception("The profile must be stored outside the destination card.");
  using(var z=ZipFile.OpenRead(FilePath)){var m=Revalidate(z,sd);var existing=Scan(sd,token);var map=m.files.ToDictionary(x=>x.path,Ignore);var dirSet=new HashSet<string>(m.directories,Ignore);foreach(string d in PocketCardSetup.RequiredFolders){if(map.ContainsKey(d))throw new Exception("Saved file blocks required Pocket directory: "+d);dirSet.Add(d);}var completed=new HashSet<string>(Ignore);long done=0;
   // Blank card or safe resume: stop before writing anything if unrelated or different files exist.
   foreach(var d in existing.Dirs)if(!dirSet.Contains(d))throw new Exception("Destination is not blank or a matching partial restore: "+d+". Use a blank card; nothing was deleted.");
   foreach(var f in existing.FileList){token.ThrowIfCancellationRequested();CloneFile expected;if(!map.TryGetValue(f.path,out expected)||expected.size!=f.size)throw new Exception("Destination has a different file: "+f.path+". Use a blank card; nothing was deleted.");using(var input=File.OpenRead(Safe(sd,f.path))){if(CopyHash(input,null,f.size,token,null)!=expected.sha256)throw new Exception("Destination file differs: "+f.path+". Nothing was overwritten.");}completed.Add(f.path);done+=f.size;}
   CheckSpace(sd,m.bytes-done);
   if(!sandbox&&String.Equals(new DriveInfo(Path.GetPathRoot(sd)).DriveFormat,"FAT32",StringComparison.OrdinalIgnoreCase)&&m.files.Any(f=>f.size>UInt32.MaxValue))throw new Exception("This profile contains a file too large for FAT32. Use exFAT.");
   // Validate payloads before any destination write, even when a damaged ZIP has a valid manifest.
   Verify(token,progress);token.ThrowIfCancellationRequested();
   PocketCardSetup.Prepare(sd,log,sandbox,token);
   foreach(string d in m.directories){token.ThrowIfCancellationRequested();Directory.CreateDirectory(Safe(sd,d));}
   int restored=0;var sw=System.Diagnostics.Stopwatch.StartNew();
   foreach(var f in m.files){token.ThrowIfCancellationRequested();if(completed.Contains(f.path))continue;string target=Safe(sd,f.path);Directory.CreateDirectory(Path.GetDirectoryName(target));string temp=Path.Combine(Path.GetDirectoryName(target),".bpm-"+Guid.NewGuid().ToString("N")+".partial");
    try{using(var src=z.GetEntry(Prefix+f.path).Open())using(var dst=new FileStream(temp,FileMode.CreateNew,FileAccess.Write,FileShare.None,1024*1024,FileOptions.SequentialScan)){if(CopyHash(src,dst,f.size,token,n=>{done+=n;if(sw.ElapsedMilliseconds>=120){progress(done,m.bytes,"Restoring "+f.path);sw.Restart();}})!=f.sha256)throw new Exception("Archive checksum mismatch: "+f.path);dst.Flush(true);}
     using(var input=File.OpenRead(temp))if(CopyHash(input,null,f.size,token,null)!=f.sha256)throw new Exception("SD write verification failed: "+f.path);
     token.ThrowIfCancellationRequested();if(File.Exists(target)||Directory.Exists(target))throw new Exception("Destination changed during restoration: "+f.path);File.Move(temp,target);try{File.SetLastWriteTimeUtc(target,new DateTime(f.ticks,DateTimeKind.Utc));}catch{}restored++;
     if(restored%50==0)log(restored+" files restored and verified");
    }finally{if(File.Exists(temp))File.Delete(temp);}
   }
   token.ThrowIfCancellationRequested();var final=Scan(sd,token);if(final.FileList.Count!=m.files.Length||!dirSet.SetEquals(final.Dirs)||final.FileList.Any(f=>!map.ContainsKey(f.path)||f.size!=map[f.path].size))throw new Exception("Restored card inventory differs from the saved profile.");
   foreach(var f in m.files.Where(x=>x.path.StartsWith("Platforms/_images/",StringComparison.OrdinalIgnoreCase)&&x.path.EndsWith(".bin",StringComparison.OrdinalIgnoreCase)&&x.size==171930)){try{CommunityPresentation.RememberRestoredMarquee(sd,f.path,f.sha256);}catch(Exception e){log("Marquee preference not recorded: "+e.Message);}}
   progress(m.bytes,m.bytes,"Complete card restored");return "Clone complete | "+m.installed.Length+" installed cores | "+m.files.Length+" verified files | "+m.marquees+" marquees | "+completed.Count+" already matched";
  }
 }
}

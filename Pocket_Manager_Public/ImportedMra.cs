using System;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Collections.Generic;
using System.Xml;
using System.Text.RegularExpressions;
using System.Security.Cryptography;
using System.Threading;

internal static class ImportedMra {
 const int Cap=128*1024*1024;
 static readonly uint[] CrcTable=Enumerable.Range(0,256).Select(n=>{uint c=(uint)n;for(int i=0;i<8;i++)c=(c&1)!=0?(c>>1)^0xedb88320:c>>1;return c;}).ToArray();
 internal static uint Crc(byte[] b){uint c=0xffffffff;foreach(byte v in b)c=(c>>8)^CrcTable[(c^v)&255];return ~c;}
 static int Num(string s){return s.StartsWith("0x",StringComparison.OrdinalIgnoreCase)?Convert.ToInt32(s.Substring(2),16):Int32.Parse(s,System.Globalization.CultureInfo.InvariantCulture);}
 static int Attr(XmlElement x,string key,int def){return x.HasAttribute(key)?Num(x.GetAttribute(key)):def;}
 static void Require(bool ok,string msg){if(!ok)throw new IOException(msg);}
 // In the MiSTer loader a nonzero address specifies the transfer destination,
 // not an offset to prepend to the exported byte stream. Preserve it in the filename.
 static uint Address(XmlElement rom){
  if(!rom.HasAttribute("address"))return 0;
  string s=rom.GetAttribute("address").Trim();uint value=0;bool ok=false;
  if(s.StartsWith("0x",StringComparison.OrdinalIgnoreCase))ok=UInt32.TryParse(s.Substring(2),System.Globalization.NumberStyles.AllowHexSpecifier,System.Globalization.CultureInfo.InvariantCulture,out value);
  else if(s.Length>1&&s[0]=='0'){
   if(Regex.IsMatch(s,@"\A[0-7]+\z"))try{value=Convert.ToUInt32(s,8);ok=true;}catch(OverflowException){}
  }else ok=UInt32.TryParse(s,System.Globalization.NumberStyles.None,System.Globalization.CultureInfo.InvariantCulture,out value);
  Require(ok,"Invalid 32-bit ROM load address: "+s);return value;
 }
 static bool HasDigest(string value){return !String.IsNullOrEmpty(value)&&!Equal(value,"none");}
 static void ValidateDigest(string value,string field){if(HasDigest(value))Require(Regex.IsMatch(value,@"\A[0-9a-fA-F]{32}\z"),"Invalid "+field);}

 static void Attributes(XmlElement e,params string[] supported){foreach(XmlAttribute a in e.Attributes)Require(supported.Contains(a.Name),"Unsupported "+e.Name+" attribute: "+a.Name);}
 static XmlDocument Load(string path){
  Require(new FileInfo(path).Length<=4*1024*1024,"MRA exceeds 4 MiB");
  var x=new XmlDocument{XmlResolver=null};using(var r=XmlReader.Create(path,new XmlReaderSettings{DtdProcessing=DtdProcessing.Prohibit,XmlResolver=null,MaxCharactersInDocument=4*1024*1024}))x.Load(r);
  Require(x.DocumentElement!=null&&x.DocumentElement.Name=="misterromdescription","Not a MiSTer MRA document");return x;
 }
 static byte[] Literal(string s){s=Regex.Replace(s??"",@"\s","");Require(s.Length%2==0&&Regex.IsMatch(s,@"\A[0-9a-fA-F]*\z"),"Invalid hexadecimal data");var b=new byte[s.Length/2];for(int i=0;i<b.Length;i++)b[i]=Convert.ToByte(s.Substring(i*2,2),16);return b;}
 static string[] Archives(string names){
  var a=(names??"").Split(new[]{'|',','},StringSplitOptions.RemoveEmptyEntries).Select(x=>x.Trim()).Where(x=>x.Length>0).Distinct(StringComparer.OrdinalIgnoreCase).ToArray();
  foreach(var x in a)Require(Regex.IsMatch(x,@"\A[A-Za-z0-9_.+() -]+\.zip\z",RegexOptions.IgnoreCase)&&!x.Contains(".."),"Invalid archive reference: "+x);return a;
 }
 static byte[] Chip(string root,string[] archives,string name,string crc,CancellationToken token){
  Require(archives.Length>0,"No ZIP specified for "+name);
  bool has=crc.Length>0;uint target=0;if(has){Require(Regex.IsMatch(crc,@"\A[0-9a-fA-F]{8}\z"),"Invalid CRC for "+name);target=Convert.ToUInt32(crc,16);}
  foreach(string zip in archives){token.ThrowIfCancellationRequested();string path=Manager.Safe(root,zip);if(!File.Exists(path))continue;
   using(var z=ZipFile.OpenRead(path))foreach(var e in z.Entries.OrderByDescending(x=>String.Equals(x.FullName,name,StringComparison.OrdinalIgnoreCase)||String.Equals(x.Name,name,StringComparison.OrdinalIgnoreCase))){
    token.ThrowIfCancellationRequested();bool named=String.Equals(e.FullName,name,StringComparison.OrdinalIgnoreCase)||String.Equals(e.Name,name,StringComparison.OrdinalIgnoreCase);
    if((!has&&!named)||e.Length<=0||e.Length>Cap)continue;
    var b=new byte[(int)e.Length];using(var s=e.Open()){int n=0;while(n<b.Length){token.ThrowIfCancellationRequested();int k=s.Read(b,n,Math.Min(65536,b.Length-n));if(k==0)throw new IOException("Short ZIP entry");n+=k;}Require(s.ReadByte()==-1,"ZIP entry length mismatch");}
    if(!has||Crc(b)==target)return b;
   }
  }throw new IOException("Missing or wrong CRC: "+name+" ("+crc+") in "+String.Join(", ",archives));
 }
 static byte[] Part(XmlElement p,string root,string[] archives,CancellationToken token,ref bool allCrc){
  Attributes(p,"name","crc","zip","offset","length","repeat","map");
  Require(!p.ChildNodes.OfType<XmlElement>().Any(),"Nested part is unsupported");byte[] b;
  if(p.HasAttribute("name")){
   Require(String.IsNullOrWhiteSpace(p.InnerText),"Unsupported external part data");
   string crc=p.GetAttribute("crc");allCrc&=crc.Length>0;
   b=Chip(root,p.HasAttribute("zip")?Archives(p.GetAttribute("zip")):archives,p.GetAttribute("name"),crc,token);
   int off=Attr(p,"offset",0),len=Attr(p,"length",b.Length-off);Require(off>=0&&len>=0&&off<=b.Length-len,"Invalid chip slice");if(off!=0||len!=b.Length){var slice=new byte[len];Buffer.BlockCopy(b,off,slice,0,len);b=slice;}
  }else{
   Require(!p.HasAttribute("zip")&&!p.HasAttribute("offset")&&!p.HasAttribute("length")&&!p.HasAttribute("crc"),"Unsupported literal part attributes");
   b=Literal(p.InnerText);
  }int rep=Attr(p,"repeat",1);Require(rep>0&&b.Length>0&&(long)b.Length*rep<=Cap,"Invalid repeat");if(rep!=1){var expanded=new byte[rep*b.Length];for(int i=0;i<expanded.Length;i+=b.Length){if((i&65535)==0)token.ThrowIfCancellationRequested();Buffer.BlockCopy(b,0,expanded,i,b.Length);}b=expanded;}return b;
 }
 static void Write(Stream s,byte[] b){Require(s.Position+b.Length<=Cap,"ROM exceeds 128 MiB limit");s.Write(b,0,b.Length);}
 static byte[] Interleave(XmlElement x,string root,string[] archives,CancellationToken token,ref bool allCrc,HashAlgorithm raw){
  Attributes(x,"output","input");Require(!x.HasAttribute("input"),"Interleave input-width variant is unsupported");
  int bits=Attr(x,"output",0),width=bits/8;Require(bits%8==0&&width>=1&&width<=16,"Invalid interleave output width");
  var lanes=new Dictionary<string,MemoryStream>();var positions=new Dictionary<string,int[]>();long total=0;
  try{
   foreach(XmlElement p in x.ChildNodes.OfType<XmlElement>()){
    Require(p.Name=="part","Unsupported interleave element: "+p.Name);string map=p.GetAttribute("map");Require(map.Length==width&&Regex.IsMatch(map,@"\A[0-9]+\z"),"Invalid interleave map");
    var order=map.Reverse().ToArray();int start=Array.FindIndex(order,ch=>ch!='0');Require(start>=0,"Empty map");var slots=new List<int>();int gap=0;for(int i=start;i<order.Length;i++){if(order[i]=='0')gap++;else slots.Add(start+order[i]-'1'+gap);}int[] pos=slots.ToArray();Require(pos.All(i=>i>=0&&i<width)&&pos.Distinct().Count()==pos.Length,"Overlapping or invalid map positions");
    byte[] b=Part(p,root,archives,token,ref allCrc);raw.TransformBlock(b,0,b.Length,b,0);Require(b.Length%pos.Length==0,"Invalid lane size");total+=b.Length;Require(total<=Cap,"Interleave exceeds limit");
    if(!lanes.ContainsKey(map)){lanes[map]=new MemoryStream();positions[map]=pos;}Write(lanes[map],b);
   }
   var used=new HashSet<int>();int words=-1;foreach(var kv in lanes){int[] p=positions[kv.Key];foreach(int i in p)Require(used.Add(i),"Overlapping interleave lanes");int n=(int)kv.Value.Length/p.Length;if(words<0)words=n;Require(words==n,"Unequal interleave lane sizes");}
   Require(words>=0&&used.Count==width&&(long)words*width<=Cap,"Incomplete interleave lanes");var output=new byte[words*width];
   foreach(var kv in lanes){var b=kv.Value.GetBuffer();int[] p=positions[kv.Key];for(int i=0;i<words;i++){if((i&65535)==0)token.ThrowIfCancellationRequested();for(int j=0;j<p.Length;j++)output[i*width+p[j]]=b[i*p.Length+j];}}
   return output;
  }finally{foreach(var m in lanes.Values)m.Dispose();}
 }
 static string Digest(Stream s){long old=s.Position;s.Position=0;try{using(var h=MD5.Create())return BitConverter.ToString(h.ComputeHash(s)).Replace("-","").ToLowerInvariant();}finally{s.Position=old;}}
 static bool Equal(string a,string b){return String.Equals(a,b,StringComparison.OrdinalIgnoreCase);}
 static string BuildStream(XmlElement r,string root,string temp,CancellationToken token){
  Attributes(r,"index","zip","md5","asm_md5","type","name","address");uint address=Address(r);
  string md5=r.GetAttribute("md5"),assembled=r.GetAttribute("asm_md5");ValidateDigest(md5,"MD5");ValidateDigest(assembled,"asm_md5");
  bool checkedMd5=HasDigest(md5),checkedAssembled=HasDigest(assembled);
  string[] archives=Archives(r.GetAttribute("zip"));bool allCrc=true;
  using(var raw=MD5.Create())using(var f=new FileStream(temp,FileMode.CreateNew,FileAccess.ReadWrite)){
   foreach(XmlElement el in r.ChildNodes.OfType<XmlElement>()){token.ThrowIfCancellationRequested();if(el.Name=="part"){Require(!el.HasAttribute("map"),"Map outside interleave");var data=Part(el,root,archives,token,ref allCrc);raw.TransformBlock(data,0,data.Length,data,0);Write(f,data);}else if(el.Name=="interleave")Write(f,Interleave(el,root,archives,token,ref allCrc,raw));else Require(el.Name=="patch","Unsupported ROM element: "+el.Name);}
   Require(f.Length>0,"Empty ROM stream");
   Require(address==0||(ulong)address+(ulong)f.Length<=0x100000000UL,"Addressed ROM stream exceeds 32-bit address space");
   raw.TransformFinalBlock(new byte[0],0,0);string sourceDigest=BitConverter.ToString(raw.Hash).Replace("-","").ToLowerInvariant();
   string before=(checkedMd5||checkedAssembled)?Digest(f):"";
   // JTFRAME records asm_md5 after assembly and before applying patch nodes.
   // It must match that exact representation, not source-order or patched bytes.
   if(checkedAssembled)Require(Equal(before,assembled),"Assembled ROM MD5 (asm_md5) mismatch");
   foreach(XmlElement patch in r.SelectNodes("patch")){Attributes(patch,"offset","operation");Require(patch.HasAttribute("offset"),"Patch offset missing");var b=Literal(patch.InnerText);int off=Attr(patch,"offset",-1);Require(off>=0&&off<=f.Length-b.Length,"Patch out of bounds");if(patch.HasAttribute("operation")){Require(Equal(patch.GetAttribute("operation"),"xor"),"Unsupported patch operation");f.Position=off;for(int i=0;i<b.Length;i++)b[i]^=(byte)f.ReadByte();}f.Position=off;Write(f,b);}
   if(checkedMd5)Require(Equal(sourceDigest,md5)||Equal(before,md5)||Equal(Digest(f),md5),"ROM MD5 mismatch");
   var checks=new List<string>();
   if(checkedAssembled)checks.Add("Assembled ROM MD5 matched (asm_md5, before patches)");
   if(checkedMd5)checks.Add(Equal(sourceDigest,md5)?"MRA source MD5 matched":"Packed-image MD5 matched");
   if(checks.Count==0)checks.Add(allCrc?"CRC checks passed (no final MD5)":"WARNING: missing source CRC or final MD5");
   if(address!=0)checks.Add("MiSTer load address 0x"+address.ToString("X8")+" retained in filename; separate payload, not a Pocket install recipe");
   return String.Join("; ",checks);
  }
 }
 internal static string Build(string mra,string root,string output,Catalog catalog,CancellationToken token){
  var x=Load(mra);var roms=x.DocumentElement.SelectNodes("rom").Cast<XmlElement>().ToArray();Require(roms.Length>0&&roms.Length<=32,"No ROM streams or too many streams");
  var groups=roms.GroupBy(r=>new {Index=Attr(r,"index",-1),Address=Address(r)}).ToArray();
  Require(groups.All(g=>g.Key.Index>=0&&g.Key.Index<=255)&&groups.Any(g=>g.Key.Index==0),"ROM index 0 required");
  bool addressed=groups.Any(g=>g.Key.Address!=0);
  // Multiple definitions with the same nonzero destination are ambiguous (alternative
  // or successive writes); never silently drop or merge one.
  Require(groups.All(g=>g.Key.Address==0||g.Count()==1),"Multiple ROM definitions target the same load address; cannot safely determine export order");
  string stem=Path.GetFileNameWithoutExtension(mra);Require(stem.Length>0&&stem.Length<=150,"MRA filename is too long");var pending=new List<Tuple<string,string>>();var moved=new List<string>();var notes=new List<string>();
  try{
   foreach(var group in groups){token.ThrowIfCancellationRequested();
    string suffix=group.Key.Address!=0?".index"+group.Key.Index+".addr"+group.Key.Address.ToString("X8"):(group.Key.Index==0?"":".index"+group.Key.Index);
    string name=stem+suffix+".rom";string dest=Manager.Safe(output,name);Require(!File.Exists(dest),"Output already exists: "+name);string temp=Manager.Safe(output,"mra-"+Guid.NewGuid().ToString("N")+".part");string last="";
    foreach(var r in group){try{last=BuildStream(r,root,temp,token);break;}catch(OperationCanceledException){if(File.Exists(temp))File.Delete(temp);throw;}catch(Exception e){last=e.Message;if(File.Exists(temp))File.Delete(temp);}}
    Require(File.Exists(temp),"ROM index "+group.Key.Index+(group.Key.Address!=0?" address 0x"+group.Key.Address.ToString("X8"):"")+": "+last);pending.Add(Tuple.Create(temp,dest));notes.Add(name+" | "+last);
   }
   if(addressed)notes.Add("Addressed ROM export only: MiSTer destination addresses do not establish a Pocket layout. No SD install or automatic merge.");
   else {
    var main=pending.First(p=>Equal(Path.GetFileName(p.Item2),stem+".rom"));string sha=Manager.Hash(main.Item1);var matches=catalog==null?new string[0]:catalog.Entries().Where(c=>c.games.Any(g=>g.size==new FileInfo(main.Item1).Length&&Equal(g.sha256,sha))).Select(c=>c.title).Distinct().ToArray();
    notes.Add(matches.Length>0?"Pocket catalogue exact SHA-256 match: "+String.Join(", ",matches):"Pocket compatibility not verified; export only.");
   }token.ThrowIfCancellationRequested();
   foreach(var f in pending){File.Move(f.Item1,f.Item2);moved.Add(f.Item2);}return String.Join(Environment.NewLine,notes);
  }catch{foreach(var f in moved)File.Delete(f);throw;}finally{foreach(var f in pending)if(File.Exists(f.Item1))File.Delete(f.Item1);}
 }
}

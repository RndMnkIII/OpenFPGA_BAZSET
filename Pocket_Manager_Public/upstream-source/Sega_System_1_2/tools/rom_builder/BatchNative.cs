using System;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Collections.Generic;
using System.Drawing;
using System.Reflection;
using System.Security.Cryptography;
using System.Threading.Tasks;
using System.Windows.Forms;
using System.Web.Script.Serialization;
using System.Xml.Linq;

public class Variant {
 public string setname {get;set;} public string title {get;set;} public string output {get;set;} public string[] archives {get;set;} public string recipe {get;set;} public int size {get;set;} public string sha256 {get;set;} public string md5 {get;set;} public byte[] header {get;set;}
}
public class Manifest {
 public string game {get;set;} public string publisher {get;set;} public string core_version {get;set;} public string mame_version {get;set;} public string asset_directory {get;set;} public Variant[] variants {get;set;}
}
static class Engine {
 public static Manifest M;
 public static string Hash(byte[] b) {using(var h=SHA256.Create())return BitConverter.ToString(h.ComputeHash(b)).Replace("-","").ToLowerInvariant();}
 static uint[] table=Enumerable.Range(0,256).Select(i=>{uint c=(uint)i;for(int j=0;j<8;j++)c=(c&1)!=0?0xedb88320U^(c>>1):c>>1;return c;}).ToArray();
 static uint Crc(byte[] bytes){uint c=0xffffffffU;foreach(byte b in bytes)c=table[(c^b)&255]^(c>>8);return ~c;}
 public static List<string> Find(string location,Variant v){
  var names=v.archives; Func<string,bool> match=s=>names.Contains(Path.GetFileName(s),StringComparer.OrdinalIgnoreCase);
  var paths=new List<string>();location=Path.GetFullPath(location);
  if(File.Exists(location)){if(!match(location))throw new Exception("Wrong ZIP name. Use: "+String.Join(", ",names));paths.Add(location);paths.AddRange(Directory.GetFiles(Path.GetDirectoryName(location)).Where(x=>x!=location&&match(x)));}
  else if(Directory.Exists(location)){var pending=new Stack<string>();pending.Push(location);while(pending.Count>0){string p=pending.Pop();try{paths.AddRange(Directory.GetFiles(p).Where(match));foreach(string sub in Directory.GetDirectories(p))if((File.GetAttributes(sub)&FileAttributes.ReparsePoint)==0)pending.Push(sub);}catch(UnauthorizedAccessException){ }catch(IOException){ }}}
  else throw new Exception("Select an existing ZIP or ROM folder.");
  if(paths.Count==0)throw new Exception("No matching MAME ZIP found. Looking only for: "+String.Join(", ",names));
  return paths.OrderBy(x=>Array.FindIndex(names,n=>String.Equals(n,Path.GetFileName(x),StringComparison.OrdinalIgnoreCase))).ThenBy(x=>x.Length).ThenBy(x=>x,StringComparer.OrdinalIgnoreCase).ToList();
 }
 static int N(string s){return s.StartsWith("0x",StringComparison.OrdinalIgnoreCase)?Convert.ToInt32(s.Substring(2),16):Int32.Parse(s);}
 static string Attr(XElement e,string n,string fallback=null){return (string)e.Attribute(n)??fallback;}
 static byte[] ReadChip(Stream source,long declared){if(declared<0||declared>524288)throw new InvalidDataException("Chip exceeds P001 size limit");var bytes=new byte[(int)declared];int n=0;while(n<bytes.Length){int got=source.Read(bytes,n,bytes.Length-n);if(got==0)throw new InvalidDataException("Truncated chip");n+=got;}if(source.ReadByte()!=-1)throw new InvalidDataException("Chip length differs from declaration");return bytes;}
 static bool SameFile(string path,byte[] expected){return new FileInfo(path).Length==expected.LongLength&&File.ReadAllBytes(path).SequenceEqual(expected);}
 static byte[] Part(XElement e,Dictionary<uint,byte[]> chips){
  int repeat=N(Attr(e,"repeat","1")); byte[] data;
  if(Attr(e,"name")==null){string t=String.Concat(e.Value.Where(c=>!Char.IsWhiteSpace(c)));if(t.Length%2!=0)throw new Exception("Invalid literal"); data=Enumerable.Range(0,t.Length/2).Select(i=>Convert.ToByte(t.Substring(i*2,2),16)).ToArray();}
  else {uint crc=Convert.ToUInt32(Attr(e,"crc"),16);if(!chips.TryGetValue(crc,out data))throw new Exception("Missing or invalid chip: "+Attr(e,"name")+" (CRC "+crc.ToString("X8")+")");int start=N(Attr(e,"offset","0"));int len=N(Attr(e,"length",(data.Length-start).ToString()));if(start<0||len<0||(long)start+len>data.Length)throw new Exception("Invalid chip range");data=data.Skip(start).Take(len).ToArray();}
  if(repeat<0||((long)repeat*data.Length)>524288)throw new Exception("Invalid repeat");
  if(repeat==0||data.Length==0)return new byte[0];using(var ms=new MemoryStream()){for(int i=0;i<repeat;i++)ms.Write(data,0,data.Length);return ms.ToArray();}
 }
 public static byte[] Assemble(Variant v,List<string> paths){
  XElement recipe=XElement.Parse(v.recipe);var required=new HashSet<uint>(recipe.Descendants("part").Where(x=>Attr(x,"crc")!=null).Select(x=>Convert.ToUInt32(Attr(x,"crc"),16)));
  var chips=new Dictionary<uint,byte[]>();foreach(string path in paths){try{using(var z=ZipFile.OpenRead(path)){foreach(var entry in z.Entries){if(entry.Name.Length==0||entry.Length>524288)continue;try{using(var s=entry.Open()){byte[] b=ReadChip(s,entry.Length);uint crc=Crc(b);if(required.Contains(crc)&&!chips.ContainsKey(crc))chips.Add(crc,b);}}catch(InvalidDataException){}catch(IOException){} if(chips.Count==required.Count)break;}}}catch(InvalidDataException){}catch(IOException){}if(chips.Count==required.Count)break;}
  using(var ms=new MemoryStream()){foreach(var node in recipe.Elements()){
   if(node.Name.LocalName=="part"){var b=Part(node,chips);ms.Write(b,0,b.Length);}
   else if(node.Name.LocalName=="interleave"){
    int bits=N(Attr(node,"output"));if(bits<8||bits%8!=0||bits>72)throw new Exception("Invalid interleave width");int w=bits/8;var parts=node.Elements("part").Select(x=>new {data=Part(x,chips),map=Attr(x,"map")}).ToArray();
    if(w<1||parts.Any(x=>x.map==null||x.map.Length!=w))throw new Exception("Invalid interleave map");
    var streams=new List<byte[]>();for(int j=w-1;j>=0;j--){var candidates=parts.Where(x=>x.map[j]!='0').ToArray();if(candidates.Length!=1)throw new Exception("Invalid interleave lane");var a=candidates[0];int start=a.map[j]-'1',step=a.map.Max(c=>c-'0');if(start<0||step<1)throw new Exception("Invalid interleave lane");streams.Add(a.data.Where((b,i)=>i>=start&&(i-start)%step==0).ToArray());}
    if(streams.Any(x=>x.Length!=streams[0].Length))throw new Exception("Mismatching interleave sizes");for(int i=0;i<streams[0].Length;i++)for(int j=0;j<w;j++)ms.WriteByte(streams[j][i]);
   }else throw new Exception("Unsupported recipe: "+node.Name);
   if(ms.Length>v.size)throw new Exception("ROM size too large");
  }byte[] result=ms.ToArray();if(result.Length==0||result.Length>v.size)throw new Exception("Invalid payload length");if(!String.IsNullOrEmpty(v.md5)&&v.md5.Length==32){using(var h=MD5.Create()){if(BitConverter.ToString(h.ComputeHash(result)).Replace("-","").ToLowerInvariant()!=v.md5.ToLowerInvariant())throw new Exception("MRA output checksum mismatch");}}var packed=new byte[v.size+8];Array.Copy(v.header,packed,8);Array.Copy(result,0,packed,8,result.Length);return packed;}
 }
 public static string SDPath(Variant v){return "/"+M.asset_directory+"/"+v.output;}
 public static string Destination(string root,Variant v){if(String.IsNullOrWhiteSpace(root))throw new Exception("Choose an output directory.");root=Path.GetFullPath(root);string rel=M.asset_directory.Replace('/',Path.DirectorySeparatorChar);string normalized=root.TrimEnd(Path.DirectorySeparatorChar);if(normalized.EndsWith(Path.DirectorySeparatorChar+rel,StringComparison.OrdinalIgnoreCase))return Path.Combine(root,v.output);return Path.Combine(root,rel,v.output);}
 public static string Save(string path,byte[] data){Directory.CreateDirectory(Path.GetDirectoryName(path));if(File.Exists(path)){if(SameFile(path,data))return "Already present and verified";throw new Exception("Output already exists with different bytes. Choose another folder or rename the old ROM first.");}string tmp=Path.Combine(Path.GetDirectoryName(path),".bazset-"+Guid.NewGuid().ToString("N")+".tmp");try{File.WriteAllBytes(tmp,data);if(!SameFile(tmp,data))throw new IOException("Write verification failed");File.Move(tmp,path);}finally{if(File.Exists(tmp))File.Delete(tmp);}if(!SameFile(path,data))throw new IOException("Readback verification failed");return "Created and verified";}
}

static class Batch {
 static string Token(string s){return Convert.ToBase64String(System.Text.Encoding.UTF8.GetBytes(s??""));}
 static string Canonical(XElement e){return "["+Token(e.Name.ToString())+"|"+String.Join(";",e.Attributes().OrderBy(a=>a.Name.ToString(),StringComparer.Ordinal).Select(a=>Token(a.Name.ToString())+":"+Token(a.Value)))+"|"+Token(String.Concat(e.Value.Where(c=>!Char.IsWhiteSpace(c))))+"|"+String.Concat(e.Elements().Select(Canonical))+"]";}
 static byte[] Hex(string s){s=String.Concat((s??"").Where(c=>!Char.IsWhiteSpace(c)&&c!=','));if(s.Length%2!=0)throw new Exception("Invalid hex bytes");return Enumerable.Range(0,s.Length/2).Select(i=>Convert.ToByte(s.Substring(2*i,2),16)).ToArray();}
 public static List<Variant> Load(string folder,Action<string> note,out int invalid) {
  invalid=0;var list=new List<Variant>();var seen=new HashSet<string>(StringComparer.OrdinalIgnoreCase);
  foreach(var file in Directory.GetFiles(folder,"*.mra").OrderBy(x=>x)){
   try{
    var root=XElement.Load(file);var n=root.Elements("rom").First(x=>(string)x.Attribute("index")=="0");var m=root.Elements("rom").First(x=>(string)x.Attribute("index")=="1");
    var set=(string)root.Element("setname");if(String.IsNullOrEmpty(set)||!System.Text.RegularExpressions.Regex.IsMatch(set,@"^[a-zA-Z0-9_-]+$"))throw new Exception("Invalid setname");
    byte[] mode=Hex(String.Join(" ",m.Elements("part").Select(x=>x.Value)));if(mode.Length<1||mode.Length>4)throw new Exception("Invalid mode");
    byte[] dips=Hex((string)(root.Element("switches")==null?null:root.Element("switches").Attribute("default"))??"FF,FF");if(dips.Length!=2)throw new Exception("Invalid DIP defaults");
    var header=new byte[8];header[0]=83;header[1]=49;Array.Copy(mode,0,header,2,mode.Length);Array.Copy(dips,0,header,6,2);
    string md5=((string)n.Attribute("md5")??"").Trim();if(md5!=""&&!String.Equals(md5,"none",StringComparison.OrdinalIgnoreCase)&&!System.Text.RegularExpressions.Regex.IsMatch(md5,@"\A[0-9a-fA-F]{32}\z"))throw new Exception("Malformed MRA reference MD5");string recipe=n.ToString(SaveOptions.DisableFormatting);string fp=Engine.Hash(System.Text.Encoding.UTF8.GetBytes(Canonical(n)+"|"+Convert.ToBase64String(header)));
    if(!seen.Add(set+"-"+fp))continue;
    var archives=((string)n.Attribute("zip")??"").Split('|').Concat(new[]{set+".zip"}).Select(x=>x.Trim()).Where(x=>!String.IsNullOrWhiteSpace(x)).Distinct(StringComparer.OrdinalIgnoreCase).ToArray();
    list.Add(new Variant{setname=set,title=(string)root.Element("name")??set,output=(set=="nprinceso"||set=="sscandal")?((string)root.Element("name")??set)+".rom":set+".rom",archives=archives,recipe=recipe,size=524288,md5=md5,header=header,sha256=fp});
   }catch(Exception e){invalid++;note("SKIPPED PROFILE: "+Path.GetFileName(file)+" - "+e.Message);}
  }
  foreach(var g in list.GroupBy(x=>x.output,StringComparer.OrdinalIgnoreCase).Where(x=>x.Count()>1))foreach(var v in g)v.output=Path.GetFileNameWithoutExtension(v.output)+"-"+v.sha256.Substring(0,10)+".rom";
  var colliding=list.GroupBy(x=>x.output,StringComparer.OrdinalIgnoreCase).Where(x=>x.Count()>1).SelectMany(x=>x).ToList();foreach(var v in colliding){invalid++;note("SKIPPED PROFILE: "+v.title+" - ambiguous output filename "+v.output);list.Remove(v);}
  return list;
 }
 public static string Run(string source,string dest,string profiles,Action<string> note){
  if(!Directory.Exists(source))throw new Exception("Select an existing MAME ROM folder.");
  if(String.IsNullOrWhiteSpace(dest))throw new Exception("Choose output folder.");
  int invalid;var variants=Load(profiles,note,out invalid);if(variants.Count==0&&invalid==0)throw new Exception("No profiles found.");
  var wanted=new HashSet<string>(variants.SelectMany(x=>x.archives),StringComparer.OrdinalIgnoreCase);
  var found=new Dictionary<string,List<string>>(StringComparer.OrdinalIgnoreCase);var dirs=new Stack<string>();dirs.Push(Path.GetFullPath(source));
  while(dirs.Count>0){string d=dirs.Pop();try{foreach(string f in Directory.GetFiles(d)){string name=Path.GetFileName(f);if(!wanted.Contains(name))continue;List<string> l;if(!found.TryGetValue(name,out l))found[name]=l=new List<string>();l.Add(f);}foreach(string child in Directory.GetDirectories(d))if((File.GetAttributes(child)&FileAttributes.ReparsePoint)==0)dirs.Push(child);}catch(UnauthorizedAccessException){}catch(IOException){}}
  int made=0,existing=0,missing=0,skipped=invalid;
  foreach(var v in variants){
   try {
    var paths=v.archives.Where(found.ContainsKey).SelectMany(a=>found[a].OrderBy(x=>x.Length).ThenBy(x=>x,StringComparer.OrdinalIgnoreCase)).Distinct(StringComparer.OrdinalIgnoreCase).ToList();
    if(paths.Count==0){missing++;note("MISSING: "+v.title);continue;}
    var data=Engine.Assemble(v,paths);bool postprocessed;data=PocketDecryptPolicy.Apply(v.setname,v.sha256,data,out postprocessed);bool geometryChanged;data=PocketGeometryPolicy.Apply(v.setname,v.sha256,data,out geometryChanged);var path=Engine.Destination(dest,v);string msg=Engine.Save(path,data);
    if(msg.StartsWith("Already"))existing++;else made++;
    note("PASS: "+v.title+" - "+msg+" - "+path+" | "+(v.md5!=null&&v.md5.Length==32?"chip CRC + MRA MD5":"chip CRC only (reference MD5 absent)")+(postprocessed?" + Pocket decrypt transform verified (pre/post SHA256)":"")+(geometryChanged?" + MAME native 256-pixel geometry verified (pre/post SHA256)":""));
   }catch(Exception e){skipped++;note("SKIPPED: "+v.title+" - "+e.Message);}
  }
  return String.Format("Finished: {0} built, {1} existing verified, {2} missing, {3} skipped. {4} profiles.",made,existing,missing,skipped,variants.Count+invalid);
 }
}
class BatchForm : Form {
 static Color BG=Color.FromArgb(11,23,39),GOLD=Color.FromArgb(245,188,43),INK=Color.FromArgb(234,242,249),BLUE=Color.FromArgb(40,78,112);
 TextBox source=new TextBox(),dest=new TextBox(),log=new TextBox();Label status;Button build;
 string profiles=Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"profiles");
 Label Label(string text,int x,int y,int w,int h,int size=11){var l=new Label{Text=text,Location=new Point(x,y),Size=new Size(w,h),ForeColor=INK,Font=new Font("Segoe UI",size)};Controls.Add(l);return l;}
 void Field(TextBox box,string title,int y){Label(title,24,y,740,24);box.Location=new Point(24,y+28);box.Width=660;Controls.Add(box);var b=new Button{Text="Browse...",Location=new Point(696,y+25),Size=new Size(112,30)};b.Click+=(s,e)=>{using(var d=new FolderBrowserDialog()){if(d.ShowDialog()==DialogResult.OK)box.Text=d.SelectedPath;}};Controls.Add(b);}
 public BatchForm(){
  Text="BAZSET | Sega System 1 / 2 - Batch ROM Builder";ClientSize=new Size(840,575);BackColor=BG;ForeColor=INK;StartPosition=FormStartPosition.CenterScreen;FormBorderStyle=FormBorderStyle.FixedSingle;MaximizeBox=false;Icon=Icon.ExtractAssociatedIcon(Application.ExecutablePath);
  var pic=new PictureBox{Location=new Point(24,12),Size=new Size(180,110),SizeMode=PictureBoxSizeMode.Zoom};
  using(var s=Assembly.GetExecutingAssembly().GetManifestResourceStream("logo.jpg"))using(var im=Image.FromStream(s))pic.Image=new Bitmap(im);Controls.Add(pic);
  var h=Label("BAZSET / POCKET TOOLKIT",222,20,580,30,14);h.ForeColor=GOLD;
  Label("SEGA SYSTEM 1 / 2 - BUILD ALL GAMES",222,55,600,45,17);
  Field(source,"1. Select MAME ROM folder (including subfolders)",137);Field(dest,"2. Select Pocket SD card or staging folder",213);dest.Text=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory),"BAZSET_ROM_Output");
  build=new Button{Text="BUILD ALL GAMES",BackColor=GOLD,ForeColor=BG,Location=new Point(24,290),Size=new Size(240,42),Font=new Font("Segoe UI",12,FontStyle.Bold)};
  build.Click+=async(s,e)=>{build.Enabled=false;log.Clear();status.Text="Scanning and verifying...";var a=source.Text;var b=dest.Text;var progress=new Progress<string>(line=>log.AppendText(line+Environment.NewLine));try{status.Text=await Task.Run(()=>Batch.Run(a,b,profiles,line=>((IProgress<string>)progress).Report(line)));}catch(Exception ex){status.Text=ex.Message;}finally{build.Enabled=true;}};
  Controls.Add(build);
  status=Label("Ready - select your ROM collection",24,340,790,30);
  log.Location=new Point(24,375);log.Size=new Size(790,150);log.Multiline=true;log.ScrollBars=ScrollBars.Vertical;log.ReadOnly=true;log.BackColor=Color.FromArgb(8,19,31);log.ForeColor=INK;Controls.Add(log);
  var foot=Label("BAZSET | patreon.com/bazset | x.com/bazset_ | Happy Gaming!",24,536,790,28);foot.ForeColor=GOLD;
 }
}
static class BatchProgram {
 [STAThread] public static int Main(string[] args){
  Engine.M=new Manifest{game="Sega System 1 / 2",asset_directory="Assets/segasys12/common"};
  try{
   if(args.Length==5&&args[0]=="--batch"){using(var log=new StreamWriter(args[4])){var summary=Batch.Run(args[1],args[2],args[3],s=>log.WriteLine(s));log.WriteLine(summary);}return 0;}
   Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);
   if(args.Length==2&&args[0]=="--gui-smoke"){using(var f=new BatchForm()) {var handle=f.Handle;File.WriteAllText(args[1],"PASS: native form constructed and handle created");}return 0;}
   Application.Run(new BatchForm());return 0;
  }catch(Exception e){if(args.Length>0)return 1;MessageBox.Show(e.Message);return 1;}
 }
}

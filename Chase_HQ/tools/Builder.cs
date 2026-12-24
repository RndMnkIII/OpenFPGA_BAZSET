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
 public string title {get;set;} public string output {get;set;} public string[] archives {get;set;} public string recipe {get;set;} public int size {get;set;} public string sha256 {get;set;}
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
 static byte[] Part(XElement e,Dictionary<uint,byte[]> chips){
  int repeat=N(Attr(e,"repeat","1")); byte[] data;
  if(Attr(e,"name")==null){string t=String.Concat(e.Value.Where(c=>!Char.IsWhiteSpace(c)));if(t.Length%2!=0)throw new Exception("Invalid literal"); data=Enumerable.Range(0,t.Length/2).Select(i=>Convert.ToByte(t.Substring(i*2,2),16)).ToArray();}
  else {uint crc=Convert.ToUInt32(Attr(e,"crc"),16);if(!chips.TryGetValue(crc,out data))throw new Exception("Missing or invalid chip: "+Attr(e,"name")+" (CRC "+crc.ToString("X8")+")");int start=N(Attr(e,"offset","0"));int len=N(Attr(e,"length",(data.Length-start).ToString()));if(start<0||len<0||(long)start+len>data.Length)throw new Exception("Invalid chip range");data=data.Skip(start).Take(len).ToArray();}
  if(repeat<0||((long)repeat*data.Length)>64*1024*1024)throw new Exception("Invalid repeat");
  using(var ms=new MemoryStream()){for(int i=0;i<repeat;i++)ms.Write(data,0,data.Length);return ms.ToArray();}
 }

 static Dictionary<string,ZipArchiveEntry> CheckedEntries(string path,ZipArchive z) {
  var idx=new Dictionary<string,ZipArchiveEntry>(StringComparer.OrdinalIgnoreCase);
  if(z.Entries.Count<1||z.Entries.Count>512)throw new Exception("Archive member count");
  // Validate the bounded ZIP32 central directory before reading any payload.
  using(var f=File.OpenRead(path))using(var r=new BinaryReader(f)){
   if(f.Length<22)throw new Exception("Invalid ZIP directory");
   int tail=(int)Math.Min(f.Length,65557); f.Position=f.Length-tail;
   byte[] v=r.ReadBytes(tail);int end=-1;
   for(int i=tail-22;i>=0;i--){if(BitConverter.ToUInt32(v,i)==0x06054b50U&&i+22+BitConverter.ToUInt16(v,i+20)==tail){end=i;break;}}
   if(end<0)throw new Exception("Invalid ZIP directory");
   uint disk=BitConverter.ToUInt16(v,end+4),cdDisk=BitConverter.ToUInt16(v,end+6),countDisk=BitConverter.ToUInt16(v,end+8),count=BitConverter.ToUInt16(v,end+10),size=BitConverter.ToUInt32(v,end+12),start=BitConverter.ToUInt32(v,end+16);
   if(disk!=0||cdDisk!=0||countDisk!=count||count!=z.Entries.Count||count>512||start==UInt32.MaxValue||size==UInt32.MaxValue||(long)start+size!=f.Length-tail+end)throw new Exception("Unsupported ZIP directory");
   f.Position=start;long total=0;var rawNames=new HashSet<string>(StringComparer.OrdinalIgnoreCase);
   for(int n=0;n<count;n++){
    if(f.Position+46>(long)start+size)throw new Exception("Truncated ZIP directory");
    byte[] h=r.ReadBytes(46);if(BitConverter.ToUInt32(h,0)!=0x02014b50U)throw new Exception("Invalid ZIP entry");
    int flags=BitConverter.ToUInt16(h,8),method=BitConverter.ToUInt16(h,10),nl=BitConverter.ToUInt16(h,28),el=BitConverter.ToUInt16(h,30),cl=BitConverter.ToUInt16(h,32);
    uint length=BitConverter.ToUInt32(h,24),attrs=BitConverter.ToUInt32(h,38);
    if((flags&1)!=0)throw new Exception("Encrypted member not allowed");
    if(method!=0&&method!=8)throw new Exception("Unsupported compression");
    if((attrs>>16&0xf000)==0xa000||(attrs&0x10)!=0)throw new Exception("Directory/symlink not allowed");
    if(nl<1||nl>512||f.Position+nl+el+cl>(long)start+size)throw new Exception("Invalid archive member path");
    byte[] raw=r.ReadBytes(nl);
    if(raw.Any(c=>c>=128||c==0))throw new Exception("Unsafe/unsupported archive member path");
    string name=System.Text.Encoding.ASCII.GetString(raw);
    if(name.Split('/').Any(part=>!System.Text.RegularExpressions.Regex.IsMatch(part,@"\A[A-Za-z0-9][A-Za-z0-9_.-]{0,127}\z")||part.EndsWith(".")))throw new Exception("Unsafe/unsupported archive member path");
    if(!rawNames.Add(name))throw new Exception("Duplicate/case-colliding member: "+name);
    if(length>64*1024*1024||(total+=length)>64*1024*1024)throw new Exception("Archive declared size cap exceeded");
    var e=z.Entries[n];if(e.FullName!=name||e.Length!=length)throw new Exception("ZIP central directory mismatch");
    idx.Add(name,e);f.Position+=el+cl;
   }
   if(f.Position!=(long)start+size)throw new Exception("ZIP directory size mismatch");
  }
  return idx;
 }
 static Dictionary<uint,byte[]> ReadExactChips(string path,XElement recipe){
  var chips=new Dictionary<uint,byte[]>();
  using(var z=ZipFile.OpenRead(path)){
   var idx=CheckedEntries(path,z);
   foreach(var part in recipe.Descendants("part").Where(x=>Attr(x,"crc")!=null)){
    string name=Attr(part,"name");int len=N(Attr(part,"length"));uint crc=Convert.ToUInt32(Attr(part,"crc"),16);
    ZipArchiveEntry entry;
    if(!idx.TryGetValue(name,out entry))throw new Exception("Missing exact named member: "+name);
    if(entry.Length!=len)throw new Exception("Member length mismatch: "+name);
    // Read only the expected member, bounded by its sealed length.
    byte[] buf=new byte[len];int off=0;using(var stream=entry.Open()){
     while(off<len){int got=stream.Read(buf,off,len-off);if(got==0)throw new Exception("Truncated member: "+name);off+=got;}
     if(stream.ReadByte()!=-1)throw new Exception("Member exceeds expected length: "+name);
    }
    if(Crc(buf)!=crc)throw new Exception("Member CRC mismatch: "+name);
    if(chips.ContainsKey(crc))throw new Exception("Duplicate recipe CRC");
    chips.Add(crc,buf);
   }
  }
  return chips;
 }

 public static byte[] Assemble(Variant v,List<string> paths){
  XElement recipe=XElement.Parse(v.recipe);var required=new HashSet<uint>(recipe.Descendants("part").Where(x=>Attr(x,"crc")!=null).Select(x=>Convert.ToUInt32(Attr(x,"crc"),16)));
  if(paths.Count!=1)throw new Exception("Choose one explicit Chase H.Q. ZIP; multiple matching archives found.");var chips=ReadExactChips(paths[0],recipe);
  using(var ms=new MemoryStream()){foreach(var node in recipe.Elements()){
   if(node.Name.LocalName=="part"){var b=Part(node,chips);ms.Write(b,0,b.Length);}
   else if(node.Name.LocalName=="interleave"){
    int w=N(Attr(node,"output"))/8;var parts=node.Elements("part").Select(x=>new {data=Part(x,chips),map=Attr(x,"map")}).ToArray();
    if(w<1||parts.Any(x=>x.map==null||x.map.Length!=w))throw new Exception("Invalid interleave map");
    var streams=new List<byte[]>();for(int j=w-1;j>=0;j--){var candidates=parts.Where(x=>x.map[j]!='0').ToArray();if(candidates.Length!=1)throw new Exception("Invalid interleave lane");var a=candidates[0];int start=a.map[j]-'1',step=a.map.Max(c=>c-'0');if(start<0||step<1)throw new Exception("Invalid interleave lane");streams.Add(a.data.Where((b,i)=>i>=start&&(i-start)%step==0).ToArray());}
    if(streams.Any(x=>x.Length!=streams[0].Length))throw new Exception("Mismatching interleave sizes");for(int i=0;i<streams[0].Length;i++)for(int j=0;j<w;j++)ms.WriteByte(streams[j][i]);
   }else throw new Exception("Unsupported recipe: "+node.Name);
   if(ms.Length>v.size)throw new Exception("ROM size too large");
  }byte[] result=ms.ToArray();if(result.Length!=v.size||!String.Equals(Hash(result),v.sha256,StringComparison.OrdinalIgnoreCase))throw new Exception("Output failed the known-good core ROM checksum. Nothing was written.");return result;}
 }
 public static string SDPath(Variant v){return "/"+M.asset_directory+"/"+v.output;}
 public static string Destination(string root,Variant v){if(String.IsNullOrWhiteSpace(root))throw new Exception("Choose an output directory.");root=Path.GetFullPath(root);string rel=M.asset_directory.Replace('/',Path.DirectorySeparatorChar);string normalized=root.TrimEnd(Path.DirectorySeparatorChar);if(normalized.EndsWith(Path.DirectorySeparatorChar+rel,StringComparison.OrdinalIgnoreCase))return Path.Combine(root,v.output);return Path.Combine(root,rel,v.output);}
 public static string Save(string path,byte[] data){Directory.CreateDirectory(Path.GetDirectoryName(path));if(File.Exists(path)){if(File.ReadAllBytes(path).SequenceEqual(data))return "Already present and verified";throw new Exception("Output already exists with different bytes. Choose another folder or rename the old ROM first.");}string tmp=Path.Combine(Path.GetDirectoryName(path),".bazset-"+Guid.NewGuid().ToString("N")+".tmp");try{File.WriteAllBytes(tmp,data);if(!File.ReadAllBytes(tmp).SequenceEqual(data))throw new IOException("Write verification failed");File.Move(tmp,path);}finally{if(File.Exists(tmp))File.Delete(tmp);}if(!File.ReadAllBytes(path).SequenceEqual(data))throw new IOException("Readback verification failed");return "Created and verified";}
}
class Builder : Form {
 static Color BG=Color.FromArgb(11,23,39), PANEL=Color.FromArgb(20,44,67), GOLD=Color.FromArgb(245,188,43), INK=Color.FromArgb(234,242,249), MUTED=Color.FromArgb(166,185,204), BLUE=Color.FromArgb(40,78,112);
 ComboBox variants=new ComboBox();TextBox source=new TextBox(),dest=new TextBox(),log=new TextBox();Label req,expected,status;Button build;bool busy;
 Variant V{get{return Engine.M.variants[Math.Max(0,variants.SelectedIndex)];}}
 Label LabelAt(Control parent,string text,int x,int y,int w,int h,Color c,int size=10,bool bold=false){var l=new Label{Text=text,Location=new Point(x,y),Size=new Size(w,h),ForeColor=c,Font=new Font("Segoe UI",size,bold?FontStyle.Bold:FontStyle.Regular)};parent.Controls.Add(l);return l;}
 Button ButtonAt(Control parent,string text,int x,int y,int w,Action action,bool primary=false){var b=new Button{Text=text,Location=new Point(x,y),Size=new Size(w,35),FlatStyle=FlatStyle.Flat,BackColor=primary?GOLD:BLUE,ForeColor=primary?BG:INK,Font=new Font("Segoe UI",10,FontStyle.Bold)};b.FlatAppearance.BorderSize=0;b.Click+=(s,e)=>action();parent.Controls.Add(b);return b;}
 void Entry(Control p,TextBox t,int x,int y,int w){t.Location=new Point(x,y);t.Width=w;t.Font=new Font("Segoe UI",11);p.Controls.Add(t);}
 public Builder(){
  Text="BAZSET ROM BUILDER | "+Engine.M.game;ClientSize=new Size(880,600);MinimumSize=Size;MaximizeBox=false;FormBorderStyle=FormBorderStyle.FixedSingle;BackColor=BG;ForeColor=INK;StartPosition=FormStartPosition.CenterScreen;Icon=Icon.ExtractAssociatedIcon(Application.ExecutablePath);
  var pic=new PictureBox{Location=new Point(22,15),Size=new Size(190,128),SizeMode=PictureBoxSizeMode.Zoom};using(var s=Assembly.GetExecutingAssembly().GetManifestResourceStream("logo.jpg"))using(var im=Image.FromStream(s))pic.Image=new Bitmap(im);Controls.Add(pic);
  LabelAt(this,"BAZSET  /  POCKET TOOLKIT",235,16,620,25,GOLD,12,true);
  LabelAt(this,"ROM BUILDER",230,43,620,49,INK,28,true);
  LabelAt(this,Engine.M.game+"  |  "+Engine.M.publisher+"  |  "+Engine.M.core_version,235,95,620,25,MUTED,12);
  LabelAt(this,"MAME ZIP  >  CRC CHECK  >  .ROM",235,120,620,22,GOLD,10,true);
  var p=new Panel{Location=new Point(22,155),Size=new Size(836,254),BackColor=PANEL};Controls.Add(p);
  LabelAt(p,"01   CHOOSE YOUR GAME VERSION",14,10,800,23,GOLD,10,true);
  variants.DropDownStyle=ComboBoxStyle.DropDownList;variants.Font=new Font("Segoe UI",11);variants.Location=new Point(16,35);variants.Width=800;variants.Items.AddRange(Engine.M.variants.Select(v=>(object)v.title).ToArray());p.Controls.Add(variants);
  req=LabelAt(p,"",16,67,800,21,INK);
  LabelAt(p,"02   LOCATE THE MAME ROM ZIP",14,92,800,22,GOLD,10,true);
  Entry(p,source,16,118,525);
  ButtonAt(p,"Choose ZIP",550,113,124,ChooseZip);ButtonAt(p,"Find in folder",683,113,133,ChooseFolder);
  LabelAt(p,"Search filters out unrelated ROMs, including in subfolders.",16,151,800,21,MUTED);
  LabelAt(p,"03   CHOOSE AN OUTPUT / POCKET SD ROOT",14,177,800,22,GOLD,10,true);
  Entry(p,dest,16,202,650);dest.Text=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory),"BAZSET_ROM_Output");
  ButtonAt(p,"Browse",683,198,133,ChooseDest);
  expected=LabelAt(p,"",16,231,800,20,INK);
  build=ButtonAt(this,"VERIFY & BUILD ROM",22,420,215,Build,true);
  ButtonAt(this,"Copy SD path",248,420,140,()=>{Clipboard.SetText(Engine.SDPath(V));status.Text="SD card path copied.";});
  ButtonAt(this,"Open output",399,420,140,()=>{try{string f=Path.GetDirectoryName(Engine.Destination(dest.Text,V));if(Directory.Exists(f))System.Diagnostics.Process.Start("explorer.exe","\""+f+"\"");else MessageBox.Show("Build the ROM first.");}catch(Exception e){MessageBox.Show(e.Message);}});
  status=LabelAt(this,"Ready. Select your source ZIP or MAME ROM collection.",22,462,836,25,GOLD,10,true);
  log.Location=new Point(22,490);log.Size=new Size(836,75);log.Multiline=true;log.ReadOnly=true;log.ScrollBars=ScrollBars.Vertical;log.BackColor=Color.FromArgb(8,19,31);log.ForeColor=INK;log.Font=new Font("Consolas",10);Controls.Add(log);
  LabelAt(this,"BAZSET  |  patreon.com/bazset  |  x.com/bazset_  |  Happy Gaming!",22,575,836,22,MUTED);
  variants.SelectedIndexChanged+=(s,e)=>RefreshVariant();variants.SelectedIndex=0;RefreshVariant();
 }
 void RefreshVariant(){req.Text="Required: "+(V.archives.Length==1?V.archives[0]:V.archives[0]+" (standalone), "+V.archives[0]+" + "+V.archives[1]+" (split), or "+V.archives[1]+" (merged)")+"  |  MAME "+Engine.M.mame_version+" reference";expected.Text="Pocket SD location: "+Engine.SDPath(V);}
 void ChooseZip(){if(busy)return;using(var d=new OpenFileDialog()){d.Title="Select the required MAME ZIP";d.Filter="Required MAME ZIPs|"+String.Join(";",V.archives);d.CheckFileExists=true;if(d.ShowDialog()==DialogResult.OK)source.Text=d.FileName;}}
 void ChooseFolder(){if(busy)return;using(var d=new FolderBrowserDialog()){d.Description="Select MAME ROM collection (subfolders searched)";if(d.ShowDialog()==DialogResult.OK)source.Text=d.SelectedPath;}}
 void ChooseDest(){if(busy)return;using(var d=new FolderBrowserDialog()){d.Description="Choose Pocket SD card root or staging folder";if(d.ShowDialog()==DialogResult.OK)dest.Text=d.SelectedPath;}}
 async void Build(){if(busy)return;string src=source.Text.Trim(),dst=dest.Text.Trim();Variant v=V;if(src.Length==0||dst.Length==0){MessageBox.Show("Choose a MAME ZIP or folder and an output location.");return;}busy=true;build.Enabled=false;variants.Enabled=false;status.Text="Scanning ZIPs, verifying chips and assembling ROM...";try{string path=Engine.Destination(dst,v);string msg=await Task.Run(()=>{var paths=Engine.Find(src,v);var data=Engine.Assemble(v,paths);return Engine.Save(path,data);});status.Text="PASS  |  "+msg+"  |  "+v.size+" bytes";log.AppendText("SHA-256 verified against "+Engine.M.core_version+" baseline.\r\n"+path+"\r\n");MessageBox.Show(path+"\r\n\r\nPlace on Pocket SD at "+Engine.SDPath(v)+"\r\n\r\nHappy Gaming!","ROM verified",MessageBoxButtons.OK,MessageBoxIcon.Information);}catch(Exception e){status.Text="ERROR | ROM not created";log.AppendText(e.Message+"\r\n");MessageBox.Show(e.Message,"ROM not created",MessageBoxButtons.OK,MessageBoxIcon.Error);}finally{busy=false;build.Enabled=true;variants.Enabled=true;}}
 public string Smoke(){return Text+"\n"+req.Text+"\n"+expected.Text;}
}
static class Program {
 [STAThread] static int Main(string[] args){
  try{using(var sr=new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream("manifest.json")))Engine.M=new JavaScriptSerializer().Deserialize<Manifest>(sr.ReadToEnd());
  if(args.Length==4&&args[0]=="--verify-folder"){int index=Int32.Parse(args[3]);var v=Engine.M.variants[index];var paths=Engine.Find(args[1],v);var data=Engine.Assemble(v,paths);var dir=Path.Combine(Path.GetTempPath(),"bazset-"+Guid.NewGuid().ToString("N"));try{string output=Engine.Destination(dir,v);if(Engine.Save(output,data)!="Created and verified"||Engine.Save(output,data)!="Already present and verified")throw new Exception("Save test failed");File.WriteAllBytes(output,new byte[]{1});bool refused=false;try{Engine.Save(output,data);}catch(Exception){refused=true;}if(!refused||File.ReadAllBytes(output)[0]!=1)throw new Exception("Overwrite guard failed");File.WriteAllText(args[2],Engine.Hash(data)+"\n"+data.Length+"\n"+Engine.SDPath(v));}finally{if(Directory.Exists(dir))Directory.Delete(dir,true);}return 0;}
  Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);using(var f=new Builder()){if(args.Length==2&&args[0]=="--gui-smoke"){f.Show();Application.DoEvents();File.WriteAllText(args[1],f.Smoke());return 0;}Application.Run(f);}return 0;
  }catch(Exception e){if(args.Length>0){if(args.Length>=3&&args[0]=="--verify-folder")File.WriteAllText(args[2],"ERROR: "+e.Message);return 1;}MessageBox.Show(e.Message,"BAZSET ROM Builder",MessageBoxButtons.OK,MessageBoxIcon.Error);return 1;}
 }
}


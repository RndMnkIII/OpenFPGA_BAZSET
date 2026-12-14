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
 public string title {get;set;} public string output {get;set;} public string[] archives {get;set;} public string recipe {get;set;} public int size {get;set;} public int legacy_size {get;set;} public string sha256 {get;set;}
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
 public static byte[] Assemble(Variant v,List<string> paths,string reference=null,string driverRef=null){
  XElement recipe=XElement.Parse(v.recipe);var required=new HashSet<uint>(recipe.Descendants("part").Where(x=>Attr(x,"crc")!=null).Select(x=>Convert.ToUInt32(Attr(x,"crc"),16)));
  var chips=new Dictionary<uint,byte[]>();foreach(string path in paths){try{using(var z=ZipFile.OpenRead(path)){foreach(var entry in z.Entries){if(entry.Name.Length==0||entry.Length>64*1024*1024)continue;try{using(var s=entry.Open())using(var ms=new MemoryStream()){s.CopyTo(ms);byte[] b=ms.ToArray();uint crc=Crc(b);if(required.Contains(crc)&&!chips.ContainsKey(crc))chips.Add(crc,b);}}catch(InvalidDataException){}catch(IOException){} if(chips.Count==required.Count)break;}}}catch(InvalidDataException){}catch(IOException){}if(chips.Count==required.Count)break;}
  using(var ms=new MemoryStream()){foreach(var node in recipe.Elements()){
   if(node.Name.LocalName=="part"){var b=Part(node,chips);ms.Write(b,0,b.Length);}
   else if(node.Name.LocalName=="interleave"){
    int w=N(Attr(node,"output"))/8;var parts=node.Elements("part").Select(x=>new {data=Part(x,chips),map=Attr(x,"map")}).ToArray();
    if(w<1||parts.Any(x=>x.map==null||x.map.Length!=w))throw new Exception("Invalid interleave map");
    var streams=new List<byte[]>();for(int j=w-1;j>=0;j--){var candidates=parts.Where(x=>x.map[j]!='0').ToArray();if(candidates.Length!=1)throw new Exception("Invalid interleave lane");var a=candidates[0];int start=a.map[j]-'1',step=a.map.Max(c=>c-'0');if(start<0||step<1)throw new Exception("Invalid interleave lane");streams.Add(a.data.Where((b,i)=>i>=start&&(i-start)%step==0).ToArray());}
    if(streams.Any(x=>x.Length!=streams[0].Length))throw new Exception("Mismatching interleave sizes");for(int i=0;i<streams[0].Length;i++)for(int j=0;j<w;j++)ms.WriteByte(streams[j][i]);
   }else throw new Exception("Unsupported recipe: "+node.Name);
   if(ms.Length>v.size)throw new Exception("ROM size too large");
  }byte[] result=ms.ToArray();MameReferences.Validate(v,result,String.IsNullOrWhiteSpace(reference)?MameReferences.Toybox():reference,String.IsNullOrWhiteSpace(driverRef)?MameReferences.Driver():driverRef);if(result.Length!=v.size||(!String.IsNullOrEmpty(v.sha256)&&!String.Equals(Hash(result),v.sha256,StringComparison.OrdinalIgnoreCase)))throw new Exception("Output failed exact length or configured checksum. Nothing was written.");return result;}
 }
 public static string SDPath(Variant v){return "/"+M.asset_directory+"/"+v.output;}
 public static string Destination(string root,Variant v){if(String.IsNullOrWhiteSpace(root))throw new Exception("Choose an output directory.");root=Path.GetFullPath(root);string rel=M.asset_directory.Replace('/',Path.DirectorySeparatorChar);string normalized=root.TrimEnd(Path.DirectorySeparatorChar);if(normalized.EndsWith(Path.DirectorySeparatorChar+rel,StringComparison.OrdinalIgnoreCase))return Path.Combine(root,v.output);return Path.Combine(root,rel,v.output);}
 public static string Save(string path,byte[] data){Directory.CreateDirectory(Path.GetDirectoryName(path));if(File.Exists(path)){if(File.ReadAllBytes(path).SequenceEqual(data))return "Already present and verified";throw new Exception("Output already exists with different bytes. Choose another folder or rename the old ROM first.");}string tmp=Path.Combine(Path.GetDirectoryName(path),".bazset-"+Guid.NewGuid().ToString("N")+".tmp");try{File.WriteAllBytes(tmp,data);if(!File.ReadAllBytes(tmp).SequenceEqual(data))throw new IOException("Write verification failed");File.Move(tmp,path);}finally{if(File.Exists(tmp))File.Delete(tmp);}if(!File.ReadAllBytes(path).SequenceEqual(data))throw new IOException("Readback verification failed");return "Created and verified";}
}
static class MameReferences {
 public const string Revision="ff00703ad65a44f4f4a5762bf5495f78423fdf56";
 const string ToyboxHash="0dcd7c83d11f501262c47d2ab8da5145125506d245ccd2c3ed245d096d481614";
 const string DriverHash="14ff4de4cefb8bc081603911ddc86ef85403069b2144909f583503b8c08b29ac";
 static bool Matches(string path,string hash) {
  try {return File.Exists(path)&&new FileInfo(path).Length<=4*1024*1024&&Engine.Hash(File.ReadAllBytes(path))==hash;} catch(IOException){return false;} catch(UnauthorizedAccessException){return false;}
 }
 static string CacheRoot {
  get {string p=Environment.GetEnvironmentVariable("BAZSET_MAME_CACHE");return Path.Combine(String.IsNullOrWhiteSpace(p)?Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"BAZSET","MAMEReferences"):p,Revision);}
 }
 public static bool AllowDownload=false;
 public static bool ForceDownload=false;
 public static Action<string> Reporter;
 static void Report(string text){if(Reporter!=null)Reporter(text);}
 public static bool CacheReady(){return Matches(Path.Combine(CacheRoot,"kaneko_toybox.cpp"),ToyboxHash)&&Matches(Path.Combine(CacheRoot,"kaneko16.cpp"),DriverHash);}
 static string ResolveOne(string name,string hash) {
  string cache=Path.Combine(CacheRoot,name);
  if(!ForceDownload&&Matches(cache,hash)){Report("VERIFIED CACHE: "+name+" (no download needed)");return cache;}
  if(!AllowDownload)throw new IOException("Download not authorized for "+name+". Select Download references or Browse.");
  Directory.CreateDirectory(CacheRoot);
  byte[] bytes=null;
  {
   string url="https://raw.githubusercontent.com/mamedev/mame/"+Revision+"/src/mame/kaneko/"+name;
   try {
    Report("DOWNLOADING: "+name);Report("From: "+url);
    System.Net.ServicePointManager.SecurityProtocol|=(System.Net.SecurityProtocolType)3072;
    var request=(System.Net.HttpWebRequest)System.Net.WebRequest.Create(url);
    request.Timeout=15000;request.ReadWriteTimeout=15000;request.UserAgent="BAZSET-ROM-Builder-R15";request.AllowAutoRedirect=false;
    using(var response=request.GetResponse())using(var stream=response.GetResponseStream())using(var ms=new MemoryStream()){
     byte[] buffer=new byte[8192];int count;
     while((count=stream.Read(buffer,0,buffer.Length))>0){if(ms.Length+count>4*1024*1024)throw new IOException("Reference too large.");ms.Write(buffer,0,count);Report("Receiving "+name+": "+ms.Length+" bytes"+(response.ContentLength>0?" / "+response.ContentLength:""));}
     bytes=ms.ToArray();
    }
   } catch(Exception ex){throw new IOException("Could not obtain "+name+". Connect to the internet or select the matching local file using Browse. "+ex.Message,ex);}
  }
  Report("Downloaded "+name+": "+bytes.Length+" bytes. Checking SHA-256...");
  if(Engine.Hash(bytes)!=hash)throw new IOException(name+" failed pinned SHA-256 verification. Use a compatible local reference.");
  string tmp=cache+"."+Guid.NewGuid().ToString("N")+".tmp";
  try {File.WriteAllBytes(tmp,bytes);if(File.Exists(cache)){if(!Matches(cache,hash))File.Replace(tmp,cache,null);}else{try{File.Move(tmp,cache);}catch(IOException){if(!Matches(cache,hash))throw;}}}
  finally{if(File.Exists(tmp))File.Delete(tmp);}
  if(!Matches(cache,hash))throw new IOException("Reference cache verification failed: "+name);
  Report("VERIFIED: "+name+" | SHA-256 OK | cached");
  return cache;
 }
 public static void Validate(Variant v,byte[] rom,string toybox,string driver){
  if(!Matches(toybox,ToyboxHash)||!Matches(driver,DriverHash))throw new IOException("Select the exact verified MAME reference files. Download references or Browse.");
  string t=File.ReadAllText(toybox),d=File.ReadAllText(driver);
  var keys=System.Text.RegularExpressions.Regex.Match(t,@"static const uint8_t decryption_table\[0x100\]\s*=\s*\{(.*?)\};",System.Text.RegularExpressions.RegexOptions.Singleline);
  if(!keys.Success)throw new Exception("MAME Toybox decryption table missing.");
  byte[] key=System.Text.RegularExpressions.Regex.Matches(keys.Groups[1].Value,@"0x([0-9a-fA-F]{2})").Cast<System.Text.RegularExpressions.Match>().Select(x=>Convert.ToByte(x.Groups[1].Value,16)).ToArray();
  if(key.Length!=256||Engine.Hash(key)!="e1d9f389b7dc7815231c953d895b6ff486e53f434dc3271e4982d4c984d3d47b")throw new Exception("MAME Toybox algorithm does not match this core.");
  var set=System.Text.RegularExpressions.Regex.Match(d,@"ROM_START\(\s*"+System.Text.RegularExpressions.Regex.Escape(Path.GetFileNameWithoutExtension(v.archives[0]))+@"\s*\)(.*?)ROM_END",System.Text.RegularExpressions.RegexOptions.Singleline);
  if(!set.Success)throw new Exception("Blood Warrior driver definition missing.");
  foreach(var part in XElement.Parse(v.recipe).Descendants("part")){
   string n=(string)part.Attribute("name"),crc=(string)part.Attribute("crc");
   if(n!=null && !System.Text.RegularExpressions.Regex.IsMatch(set.Groups[1].Value,"CRC\\("+crc+"\\)",System.Text.RegularExpressions.RegexOptions.IgnoreCase))
    throw new Exception("MAME driver mismatch: "+n);
  }
  if(rom.Length!=0x2320000)throw new Exception("Unexpected ROM geometry.");
  Func<int,int> decode=i=>(rom[0x2310000+(i^1)]+key[(i^1)&255])&255;
  for(int i=0;i<64;i++){
   int a=i*8,start=decode(a+2)|(decode(a+3)<<8),count=decode(a+4)|(decode(a+5)<<8);
   if(count>0xfff||(count!=0&&start+count>0x10000))throw new Exception("Invalid Toybox descriptor "+i);
  }
 }
 public static string Toybox(){return ResolveOne("kaneko_toybox.cpp",ToyboxHash);}
 public static string Driver(){return ResolveOne("kaneko16.cpp",DriverHash);}
}
class Builder : Form {
 static Color BG=Color.FromArgb(11,23,39), PANEL=Color.FromArgb(20,44,67), GOLD=Color.FromArgb(245,188,43), INK=Color.FromArgb(234,242,249), MUTED=Color.FromArgb(166,185,204), BLUE=Color.FromArgb(40,78,112);
 ComboBox variants=new ComboBox();TextBox source=new TextBox(),reference=new TextBox(),eeprom=new TextBox(),dest=new TextBox(),log=new TextBox();Label req,expected,status;Button build,download;bool busy;
 Variant V{get{return Engine.M.variants[Math.Max(0,variants.SelectedIndex)];}}
 Label LabelAt(Control parent,string text,int x,int y,int w,int h,Color c,int size=10,bool bold=false){var l=new Label{Text=text,Location=new Point(x,y),Size=new Size(w,h),ForeColor=c,Font=new Font("Segoe UI",size,bold?FontStyle.Bold:FontStyle.Regular)};parent.Controls.Add(l);return l;}
 Button ButtonAt(Control parent,string text,int x,int y,int w,Action action,bool primary=false){var b=new Button{Text=text,Location=new Point(x,y),Size=new Size(w,35),FlatStyle=FlatStyle.Flat,BackColor=primary?GOLD:BLUE,ForeColor=primary?BG:INK,Font=new Font("Segoe UI",10,FontStyle.Bold)};b.FlatAppearance.BorderSize=0;b.Click+=(s,e)=>action();parent.Controls.Add(b);return b;}
 void Entry(Control p,TextBox t,int x,int y,int w){t.Location=new Point(x,y);t.Width=w;t.Font=new Font("Segoe UI",11);p.Controls.Add(t);}
 public Builder(){
  Text="BAZSET ROM BUILDER | "+Engine.M.game;ClientSize=new Size(880,822);MinimumSize=Size;MaximizeBox=false;FormBorderStyle=FormBorderStyle.FixedSingle;BackColor=BG;ForeColor=INK;StartPosition=FormStartPosition.CenterScreen;Icon=Icon.ExtractAssociatedIcon(Application.ExecutablePath);
  var pic=new PictureBox{Location=new Point(22,15),Size=new Size(190,128),SizeMode=PictureBoxSizeMode.Zoom};using(var s=Assembly.GetExecutingAssembly().GetManifestResourceStream("logo.jpg"))using(var im=Image.FromStream(s))pic.Image=new Bitmap(im);Controls.Add(pic);
  LabelAt(this,"BAZSET  /  POCKET TOOLKIT",235,16,620,25,GOLD,12,true);
  LabelAt(this,"ROM BUILDER",230,43,620,49,INK,28,true);
  LabelAt(this,Engine.M.game+"  |  "+Engine.M.publisher+"  |  "+Engine.M.core_version,235,95,620,25,MUTED,12);
  LabelAt(this,"MAME ZIP + VERIFIED REFERENCES  >  VERIFIED .ROM",235,120,620,22,GOLD,10,true);
  var p=new Panel{Location=new Point(22,155),Size=new Size(836,406),BackColor=PANEL};Controls.Add(p);
  LabelAt(p,"01   CHOOSE YOUR GAME VERSION",14,10,800,23,GOLD,10,true);
  variants.DropDownStyle=ComboBoxStyle.DropDownList;variants.Font=new Font("Segoe UI",11);variants.Location=new Point(16,35);variants.Width=800;variants.Items.AddRange(Engine.M.variants.Select(v=>(object)v.title).ToArray());p.Controls.Add(variants);
  req=LabelAt(p,"",16,67,800,21,INK);
  LabelAt(p,"02   LOCATE THE MAME ROM ZIP",14,92,800,22,GOLD,10,true);
  Entry(p,source,16,118,525);
  ButtonAt(p,"Choose ZIP",550,113,124,ChooseZip);ButtonAt(p,"Find in folder",683,113,133,ChooseFolder);
  LabelAt(p,"Search filters out unrelated ROMs, including in subfolders.",16,151,800,21,MUTED);
  LabelAt(p,"05   CHOOSE AN OUTPUT / POCKET SD ROOT",14,329,800,22,GOLD,10,true);
  Entry(p,dest,16,354,650);dest.Text=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory),"BAZSET_ROM_Output");
  ButtonAt(p,"Browse",683,350,133,ChooseDest);
    expected=LabelAt(p,"",16,383,800,20,INK);
  LabelAt(p,"03   MAME TOYBOX REFERENCE (automatic; Browse overrides)",14,177,800,22,GOLD,10,true);
  Entry(p,reference,16,202,650); ButtonAt(p,"Browse",683,198,133,ChooseRef);
  LabelAt(p,"Automatically verified and cached; manual matching source optional.",16,235,800,21,MUTED);
  LabelAt(p,"04   MAME DRIVER REFERENCE (automatic; Browse overrides)",14,258,800,22,GOLD,10,true);
  Entry(p,eeprom,16,283,650); ButtonAt(p,"Browse",683,279,133,ChooseEe);
  LabelAt(p,"Automatically verifies kaneko16.cpp; manual matching source optional.",16,310,800,19,MUTED);
  build=ButtonAt(this,"VERIFY & BUILD ROM",22,572,215,Build,true);
  ButtonAt(this,"Copy SD path",248,572,140,()=>{Clipboard.SetText(Engine.SDPath(V));status.Text="SD card path copied.";});
  ButtonAt(this,"Open output",399,572,140,()=>{try{string f=Path.GetDirectoryName(Engine.Destination(dest.Text,V));if(Directory.Exists(f))System.Diagnostics.Process.Start("explorer.exe","\""+f+"\"");else MessageBox.Show("Build the ROM first.");}catch(Exception e){MessageBox.Show(e.Message);}});
  download=ButtonAt(this,"Download references",550,572,308,()=>PopulateReferences(true));
  status=LabelAt(this,"Ready. Select bloodwar.zip and output folder.",22,614,836,25,GOLD,10,true);
  log.Location=new Point(22,642);log.Size=new Size(836,145);log.Multiline=true;log.ReadOnly=true;log.ScrollBars=ScrollBars.Vertical;log.BackColor=Color.FromArgb(8,19,31);log.ForeColor=INK;log.Font=new Font("Consolas",10);Controls.Add(log);
  LabelAt(this,"BAZSET  |  patreon.com/bazset  |  x.com/bazset_  |  Happy Gaming!",22,797,836,22,MUTED);
  variants.SelectedIndexChanged+=(s,e)=>RefreshVariant();variants.SelectedIndex=0;RefreshVariant();
  if(!Environment.GetCommandLineArgs().Contains("--gui-smoke"))Shown+=(s,e)=>PopulateReferences(false);
 }
 void ShowReferenceProgress(string message){
  if(IsDisposed||Disposing)return;
  if(InvokeRequired){try{BeginInvoke(new Action<string>(ShowReferenceProgress),message);}catch(InvalidOperationException){}return;}
  if(message.StartsWith("Receiving ")){status.Text=message;return;}
  log.AppendText(message+"\r\n");status.Text=message;log.SelectionStart=log.TextLength;log.ScrollToCaret();
 }
 async void PopulateReferences(bool force){
  if(busy)return;
  bool needs=force||!MameReferences.CacheReady();
  bool allowed=false;
  if(needs){
   status.Text="Waiting for permission to download MAME references...";
   allowed=MessageBox.Show(this,"Download the two required MAME source references from official GitHub?\r\n\r\n1. kaneko_toybox.cpp\r\n2. kaneko16.cpp\r\n\r\nSource: raw.githubusercontent.com/mamedev/mame\r\nBoth files are SHA-256 verified and cached locally. No game ROMs are downloaded or uploaded.\r\n\r\nClick Yes to download now, or No to use existing verified cache / Browse manually.","BAZSET | Download permission",MessageBoxButtons.YesNo,MessageBoxIcon.Question,MessageBoxDefaultButton.Button2)==DialogResult.Yes;
   if(!allowed)ShowReferenceProgress("Download declined. No Internet connection will be made.");
  }
  busy=true;build.Enabled=false;download.Enabled=false;
  string calc=null,driver=null;var errors=new List<string>();
  MameReferences.AllowDownload=allowed;MameReferences.ForceDownload=force&&allowed;MameReferences.Reporter=ShowReferenceProgress;
  try {
   await Task.Run(()=>{try{calc=MameReferences.Toybox();}catch(Exception ex){errors.Add(ex.Message);}try{driver=MameReferences.Driver();}catch(Exception ex){errors.Add(ex.Message);}});
   if(calc!=null&&(force&&allowed||String.IsNullOrWhiteSpace(reference.Text)))reference.Text=calc;
   if(driver!=null&&(force&&allowed||String.IsNullOrWhiteSpace(eeprom.Text)))eeprom.Text=driver;
   foreach(string error in errors)ShowReferenceProgress(error);
   status.Text=errors.Count==0?"Both references verified. Select ZIP and destination.":"Reference missing; click Download references or Browse.";
  }finally{MameReferences.AllowDownload=false;MameReferences.ForceDownload=false;MameReferences.Reporter=null;busy=false;build.Enabled=true;download.Enabled=true;}
 }
 void RefreshVariant(){req.Text="Required: "+(V.archives.Length==1?V.archives[0]:V.archives[0]+" (standalone), "+V.archives[0]+" + "+V.archives[1]+" (split), or "+V.archives[1]+" (merged)")+"  |  MAME "+Engine.M.mame_version+" reference";expected.Text="Pocket SD location: "+Engine.SDPath(V);}
 void ChooseZip(){if(busy)return;using(var d=new OpenFileDialog()){d.Title="Select the required MAME ZIP";d.Filter="Required MAME ZIPs|"+String.Join(";",V.archives);d.CheckFileExists=true;if(d.ShowDialog()==DialogResult.OK)source.Text=d.FileName;}}
 void ChooseFolder(){if(busy)return;using(var d=new FolderBrowserDialog()){d.Description="Select MAME ROM collection (subfolders searched)";if(d.ShowDialog()==DialogResult.OK)source.Text=d.SelectedPath;}}
  void ChooseRef(){if(busy)return;using(var d=new OpenFileDialog()){d.Title="Select pinned MAME Toybox source";d.Filter="MAME Toybox source|kaneko_toybox.cpp|C++ source|*.cpp";d.CheckFileExists=true;if(d.ShowDialog()==DialogResult.OK)reference.Text=d.FileName;}}
 void ChooseEe(){if(busy)return;using(var d=new OpenFileDialog()){d.Title="Select pinned MAME Kaneko16 driver";d.Filter="MAME Kaneko16 driver|kaneko16.cpp|C++ source|*.cpp";d.CheckFileExists=true;if(d.ShowDialog()==DialogResult.OK)eeprom.Text=d.FileName;}}
 void ChooseDest(){if(busy)return;using(var d=new FolderBrowserDialog()){d.Description="Choose Pocket SD card root or staging folder";if(d.ShowDialog()==DialogResult.OK)dest.Text=d.SelectedPath;}}
 async void Build(){if(busy)return;string src=source.Text.Trim(),dst=dest.Text.Trim(),refp=reference.Text.Trim(),eep=eeprom.Text.Trim();Variant v=V;if(src.Length==0||dst.Length==0){MessageBox.Show("Choose bloodwar.zip and an output location.");return;}if(String.IsNullOrWhiteSpace(refp)||String.IsNullOrWhiteSpace(eep)){MessageBox.Show("Download both references with permission or select them manually using Browse.");return;}busy=true;build.Enabled=false;variants.Enabled=false;status.Text="Scanning ZIPs, verifying chips and assembling ROM...";try{string path=Engine.Destination(dst,v);string msg=await Task.Run(()=>{var paths=Engine.Find(src,v);var data=Engine.Assemble(v,paths,refp,eep);return Engine.Save(path,data);});status.Text="PASS  |  "+msg+"  |  "+v.size+" bytes";log.AppendText("All input CRCs and exact output length verified. SHA-256: "+Engine.Hash(File.ReadAllBytes(path))+"\r\n"+path+"\r\n");MessageBox.Show(path+"\r\n\r\nPlace on Pocket SD at "+Engine.SDPath(v)+"\r\n\r\nHappy Gaming!","ROM verified",MessageBoxButtons.OK,MessageBoxIcon.Information);}catch(Exception e){status.Text="ERROR | ROM not created";log.AppendText(e.Message+"\r\n");MessageBox.Show(e.Message,"ROM not created",MessageBoxButtons.OK,MessageBoxIcon.Error);}finally{busy=false;build.Enabled=true;variants.Enabled=true;}}
 public string Smoke(){return Text+"\n"+req.Text+"\n"+expected.Text;}
}
static class Program {
 [STAThread] static int Main(string[] args){
  try{using(var sr=new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream("manifest.json")))Engine.M=new JavaScriptSerializer().Deserialize<Manifest>(sr.ReadToEnd());
  if(args.Length>0&&args[0]=="--verify-folder"&&args.Contains("--allow-download")){MameReferences.AllowDownload=true;args=args.Where(x=>x!="--allow-download").ToArray();}
  if((args.Length==4||args.Length==6)&&args[0]=="--verify-folder"){int index=Int32.Parse(args[3]);var v=Engine.M.variants[index];var paths=Engine.Find(args[1],v);var data=Engine.Assemble(v,paths,args.Length==6?args[4]:null,args.Length==6?args[5]:null);var dir=Path.Combine(Path.GetTempPath(),"bazset-"+Guid.NewGuid().ToString("N"));try{string output=Engine.Destination(dir,v);if(Engine.Save(output,data)!="Created and verified"||Engine.Save(output,data)!="Already present and verified")throw new Exception("Save test failed");File.WriteAllBytes(output,new byte[]{1});bool refused=false;try{Engine.Save(output,data);}catch(Exception){refused=true;}if(!refused||File.ReadAllBytes(output)[0]!=1)throw new Exception("Overwrite guard failed");File.WriteAllText(args[2],Engine.Hash(data)+"\n"+data.Length+"\n"+Engine.SDPath(v));}finally{if(Directory.Exists(dir))Directory.Delete(dir,true);}return 0;}
  Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);using(var f=new Builder()){if(args.Length==2&&args[0]=="--gui-smoke"){f.Show();Application.DoEvents();File.WriteAllText(args[1],f.Smoke());return 0;}Application.Run(f);}return 0;
  }catch(Exception e){if(args.Length>0){if(args.Length>=3&&args[0]=="--verify-folder")File.WriteAllText(args[2],"ERROR: "+e.Message);return 1;}MessageBox.Show(e.Message,"BAZSET ROM Builder",MessageBoxButtons.OK,MessageBoxIcon.Error);return 1;}
 }
}


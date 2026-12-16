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
 public string title {get;set;} public string output {get;set;} public string[] archives {get;set;} public string recipe {get;set;} public int size {get;set;} public string sha256 {get;set;} public int payload_size {get;set;} public int game {get;set;} public int layout {get;set;} public int half {get;set;} public int invert {get;set;} public int[] dips {get;set;} public int flip {get;set;}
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
 // Python upstream mra.py's exact right-to-left pattern convention.
 static byte[] Interleave(XElement node,Dictionary<uint,byte[]> chips){
  int w=N(Attr(node,"output"))/8;
  var streams=new List<Tuple<byte[],int,int[]>>();
  var covered=new bool[w];
  foreach(var x in node.Elements("part")){
   var data=Part(x,chips);string map=Attr(x,"map");
   if(w<1||map==null||map.Length!=w)throw new Exception("Invalid interleave width/map");
   var pat=new List<int>();int pos=-1;
   for(int i=w-1;i>=0;i--)if(map[i]!='0'){
    if(pos<0)pos=w-i-1;
    int lane=map[i]-'1';if(lane<0||lane>=w)throw new Exception("Invalid interleave lane");
    pat.Add(lane);
   }
   if(pat.Count==0)continue;
   for(int j=0;j<pat.Count;j++){
    if(pos+j>=w||covered[pos+j]||pat[j]>=pat.Count)throw new Exception("Invalid overlapping/chunk lane");
    covered[pos+j]=true;
   }
   streams.Add(Tuple.Create(data,pos,pat.ToArray()));
  }
  if(streams.Count==0||covered.Any(x=>!x))throw new Exception("Missing interleave lanes");
  int words=streams.Min(t=>t.Item1.Length/t.Item3.Length);
  var result=new byte[checked(words*w)];
  foreach(var t in streams){
   int chunk=t.Item3.Length;
   for(int i=0;i<words;i++)for(int j=0;j<chunk;j++)result[i*w+t.Item2+j]=t.Item1[i*chunk+t.Item3[j]];
  }
  return result;
 }
 static readonly int[] GfxBase={0x100000,0x100000,0x200000,0x200000,0x200000,0x200000};
 static readonly int[] GfxSize={0x200000,0x100000,0x400000,0x200000,0x800000,0x200000};
 static readonly uint[] PenLut=Enumerable.Range(0,256).Select(v=>{
  uint r=0;for(int x=0;x<8;x++)r|=(uint)((v>>(7-x))&1)<<(4*x);return r;}).ToArray();
 static int Swizzle(int word,int half){
  int h=word>=half?1:0,w=word>=half?word-half:word;
  return (((w&0x3fffe0)<<1)|((w&16)<<1)|((w&7)<<2)|(h<<1)|((w>>3)&1))&0x7fffff;
 }
 static byte[] SetaPrepack(byte[] raw,Variant v){
  if(v.layout<0||v.layout>=GfxBase.Length||v.half<=0||v.half%32!=0||v.invert<0||v.invert>1)throw new Exception("Bad game profile");
  int b=GfxBase[v.layout],end=Math.Min(raw.Length,b+GfxSize[v.layout]);
  if(raw.Length%2!=0||end<=b||v.payload_size<raw.Length||v.payload_size>0x1f00000)throw new Exception("Bad image extent");
  var data=new byte[v.payload_size];Array.Copy(raw,0,data,0,b);
  int mask=v.invert!=0?255:0;
  for(int i=b;i<end;i+=2){
   int dst=b+2*Swizzle((i-b)/2,v.half);
   if(dst<0||dst+1>=data.Length)throw new Exception("Sprite swizzle outside payload");
   data[dst]=(byte)(raw[i]^mask);data[dst+1]=(byte)(raw[i+1]^mask);
  }
  Array.Copy(raw,end,data,end,raw.Length-end);
  int packed_end=b+4*v.half;
  if(packed_end>data.Length||packed_end>b+GfxSize[v.layout]||(packed_end-b)%8!=0)throw new Exception("Bad sprite extent");
  for(int i=b;i<packed_end;i+=8){
   uint left=PenLut[data[i]]|(PenLut[data[i+1]]<<1)|(PenLut[data[i+4]]<<2)|(PenLut[data[i+5]]<<3);
   uint right=PenLut[data[i+2]]|(PenLut[data[i+3]]<<1)|(PenLut[data[i+6]]<<2)|(PenLut[data[i+7]]<<3);
   for(int j=0;j<4;j++){data[i+j]=(byte)(left>>(8*j));data[i+4+j]=(byte)(right>>(8*j));}
  }
  return data;
 }
 public static byte[] Assemble(Variant v,List<string> paths){
  XElement recipe=XElement.Parse(v.recipe);var required=new HashSet<uint>(recipe.Descendants("part").Where(x=>Attr(x,"crc")!=null).Select(x=>Convert.ToUInt32(Attr(x,"crc"),16)));
  var chips=new Dictionary<uint,byte[]>();
  foreach(string path in paths){
   try{using(var z=ZipFile.OpenRead(path)){
    foreach(var entry in z.Entries){
     if(entry.Name.Length==0||entry.Length>64*1024*1024)continue;
     try{using(var st=entry.Open())using(var ms=new MemoryStream()){
      st.CopyTo(ms);byte[] b=ms.ToArray();uint crc=Crc(b);
      if(required.Contains(crc)&&!chips.ContainsKey(crc))chips.Add(crc,b);
     }}catch(InvalidDataException){}catch(IOException){}
     if(chips.Count==required.Count)break;
    }
   }}catch(InvalidDataException){}catch(IOException){}
   if(chips.Count==required.Count)break;
  }
  byte[] raw;
  using(var ms=new MemoryStream()){
   foreach(var node in recipe.Elements()){
    byte[] part;
    if(node.Name.LocalName=="part")part=Part(node,chips);
    else if(node.Name.LocalName=="interleave")part=Interleave(node,chips);
    else throw new Exception("Unsupported recipe: "+node.Name);
    ms.Write(part,0,part.Length);
    if(ms.Length>0x1f00000)throw new Exception("Raw ROM size too large");
   }
   raw=ms.ToArray();
  }
  byte[] payload=SetaPrepack(raw,v);
  if(payload.Length!=v.payload_size||!String.Equals(Hash(payload),v.sha256,StringComparison.OrdinalIgnoreCase))
   throw new Exception("ST69 payload failed P011 known-good SHA-256. Nothing was written.");
  if(v.game<0||v.game>28||v.dips==null||v.dips.Length!=3||v.dips.Any(x=>x<0||x>255)||v.flip<0||v.flip>1||
    v.size!=payload.Length+12||v.size>0x1f0000c||v.size%4!=0)throw new Exception("ST69 header/container invalid");
  var result=new byte[v.size];
  result[0]=(byte)'S';result[1]=(byte)'T';result[2]=(byte)'6';result[3]=(byte)'9';result[4]=(byte)v.game;
  result[5]=(byte)v.dips[0];result[6]=(byte)v.dips[1];result[7]=(byte)v.dips[2];result[8]=(byte)v.flip;
  Array.Copy(payload,0,result,12,payload.Length);
  return result;
 }
 public static string Audit(byte[] b,Variant v){
  if(b.Length!=v.size||b[0]!=(byte)'S'||b[1]!=(byte)'T'||b[2]!=(byte)'6'||b[3]!=(byte)'9'||b[4]!=v.game||
    b[5]!=v.dips[0]||b[6]!=v.dips[1]||b[7]!=v.dips[2]||b[8]!=v.flip||b[9]!=0||b[10]!=0||b[11]!=0)
   throw new Exception("Container header audit failed");
  string payloadHash=Hash(b.Skip(12).ToArray());
  if(!String.Equals(payloadHash,v.sha256,StringComparison.OrdinalIgnoreCase))throw new Exception("Container payload audit failed");
  return "PASS "+v.output+" bytes="+b.Length+" header="+BitConverter.ToString(b.Take(12).ToArray()).Replace("-","")+" payload_sha256="+payloadHash+" container_sha256="+Hash(b);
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
  LabelAt(this,"MAME ZIP  >  CRC CHECK  >  ST69 .ROM",235,120,620,22,GOLD,10,true);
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
 async void Build(){if(busy)return;string src=source.Text.Trim(),dst=dest.Text.Trim();Variant v=V;if(src.Length==0||dst.Length==0){MessageBox.Show("Choose a MAME ZIP or folder and an output location.");return;}busy=true;build.Enabled=false;variants.Enabled=false;status.Text="Scanning ZIPs, verifying chips and assembling ROM...";try{string path=Engine.Destination(dst,v);string msg=await Task.Run(()=>{var paths=Engine.Find(src,v);var data=Engine.Assemble(v,paths);return Engine.Save(path,data);});status.Text="PASS  |  "+msg+"  |  "+v.size+" bytes";log.AppendText("ST69 payload SHA-256 verified against "+Engine.M.core_version+" baseline.\r\n"+path+"\r\n");MessageBox.Show(path+"\r\n\r\nPlace on Pocket SD at "+Engine.SDPath(v)+"\r\n\r\nHappy Gaming!","ST69 ROM verified",MessageBoxButtons.OK,MessageBoxIcon.Information);}catch(Exception e){status.Text="ERROR | ROM not created";log.AppendText(e.Message+"\r\n");MessageBox.Show(e.Message,"ROM not created",MessageBoxButtons.OK,MessageBoxIcon.Error);}finally{busy=false;build.Enabled=true;variants.Enabled=true;}}
 public string Smoke(){return Text+"\n"+req.Text+"\n"+expected.Text;}
}
static class Program {
 [STAThread] static int Main(string[] args){
  try{using(var sr=new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream("manifest.json")))Engine.M=new JavaScriptSerializer().Deserialize<Manifest>(sr.ReadToEnd());
  // Pocket Manager common adapter: source collection, stage root, zero-based variant.
  if(args.Length==3 && !args[0].StartsWith("--",StringComparison.Ordinal)){
   int i; if(!Int32.TryParse(args[2],out i)||i<0||i>=Engine.M.variants.Length) return 2;
   var v=Engine.M.variants[i]; var data=Engine.Assemble(v,Engine.Find(args[0],v));
   Engine.Save(Engine.Destination(args[1],v),data); return 0;
  }
  if(args.Length==3&&args[0]=="--verify-all"){
   int pass=0,fail=0;
   using(var log=new StreamWriter(args[2])){
    foreach(var v in Engine.M.variants){
     try{var data=Engine.Assemble(v,Engine.Find(args[1],v));log.WriteLine(Engine.Audit(data,v));pass++;}
     catch(Exception e){log.WriteLine("FAIL "+v.output+" "+e.Message);fail++;}
     log.Flush();
    }
    log.WriteLine("TOTAL "+pass+" PASS "+fail+" FAIL; IN MEMORY ONLY, NO ROM FILE WRITTEN");
   }
   return fail==0?0:1;
  }
  if(args.Length==4&&args[0]=="--verify-folder"){
   var v=Engine.M.variants[Int32.Parse(args[3])];
   var data=Engine.Assemble(v,Engine.Find(args[1],v));File.WriteAllText(args[2],Engine.Audit(data,v)+"\n"+Engine.SDPath(v));return 0;
  }
  Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);using(var f=new Builder()){if(args.Length==2&&args[0]=="--gui-smoke"){Application.DoEvents();File.WriteAllText(args[1],f.Smoke());return 0;}Application.Run(f);}return 0;
  }catch(Exception e){if(args.Length>0){if(args.Length>=3&&(args[0]=="--verify-folder"||args[0]=="--verify-all"))File.WriteAllText(args[2],"ERROR: "+e.Message);return 1;}MessageBox.Show(e.Message,"BAZSET ROM Builder",MessageBoxButtons.OK,MessageBoxIcon.Error);return 1;}
 }
}


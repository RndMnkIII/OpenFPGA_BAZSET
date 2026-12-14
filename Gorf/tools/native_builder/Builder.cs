// BAZSET Gorf builder. Original game and SC-01 data are supplied by the user.
// SC-01 behavioral reference: MAME votrax.cpp (Olivier Galibert, BSD-3-Clause).
using System;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Collections.Generic;
using System.Security.Cryptography;
using System.Drawing;
using System.Windows.Forms;
using System.Threading.Tasks;
class Engine {
 static string[] hashes={"76e2e3ad1a66755f1a369167fdb157690fd44a52","2601faf12d0ab4972c5535ffd722b03ecd8c097c","0b363a71d7585a4828e08668ebb2999c55e02721","392214cc6ed4155bfe022d36f0f86c2594a5ab57","720fb8b48e20c1fc281d8804259016c3c5364a07","9c9d6d3bfee6556dc7a01de81d6148dd02f04fc9","9edccceea5af015275582553ed238c40c73d8f4f","5aa8d824814ee1c30eaf0044da78d3aa8220dcaa"};
 static string[] pgm1Hashes={"efdae9a437c665fb861665a38c6cb13fd848ad91","d1e8555fe5e6705ef88535bcd6071d1072b01386","65e1e2e4df80140976915e0982ce3219b14beece","152840e353d567cbf5a86206dde70e5b64b27236","24250edb30efa63c80514629c86c9372b7ca3020","c9f33162093e6ed7e3cb6bb716419e5bc43c0381","f64bcdadbc62566b55573039b03baf5358e24a36","c7c9a618d9438a76121972ac029ad7036bcf8c6f"};
 static uint[] crc={0x5b348321,0x62d6de77,0x1d3bc9c9,0x70046e56,0x2d456eb5,0xf7e4e155,0x4e2bd9b9,0xfe7b863d};
 static uint[] pgm1Crc={0x97cb4a6a,0x257236f8,0x16b0638b,0xb5e821dc,0x8e82804b,0x715fb4d9,0x8a066456,0x56d40c7c};
 public const string Expected="ad145ce707762236d423449b57a53bda85d42ea296c9cd83bcf057ecabf2bc0d";
 public const string ExpectedP1="6df8d88b913c4e7fb81e5a0673a9122353a27a9e79b05a82536d21bde6239c43";
 public const string Relative="Assets/gorf/common/gorf.rom";
 static string Hash(byte[] b,HashAlgorithm h){using(h)return BitConverter.ToString(h.ComputeHash(b)).Replace("-","").ToLowerInvariant();}
 public static string Sha(byte[] b){return Hash(b,SHA256.Create());}
 static uint CRC(byte[] b){uint c=0xffffffff;foreach(byte x in b){c^=x;for(int i=0;i<8;i++)c=(c&1)!=0?(c>>1)^0xedb88320U:c>>1;}return ~c;}
 static byte[] Chip(ZipArchive z,int size,uint crc,string sha,string label){foreach(var e in z.Entries){if(e.Length!=size)continue;using(var ms=new MemoryStream()){using(var s=e.Open())s.CopyTo(ms);var b=ms.ToArray();if(CRC(b)==crc&&Hash(b,SHA1.Create())==sha)return b;}}throw new Exception("Missing or invalid chip: "+label);}
 static int Bits(ulong w,params int[] positions){int r=0;foreach(int p in positions)r=(r<<1)|(int)((w>>p)&1);return r;}
 public static byte[] Build(string game,string speech,bool program1){var result=new byte[33280];var crcs=program1?pgm1Crc:crc;var shas=program1?pgm1Hashes:hashes;using(var z=ZipFile.OpenRead(game)){for(int i=0;i<8;i++)Buffer.BlockCopy(Chip(z,4096,crcs[i],shas[i],"Gorf program chip "+(i+1)),0,result,i*4096,4096);}
 if(!program1)result[0x33fb]=0x14;
 byte[] sc;using(var z=ZipFile.OpenRead(speech))sc=Chip(z,512,0x528d1c57,"268b5884dce04e49e2376df3e2dc82e852b708c1","sc01.bin (SC-01, not SC-01A)");
 var found=new bool[64];
 for(int off=0;off<512;off+=8){ulong w=0;for(int j=0;j<8;j++)w|=(ulong)sc[off+j]<<(j*8);int ph=(int)((w>>56)&63);if(found[ph])throw new Exception("Duplicate phoneme");found[ph]=true;
 int[] f=new int[7];for(int i=0;i<7;i++)f[i]=Bits(w,i,i+7,i+14,i+21);
 int[] v={f[0],f[2],f[4],f[5],f[1],f[6],f[3],Bits(w,35,33,31,29),Bits(w,34,32,30,28)};
 ulong x=0;for(int i=0;i<9;i++)x|=(ulong)v[i]<<(4*i);x|=(ulong)Bits(~w,37,38,39,40,41,42,43)<<36;x|=(ulong)Bits(w,36)<<43;if(ph==3||ph==62)x|=1UL<<44;
 for(int j=0;j<6;j++)result[32768+ph*8+j]=(byte)(x>>(8*j));
 }if(found.Any(x=>!x)||Sha(result)!=(program1?ExpectedP1:Expected))throw new Exception("Output verification failed; nothing written.");return result;}
 public static string Save(string root,byte[] data){if(data.Length!=33280||(Sha(data)!=Expected&&Sha(data)!=ExpectedP1))throw new Exception("Invalid output");string p=Path.Combine(root,Relative.Replace('/',Path.DirectorySeparatorChar));Directory.CreateDirectory(Path.GetDirectoryName(p));if(File.Exists(p)){if(File.ReadAllBytes(p).SequenceEqual(data))return p;throw new Exception("Different file already exists. Back it up before rebuilding.");}string t=p+"."+Guid.NewGuid().ToString("N")+".tmp";try{File.WriteAllBytes(t,data);if(Sha(File.ReadAllBytes(t))!=Sha(data))throw new Exception("Write verification failed");File.Move(t,p);}finally{if(File.Exists(t))File.Delete(t);}return p;}
}
class Builder:Form{
 Color bg=Color.FromArgb(11,23,39), gold=Color.FromArgb(245,188,43), ink=Color.FromArgb(234,242,249), blue=Color.FromArgb(40,78,112);
 CheckBox p1=new CheckBox();TextBox game=new TextBox(),speech=new TextBox(),dest=new TextBox(),log=new TextBox();Button build;
 Label L(string s,int x,int y,int w,int h,int size=11,bool bold=false){var a=new Label{Text=s,Location=new Point(x,y),Size=new Size(w,h),ForeColor=ink,Font=new Font("Segoe UI",size,bold?FontStyle.Bold:FontStyle.Regular)};Controls.Add(a);return a;}
 Button B(string s,int x,int y,int w,Action action){var a=new Button{Text=s,Location=new Point(x,y),Size=new Size(w,34),BackColor=blue,ForeColor=ink,FlatStyle=FlatStyle.Flat,Font=new Font("Segoe UI",10,FontStyle.Bold)};a.Click+=(o,e)=>action();Controls.Add(a);return a;}
 void Field(TextBox t,int y){t.Location=new Point(25,y);t.Size=new Size(540,28);t.Font=new Font("Segoe UI",11);Controls.Add(t);}
 void Zip(TextBox t,string n){using(var d=new OpenFileDialog{Filter="MAME archive ("+n+")|"+n+"|ZIP files|*.zip",CheckFileExists=true})if(d.ShowDialog()==DialogResult.OK)t.Text=d.FileName;}
 public Builder(){Text="BAZSET ROM BUILDER | Gorf";ClientSize=new Size(740,573);FormBorderStyle=FormBorderStyle.FixedSingle;MaximizeBox=false;BackColor=bg;StartPosition=FormStartPosition.CenterScreen;
 L("BAZSET / POCKET TOOLKIT",25,15,690,25,12,true).ForeColor=gold;L("GORF",25,43,690,47,26,true);L("MIDWAY | 1.1.0 (B02) | MAME 0.289",25,90,690,28,12);
 L("01  GAME ROM ARCHIVE (gorf.zip)",25,132,690,25,11,true).ForeColor=gold;Field(game,160);B("Choose ZIP",580,155,135,()=>Zip(game,"gorf.zip"));
 L("02  SPEECH CHIP ARCHIVE (votrsc01.zip)",25,202,690,25,11,true).ForeColor=gold;Field(speech,230);B("Choose ZIP",580,225,135,()=>Zip(speech,"votrsc01.zip"));
 L("03  OUTPUT / POCKET SD ROOT",25,272,690,25,11,true).ForeColor=gold;Field(dest,300);dest.Text=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory),"BAZSET_ROM_Output");B("Browse",580,295,135,()=>{using(var d=new FolderBrowserDialog())if(d.ShowDialog()==DialogResult.OK)dest.Text=d.SelectedPath;});
 p1.Text="Program 1 (builder-verified; not hardware tested)";p1.Location=new Point(25,335);p1.Size=new Size(690,25);p1.ForeColor=ink;Controls.Add(p1);build=B("VERIFY & BUILD ROM",25,382,220,DoBuild);build.BackColor=gold;build.ForeColor=bg;L("Output: "+Engine.Relative,25,428,690,26,10);
 log.Location=new Point(25,459);log.Size=new Size(690,63);log.Multiline=true;log.ReadOnly=true;log.BackColor=bg;log.ForeColor=ink;Controls.Add(log);L("Happy Gaming! | patreon.com/bazset",25,537,690,23,10);}
 async void DoBuild(){build.Enabled=false;try{string a=game.Text,b=speech.Text,c=dest.Text;if(a.Length==0||b.Length==0||c.Length==0)throw new Exception("Choose both source archives and an output folder.");bool program1=p1.Checked;string p=await Task.Run(()=>Engine.Save(c,Engine.Build(a,b,program1)));log.Text="PASS: SHA-256 verified. "+p;MessageBox.Show(p,"ROM verified");}catch(Exception e){log.Text=e.Message;MessageBox.Show(e.Message,"ROM not created");}finally{build.Enabled=true;}}
 [STAThread] public static int Main(string[] args){try{if(args.Length==6&&args[0]=="--verify"){var b=Engine.Build(args[1],args[2],args[5]=="program1");string p=Engine.Save(args[3],b);if(Engine.Save(args[3],b)!=p)throw new Exception("Idempotence failure");File.WriteAllText(args[4],Engine.Sha(File.ReadAllBytes(p))+"\n"+p);return 0;}Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);using(var f=new Builder()){if(args.Length==2&&args[0]=="--gui-smoke"){f.Show();Application.DoEvents();File.WriteAllText(args[1],f.Text);return 0;}Application.Run(f);}return 0;}catch(Exception e){if(args.Length==6)File.WriteAllText(args[4],e.ToString());else MessageBox.Show(e.Message);return 1;}}
}

// BAZSET Wizard of Wor builder. Original game and SC-01 data are supplied by the user.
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
 static string[] hashes={"1e4f30cc15537aed6603b4e664e6e60f4bccb5c5","0bc8ee6d8391104eb217b612f32856b105946682","50a8ca11909ce49412c47de4da69e39a083ce5af","d6318b3649fccafc2d0a05e5530e88819d299356","faf9c96d99bc111c5f1618f6863f22fd9269027b","376bba29e88c16d95438fa996913b76581df0937","a52c6c7b77842f25c79515460be6b7ed959b5edb"};
 static uint[] crc={0xc1295786,0x9be93215,0x75e5a22e,0xef28eb84,0x16912c2b,0x35797f82,0xce404305};
 public const string Expected="99a67b51e3f9cd4705c4d3a64120ad60f369077ebdd82b6499e9ab0dc246c3e8";
 public const string Relative="Assets/wizardofwor/common/Wizard of Wor.rom";
 static string Hash(byte[] b,HashAlgorithm h){using(h)return BitConverter.ToString(h.ComputeHash(b)).Replace("-","").ToLowerInvariant();}
 public static string Sha(byte[] b){return Hash(b,SHA256.Create());}
 static uint CRC(byte[] b){uint c=0xffffffff;foreach(byte x in b){c^=x;for(int i=0;i<8;i++)c=(c&1)!=0?(c>>1)^0xedb88320U:c>>1;}return ~c;}
 static byte[] Chip(ZipArchive z,int size,uint crc,string sha,string label){foreach(var e in z.Entries){if(e.Length!=size)continue;using(var ms=new MemoryStream()){using(var s=e.Open())s.CopyTo(ms);var b=ms.ToArray();if(CRC(b)==crc&&Hash(b,SHA1.Create())==sha)return b;}}throw new Exception("Missing or invalid chip: "+label);}
 static int Bits(ulong w,params int[] positions){int r=0;foreach(int p in positions)r=(r<<1)|(int)((w>>p)&1);return r;}
 public static byte[] Build(string game,string speech){var result=new byte[33280];using(var z=ZipFile.OpenRead(game)){for(int i=0;i<7;i++)Buffer.BlockCopy(Chip(z,4096,crc[i],hashes[i],"wow.x"+(i+1)),0,result,i*4096,4096);}
 for(int i=28672;i<32768;i++)result[i]=255;
 byte[] sc;using(var z=ZipFile.OpenRead(speech))sc=Chip(z,512,0x528d1c57,"268b5884dce04e49e2376df3e2dc82e852b708c1","sc01.bin (SC-01, not SC-01A)");
 var found=new bool[64];
 for(int off=0;off<512;off+=8){ulong w=0;for(int j=0;j<8;j++)w|=(ulong)sc[off+j]<<(j*8);int ph=(int)((w>>56)&63);if(found[ph])throw new Exception("Duplicate phoneme");found[ph]=true;
 int[] f=new int[7];for(int i=0;i<7;i++)f[i]=Bits(w,i,i+7,i+14,i+21);
 int[] v={f[0],f[2],f[4],f[5],f[1],f[6],f[3],Bits(w,35,33,31,29),Bits(w,34,32,30,28)};
 ulong x=0;for(int i=0;i<9;i++)x|=(ulong)v[i]<<(4*i);x|=(ulong)Bits(~w,37,38,39,40,41,42,43)<<36;x|=(ulong)Bits(w,36)<<43;if(ph==3||ph==62)x|=1UL<<44;
 for(int j=0;j<6;j++)result[32768+ph*8+j]=(byte)(x>>(8*j));
 }if(found.Any(x=>!x)||Sha(result)!=Expected)throw new Exception("Output verification failed; nothing written.");return result;}
 public static string Save(string root,byte[] data){if(data.Length!=33280||Sha(data)!=Expected)throw new Exception("Invalid output");string p=Path.Combine(root,Relative.Replace('/',Path.DirectorySeparatorChar));Directory.CreateDirectory(Path.GetDirectoryName(p));if(File.Exists(p)){if(File.ReadAllBytes(p).SequenceEqual(data))return p;throw new Exception("Different file already exists. Back it up before rebuilding.");}string t=p+"."+Guid.NewGuid().ToString("N")+".tmp";try{File.WriteAllBytes(t,data);if(Sha(File.ReadAllBytes(t))!=Expected)throw new Exception("Write verification failed");File.Move(t,p);}finally{if(File.Exists(t))File.Delete(t);}return p;}
}
class Builder:Form{
 Color bg=Color.FromArgb(11,23,39), gold=Color.FromArgb(245,188,43), ink=Color.FromArgb(234,242,249), blue=Color.FromArgb(40,78,112);
 TextBox game=new TextBox(),speech=new TextBox(),dest=new TextBox(),log=new TextBox();Button build;
 Label L(string s,int x,int y,int w,int h,int size=11,bool bold=false){var a=new Label{Text=s,Location=new Point(x,y),Size=new Size(w,h),ForeColor=ink,Font=new Font("Segoe UI",size,bold?FontStyle.Bold:FontStyle.Regular)};Controls.Add(a);return a;}
 Button B(string s,int x,int y,int w,Action action){var a=new Button{Text=s,Location=new Point(x,y),Size=new Size(w,34),BackColor=blue,ForeColor=ink,FlatStyle=FlatStyle.Flat,Font=new Font("Segoe UI",10,FontStyle.Bold)};a.Click+=(o,e)=>action();Controls.Add(a);return a;}
 void Field(TextBox t,int y){t.Location=new Point(25,y);t.Size=new Size(540,28);t.Font=new Font("Segoe UI",11);Controls.Add(t);}
 void Zip(TextBox t,string n){using(var d=new OpenFileDialog{Filter="MAME archive ("+n+")|"+n+"|ZIP files|*.zip",CheckFileExists=true})if(d.ShowDialog()==DialogResult.OK)t.Text=d.FileName;}
 public Builder(){Text="BAZSET ROM BUILDER | Wizard of Wor";ClientSize=new Size(740,535);FormBorderStyle=FormBorderStyle.FixedSingle;MaximizeBox=false;BackColor=bg;StartPosition=FormStartPosition.CenterScreen;
 L("BAZSET / POCKET TOOLKIT",25,15,690,25,12,true).ForeColor=gold;L("WIZARD OF WOR",25,43,690,47,26,true);L("MIDWAY | 1.0.0 (P017) | MAME 0.289",25,90,690,28,12);
 L("01  GAME ROM ARCHIVE (wow.zip)",25,132,690,25,11,true).ForeColor=gold;Field(game,160);B("Choose ZIP",580,155,135,()=>Zip(game,"wow.zip"));
 L("02  SPEECH CHIP ARCHIVE (votrsc01.zip)",25,202,690,25,11,true).ForeColor=gold;Field(speech,230);B("Choose ZIP",580,225,135,()=>Zip(speech,"votrsc01.zip"));
 L("03  OUTPUT / POCKET SD ROOT",25,272,690,25,11,true).ForeColor=gold;Field(dest,300);dest.Text=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory),"BAZSET_ROM_Output");B("Browse",580,295,135,()=>{using(var d=new FolderBrowserDialog())if(d.ShowDialog()==DialogResult.OK)dest.Text=d.SelectedPath;});
 build=B("VERIFY & BUILD ROM",25,350,220,DoBuild);build.BackColor=gold;build.ForeColor=bg;L("Output: "+Engine.Relative,25,396,690,26,10);
 log.Location=new Point(25,427);log.Size=new Size(690,63);log.Multiline=true;log.ReadOnly=true;log.BackColor=bg;log.ForeColor=ink;Controls.Add(log);L("Happy Gaming! | patreon.com/bazset",25,505,690,23,10);}
 async void DoBuild(){build.Enabled=false;try{string a=game.Text,b=speech.Text,c=dest.Text;if(a.Length==0||b.Length==0||c.Length==0)throw new Exception("Choose both source archives and an output folder.");string p=await Task.Run(()=>Engine.Save(c,Engine.Build(a,b)));log.Text="PASS: SHA-256 verified. "+p;MessageBox.Show(p,"ROM verified");}catch(Exception e){log.Text=e.Message;MessageBox.Show(e.Message,"ROM not created");}finally{build.Enabled=true;}}
 [STAThread] public static int Main(string[] args){try{if(args.Length==5&&args[0]=="--verify"){var b=Engine.Build(args[1],args[2]);string p=Engine.Save(args[3],b);if(Engine.Save(args[3],b)!=p)throw new Exception("Idempotence failure");File.WriteAllText(args[4],Engine.Sha(File.ReadAllBytes(p))+"\n"+p);return 0;}Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);using(var f=new Builder()){if(args.Length==2&&args[0]=="--gui-smoke"){f.Show();Application.DoEvents();File.WriteAllText(args[1],f.Text);return 0;}Application.Run(f);}return 0;}catch(Exception e){if(args.Length==5)File.WriteAllText(args[4],e.ToString());else MessageBox.Show(e.Message);return 1;}}
}

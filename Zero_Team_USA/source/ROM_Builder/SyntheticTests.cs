using System;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Security.Cryptography;
using System.Web.Script.Serialization;
using System.Collections.Generic;
using System.Text;
static class SyntheticTests {
 static int n=0;
 static void Assert(bool x,string name){if(!x)throw new Exception("FAIL "+name);Console.WriteLine("PASS "+name);n++;}
 static void Reject(Action a,string name){bool rejected=false;try{a();}catch(Exception){rejected=true;}Assert(rejected,name);}
 static uint Crc(byte[] v){uint c=0xffffffffU;foreach(byte x in v){c^=x;for(int i=0;i<8;i++)c=(c&1)!=0?0xedb88320U^(c>>1):c>>1;}return ~c;}
 static string Part(string name,byte[] b,string map){return "<part name='"+name+"' crc='"+Crc(b).ToString("x8")+"'"+(map==null?"":" map='"+map+"'")+"/>";}
 static void Zip(string path,Dictionary<string,byte[]> files){using(var a=ZipFile.Open(path,ZipArchiveMode.Create))foreach(var kv in files){using(var s=a.CreateEntry(kv.Key).Open())s.Write(kv.Value,0,kv.Value.Length);}}
 public static int Main(){
  string root=Path.Combine(Path.GetTempPath(),"bazset-synthetic-"+Guid.NewGuid().ToString("N"));Directory.CreateDirectory(root);
  try {
   byte[] a={1,2},b={3,4},c={5,6},d={7,8},e={9,10,11,12},f={13,14,15,16};
   byte[] expected={1,3,5,7,2,4,6,8,1,3,2,4,9,10,13,14,11,12,15,16,5,6,0,0,255,255};
   string recipe="<rom><interleave output='32'>"+Part("a",a,"0001")+Part("b",b,"0010")+Part("c",c,"0100")+Part("d",d,"1000")+"</interleave><interleave output='16'>"+Part("a",a,"01")+Part("b",b,"10")+"</interleave><interleave output='32'>"+Part("e",e,"0021")+Part("f",f,"2100")+"</interleave>"+Part("c",c,null)+"<part repeat='2'>00</part><part repeat='2'>FF</part></rom>";
   var production=new JavaScriptSerializer().Deserialize<Manifest>(File.ReadAllText("manifest.json"));
   Engine.M=production;var pv=production.variants.Single();
   Assert(pv.size==14680064 && pv.output=="zeroteamusa.rom" && pv.archives.SequenceEqual(new[]{"zeroteam.zip"}) && pv.sha256=="97e23be4e1effc74ceb66d9ae9d4dbd4f6c3300cb28eb78f5850cd506ab917ee","production-contract metadata");
   Assert(Engine.SDPath(pv)=="/Assets/zeroteamusa/common/zeroteamusa.rom","production SD path");
   var v=new Variant{title="SYNTHETIC",output="fixture.bin",archives=new[]{"fixture.zip"},recipe=recipe,size=expected.Length,sha256=Engine.Hash(expected)};
   Engine.M=new Manifest{game="Synthetic fixture",asset_directory="Assets/synthetic/common",variants=new[]{v}};
   string sub=Path.Combine(root,"nested");Directory.CreateDirectory(sub);
   string zip=Path.Combine(sub,"fixture.zip");
   var entries=new Dictionary<string,byte[]>{{"renamed_a",a},{"b",b},{"c",c},{"d",d},{"e",e},{"f",f}};
   Zip(zip,entries);Zip(Path.Combine(root,"unrelated.zip"),entries);
   Assert(Engine.Find(root,v).SequenceEqual(new[]{zip}),"recursive exact ZIP whitelist");
   Assert(Engine.Assemble(v,Engine.Find(zip,v)).SequenceEqual(expected),"CRC renamed member, 8/16/32-bit layout, padding, exact digest");
   Reject(()=>Engine.Find(Path.Combine(root,"unrelated.zip"),v),"wrong archive filename");
   string bad=Path.Combine(root,"fixture.zip");Zip(bad,new Dictionary<string,byte[]>{{"a",new byte[]{1,3}},{"b",b}});Directory.Delete(sub,true);
   Reject(()=>Engine.Assemble(v,Engine.Find(bad,v)),"missing/wrong CRC");
   File.WriteAllText(bad,"not a zip");Reject(()=>Engine.Assemble(v,Engine.Find(bad,v)),"corrupt archive");
   File.Delete(bad);Reject(()=>Engine.Find(root,v),"no approved archive");
   Zip(bad,entries);string original=v.sha256;v.sha256=new string('0',64);Reject(()=>Engine.Assemble(v,Engine.Find(bad,v)),"invalid output digest");
   v.sha256=original;v.size++;Reject(()=>Engine.Assemble(v,Engine.Find(bad,v)),"invalid output length");v.size--;
   string dest=Engine.Destination(root,v);
   Assert(dest==Path.Combine(root,"Assets","synthetic","common","fixture.bin") && Engine.Destination(Path.GetDirectoryName(dest),v)==dest,"SD root and common-folder placement");
   Assert(Engine.Save(dest,expected)=="Created and verified","new verified write");
   Assert(Engine.Save(dest,expected)=="Already present and verified","identical existing output");
   File.WriteAllBytes(dest,new byte[]{222});Reject(()=>Engine.Save(dest,expected),"different existing output refusal");
   Assert(File.ReadAllBytes(dest).SequenceEqual(new byte[]{222}),"existing bytes untouched");
   Console.WriteLine("TOTAL PASS "+n);return 0;
  }catch(Exception ex){Console.WriteLine(ex.ToString());return 1;}
  finally{if(Directory.Exists(root))Directory.Delete(root,true);}
 }
}

using System;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Security.Cryptography;
using System.Threading;
internal static class MraImportTests {
 static int passed;
 static void Check(bool ok,string what){if(!ok)throw new Exception("FAIL: "+what);passed++;Console.WriteLine("PASS: "+what);}
 static string Md5(byte[] b){using(var h=MD5.Create())return BitConverter.ToString(h.ComputeHash(b)).Replace("-","").ToLowerInvariant();}
 static string Crc(byte[] b){return ImportedMra.Crc(b).ToString("x8");}
 static void Archive(string p,string name,byte[] b){using(var z=ZipFile.Open(p,ZipArchiveMode.Create)){var e=z.CreateEntry(name);using(var s=e.Open())s.Write(b,0,b.Length);}}
 static string Mra(string root,string name,string xml){string p=Path.Combine(root,name+".mra");File.WriteAllText(p,"<misterromdescription><name>Fixture</name>"+xml+"</misterromdescription>");return p;}
 static bool Fails(Action action){try{action();return false;}catch(Exception){return true;}}
 static string Run(string p,string root,string output){return ImportedMra.Build(p,root,output,null,CancellationToken.None);}
 public static int Main(){
  string temp=Path.Combine(Path.GetTempPath(),"BAZSET-MRA-Fixture-"+Guid.NewGuid().ToString("N"));Directory.CreateDirectory(temp);string output=Path.Combine(temp,"out");Directory.CreateDirectory(output);
  try{
   var a=new byte[]{1,2,3,4};var b=new byte[]{10,20,30,40};Archive(Path.Combine(temp,"parent.zip"),"merged/renamed.bin",a);Archive(Path.Combine(temp,"clone.zip"),"child.bin",b);
   string partA="<part name='original.bin' crc='"+Crc(a)+"'/>",partB="<part name='child.bin' crc='"+Crc(b)+"'/>";
   Check(Crc(new byte[]{49,50,51,52,53,54,55,56,57})=="cbf43926","standard CRC32 vector");
   var p=Mra(temp,"split","<rom index='0' zip='clone.zip|parent.zip' md5='"+Md5(a.Concat(b).ToArray())+"'>"+partA+partB+"</rom>");
   var note=Run(p,temp,output);Check(File.ReadAllBytes(Path.Combine(output,"split.rom")).SequenceEqual(a.Concat(b))&&note.Contains("MD5 matched"),"split parent ZIP and CRC renamed member");
   p=Mra(temp,"lanes","<rom index='0' zip='parent.zip|clone.zip' md5='"+Md5(a.Concat(b).ToArray())+"'><interleave output='16'>"+partA.Replace("/>"," map='01'/>")+partB.Replace("/>"," map='10'/>")+"</interleave><patch offset='1' operation='xor'>01</patch></rom><rom index='1'><part>7f</part></rom>");
   Run(p,temp,output);Check(File.ReadAllBytes(Path.Combine(output,"lanes.rom")).SequenceEqual(new byte[]{1,11,2,20,3,30,4,40}),"interleave, input order MD5 and XOR patch");
   Check(File.ReadAllBytes(Path.Combine(output,"lanes.index1.rom")).SequenceEqual(new byte[]{127}),"separate index 1 stream");
   p=Mra(temp,"slice","<rom index='0' zip='parent.zip'><part name='original.bin' crc='"+Crc(a)+"' offset='1' length='2' repeat='2'/><part repeat='2'>AA BB</part><patch offset='0'>CC</patch></rom>");
   Run(p,temp,output);Check(File.ReadAllBytes(Path.Combine(output,"slice.rom")).SequenceEqual(new byte[]{204,3,2,3,170,187,170,187}),"slice, external and literal repeat, replacement patch");
   p=Mra(temp,"swap","<rom index='0'><interleave output='16'><part map='12'>01 02 03 04</part></interleave></rom>");
   Run(p,temp,output);Check(File.ReadAllBytes(Path.Combine(output,"swap.rom")).SequenceEqual(new byte[]{2,1,4,3}),"byte swap");
   p=Mra(temp,"alternates","<rom index='0' zip='missing.zip'>"+partA+"</rom><rom index='0' zip='parent.zip'>"+partA+"</rom>");
   Run(p,temp,output);Check(File.ReadAllBytes(Path.Combine(output,"alternates.rom")).SequenceEqual(a),"alternative ROM definitions");
   p=Mra(temp,"badcrc","<rom index='0' zip='clone.zip'><part name='child.bin' crc='00000000'/></rom>");
   Check(Fails(()=>Run(p,temp,output))&&!File.Exists(Path.Combine(output,"badcrc.rom")),"CRC mismatch rejected");
   p=Mra(temp,"badmd5","<rom index='0' zip='parent.zip' md5='00000000000000000000000000000000'>"+partA+"</rom>");
   Check(Fails(()=>Run(p,temp,output))&&!File.Exists(Path.Combine(output,"badmd5.rom")),"MD5 mismatch rejected");
   p=Mra(temp,"badsecond","<rom index='0'><part>02</part></rom><rom index='1' zip='missing.zip'>"+partA+"</rom>");
   Check(Fails(()=>Run(p,temp,output))&&!File.Exists(Path.Combine(output,"badsecond.rom"))&&!Directory.GetFiles(output,"*.part").Any(),"failed stream leaves no partial output");
   p=Mra(temp,"escape","<rom index='0' zip='../parent.zip'>"+partA+"</rom>");Check(Fails(()=>Run(p,temp,output)),"unsafe archive path rejected");
   p=Mra(temp,"unknown","<rom index='0'><unsupported>01</unsupported></rom>");Check(Fails(()=>Run(p,temp,output)),"unknown ROM instruction rejected");
   p=Path.Combine(temp,"dtd.mra");File.WriteAllText(p,"<!DOCTYPE misterromdescription [<!ENTITY external SYSTEM 'file:///C:/Windows/win.ini'>]><misterromdescription><rom index='0'><part>&external;</part></rom></misterromdescription>");Check(Fails(()=>Run(p,temp,output)),"external XML entity rejected");
   p=Path.Combine(temp,"split.mra");Check(Fails(()=>Run(p,temp,output))&&File.ReadAllBytes(Path.Combine(output,"split.rom")).SequenceEqual(a.Concat(b)),"existing export not overwritten");
   p=Mra(temp,"stop","<rom index='0'><part>02</part></rom>");var cancel=new CancellationTokenSource();cancel.Cancel();Check(Fails(()=>ImportedMra.Build(p,temp,output,null,cancel.Token))&&!File.Exists(Path.Combine(output,"stop.rom")),"cancellation");
   p=Mra(temp,"match","<rom index='0'><part>01 02</part></rom>");var sha=Manager.Hash(Path.Combine(output,"swap.rom"));using(var h=SHA256.Create())sha=BitConverter.ToString(h.ComputeHash(new byte[]{1,2})).Replace("-","").ToLowerInvariant();
   var catalog=new Catalog{cores=new[]{new Core{title="Synthetic core",games=new[]{new Game{size=2,sha256=sha}}}}};
   note=ImportedMra.Build(p,temp,output,catalog,CancellationToken.None);Check(note.Contains("exact SHA-256 match: Synthetic core"),"catalogue match requires exact size and SHA-256");
   Console.WriteLine("ALL "+passed+" checks passed");return 0;
  }catch(Exception e){Console.Error.WriteLine(e);return 1;}finally{Directory.Delete(temp,true);}
 }
}

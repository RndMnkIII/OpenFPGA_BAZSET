using System;
using System.IO;
using System.Threading;
public static class ArtUndoTest {
 static void Require(bool flag){if(!flag)throw new Exception("Artwork check failed");}
 static void Blocked(Action job){try{job();}catch(IOException){return;}throw new Exception("Unsafe operation accepted");}
 public static int Main(){
  var root=Path.Combine(Path.GetTempPath(),"art-test-"+Guid.NewGuid().ToString("N"));
  var sd=Path.Combine(root,"sd");Directory.CreateDirectory(sd);Manager.Data=Path.Combine(root,"data");
  var path=Path.Combine(sd,"Platforms/_images/example.bin");
  byte[] a=new byte[171930],b=new byte[171930];b[0]=1;
  var first=CommunityPresentation.ApplyNativeArt(sd,"example",a,true);
  Require(!first.Undo()&&!File.Exists(path));
  CommunityPresentation.ApplyNativeArt(sd,"example",a,true);
  string original=Manager.Hash(path);
  var second=CommunityPresentation.ApplyNativeArt(sd,"example",b,true);
  Require(CommunityPresentation.IsChosenArt(sd,"Platforms/_images/example.bin"));
  Require(second.Undo()&&Manager.Match(path,original));
  var third=CommunityPresentation.ApplyNativeArt(sd,"example",b,true);
  File.WriteAllBytes(path,new byte[]{12,14});
  Blocked(()=>third.Undo());
  Require(File.ReadAllBytes(path).Length==2);
  var fourth=CommunityPresentation.ApplyNativeArt(sd,"example",b,true);
  Require(fourth.Undo()&&File.ReadAllBytes(path).Length==2);
  Blocked(()=>CommunityPresentation.ApplyNativeArt(sd,"example",b,true,CancellationToken.None,CommunityPresentation.ArtChange.Identity(sd)^1u));
  Require(File.ReadAllBytes(path).Length==2);
  Console.WriteLine("PASS absent, present, protected, external change, invalid original, wrong volume. "+root);
  return 0;
 }
}

using System;
using System.IO;
using System.Linq;
using System.Drawing;
using System.Threading;
using System.Threading.Tasks;
using System.Collections.Generic;
using System.Web.Script.Serialization;
class GalleryRegression {
 static void Assert(bool ok,string msg){if(!ok)throw new Exception(msg);}
 static int Main(string[] args){
  Manager.Home=AppDomain.CurrentDomain.BaseDirectory;Manager.Data=Path.Combine(Path.GetTempPath(),"BPMGalleryTest-v0152");Directory.CreateDirectory(Manager.Data);
  string sandbox=Path.Combine(args[0],"gallery-fixture-"+Guid.NewGuid().ToString("N"));Directory.CreateDirectory(Path.Combine(sandbox,"Platforms","_images"));
  var names=new[]{"Super Pierrot","American Soccer","Do! Run Run","Escape from the Robot Monsters","Gaelco Arcade","Guts n Glory","Indoor Soccer","Jumping Jack","Kick Rider","Mr do! vs unicorns","mr dos castle","mr dos wild ride","pocket gal"};
  var ids=new[]{"fixture_pierrot","fixture_american","fixture_runrun","eprom","jtgae1","guts","fixture_indoor","fixture_jack","fixture_kick","fixture_unicorn","fixture_castle","fixture_wildride","jtpktgal"};
  var serializer=new JavaScriptSerializer();
  for(int i=0;i<names.Length;i++)File.WriteAllText(Path.Combine(sandbox,"Platforms",ids[i]+".json"),serializer.Serialize(new{platform=new{name=names[i]}}));
  try{
   var cat=Manager.Load(Path.Combine(Manager.Home,"catalogue.json"));var rows=PlatformMarquees.Scan(cat,sandbox,true);
   Assert(rows.Length==13,"fixture rows");var results=new Dictionary<string,byte[]>();var gate=new object();
   Parallel.ForEach(rows,new ParallelOptions{MaxDegreeOfParallelism=4},e=>{
    var options=PlatformMarquees.Photos(e);Assert(options.Length>0,"missing gallery choices "+e.title);
    Assert(!e.hasArt,"fixture should have no installed art");
    foreach(var photo in options){var b=PlatformMarquees.DownloadPhoto(e,photo,false,CancellationToken.None);Assert(PlatformMarquees.Native(b),"native "+e.title);var offline=PlatformMarquees.DownloadPhoto(e,photo,true,CancellationToken.None);Assert(b.SequenceEqual(offline),"offline cache "+e.title);}
    var first=PlatformMarquees.DownloadPhoto(e,options[0],true,CancellationToken.None);lock(gate)results[e.id]=first;
    using(var im=PlatformMarquees.PreviewThumb(e,"",true,CancellationToken.None))Assert(im!=null,"preview missing "+e.title);
    Assert(!File.Exists(e.path),"preview must not write SD "+e.id);Console.WriteLine("PASS "+e.title+" ("+e.id+") "+options.Length+" choices");
   });
   Assert(PlatformMarquees.Photos(new PlatformMarquee{id="unrelated",title="Mr Do Castle Family"}).Length==0,"no fuzzy matching");
   var sheet=new Bitmap(900,5*116);using(var g=Graphics.FromImage(sheet))using(var font=new Font("Segoe UI",9))using(var brush=new SolidBrush(Color.White)){g.Clear(Color.FromArgb(25,25,35));for(int i=0;i<names.Length;i++){int x=i%3*300,y=i/3*116;using(var im=PlatformMarquees.Decode(results[ids[i]],288,91))g.DrawImage(im,x+6,y+2);g.DrawString(names[i],font,brush,x+6,y+95);}}sheet.Save(Path.Combine(args[0],"gallery-13-preview.png"),System.Drawing.Imaging.ImageFormat.Png);sheet.Dispose();
   var target=rows.First(e=>e.id=="fixture_pierrot");PlatformMarquees.Apply(target,sandbox,results[target.id],null,true);Assert(File.ReadAllBytes(target.path).SequenceEqual(results[target.id]),"explicit application");
   Console.WriteLine("GALLERY PASS 13 titles; exact-name aliases, source checksums, native conversion, offline caches, non-writing previews and explicit sandbox application");return 0;
  }finally{Directory.Delete(sandbox,true);}
 }
}

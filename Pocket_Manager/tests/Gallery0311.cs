using System;
using System.IO;
using System.Drawing;
using System.Linq;
using System.Windows.Forms;
using System.Threading;
using System.Reflection;
using System.Diagnostics;
using System.Collections;
class Gallery0311 {
 static void Need(bool b,string m){if(!b)throw new Exception(m);}
 static object Field(object o,string n){return o.GetType().GetField(n,BindingFlags.Instance|BindingFlags.Public|BindingFlags.NonPublic).GetValue(o);}
 static void Set(object o,string n,object v){o.GetType().GetField(n,BindingFlags.Instance|BindingFlags.Public|BindingFlags.NonPublic).SetValue(o,v);}
 static object Call(object o,string n,params object[] a){return o.GetType().GetMethod(n,BindingFlags.Instance|BindingFlags.Public|BindingFlags.NonPublic).Invoke(o,a);}
 static void Wait(Func<bool> f,string m){var w=Stopwatch.StartNew();while(!f()&&w.ElapsedMilliseconds<15000){Application.DoEvents();Thread.Sleep(15);}Need(f(),m);}
 static void Pick(CommunityGalleryWindow g,object grid,object entry,Func<bool> action, string message){
  var chooser=(Form)Field(g,"chooser");Exception error=null;bool fired=false;var watch=Stopwatch.StartNew();
  using(var timer=new System.Windows.Forms.Timer{Interval=30}){
   timer.Tick+=(s,e)=>{if(!chooser.Visible)return;try{if(action()){fired=true;timer.Stop();}else if(watch.ElapsedMilliseconds>15000)throw new Exception(message+" timeout");}catch(Exception ex){error=ex;timer.Stop();chooser.Close();}};timer.Start();Call(grid,"SelectEntry",entry,false);timer.Stop();
  }
  if(error!=null)throw error;Need(fired,message+" did not run");Need(!chooser.Visible,"Chooser did not return to gallery");Need(!(bool)Field(g,"applying"),"Write not completed");
 }
 [STAThread] static int Main(string[] a){try{
  Manager.Home=a[0];Manager.Data=Path.Combine(a[1],"qualification-data");var all=LibraryService.Cached();Need(all.Length>100,"Missing library fixture");string sd=Path.Combine(a[1],"qualification-sd");var bubble=all.First(x=>x.identifier=="jotego.jtbubl");string artpath=CommunityPresentation.PathFor(bubble,sd);var native=File.ReadAllBytes(artpath);
  var extras=LibraryService.LatestRows(all).Where(x=>LibraryService.Installable(x)&&x.platform_id!=bubble.platform_id&&x.platform_id!="gb"&&x.platform_id!="combatribes").GroupBy(x=>x.platform_id).Select(g=>g.First()).Take(45).ToArray();
  for(int i=0;i<extras.Length;i++){var x=extras[i];string dir=Path.Combine(sd,"Cores",x.identifier);Directory.CreateDirectory(dir);File.WriteAllText(Path.Combine(dir,"core.json"),"{\"core\":{\"metadata\":{\"version\":\"fixture\",\"platform_ids\":[\""+x.platform_id+"\"]}}}");if(i%2==0)File.WriteAllBytes(Path.Combine(sd,"Platforms","_images",x.platform_id+".bin"),native);}
  Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);
  using(var g=new CommunityGalleryWindow(all,sd,bubble,true)){g.WindowState=FormWindowState.Normal;g.ShowInTaskbar=false;g.StartPosition=FormStartPosition.Manual;g.Location=new Point(-12000,-12000);g.ClientSize=new Size(1300,840);g.Show();Wait(()=>((Array)Field(g,"entries")).Length>0&&!(bool)Field(g,"scanning"),"Inventory timeout");var grid=Field(g,"grid");var chooser=(Form)Field(g,"chooser");Need(!chooser.Visible&&Field(g,"current")==null,"Picker opened automatically");var rows=(Array)Call(g,"FilterRows");int present=rows.Cast<object>().Count(x=>Field(x,"state").ToString()=="Present"),missing=rows.Cast<object>().Count(x=>Field(x,"state").ToString()=="Missing");int capacity=(int)grid.GetType().GetProperty("VisibleCapacity").GetValue(grid,null);Need(capacity>=49&&present>=20&&missing>=20,"Grid capacity/status "+capacity+" / "+present+" / "+missing);var filter=(ComboBox)Field(g,"artFilter");filter.SelectedIndex=1;Need(((Array)Call(g,"FilterRows")).Length==missing,"Missing filter wrong");filter.SelectedIndex=0;
   var entry=((Array)Field(g,"entries")).Cast<object>().First(x=>((LibraryCore)Field(x,"core")).platform_id==bubble.platform_id);Call(grid,"Highlight",entry,true);var scroll=(VScrollBar)Field(grid,"scroll");int offset=scroll.Value;string expected=null;
   Pick(g,grid,entry,()=>{var list=((IList)Field(g,"alternatives")).Cast<object>().ToArray();Need(((FlowLayoutPanel)Field(g,"choices")).WrapContents,"Not a multi-row picker");Need(((PictureBox)Field(g,"currentPreview")).Image!=null||Field(entry,"thumb")==null,"Current preview missing");var opt=list.FirstOrDefault(c=>{var o=Field(c,"option") as CommunityArtOption;return o!=null&&((PictureBox)Field(c,"image")).Image!=null&&!Manager.Match(artpath,Manager.Hash(CommunityPresentation.GetArt(o)));});if(opt==null)return false;expected=Manager.Hash(CommunityPresentation.GetArt((CommunityArtOption)Field(opt,"option")));typeof(Control).GetMethod("OnClick",BindingFlags.Instance|BindingFlags.NonPublic).Invoke((PictureBox)Field(opt,"image"),new object[]{EventArgs.Empty});return true;},"One-click alternative");
   Need(expected!=null&&Manager.Match(artpath,expected)&&scroll.Value==offset,"Choice not applied or scroll moved");Need(CommunityPresentation.IsChosenArt(sd,"Platforms/_images/"+bubble.platform_id+".bin"),"Choice not recorded");
   Pick(g,grid,entry,()=>{chooser.Close();return true;},"Cancel picker");Need(Manager.Match(artpath,expected),"Cancel modified art");
   string sample=Path.Combine(a[1],"custom.png");using(var bm=new Bitmap(120,120)){using(var dc=Graphics.FromImage(bm))dc.Clear(Color.Red);bm.Save(sample);}
   Pick(g,grid,entry,()=>{var rq=Activator.CreateInstance(typeof(CommunityGalleryWindow).GetNestedType("ApplyRequest",BindingFlags.NonPublic),true);Set(rq,"entry",entry);Set(rq,"custom",sample);Call(g,"Enqueue",rq);return true;},"Custom import");Need(!Manager.Match(artpath,expected)&&PocketProfile.NativeArt(File.ReadAllBytes(artpath)),"Custom native write failed");using(var bm=PocketArtwork.Decode(artpath))Need(bm.Width==521&&bm.Height==165&&bm.GetPixel(260,82).R==76&&bm.GetPixel(0,0).R==0,"Incorrect grayscale or aspect ratio");
   Need(scroll.Value==offset,"Scroll changed after custom import");Console.WriteLine("PASS: "+capacity+" compact grid tiles, "+present+" with art, "+missing+" missing. Full grid on open; picker opens on click; choose and auto-return; cancel unchanged; custom native grayscale; original scroll preserved.");g.Close();
  }return 0;
 }catch(Exception e){Console.WriteLine(e);return 1;}}
}

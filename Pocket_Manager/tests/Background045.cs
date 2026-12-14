using System;
using System.IO;
using System.Linq;
using System.Drawing;
using System.Windows.Forms;
using System.Reflection;
using System.Diagnostics;
using System.Threading;
class Background045{
 static Exception failure;
 static object F(object o,string n){return o.GetType().GetField(n,BindingFlags.Instance|BindingFlags.Public|BindingFlags.NonPublic).GetValue(o);}
 static object C(object o,string n,params object[] a){return o.GetType().GetMethod(n,BindingFlags.Instance|BindingFlags.Public|BindingFlags.NonPublic).Invoke(o,a);}
 static void Need(bool v,string m){if(!v)throw new Exception(m);}
 static void Wait(Func<bool> f,string m,int ms=30000){var watch=Stopwatch.StartNew();while(!f()&&watch.ElapsedMilliseconds<ms){Application.DoEvents();if(failure!=null){Console.WriteLine("UI THREAD: "+failure.ToString());throw failure;}Thread.Sleep(10);}Need(f(),m);}
 static void Snap(Form f,string file){using(var b=new Bitmap(f.Width,f.Height)){f.DrawToBitmap(b,new Rectangle(0,0,b.Width,b.Height));b.Save(file,System.Drawing.Imaging.ImageFormat.Png);}}
 [STAThread] static int Main(string[] a){try{
 Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);Application.ThreadException+=(s,e)=>failure=e.Exception;
 Manager.Home=a[0];Manager.Data=Path.Combine(a[1],"data");Directory.CreateDirectory(Manager.Data);Manager.NetworkDisabled=true;new ManagerSettings{offline=true}.Save();
 var cat=Manager.Load(Path.Combine(a[0],"catalogue.json"));
 using(var w=new Window(cat)){
 w.ShowInTaskbar=false;w.StartPosition=FormStartPosition.Manual;w.Location=new Point(-14000,-14000);w.ClientSize=new Size(1280,840);w.Show();
 Wait(()=>(int)F(w,"page")==1,"Collection did not open");var buttons=(Button[])F(w,"destinationsUI");
 Action<int> nav=i=>{Console.WriteLine("NAV "+i);buttons[i].PerformClick();Wait(()=>(int)F(w,"page")==i,"Navigate "+i);Application.DoEvents();};
 foreach(int width in new[]{900,1280,1920}){
 w.ClientSize=new Size(width,840);Application.DoEvents();
 foreach(var hidden in new[]{"category","clean","artwork","libraryButton","filter","verify","showLog","prepareSd"})Need(!((Control)F(w,hidden)).Visible,"Redundant control visible: "+hidden);
 Need(((Control)F(w,"install")).Visible,"Main install missing");Need(((Control)F(w,"search")).Visible,"Search missing");Need(!((Control)F(w,"cancel")).Visible,"Idle cancel shown");
 var t=(Control)F(w,"toolbar");var title=(Control)F(w,"catTitle");var search=(Control)F(w,"search");Need(!title.Bounds.IntersectsWith(search.Bounds),"Title/search overlap at "+width);
 foreach(var b in buttons)Need(b.Visible&&b.Right<=width,"Navigation clipped "+width);
 Snap(w,Path.Combine(a[1],"Collection-"+width+".png"));
 }
 nav(2);var l=(LibraryWindow)F(w,"libraryPage");Wait(()=>!l.IsWorking,"Library load",60000);
 var grid=(DataGridView)F(l,"grid");Need(grid.Rows.Count>100,"Cached Library unavailable");
 int latest=grid.Rows.Count;var only=(CheckBox)F(l,"latestOnly");only.Checked=false;Application.DoEvents();int all=grid.Rows.Count;Need(all>=latest,"Latest filter increased row count");only.Checked=true;Application.DoEvents();Need(grid.Rows.Count==latest,"Latest-only filter failed to restore count");
 var searchBox=(TextBox)F(l,"search");searchBox.Text="bubble";Application.DoEvents();int filtered=grid.Rows.Count;Need(filtered>0&&filtered<latest,"Search failed");var entries=(LibraryCore[])F(l,"entries");var fixture=entries.Where(x=>x.Title.IndexOf("Bubble",StringComparison.OrdinalIgnoreCase)>=0).Take(2).ToArray();Need(fixture.Length==2,"Fixture unavailable");
 Snap(w,Path.Combine(a[1],"Library.png"));C(l,"BeginWork","Fixture batch",fixture);var activity=(LibraryActivity)F(l,"activity");activity.Start(2);C(l,"MarkQueue",0,"Active");activity.Update(1,2,fixture[0].Title,35,"Downloading fixture");var tok=(CancellationTokenSource)F(l,"operationToken");
 nav(6);Need(l.IsWorking&&!tok.IsCancellationRequested&&!l.Visible,"Navigation interrupted library");C(w,"ShowActivity");var history=(TextBox)F(w,"history");Need(history.Text.Contains(fixture[0].Title)&&history.Text.Contains("Active"),"Queue not exposed");Snap(w,Path.Combine(a[1],"Downloads.png"));
 nav(1);Need(((Control)F(w,"root")).Enabled&&!((Control)F(w,"install")).Enabled&&((TextBox)F(w,"sd")).ReadOnly,"Collection dimmed or concurrent writer enabled");Snap(w,Path.Combine(a[1],"Collection-active.png"));
 nav(0);Need(buttons[3].Enabled&&!buttons[5].Enabled&&!buttons[7].Enabled,"Gallery must be available, other writers blocked");
 for(int n=0;n<3;n++){nav(3);var gallery=(CommunityGalleryWindow)F(w,"embedded");var prop=gallery.GetType().GetProperty("CanModify",BindingFlags.Instance|BindingFlags.NonPublic);Need(!(bool)prop.GetValue(gallery,null),"Gallery can write during batch");Application.DoEvents();nav(6);Need(l.IsWorking&&!tok.IsCancellationRequested,"Gallery navigation cancelled batch");}
 nav(2);Need(ReferenceEquals(l,F(w,"libraryPage"))&&searchBox.Text=="bubble"&&grid.Rows.Count==filtered,"Library state lost");
 nav(6);l.CancelActive();Need(tok.IsCancellationRequested,"Stop did not cancel");C(l,"EndWork");activity.Finish(0,2,"Stopped safely");Application.DoEvents();Need(!l.IsWorking&&buttons[3].Enabled&&((Control)F(w,"root")).Enabled,"Manager did not recover");C(w,"ShowActivity");Need(((TextBox)F(w,"history")).Text.Contains("Stopped"),"Stopped state missing");
 nav(3);Need(F(w,"embedded") is CommunityGalleryWindow,"Gallery not integrated");var g=(CommunityGalleryWindow)F(w,"embedded");Wait(()=>!(bool)F(g,"scanning"),"Gallery scan",30000);for(int z=0;z<50;z++){Application.DoEvents();Thread.Sleep(20);}Snap(w,Path.Combine(a[1],"Gallery.png"));nav(5);nav(7);nav(4);nav(1);
 nav(2);C(l,"BeginWork","Close fixture",fixture);var closingToken=(CancellationTokenSource)F(l,"operationToken");nav(6);w.Close();Application.DoEvents();Need(!w.IsDisposed&&closingToken.IsCancellationRequested,"Closing hidden active Library did not cancel");C(l,"EndWork");Wait(()=>w.IsDisposed,"Shell never closed after cancellation");
 Console.WriteLine("PASS streamlined layout at 900/1280/1920: action-only cards and controls; latest filter "+latest+" vs "+all+"; shared queue and continuity; conflict guard; cancellation and safe close.");
 }
 return 0;}catch(Exception e){Console.WriteLine(e);return 1;}}
}
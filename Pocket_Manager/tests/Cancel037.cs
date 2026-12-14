using System;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Sockets;
using System.Threading;
using System.Threading.Tasks;
using System.Diagnostics;
using System.Reflection;
using System.Drawing;
using System.Windows.Forms;
class Cancel037 {
 static BindingFlags Flags=BindingFlags.Instance|BindingFlags.NonPublic|BindingFlags.Public;
 static object Field(object o,string name){return o.GetType().GetField(name,Flags).GetValue(o);}
 static void Set(object o,string name,object v){o.GetType().GetField(name,Flags).SetValue(o,v);}
 static object Call(object o,string name,params object[] args){return o.GetType().GetMethod(name,Flags).Invoke(o,args);}
 static void Need(bool yes,string reason){if(!yes)throw new Exception(reason);}
 static void Stall(Type type,string folder,bool library){
  var method=type.GetMethod("Fetch",BindingFlags.Static|BindingFlags.NonPublic);
  using(var source=new CancellationTokenSource()){
   var listener=new TcpListener(IPAddress.Loopback,0);listener.Start();int port=((IPEndPoint)listener.LocalEndpoint).Port;string file=Path.Combine(folder,type.Name+"-partial");
   Exception result=null;var fetch=Task.Run(()=>{try{var url="http://127.0.0.1:"+port+"/stall";object[] parameters=library?new object[]{url,file,1024L,null,null,source.Token}:new object[]{url,file,1024L,null,source.Token};method.Invoke(null,parameters);}catch(Exception e){result=e.InnerException??e;}});
   try{var connection=listener.AcceptTcpClientAsync();Need(connection.Wait(5000),"No loopback request reached stalled endpoint");using(var peer=connection.Result){Thread.Sleep(100);var sw=Stopwatch.StartNew();source.Cancel();Need(fetch.Wait(2000),"Stalled request did not abort within 2 seconds");Need(result is WebException||result is OperationCanceledException,"Wrong cancellation result: "+result);Need(!File.Exists(file),"Unexpected partial asset");Console.WriteLine(type.Name+" stalled socket aborted in "+sw.ElapsedMilliseconds+" ms");}}finally{listener.Stop();}
  }
 }
 [STAThread] static int Main(string[] args){try{
 Manager.Home=args[0];Manager.Data=Path.Combine(args[1],"cancel-data");Directory.CreateDirectory(Manager.Data);string folder=args[1];Stall(typeof(LibraryService),folder,true);Stall(typeof(CommunityAssets),folder,false);
 var entries=LibraryService.Refresh();var c=entries.First(x=>x.identifier=="Mazamars312.NeoGeo");var zip=Path.Combine(folder,"aborted.zip");using(var source=new CancellationTokenSource()){source.CancelAfter(20);var sw=Stopwatch.StartNew();Exception result=null;try{LibraryService.DownloadRelease(c,zip,null,null,source.Token);}catch(Exception e){result=e;}Need(result!=null&&!File.Exists(zip)&&sw.ElapsedMilliseconds<5000,"Developer core download cancellation failed");Console.WriteLine("Real developer ZIP interrupted and partial removed in "+sw.ElapsedMilliseconds+" ms");}
 Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);
 using(var f=new LibraryWindow("",true)){f.ShowInTaskbar=false;f.StartPosition=FormStartPosition.Manual;f.Location=new Point(-12000,-12000);Set(f,"entries",entries);var cat=(ComboBox)Field(f,"category");cat.Items.Add("All categories");cat.SelectedIndex=0;f.Show();Application.DoEvents();Call(f,"Populate");var search=(TextBox)Field(f,"search");search.Text="Bubble Bobble";Application.DoEvents();var grid=(DataGridView)Field(f,"grid");Need(grid.Rows.Count>0,"Search failed");var row=grid.Rows.Cast<DataGridViewRow>().First(x=>((LibraryCore)x.Tag).identifier=="jotego.jtbubl");row.Cells[0].Value=true;Application.DoEvents();search.Text="Combatribes";Application.DoEvents();var checkedCores=(LibraryCore[])Call(f,"Targeted");Need(checkedCores.Any(x=>x.identifier=="jotego.jtbubl"),"Checkbox selection vanished across search");Console.WriteLine("Persistent checkbox selection across search verified");
 Call(f,"BeginWork");var token=(CancellationTokenSource)Field(f,"operationToken");f.Close();Need(token.IsCancellationRequested&&(bool)Field(f,"closePending"),"Library close did not cancel operation");Call(f,"EndWork");Application.DoEvents();Need(f.IsDisposed,"Library did not close automatically after safe operation");Console.WriteLine("Library close during work cancels and auto-closes");}
 using(var f=new Window(Manager.Load(Path.Combine(Manager.Home,"catalogue.json")),true)){f.ShowInTaskbar=false;f.StartPosition=FormStartPosition.Manual;f.Location=new Point(-12000,-12000);f.Show();Application.DoEvents();Call(f,"EnableBusy",true);var token=(CancellationTokenSource)Field(f,"mainToken");f.Close();Need(token.IsCancellationRequested&&(bool)Field(f,"closeRequested"),"Main close did not cancel operation");Call(f,"EnableBusy",false);Application.DoEvents();Need(f.IsDisposed,"Main window did not close automatically");Console.WriteLine("Main close during work cancels and auto-closes");}
 return 0;}catch(Exception e){Console.WriteLine(e);return 1;}}
}

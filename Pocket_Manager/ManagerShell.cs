using System;
using System.IO;
using System.Drawing;
using System.Windows.Forms;
using System.Linq;
using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;
using System.Diagnostics;

public partial class Window {
 readonly string[] destinations={"Overview","BAZSET Collection","OpenFPGA Library","Marquee Gallery","My Pocket","SD Profiles","Downloads","Settings"};
 readonly Panel workspace=new Panel{Dock=DockStyle.Fill};
 readonly FlowLayoutPanel rail=new FlowLayoutPanel{Dock=DockStyle.Left,WrapContents=false,AutoScroll=true,FlowDirection=FlowDirection.TopDown};
 readonly Button[] destinationsUI=new Button[8];
 readonly System.Windows.Forms.Timer pulse=new System.Windows.Forms.Timer{Interval=250};
 Form embedded;
 LibraryWindow libraryPage;
 bool CommunityBusy{get{return libraryPage!=null&&!libraryPage.IsDisposed&&libraryPage.IsWorking;}}
 void UpdateRailAvailability(){foreach(var b in destinationsUI)if(b!=null)b.Enabled=(!busy||b==destinationsUI[1]||b==destinationsUI[3]||b==destinationsUI[6])&&(!CommunityBusy||b==destinationsUI[0]||b==destinationsUI[1]||b==destinationsUI[2]||b==destinationsUI[3]||b==destinationsUI[6]);root.Enabled=true;
   bool unlocked=!busy&&!CommunityBusy;
   // Never disable a whole themed parent: WinForms renders all labels as illegible embossed gray.
   sd.ReadOnly=rom.ReadOnly=!unlocked;sd.Enabled=rom.Enabled=true;
   foreach(var b in new[]{browseSd,browseRom,prepareSd,settingsButton,appUpdate})if(b!=null)b.Enabled=unlocked;
   if(refresh!=null)refresh.Enabled=unlocked&&!catalogRefreshing;
   foreach(var card in cards)card.SetOperationsAllowed(unlocked);
   if(install!=null)UpdateCounts();}
 int page=-1,generation;
 bool swapping,closingShell,pendingShellClose;
 Label stream,downloadSpinner;int downloadFrame;LibraryMeter batchMeter,itemMeter;Button stopBatch;
 TextBox history;
 long received,expected;

 string[] jobs=new string[0];
 string outcome="No active batch";
 Button action(string text,Action run,bool accent=false){
  var b=ArcadeTheme.Button(text,accent);b.AutoSize=true;b.MinimumSize=new Size(110,36);b.Padding=new Padding(8,2,8,2);
  b.Click+=(s,e)=>run();return b;
 }
 void Mount(){
  Controls.Remove(root);Controls.Add(workspace);Controls.Add(rail);
  workspace.Controls.Add(root);rail.BackColor=ArcadeTheme.Card;
  var brand=Heading("BAZSET   /   POCKET",11,ArcadeTheme.Gold);brand.Padding=new Padding(6,10,4,10);rail.Controls.Add(brand);
  for(int i=0;i<8;i++){
   int ix=i;var b=action(destinations[i],()=>Navigate(ix));
   b.TextAlign=ContentAlignment.MiddleLeft;b.AutoSize=false;b.Margin=new Padding(5,4,5,3);b.AccessibleName=destinations[i];
   rail.Controls.Add(b);destinationsUI[i]=b;
  }
  Resize+=(s,e)=>Arrange();Arrange();
  FormClosing+=(s,e)=>{closingShell=true;if(embedded!=null&&embedded!=libraryPage&&!ReleasePage(true)){e.Cancel=true;pendingShellClose=true;closingShell=false;return;}if(libraryPage!=null&&!libraryPage.IsDisposed){var f=libraryPage;f.Close();if(!f.IsDisposed){e.Cancel=true;pendingShellClose=true;closingShell=false;}}};
  FormClosed+=(s,e)=>{pulse.Dispose();PackageTransfer.Progress=null;};
  PackageTransfer.Progress=TrackTransfer;
  pulse.Tick+=(s,e)=>{if(page==6)ShowActivity();};
  sd.TextChanged+=(s,e)=>{if(page==0||page==4)Navigate(page);};
  Shown+=(s,e)=>Navigate(1);
 }
 void Arrange(){
  if(destinationsUI[7]==null)return;
  bool compact=ClientSize.Width<1100;
  rail.SuspendLayout();rail.AutoScroll=!compact;rail.Controls[0].Visible=!compact;
  rail.Dock=compact?DockStyle.Top:DockStyle.Left;
  rail.FlowDirection=compact?FlowDirection.LeftToRight:FlowDirection.TopDown;rail.WrapContents=compact;
  int cols=ClientSize.Width<760?3:4;
  if(compact)rail.Height=((8+cols-1)/cols)*42+6;else rail.Width=182;
  foreach(var b in destinationsUI){b.Margin=new Padding(5,3,5,3);b.Size=new Size(compact?(ClientSize.Width-24)/cols-10:171,compact?34:40);}
  rail.ResumeLayout();
 }
 bool ReleasePage(bool forceClose=false){
  Form f=embedded;if(f==null)return true;
  swapping=true;
  try{if(f==libraryPage&&!forceClose){f.Hide();embedded=null;libraryOpen=false;return true;}f.Close();if(!f.IsDisposed)return false;embedded=null;return true;}finally{swapping=false;}
 }
 void Host(Form f){
  embedded=f;libraryOpen=true;
  f.TopLevel=false;f.WindowState=FormWindowState.Normal;f.FormBorderStyle=FormBorderStyle.None;f.MinimumSize=Size.Empty;f.Dock=DockStyle.Fill;
  f.FormClosed+=(s,e)=>{
   bool wasVisible=embedded==f;if(wasVisible){embedded=null;libraryOpen=false;}
   var lw=f as LibraryWindow;var pw=f as PocketProfileWindow;var gw=f as CommunityGalleryWindow;
   if(lw!=null){if(libraryPage==lw)libraryPage=null;if(lw.SelectedSD!=sd.Text&&!closingShell&&!pendingShellClose)sd.Text=lw.SelectedSD;UpdateRailAvailability();}
   if(pw!=null){if(pw.SelectedSD!=sd.Text)sd.Text=pw.SelectedSD;if(pw.RestoredCoreIds!=null)ApplyProfileSelection(pw.RestoredCoreIds);}
   if(pendingShellClose&&!IsDisposed&&!Disposing){pendingShellClose=false;BeginInvoke(new Action(()=>Close()));return;}
   if(wasVisible&&!swapping&&!closingShell&&!IsDisposed&&!Disposing)BeginInvoke(new Action(async()=>{if(IsDisposed)return;Navigate(1);if(gw!=null&&gw.RepairRequested&&!busy&&!CommunityBusy)await WorkArtwork();}));
  };
  workspace.Controls.Add(f);f.Show();f.BringToFront();
 }
 Label Heading(string text,int size,Color color){
  var l=ArcadeTheme.Label(text,color,size>=19?ArcadeTheme.Font("Russo",size):ArcadeTheme.Body(size,FontStyle.Bold));l.AutoSize=true;l.Margin=new Padding(4,7,4,9);return l;
 }
 FlowLayoutPanel Actions(params Button[] buttons){
  var f=new FlowLayoutPanel{AutoSize=true,Dock=DockStyle.Fill,BackColor=ArcadeTheme.Bg};f.Controls.AddRange(buttons);return f;
 }
 TableLayoutPanel Surface(int index){
  var p=new TableLayoutPanel{Dock=DockStyle.Fill,ColumnCount=1,RowCount=4,Padding=new Padding(18,12,18,14),BackColor=ArcadeTheme.Bg};
  p.ColumnStyles.Add(new ColumnStyle(SizeType.Percent,100));
  for(int i=0;i<3;i++)p.RowStyles.Add(new RowStyle(SizeType.AutoSize));
  p.RowStyles.Add(new RowStyle(SizeType.Percent,100));
  p.Controls.Add(Heading(destinations[index],20,ArcadeTheme.Ink),0,0);
  workspace.Controls.Add(p);p.BringToFront();return p;
 }
 void Navigate(int index){
  if(IsDisposed||Disposing||swapping||closingShell||pendingShellClose)return;
  if(busy&&index!=6&&index!=1&&index!=3)return;
  if(CommunityBusy&&index!=0&&index!=1&&index!=2&&index!=3&&index!=6)return;
  if(!ReleasePage())return;
  int stamp=++generation;page=index;
  foreach(Control child in workspace.Controls.Cast<Control>().ToArray())if(child!=root&&child!=embedded&&child!=libraryPage)child.Dispose();
  for(int i=0;i<8;i++){var b=destinationsUI[i];b.BackColor=i==index?ArcadeTheme.Cyan:ArcadeTheme.Panel;b.ForeColor=i==index?ArcadeTheme.Bg:ArcadeTheme.Ink;}
  pulse.Stop();root.Visible=index==1;
  try{
   if(index==1){root.BringToFront();LayoutCards();CheckInstalled();return;}
   if(index==2){if(libraryPage==null||libraryPage.IsDisposed){libraryPage=new LibraryWindow(sd.Text);libraryPage.BackRequested+=(o,e)=>Navigate(1);libraryPage.GalleryRequested+=(o,e)=>Navigate(3);libraryPage.CardChanged+=(o,e)=>{if(sd.Text!=libraryPage.SelectedSD)sd.Text=libraryPage.SelectedSD;};libraryPage.WorkStateChanged+=(o,e)=>{if(!IsDisposed&&!Disposing){UpdateRailAvailability();UpdateCounts();}};Host(libraryPage);}else{libraryPage.SetCard(sd.Text);embedded=libraryPage;libraryOpen=true;libraryPage.Show();libraryPage.BringToFront();}return;}
   if(index==3){Host(new CommunityGalleryWindow(LibraryService.Cached(),sd.Text,null,false,true,()=>!busy&&!CommunityBusy));return;}
   if(index==5){Host(new PocketProfileWindow(cat,sd.Text,rom.Text,settings,chosen.ToArray()));return;}
   var p=Surface(index);
   if(index==6){
    var progress=new TableLayoutPanel{Dock=DockStyle.Fill,AutoSize=true,ColumnCount=2,RowCount=3,Margin=new Padding(0,3,0,8)};progress.ColumnStyles.Add(new ColumnStyle(SizeType.Percent,100));progress.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute,28));progress.RowStyles.Add(new RowStyle(SizeType.AutoSize));progress.RowStyles.Add(new RowStyle(SizeType.Absolute,16));progress.RowStyles.Add(new RowStyle(SizeType.Absolute,13));
    stream=Heading("",11,ArcadeTheme.Cyan);stream.Dock=DockStyle.Fill;progress.Controls.Add(stream,0,0);progress.SetColumnSpan(stream,2);downloadSpinner=ArcadeTheme.Label("",ArcadeTheme.Cyan,new Font("Segoe UI Symbol",15,FontStyle.Bold),ContentAlignment.MiddleCenter);downloadSpinner.Dock=DockStyle.Fill;downloadSpinner.AccessibleName="Background download activity";progress.Controls.Add(downloadSpinner,1,1);progress.SetRowSpan(downloadSpinner,2);batchMeter=new LibraryMeter(ArcadeTheme.Cyan){Dock=DockStyle.Fill,Margin=new Padding(3,2,3,2)};itemMeter=new LibraryMeter(ArcadeTheme.Gold){Dock=DockStyle.Fill,Margin=new Padding(3,1,3,1)};progress.Controls.Add(batchMeter,0,1);progress.Controls.Add(itemMeter,0,2);p.Controls.Add(progress,0,1);
    stopBatch=action("Stop safely",()=>{if(CommunityBusy)libraryPage.CancelActive();else if(busy)StopMain(false);});p.Controls.Add(Actions(stopBatch),0,2);
    history=new TextBox{Dock=DockStyle.Fill,Multiline=true,ReadOnly=true,ScrollBars=ScrollBars.Vertical,BackColor=ArcadeTheme.Card,ForeColor=ArcadeTheme.Ink,BorderStyle=BorderStyle.None,Font=ArcadeTheme.Body(10)};
    p.Controls.Add(history,0,3);ShowActivity();pulse.Start();return;
   }
   if(index==7){
    p.Controls.Add(Heading(settings.offline?"Offline   /   Local packages only":"Online   /   Live catalogue enabled",12,ArcadeTheme.Cyan),0,1);
    p.Controls.Add(Actions(action("Download & application settings",()=>{EditPreferences();},true),action("Choose ROM folder",()=>{Browse(rom,"Choose local ROM folder");Navigate(7);}),action("Prepare blank SD",()=>{string selected=sd.Text;if(PocketCardSetup.PrepareWithDialog(this,ref selected,Add)&&sd.Text!=selected)sd.Text=selected;Navigate(7);}),action("Open Arcade",()=>OpenLink("https://bazset.github.io/OpenFPGA_BAZSET/")),action("GitHub",()=>OpenLink("https://github.com/bazset")),action("Patreon",()=>OpenLink("https://www.patreon.com/c/bazset"))),0,2);
    var t=Heading("Pocket SD card\n"+sd.Text+"\n\nLocal ROMs\n"+rom.Text+"\n\nOffline releases\n"+settings.releaseFolder+"\n\nActivity logs\n"+Path.Combine(Manager.Data,"logs"),11,ArcadeTheme.Muted);t.Dock=DockStyle.Fill;p.Controls.Add(t,0,3);return;
   }
   Inventory(p,stamp,index==4);
  }catch(Exception e){libraryOpen=false;Add("Unable to open page: "+e.Message);if(index!=1){Navigate(1);status.Text=e.Message;}}
 }
 readonly object queueLock=new object();
 string[] states=new string[0];
 long sampleTime,sampleBytes;
 double transferRate;
 void TrackTransfer(long bytes,long size){
  lock(queueLock){
   long tick=Stopwatch.GetTimestamp();
   if(bytes<=received||size!=expected||sampleTime==0){sampleTime=tick;sampleBytes=bytes;transferRate=0;}
   double elapsed=(tick-sampleTime)/(double)Stopwatch.Frequency;
   if(elapsed>=0.25){
    double instant=(bytes-sampleBytes)/elapsed;
    transferRate=transferRate==0?instant:transferRate*0.65+instant*0.35;
    sampleTime=tick;sampleBytes=bytes;
   }
   received=bytes;expected=size;
  }
 }
 void JobChange(int index,string state){
  lock(queueLock){
   if(index<0||index>=states.Length)return;
   states[index]=state;sampleTime=received=expected=0;transferRate=0;
  }
 }
 void ClearJobs(string description){lock(queueLock){jobs=new string[0];states=new string[0];outcome=description;sampleTime=received=expected=0;transferRate=0;}}
 void BeginJobs(Core[] selected){
  lock(queueLock){
   jobs=selected.Select(x=>x.title).ToArray();states=jobs.Select(x=>"Queued").ToArray();
   outcome="Starting";sampleTime=received=expected=0;transferRate=0;
  }
 }
 void ShowActivity(){
  if(stream==null||stream.IsDisposed)return;
  string detail="",lines="";int pct=0,itemPct=-1;
  lock(queueLock){
   int n=states.Count(x=>x!="Active"&&x!="Queued");if(jobs.Length>0)pct=n*100/jobs.Length;if(expected>0)itemPct=(int)Math.Min(100,received*100.0/expected);
   if(jobs.Length>0){
    detail=String.Format("{0} / {1} processed   ({2:P0})",n,jobs.Length,n/(double)jobs.Length);
    if(busy&&expected>0&&received<expected){
     detail+=String.Format("      Package {0:P0}",received/(double)expected);
     if(transferRate>0&&Stopwatch.GetTimestamp()-sampleTime<Stopwatch.Frequency*3)
      detail+=String.Format("    {0:F2} MiB/s    ~{1}s remaining",transferRate/1048576,Math.Ceiling((expected-received)/transferRate));
    }
    lines=String.Join("\r\n",jobs.Select((title,i)=>(!busy&&(states[i]=="Active"||states[i]=="Queued")?"Stopped":states[i])+"     "+title))+"\r\n\r\n";
   }
  }
  stream.MaximumSize=new Size(Math.Max(320,workspace.Width-75),0);
  stream.Text=(busy?status.Text:outcome)+(detail==""?"":"\r\n"+detail);
  string community=libraryPage!=null&&!libraryPage.IsDisposed?libraryPage.QueueSummary:"";if(CommunityBusy){stream.Text=community;pct=libraryPage.QueuePercent;itemPct=libraryPage.ItemPercent;}else if(!busy&&community!=""){stream.Text=community+"\r\n"+stream.Text;if(jobs.Length==0&&libraryPage.HasQueue)pct=libraryPage.QueuePercent;}if(batchMeter!=null&&!batchMeter.IsDisposed){batchMeter.Style=ProgressBarStyle.Continuous;batchMeter.Value=pct;itemMeter.Style=(busy||CommunityBusy)&&itemPct<0?ProgressBarStyle.Marquee:ProgressBarStyle.Continuous;itemMeter.Value=itemPct<0?0:itemPct;stopBatch.Visible=busy||CommunityBusy;if(downloadSpinner!=null&&!downloadSpinner.IsDisposed)downloadSpinner.Text=(busy||CommunityBusy)?new[]{"◐","◓","◑","◒"}[(downloadFrame++)%4]:"";}var text=(community==""?"":"OPENFPGA LIBRARY\r\n"+libraryPage.QueueDetails+"\r\n\r\n")+"BAZSET COLLECTION\r\n"+lines+log.Text;
  if(history.Text!=text){int pos=history.SelectionStart;history.Text=text;history.SelectionStart=Math.Min(pos,text.Length);history.ScrollToCaret();}
 }
 async void Inventory(TableLayoutPanel p,int stamp,bool mine){
  string target=sd.Text;var snapshot=cat;uint? scannedCard=null;
  var summary=Heading("Reading collection...",11,ArcadeTheme.Cyan);p.Controls.Add(summary,0,1);
  var grid=new ListView{Dock=DockStyle.Fill,View=View.Details,FullRowSelect=true,MultiSelect=false,HideSelection=false,BackColor=ArcadeTheme.Card,ForeColor=ArcadeTheme.Ink,BorderStyle=BorderStyle.None,Font=ArcadeTheme.Body(11)};
  grid.Columns.Add(mine?"Installed core":"Recent releases",280);grid.Columns.Add("On card",114);grid.Columns.Add("Available",114);grid.Columns.Add("Games",86);grid.Columns.Add("First release",140);
  if(!mine){
   var band=new TableLayoutPanel{Dock=DockStyle.Fill,ColumnCount=3,RowCount=1,Height=88,BackColor=ArcadeTheme.Bg};
   for(int j=0;j<3;j++)band.ColumnStyles.Add(new ColumnStyle(SizeType.Percent,33.333f));
   string[] metrics={snapshot.cores.Length+" released cores",snapshot.cores.Sum(c=>c.games.Length)+" game sets",(snapshot.previews??new Core[0]).Length+" experimental"};
   for(int j=0;j<3;j++){
    var cell=Heading(metrics[j],13,j==0?ArcadeTheme.Cyan:j==1?ArcadeTheme.Gold:ArcadeTheme.Ink);
    cell.AutoSize=false;cell.Dock=DockStyle.Fill;cell.BackColor=ArcadeTheme.Card;cell.TextAlign=ContentAlignment.MiddleCenter;
    band.Controls.Add(cell,j,0);
   }
   p.RowCount=5;p.RowStyles[3]=new RowStyle(SizeType.Absolute,82);p.RowStyles.Add(new RowStyle(SizeType.Percent,100));
   p.Controls.Add(band,0,3);
  }
  var height=new ImageList{ImageSize=new Size(1,32)};
  grid.SmallImageList=height;grid.Disposed+=(s,e)=>height.Dispose();
  grid.OwnerDraw=true;
  grid.DrawColumnHeader+=(s,e)=>{e.Graphics.FillRectangle(SystemBrushes.ControlDarkDark,e.Bounds);TextRenderer.DrawText(e.Graphics,e.Header.Text,grid.Font,e.Bounds,Color.White,TextFormatFlags.VerticalCenter|TextFormatFlags.Left|TextFormatFlags.EndEllipsis);};
  grid.DrawSubItem+=(s,e)=>{
   var r=e.Bounds;
   using(var fill=new SolidBrush(e.Item.Selected?ArcadeTheme.Cyan:e.ItemIndex%2==0?ArcadeTheme.Card:ArcadeTheme.Bg))e.Graphics.FillRectangle(fill,r);
   r.Inflate(-5,0);TextRenderer.DrawText(e.Graphics,e.SubItem.Text,grid.Font,r,e.Item.Selected?ArcadeTheme.Bg:e.ColumnIndex==0?ArcadeTheme.Ink:ArcadeTheme.Muted,TextFormatFlags.VerticalCenter|TextFormatFlags.Left|TextFormatFlags.EndEllipsis|TextFormatFlags.NoPrefix);
  };
  grid.Resize+=(s,e)=>grid.Columns[0].Width=Math.Max(180,grid.ClientSize.Width-480);
  Action open=()=>{var selected=grid.SelectedItems.Count==0?null:grid.SelectedItems[0].Tag;var external=selected as LibraryCore;if(external!=null){Navigate(2);return;}Core c=selected as Core;Navigate(1);if(c!=null){if(showExperimental!=c.IsPreview())ToggleExperimental(c.IsPreview());search.Text=c.title;}};
  grid.DoubleClick+=(s,e)=>open();
  var commands=Actions(action("Choose card",()=>{if(!CommunityBusy&&!busy)Browse(sd,"Select the Pocket SD root");},true),action("Open collection",open),action("Scan again",()=>Navigate(page)));
  if(mine){
   var remove=action("Remove selected",async()=>{if(busy||grid.SelectedItems.Count==0||target!=sd.Text||!scannedCard.HasValue)return;try{if(CommunityPresentation.ArtChange.Identity(target)!=scannedCard.Value)throw new IOException("Card changed; scan again.");}catch(Exception ex){summary.Text=ex.Message;return;}var tag=grid.SelectedItems[0].Tag;var c=tag as Core;var external=tag as LibraryCore;if(c!=null){Navigate(1);await RemoveCore(c);return;}if(external==null)return;
    if(MessageBox.Show(this,"Back up and remove "+external.Title+" from "+target+"? Game files, saves, memories and shared platform art are left untouched.","Remove installed community core",MessageBoxButtons.YesNo,MessageBoxIcon.Warning)!=DialogResult.Yes)return;
    try{var serial=scannedCard.Value;ClearJobs("Community core removal");EnableBusy(true);status.Text="Backing up and removing "+external.Title;await Task.Run(()=>{if(CommunityPresentation.ArtChange.Identity(target)!=serial)throw new IOException("Card changed.");LibraryService.Remove(external,target);});outcome=status.Text=external.Title+" removed. Backup saved on this PC.";Add(status.Text);}
    catch(Exception ex){outcome=status.Text="Removal stopped: "+ex.Message;Add(status.Text);}finally{EnableBusy(false);if(!IsDisposed&&!closeRequested)Navigate(4);}
   });
   remove.Enabled=false;grid.SelectedIndexChanged+=(s,e)=>remove.Enabled=!busy&&grid.SelectedItems.Count>0&&(grid.SelectedItems[0].Tag is Core||grid.SelectedItems[0].Tag is LibraryCore);
   commands.Controls.Add(remove);commands.Controls.Add(action("Check SD",()=>{if(!busy&&!CommunityBusy)CardMaintenance.ShowCheck(this,sd.Text,Add);}));commands.Controls.Add(action("Eject SD",()=>{if(!busy&&!CommunityBusy){CardMaintenance.ShowEject(this,sd.Text,Add);PathHints();CheckInstalled();Navigate(4);}}));
  }else{commands.Controls.Add(action("Manage artwork",()=>Navigate(3)));if(offeredUpdate!=null&&!settings.offline)commands.Controls.Add(action("Manager update "+offeredUpdate.version,()=>Navigate(1),true));commands.Controls.Add(action("Open Arcade",()=>OpenLink("https://bazset.github.io/OpenFPGA_BAZSET/")));}
  p.Controls.Add(commands,0,2);p.Controls.Add(grid,0,mine?3:4);
  try{
   var rows=new List<ListViewItem>();int count=0,updates=0,otherCount=0,otherUpdates=0;string drive="Choose a Pocket card";
   await Task.Run(()=>{
    bool ready=!preview&&LibraryDrive.Ready(target);if(ready)scannedCard=CommunityPresentation.ArtChange.Identity(target);
    if(ready){var d=new DriveInfo(Path.GetPathRoot(target));drive=String.Format("{0}   {1:N1} GiB free of {2:N1}",target,d.AvailableFreeSpace/1073741824d,d.TotalSize/1073741824d);}
    var ids=new HashSet<string>(StringComparer.OrdinalIgnoreCase);
    foreach(var c in snapshot.Entries().OrderByDescending(ReleaseDate).ThenBy(k=>k.title)){
     if(!mine&&c.IsPreview())continue;
     var found=ready?InstalledVersions.Read(c,target):new InstalledCore();
     if(found.installed){count++;if(found.update)updates++;foreach(var id in c.core_ids??new string[0])ids.Add(id);}
     if(mine&&!found.installed)continue;
     var date=ReleaseDate(c);
     rows.Add(new ListViewItem(new[]{c.title,found.installed?found.version??"Unknown":"-",c.version+(found.update?"  *":""),c.games.Length.ToString(),date==DateTime.MinValue?"Unknown":date.ToString("yyyy-MM-dd")}){Tag=c});
    }
    if(ready&&mine){
     var community=LibraryService.Cached().Where(k=>k!=null&&!String.IsNullOrEmpty(k.identifier)&&!LibraryService.IsBazset(k)).GroupBy(k=>k.identifier,StringComparer.OrdinalIgnoreCase).ToDictionary(k=>k.Key,k=>k.OrderByDescending(x=>x.release_date??"").First(),StringComparer.OrdinalIgnoreCase);string cores=Path.Combine(target,"Cores");
     if(Directory.Exists(cores))foreach(string dir in Directory.GetDirectories(cores)){
      string id=Path.GetFileName(dir);if(ids.Contains(id)||!File.Exists(Path.Combine(dir,"core.json")))continue;
      string title=id,version="Unknown";LibraryCore known;community.TryGetValue(id,out known);if(known!=null)title=known.Title;
      try{var meta=InstalledVersions.Metadata(Path.Combine(dir,"core.json"));string n=InstalledVersions.Field(meta,"name");if(known==null&&n!="")title=n;version=InstalledVersions.Field(meta,"version");}catch{version="Unreadable";}
      otherCount++;string available=known==null?"Manual / unknown":known.version;bool update=known!=null&&InstalledVersions.Compare(version,known.version,"",known.release_date)<0;if(update){otherUpdates++;available+="  *";}rows.Add(new ListViewItem(new[]{title,version,available,"-",known==null?"-":known.release_date??"-"}){Tag=known});
     }
    }
   });
   if(IsDisposed||stamp!=generation||grid.IsDisposed)return;
   summary.Text=drive+"     /     "+count+" BAZSET installed"+(mine?" + "+otherCount+" other cores":"")+"     /     "+(updates+otherUpdates)+" updates     /     "+(settings.offline?"Offline":"Online mode");
   grid.BeginUpdate();grid.Items.AddRange(rows.ToArray());grid.EndUpdate();
  }catch(Exception ex){if(!summary.IsDisposed)summary.Text="Card scan failed. Reconnect and scan again. "+ex.Message;}
 }
}

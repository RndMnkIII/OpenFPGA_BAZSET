using System;
using System.IO;
using System.Linq;
using System.Drawing;
using System.Windows.Forms;
using System.Threading;
using System.Threading.Tasks;
using System.Collections.Generic;
using System.Web.Script.Serialization;
using System.IO.Compression;
public static class LocalAgreement {
 const string Version="PUBLIC-LOCAL-1";
 static string PathName{get{return Path.Combine(Manager.Data,"local-rom-agreement.json");}}
 public sealed class Receipt{public string version,name,acceptedUtc;}
 public static bool Accepted(){try{var r=new JavaScriptSerializer().Deserialize<Receipt>(File.ReadAllText(PathName));DateTime when;return r.version==Version&&!String.IsNullOrWhiteSpace(r.name)&&DateTime.TryParse(r.acceptedUtc,out when);}catch{return false;}}
 public static void Require(){if(!Accepted())throw new InvalidOperationException("Accept the local ROM ownership and authorization agreement before converting game files.");}
 public static bool Show(IWin32Window owner){
  if(Accepted())return true;
  using(var f=new Form{Text="BAZSET | Local ROM agreement",StartPosition=FormStartPosition.CenterParent,ClientSize=new Size(590,315),FormBorderStyle=FormBorderStyle.FixedDialog,MaximizeBox=false,MinimizeBox=false,BackColor=ArcadeTheme.Bg,ForeColor=ArcadeTheme.Ink,Font=ArcadeTheme.Body(10)}){
   var label=ArcadeTheme.Label("Your ROMs. Your responsibility.",ArcadeTheme.Cyan,ArcadeTheme.Body(18,FontStyle.Bold));label.SetBounds(20,14,550,42);
   var terms=ArcadeTheme.Label("This edition converts only files you provide. No game ROM downloads or third-party core library are included. By signing, you confirm that you own or have lawful authorization to possess and reproduce every game file you convert, and will not distribute unauthorized copies. The agreement is stored on this computer only.",ArcadeTheme.Ink,ArcadeTheme.Body(10));terms.SetBounds(20,66,550,105);
   var check=new CheckBox{Text="I have read and agree to these terms.",AutoSize=true,Location=new Point(20,180),ForeColor=ArcadeTheme.Ink};
   var name=new TextBox{Bounds=new Rectangle(20,215,340,26)};var prompt=ArcadeTheme.Label("Type your name to sign",ArcadeTheme.Muted,ArcadeTheme.Body(8));prompt.SetBounds(20,241,340,20);
   var accept=ArcadeTheme.Button("Agree and continue",true);accept.Location=new Point(20,270);accept.Enabled=false;
   var decline=ArcadeTheme.Button("Decline");decline.Location=new Point(250,270);decline.DialogResult=DialogResult.Cancel;
   Action update=()=>accept.Enabled=check.Checked&&name.Text.Trim().Length>=2;name.TextChanged+=(s,e)=>update();check.CheckedChanged+=(s,e)=>update();
   accept.Click+=(s,e)=>{Directory.CreateDirectory(Manager.Data);File.WriteAllText(PathName,new JavaScriptSerializer().Serialize(new Receipt{version=Version,name=name.Text.Trim(),acceptedUtc=DateTime.UtcNow.ToString("o")}));f.DialogResult=DialogResult.OK;};
   f.Controls.AddRange(new Control[]{label,terms,check,name,prompt,accept,decline});f.CancelButton=decline;
   return f.ShowDialog(owner)==DialogResult.OK&&Accepted();
  }
 }
}
public sealed class PublicSettings {
 public string sd="",rom="",packages="",sort="Title A-Z";public bool offline,experimental;public string[] selected;
 public static PublicSettings Load(){try{return new JavaScriptSerializer().Deserialize<PublicSettings>(File.ReadAllText(Path.Combine(Manager.Data,"settings.json")));}catch{return new PublicSettings();}}
 public void Save(){Directory.CreateDirectory(Manager.Data);File.WriteAllText(Path.Combine(Manager.Data,"settings.json"),new JavaScriptSerializer().Serialize(this));}
}
public sealed class PublicWindow:Form{
 Catalog cat;PublicSettings cfg;HashSet<string> picked;CancellationTokenSource cancel;bool busy,closing,building,refreshing,reflowing;readonly System.Windows.Forms.Timer catalogueTimer=new System.Windows.Forms.Timer{Interval=300000};int page;
 readonly TextBox sd=new TextBox(),rom=new TextBox(),search=new TextBox(),log=new TextBox();
 readonly FlowLayoutPanel tiles=new FlowLayoutPanel{Dock=DockStyle.Fill,AutoScroll=true,WrapContents=true};
 readonly Panel content=new Panel{Dock=DockStyle.Fill},top=new Panel{Dock=DockStyle.Top,Height=110},rail=new Panel{Dock=DockStyle.Left,Width=190};
 readonly Label title=ArcadeTheme.Label("",ArcadeTheme.Ink,ArcadeTheme.Body(19,FontStyle.Bold)),status=ArcadeTheme.Label("",ArcadeTheme.Muted,ArcadeTheme.Body(9)),count=ArcadeTheme.Label("",ArcadeTheme.Cyan,ArcadeTheme.Body(10,FontStyle.Bold));
 ManagerRelease offered;readonly Button updateApp=ArcadeTheme.Button("Update manager",true);readonly ProgressBar progress=new ProgressBar{Height=18};readonly Button install=ArcadeTheme.Button("Install / update selected",true),stop=ArcadeTheme.Button("Stop safely"),more=ArcadeTheme.Button("More");
 readonly ComboBox sort=new ComboBox{DropDownStyle=ComboBoxStyle.DropDownList,Width=145};
 public PublicWindow(Catalog c){cat=c;cfg=PublicSettings.Load();picked=new HashSet<string>(cfg.selected??cat.cores.Select(x=>x.id).ToArray(),StringComparer.OrdinalIgnoreCase);
  Text="BAZSET Pocket Manager v"+System.Reflection.Assembly.GetExecutingAssembly().GetName().Version.ToString();Icon=System.Drawing.Icon.ExtractAssociatedIcon(Application.ExecutablePath);MinimumSize=new Size(920,660);ClientSize=new Size(1210,790);StartPosition=FormStartPosition.CenterScreen;BackColor=ArcadeTheme.Bg;ForeColor=ArcadeTheme.Ink;Font=ArcadeTheme.Body();
  rail.BackColor=ArcadeTheme.Card;var brand=ArcadeTheme.Label("BAZSET / POCKET",ArcadeTheme.Gold,ArcadeTheme.Body(12,FontStyle.Bold));brand.SetBounds(12,8,175,44);rail.Controls.Add(brand);
  string[] names={"BAZSET Collection","Marquee Gallery","My Pocket","MRA Import","Settings"};
  string[] icons={"goblin","arcade","pocket","import","settings"};
  int[] pages={0,1,2,-1,3};
  for(int i=0;i<names.Length;i++){int n=pages[i];var nav=(ArcadeButton)ArcadeTheme.Button(names[i]);nav.NavIcon=ArcadeTheme.Image("nav/"+icons[i]+".png");nav.AutoSize=false;nav.SetBounds(10,62+i*45,170,37);nav.Click+=(sender,args)=>{if(n>=0){Navigate(n);return;}if(busy)return;using(var importer=new MraImportWindow(cat,rom.Text))importer.ShowDialog(this);};rail.Controls.Add(nav);}
  var header=ArcadeTheme.Label("POCKET MANAGER",ArcadeTheme.Gold,ArcadeTheme.Font("Russo",23));header.Name="managerHeader";header.AutoEllipsis=false;top.Controls.Add(header);
  var titleFonts=new[]{header.Font,ArcadeTheme.Font("Russo",20),ArcadeTheme.Font("Russo",17),ArcadeTheme.Font("Russo",15)};
  Disposed+=(s,e)=>{foreach(var f in titleFonts)f.Dispose();};
  updateApp.Name="managerUpdateButton";updateApp.AutoSize=false;updateApp.Visible=false;top.Controls.Add(updateApp);updateApp.Click+=async(o,e)=>await UpdateApplication();
  count.Name="managerPackageCount";count.Anchor=AnchorStyles.Top|AnchorStyles.Left;count.TextAlign=ContentAlignment.MiddleRight;top.Controls.Add(count);
  Action layoutHeader=()=>{int w=top.ClientSize.Width;int headerWidth=Math.Max(100,Math.Min(410,w-390));header.SetBounds(15,0,headerWidth,42);
   foreach(var f in titleFonts){header.Font=f;if(TextRenderer.MeasureText(header.Text,f).Width<=headerWidth)break;}
   updateApp.SetBounds(header.Right+10,7,158,30);count.SetBounds(updateApp.Right+12,0,Math.Max(0,w-updateApp.Right-24),42);
  };
  var a=ArcadeTheme.Label("Pocket SD card",ArcadeTheme.Cyan,ArcadeTheme.Body(9));var bLabel=ArcadeTheme.Label("Your local MAME ROM ZIP folder",ArcadeTheme.Cyan,ArcadeTheme.Body(9));var bs=ArcadeTheme.Button("Browse");var br=ArcadeTheme.Button("Browse");sd.Text=cfg.sd;rom.Text=cfg.rom;
  bs.Click+=(s,e)=>{if(busy)return;string p=CardDrive.Choose(this,sd.Text);if(p!=null){sd.Text=p;Save();Render();}};br.Click+=(s,e)=>{if(busy)return;using(var d=new FolderBrowserDialog{Description="Select your own local ROM ZIP directory",SelectedPath=rom.Text})if(d.ShowDialog(this)==DialogResult.OK){rom.Text=d.SelectedPath;Save();}};
  top.Controls.AddRange(new Control[]{a,bLabel,sd,rom,bs,br});top.Resize+=(s,e)=>{int w=top.Width;int half=(w-42)/2;layoutHeader();a.SetBounds(16,43,half,20);sd.SetBounds(16,65,half-92,27);bs.SetBounds(16+half-88,64,80,29);bLabel.SetBounds(26+half,43,half,20);rom.SetBounds(26+half,65,half-92,27);br.SetBounds(26+half+half-88,64,80,29);};
  sd.TextChanged+=(s,e)=>{if(!building&&!busy)Save();};rom.TextChanged+=(s,e)=>{if(!building&&!busy)Save();};sort.Items.AddRange(new[]{"Title A-Z","Newest first","Oldest first"});sort.SelectedItem=cfg.sort;if(sort.SelectedIndex<0)sort.SelectedIndex=0;sort.SelectedIndexChanged+=(s,e)=>{if(!building){cfg.sort=sort.Text;Save();Render();}};
  tiles.SizeChanged+=(s,e)=>ReflowTiles();
  search.TextChanged+=(s,e)=>{if(!building)Render();};log.Multiline=true;log.ReadOnly=true;log.ScrollBars=ScrollBars.Vertical;log.BackColor=ArcadeTheme.Panel;log.ForeColor=ArcadeTheme.Ink;log.Dock=DockStyle.Fill;log.Font=new Font("Consolas",9);install.Click+=async(s,e)=>await Work(false);stop.Click+=(s,e)=>{if(cancel!=null)cancel.Cancel();};stop.Enabled=false;
  Controls.Add(content);Controls.Add(top);Controls.Add(rail);layoutHeader();FormClosing+=(s,e)=>{if(busy){e.Cancel=true;closing=true;cancel.Cancel();status.Text="Stopping safely...";}else{catalogueTimer.Stop();catalogueTimer.Dispose();Save();}};Navigate(0);catalogueTimer.Tick+=async(s,e)=>await RefreshCatalog();catalogueTimer.Start();Shown+=async(s,e)=>await RefreshCatalog();
 }
 void Save(){cfg.sd=sd.Text;cfg.rom=rom.Text;cfg.selected=picked.ToArray();cfg.Save();}
 void Add(string line){if(IsDisposed)return;if(InvokeRequired){try{BeginInvoke(new Action<string>(Add),line);}catch{}return;}log.AppendText(DateTime.Now.ToString("HH:mm:ss")+" "+line+Environment.NewLine);status.Text=line;if(log.TextLength>500000)log.Text=log.Text.Substring(log.TextLength-350000);}
 bool HasEligibleSelection(){return cat.Entries().Any(c=>picked.Contains(c.id)&&(!c.IsPreview()||cfg.experimental));}
 void ReflowTiles(){if(reflowing||tiles.Width<=0)return;reflowing=true;try{tiles.AutoScroll=false;tiles.AutoScrollMinSize=Size.Empty;ResizeDevelopmentHeading();tiles.PerformLayout();tiles.AutoScroll=true;tiles.PerformLayout();}finally{reflowing=false;}}
 void ResizeDevelopmentHeading(){var heading=tiles.Controls.OfType<Label>().FirstOrDefault(x=>x.Name=="developmentHeading");if(heading==null)return;int width=Math.Max(100,tiles.ClientSize.Width-SystemInformation.VerticalScrollBarWidth-24);if(heading.Width!=width)heading.Width=width;}
 void Navigate(int n){page=n;Render();}
 void ClearPage(){foreach(var keep in new Control[]{tiles,log,search,sort,status,progress,stop,install})if(keep.Parent!=null)keep.Parent.Controls.Remove(keep);foreach(Control x in content.Controls.Cast<Control>().ToArray()){content.Controls.Remove(x);if(x==tiles)continue;if(x==log)continue;x.Dispose();}foreach(Control x in tiles.Controls.Cast<Control>().ToArray()){if(x is Panel)foreach(var pb in x.Controls.OfType<PictureBox>())if(pb.Image!=null)pb.Image.Dispose();x.Dispose();}tiles.Controls.Clear();}
 Button ActionButton(string t,Action a,bool primary=false){var b=ArcadeTheme.Button(t,primary);b.Click+=(s,e)=>a();return b;}
 void Render(){if(IsDisposed)return;building=true;try{ClearPage();sd.ReadOnly=rom.ReadOnly=busy;count.Text=cat.cores.Length+" core packages | "+cat.cores.Sum(c=>c.games.Length)+" game sets";
  var body=new TableLayoutPanel{Dock=DockStyle.Fill,RowCount=3,ColumnCount=1,Padding=new Padding(14,4,14,10)};body.RowStyles.Add(new RowStyle(SizeType.Absolute,76));body.RowStyles.Add(new RowStyle(SizeType.Percent,100));body.RowStyles.Add(new RowStyle(SizeType.Absolute,72));content.Controls.Add(body);
  var head=new FlowLayoutPanel{Dock=DockStyle.Fill,WrapContents=true};var pageTitle=ArcadeTheme.Label(new[]{"Arcade collection","Marquee gallery","Installed cores","Settings"}[page],ArcadeTheme.Ink,ArcadeTheme.Body(18,FontStyle.Bold));pageTitle.Size=new Size(250,34);head.Controls.Add(pageTitle);
  if(page==0){search.Width=180;head.Controls.Add(search);head.Controls.Add(sort);if(page==0){head.Controls.Add(ActionButton("Select all",()=>{foreach(var c in cat.cores)picked.Add(c.id);Save();Render();}));head.Controls.Add(ActionButton("Clear",()=>{picked.Clear();Save();Render();}));}}
  body.Controls.Add(head,0,0);
  if(page==1){body.Controls.Add(new UniversalMarqueeView(cat,sd.Text,cfg.packages,cfg.offline,()=>!busy,Add,e=>{if(e.bazset!=null){picked.Remove(e.bazset.id);Save();}}),0,1);}else if(page==2){body.Controls.Add(new InstalledInventoryView(cat,sd.Text,()=>!busy,Add),0,1);}else if(page==0){body.Controls.Add(tiles,0,1);Func<Core,bool> matches=c=>c.title.IndexOf(search.Text,StringComparison.OrdinalIgnoreCase)>=0||(c.games??new Game[0]).Any(g=>g.title.IndexOf(search.Text,StringComparison.OrdinalIgnoreCase)>=0);
   Func<IEnumerable<Core>,IEnumerable<Core>> ordered=items=>sort.SelectedIndex==1?items.OrderByDescending(x=>x.first_release_at??x.release_date).ThenBy(x=>x.title,StringComparer.OrdinalIgnoreCase):sort.SelectedIndex==2?items.OrderBy(x=>x.first_release_at??x.release_date).ThenBy(x=>x.title,StringComparer.OrdinalIgnoreCase):items.OrderBy(x=>x.title,StringComparer.OrdinalIgnoreCase);
   foreach(var c in ordered(cat.cores.Where(matches)))Tile(c,false);
   var previews=ordered((cat.previews??new Core[0]).Concat(cat.development??new Core[0]).Where(matches)).ToArray();
   if(previews.Length>0){if(tiles.Controls.Count>0)tiles.SetFlowBreak(tiles.Controls[tiles.Controls.Count-1],true);var heading=ArcadeTheme.Label("In development & experimental",ArcadeTheme.Gold,ArcadeTheme.Body(13,FontStyle.Bold));heading.Name="developmentHeading";heading.Size=new Size(Math.Max(100,tiles.ClientSize.Width-SystemInformation.VerticalScrollBarWidth-24),34);heading.Margin=new Padding(5,16,5,4);tiles.Controls.Add(heading);tiles.SetFlowBreak(heading,true);ResizeDevelopmentHeading();foreach(var c in previews)Tile(c,false,String.IsNullOrEmpty(c.url)||!cfg.experimental);}

  }else {var flow=new FlowLayoutPanel{Dock=DockStyle.Fill,FlowDirection=FlowDirection.TopDown,WrapContents=false};var offline=new CheckBox{Text="Work fully offline (use cached or local official core ZIPs)",Checked=cfg.offline,AutoSize=true};offline.CheckedChanged+=(s,e)=>{cfg.offline=offline.Checked;Save();};var experimental=new CheckBox{Text="Allow experimental BAZSET package downloads",Checked=cfg.experimental,AutoSize=true};experimental.CheckedChanged+=(s,e)=>{cfg.experimental=experimental.Checked;Save();};flow.Controls.Add(offline);flow.Controls.Add(experimental);flow.Controls.Add(ActionButton("Choose local official package folder",()=>{using(var f=new FolderBrowserDialog{SelectedPath=cfg.packages})if(f.ShowDialog(this)==DialogResult.OK){cfg.packages=f.SelectedPath;Save();}}));flow.Controls.Add(ActionButton("Refresh catalogue",async()=>await RefreshCatalog()));flow.Controls.Add(ActionButton("Prepare SD folders",()=>{if(busy)return;string ss=sd.Text;if(PocketCardSetup.PrepareWithDialog(this,ref ss,Add))sd.Text=ss;Save();}));flow.Controls.Add(ActionButton("Check SD filesystem",()=>{if(!busy)CardMaintenance.ShowCheck(this,sd.Text,Add);}));flow.Controls.Add(ActionButton("Safely eject SD",()=>{if(!busy)CardMaintenance.ShowEject(this,sd.Text,Add);}));flow.Controls.Add(ActionButton("Review ROM agreement",()=>LocalAgreement.Show(this)));flow.Controls.Add(ActionButton("Open activity logs",()=>{var dir=Path.Combine(Manager.Data,"logs");Directory.CreateDirectory(dir);System.Diagnostics.Process.Start("explorer.exe",dir);}));body.Controls.Add(flow,0,1);}
  var footer=new FlowLayoutPanel{Dock=DockStyle.Fill,WrapContents=true};status.Size=new Size(530,28);footer.Controls.Add(status);progress.Width=200;footer.Controls.Add(progress);progress.Visible=busy;footer.Controls.Add(stop);if(page==0)footer.Controls.Add(install);install.Enabled=!busy&&HasEligibleSelection();stop.Enabled=busy;
  if(page==0)footer.Controls.Add(ActionButton("Verify",async()=>await Work(true)));body.Controls.Add(footer,0,2);
 }finally{building=false;}}
 bool Installed(Core c){try{return c.core_ids.Any(id=>File.Exists(Manager.Safe(sd.Text,"Cores/"+id+"/core.json")));}catch{return false;}}
 string ArtPath(Core c){return Manager.Safe(sd.Text,"Platforms/_images/"+c.platform_ids[0]+".bin");}
 Bitmap CurrentArt(Core c){try{using(var im=PocketArtwork.Decode(ArtPath(c)))return im==null?null:new Bitmap(im);}catch{return null;}}
 void Tile(Core c,bool gallery,bool informationOnly=false){int w=gallery?178:228;var panel=new Panel{Size=new Size(w,gallery?105:166),BackColor=ArcadeTheme.Card,Margin=new Padding(5)};
  var img=new PictureBox{Bounds=new Rectangle(4,4,w-8,(int)Math.Round((w-8)*165.0/521)),BackColor=ArcadeTheme.Card,SizeMode=PictureBoxSizeMode.StretchImage,Cursor=Cursors.Hand};var native=(Bitmap)null;var official=ArcadeTheme.CardArt(c);img.Image=official==null?null:new Bitmap(official);panel.Controls.Add(img);
  var name=ArcadeTheme.Label(c.title,ArcadeTheme.Ink,ArcadeTheme.Body(9,FontStyle.Bold));name.SetBounds(5,gallery?68:82,w-10,24);panel.Controls.Add(name);
  var state=ArcadeTheme.Label(informationOnly?(String.IsNullOrEmpty(c.url)?"In development - no download":"Experimental - allow downloads in Settings"):gallery?(native==null?"No marquee":"Marquee present"):c.IsPreview()?"Experimental - "+InstalledVersions.Read(c,sd.Text).caption:InstalledVersions.Read(c,sd.Text).caption, c.IsPreview()?ArcadeTheme.Gold:native!=null?ArcadeTheme.Good:ArcadeTheme.Muted,ArcadeTheme.Body(8));state.SetBounds(5,gallery?88:105,w-10,17);panel.Controls.Add(state);
  if(informationOnly){var details=ActionButton("Details",()=>MessageBox.Show(this,(c.description??c.title)+"\r\n\r\n"+(String.IsNullOrEmpty(c.url)?"In development - no public download.":"Experimental package - allow experimental downloads in Settings."),c.title,MessageBoxButtons.OK,MessageBoxIcon.Information));details.AutoSize=false;details.SetBounds(w-91,123,86,30);panel.Controls.Add(details);}else if(gallery){Action choose=()=>OpenArt(c);img.Click+=(s,e)=>choose();name.Click+=(s,e)=>choose();panel.Click+=(s,e)=>choose();}
  else{var check=new CheckBox{Text="Selected",Checked=picked.Contains(c.id),AutoSize=true,Bounds=new Rectangle(5,130,110,25),ForeColor=ArcadeTheme.Cyan};check.CheckedChanged+=(s,e)=>{if(check.Checked)picked.Add(c.id);else picked.Remove(c.id);Save();install.Enabled=!busy&&HasEligibleSelection();};panel.Controls.Add(check);var info=ActionButton(page==2?"Manage":"Details",()=>OpenArt(c));info.AutoSize=false;info.SetBounds(w-91,123,86,30);panel.Controls.Add(info);}
  tiles.Controls.Add(panel);
 }
 async Task Work(bool verify){if(busy)return;if(!verify&&!LocalAgreement.Show(this))return;try{CardValidation.ValidateSD(sd.Text,false);if(!verify&&!Directory.Exists(rom.Text))throw new IOException("Choose a local folder containing your own ROM ZIPs.");}catch(Exception e){Add(e.Message);return;}
  var chosen=cat.Entries().Where(x=>picked.Contains(x.id)&&(!x.IsPreview()||cfg.experimental)).ToArray();if(chosen.Length==0)return;string card=sd.Text,local=rom.Text;var target=CardGuard.Pin(card,false,null);busy=true;cancel=new CancellationTokenSource();var token=cancel.Token;Manager.NetworkDisabled=cfg.offline;progress.Style=ProgressBarStyle.Continuous;progress.Maximum=chosen.Length;progress.Value=0;Render();
  try{var r=await Task.Run(()=>Manager.WithCancellation(token,()=>Manager.Execute(cat,chosen,card,local,cfg.packages,verify,false,Add,()=>token.IsCancellationRequested,false,cfg.offline,null,(i,state)=>{if(state!="Active")try{BeginInvoke(new Action(()=>{progress.Value=Math.Min(progress.Maximum,i+1);status.Text=(i+1)+" / "+chosen.Length+" cores | "+state;}));}catch{}},target)));
    if(!verify&&!token.IsCancellationRequested){await Task.Run(()=>PocketArtwork.Sync(cat,chosen,card,true,false,Add,()=>token.IsCancellationRequested,cfg.offline,cfg.packages,target));}
    Add("Finished: "+r.games+" verified games | "+r.missing+" missing or incompatible | "+r.errors+" errors");
  }catch(Exception e){Add(e.Message);}finally{busy=false;cancel.Dispose();cancel=null;progress.Style=ProgressBarStyle.Blocks;Directory.CreateDirectory(Path.Combine(Manager.Data,"logs"));File.WriteAllText(Path.Combine(Manager.Data,"logs",DateTime.Now.ToString("yyyyMMdd-HHmmss")+".txt"),log.Text);if(closing)Close();else Render();}
 }
 async Task RefreshCatalog(){if(busy||cfg.offline||refreshing)return;refreshing=true;try{Manager.NetworkDisabled=false;var next=await Task.Run(()=>Manager.Refresh());if(IsDisposed||closing)return;bool changed=next.generated_at!=cat.generated_at;int arts=await Task.Run(()=>CatalogueArtwork.Fetch(next,Add));if(changed||arts>0){cat=next;Add("Catalogue refreshed.");if(!busy&&page==0)Render();else count.Text=cat.cores.Length+" core packages | "+cat.cores.Sum(c=>c.games.Length)+" game sets";}}catch(Exception e){if(!IsDisposed)Add("Using bundled catalogue: "+e.Message);}finally{refreshing=false;}if(!busy&&!cfg.offline&&!IsDisposed)try{offered=await Task.Run(()=>ManagerUpdate.Check());if(!IsDisposed){updateApp.Visible=offered!=null;updateApp.Text=offered==null?"Update manager":"Update "+offered.version;}}catch{}}
 async Task UpdateApplication(){if(busy||cfg.offline||offered==null)return;if(MessageBox.Show(this,"Install the verified update in this same folder?","Pocket Manager update",MessageBoxButtons.YesNo,MessageBoxIcon.Question)!=DialogResult.Yes)return;try{var release=offered;updateApp.Enabled=false;var payload=await Task.Run(()=>ManagerUpdate.Install(release));PortableUpdate.Begin(payload);Close();}catch(Exception ex){Add("Update failed: "+ex.Message);updateApp.Enabled=true;}}
 void OpenArt(Core c){try{var e=PlatformMarquees.ForCore(cat,c,sd.Text);uint? serial=null;if(e.editable)serial=CardGuard.Pin(sd.Text,false,null);using(var f=new MarqueePicker(e,sd.Text,cfg.packages,cfg.offline,serial,()=>!busy,Add)){f.ShowDialog(this);if(f.Deleted){picked.Remove(c.id);Save();}}Render();}catch(Exception ex){Add(ex.Message);}}
}

static class Program{
 [STAThread] static int Main(string[] args){try{if(args.Length==2&&args[0]=="--apply-update")return PortableUpdate.Apply(args[1]);if(args.Length==5&&args[0]=="--chkdsk")return CardMaintenance.RunElevatedCheck(args[1],args[2],args[3],args[4]);Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);using(var w=new PublicWindow(Manager.Startup(Path.Combine(Manager.Home,"catalogue.json")))){if(args.Length==2&&args[0]=="--post-update")w.Shown+=(s,e)=>PortableUpdate.ConfirmStartup(args[1]);PortableUpdate.SweepLater();Application.Run(w);}return 0;}catch(Exception e){MessageBox.Show(e.Message,"BAZSET Pocket Manager");return 1;}}
}


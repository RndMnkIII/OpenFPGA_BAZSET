using System;
using System.IO;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Linq;
using System.Collections;
using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
using System.Web.Script.Serialization;

public sealed class CommunityGalleryWindow:Form {
 internal enum ArtState { Missing, Present, Invalid, NotInstalled, NoCard, Generic }
 internal sealed class Entry {
  public LibraryCore core; public bool installed; public ArtState state; public string path; public string displayTitle; public Bitmap thumb; public int revision;public long used;
  public string Title{get{return String.IsNullOrWhiteSpace(displayTitle)?CommunityPresentation.Title(core):displayTitle;}}
 }
 sealed class Inventory {public Entry[] rows;public bool ready;}
 sealed class Grid:Control {
  readonly VScrollBar scroll=new VScrollBar();readonly Font titleFont=ArcadeTheme.Body(8.5f,FontStyle.Bold),stateFont=ArcadeTheme.Body(7.5f,FontStyle.Bold);
  Entry[] rows=new Entry[0];Entry selected;int tileWidth=164,tileHeight=89;const int Gap=6;public event Action<Entry> Chosen;public event Action ViewChanged;
  public Grid(){SetStyle(ControlStyles.UserPaint|ControlStyles.OptimizedDoubleBuffer|ControlStyles.AllPaintingInWmPaint|ControlStyles.ResizeRedraw|ControlStyles.Selectable,true);TabStop=true;Cursor=Cursors.Hand;BackColor=ArcadeTheme.Bg;scroll.Dock=DockStyle.Right;Controls.Add(scroll);scroll.ValueChanged+=(s,e)=>{Invalidate();Changed();};Resize+=(s,e)=>Arrange();AccessibleName="Pocket marquee grid";}
  public int Columns{get{return Math.Max(1,(ClientSize.Width-scroll.Width-Gap)/(tileWidth+Gap));}}
  public int VisibleCapacity{get{return Columns*Math.Max(1,ClientSize.Height/(tileHeight+Gap));}}
  int Pitch{get{return tileHeight+Gap;}}
  int Offset{get{return scroll.Value;}}
  void Changed(){if(ViewChanged!=null)ViewChanged();}
  void Arrange(){int max=Math.Max(0,((rows.Length+Columns-1)/Columns)*Pitch+Gap-ClientSize.Height);scroll.Minimum=0;scroll.LargeChange=Math.Max(1,ClientSize.Height);scroll.SmallChange=Pitch;scroll.Maximum=max+scroll.LargeChange-1;scroll.Enabled=max>0;if(scroll.Value>max)scroll.Value=max;Invalidate();Changed();}
  public Entry[] VisibleEntries(){int first=Math.Max(0,Offset/Pitch*Columns),last=Math.Min(rows.Length,((Offset+ClientSize.Height)/Pitch+2)*Columns);return rows.Skip(first).Take(Math.Max(0,last-first)).ToArray();}
  public void SetRows(Entry[] next,Entry keep,bool retain=false){rows=next;selected=rows.Contains(keep)?keep:null;if(!retain)scroll.Value=0;Arrange();}
  public void SetDensity(bool compact){tileWidth=compact?164:204;tileHeight=compact?89:108;Arrange();}
  public void SelectEntry(Entry e,bool reveal){Highlight(e,reveal);if(Chosen!=null)Chosen(e);}
  public void Highlight(Entry e,bool reveal){selected=e;int index=Array.IndexOf(rows,e);if(reveal&&index>=0){int y=(index/Columns)*Pitch;if(y<Offset||y+Pitch>Offset+ClientSize.Height)scroll.Value=Math.Max(0,Math.Min(scroll.Maximum-scroll.LargeChange+1,y));}Invalidate();}
  protected override void OnPaint(PaintEventArgs e){var g=e.Graphics;g.Clear(ArcadeTheme.Bg);g.InterpolationMode=InterpolationMode.HighQualityBilinear;g.TextRenderingHint=System.Drawing.Text.TextRenderingHint.ClearTypeGridFit;
   if(rows.Length==0){ArcadeTheme.Text(g,"No matching titles",titleFont,ArcadeTheme.Muted,new RectangleF(10,10,ClientSize.Width-40,35),StringAlignment.Center);return;}
   int cols=Columns,first=Math.Max(0,Offset/Pitch*cols),last=Math.Min(rows.Length,((Offset+ClientSize.Height)/Pitch+2)*cols);
   for(int i=first;i<last;i++){var x=rows[i];int left=Gap+(i%cols)*(tileWidth+Gap),top=Gap+i/cols*Pitch-Offset;var rect=new Rectangle(left,top,tileWidth,tileHeight);
    bool active=x==selected;Color state=x.state==ArtState.Present?ArcadeTheme.Good:x.state==ArtState.Missing||x.state==ArtState.Invalid||x.state==ArtState.Generic?ArcadeTheme.Gold:ArcadeTheme.Muted;
    using(var brush=new SolidBrush(active?Color.FromArgb(29,57,64):ArcadeTheme.Card))g.FillRectangle(brush,rect);
    using(var pen=new Pen(active?ArcadeTheme.Cyan:x.state==ArtState.Missing||x.state==ArtState.Invalid||x.state==ArtState.Generic?Color.FromArgb(135,105,43):ArcadeTheme.Border,active?2:1))g.DrawRectangle(pen,rect);
    int imgH=tileHeight-37;var frame=new Rectangle(left+4,top+4,tileWidth-8,imgH);g.FillRectangle(Brushes.Black,frame);
    if(x.thumb!=null){float scale=Math.Min(frame.Width/(float)x.thumb.Width,frame.Height/(float)x.thumb.Height);int w=(int)(x.thumb.Width*scale),h=(int)(x.thumb.Height*scale);g.DrawImage(x.thumb,new Rectangle(frame.X+(frame.Width-w)/2,frame.Y+(frame.Height-h)/2,w,h));}
    else{string label=x.state==ArtState.Present||x.state==ArtState.Generic?"Loading...":x.state==ArtState.Missing?"NO MARQUEE":x.state==ArtState.Invalid?"INVALID ART":x.state==ArtState.NoCard?"NO SD CARD":"NOT INSTALLED";ArcadeTheme.Text(g,label,stateFont,state,frame,StringAlignment.Center);}
    ArcadeTheme.Text(g,x.Title,titleFont,ArcadeTheme.Ink,new RectangleF(left+5,top+imgH+4,tileWidth-10,19));
    string note=x.state==ArtState.Present?"HAS ART":x.state==ArtState.Generic?"GENERIC PLACEHOLDER":x.state==ArtState.Missing?"MISSING ART":x.state==ArtState.Invalid?"INVALID ART":x.state==ArtState.NoCard?"CONNECT SD":"NOT INSTALLED";
    using(var brush=new SolidBrush(state))g.FillEllipse(brush,left+6,top+tileHeight-11,6,6);
    ArcadeTheme.Text(g,note,stateFont,state,new RectangleF(left+16,top+tileHeight-15,tileWidth-21,14));
   }
  }
  protected override void OnMouseDown(MouseEventArgs e){base.OnMouseDown(e);if(e.Button!=MouseButtons.Left)return;Focus();int x=e.X-Gap,y=e.Y+Offset-Gap;if(x<0||y<0)return;int col=x/(tileWidth+Gap),row=y/Pitch;if(col>=Columns||x%(tileWidth+Gap)>=tileWidth||y%Pitch>=tileHeight)return;int i=row*Columns+col;if(i>=0&&i<rows.Length)SelectEntry(rows[i],false);}
  protected override void OnMouseWheel(MouseEventArgs e){int max=Math.Max(0,scroll.Maximum-scroll.LargeChange+1);scroll.Value=Math.Max(0,Math.Min(max,scroll.Value-Math.Sign(e.Delta)*Pitch*3));base.OnMouseWheel(e);}
  protected override bool IsInputKey(Keys k){var key=k&Keys.KeyCode;return key==Keys.Left||key==Keys.Right||key==Keys.Up||key==Keys.Down||key==Keys.PageDown||key==Keys.PageUp||key==Keys.Enter||key==Keys.Space||base.IsInputKey(k);}
  protected override void OnKeyDown(KeyEventArgs e){int i=Array.IndexOf(rows,selected);if(rows.Length==0)return;if(i<0)i=0;switch(e.KeyCode){case Keys.Enter:case Keys.Space:e.Handled=true;e.SuppressKeyPress=true;SelectEntry(rows[i],true);return;case Keys.Left:i--;break;case Keys.Right:i++;break;case Keys.Up:i-=Columns;break;case Keys.Down:i+=Columns;break;case Keys.PageUp:i-=VisibleCapacity;break;case Keys.PageDown:i+=VisibleCapacity;break;default:base.OnKeyDown(e);return;}e.Handled=true;Highlight(rows[Math.Max(0,Math.Min(rows.Length-1,i))],true);}
  protected override void Dispose(bool disposing){if(disposing){titleFont.Dispose();stateFont.Dispose();}base.Dispose(disposing);}
 }
 sealed class Choice {public CommunityArtOption option;public Panel panel;public PictureBox image;public Label label;public bool unavailable;}
 sealed class ApplyRequest {public Entry entry;public CommunityArtOption art;public string custom;}
 readonly LibraryCore[] catalogue;readonly string sd;readonly bool sandbox;readonly Func<bool> writeAllowed;bool CanModify{get{return writeAllowed==null||writeAllowed();}}readonly System.Windows.Forms.Timer writeTimer=new System.Windows.Forms.Timer{Interval=350};bool lastPermission=true;
 readonly Grid grid=new Grid();readonly TextBox search=new TextBox();readonly CheckBox installedOnly=new CheckBox();readonly ComboBox artFilter=new ComboBox(),density=new ComboBox();
 readonly Label stats=new Label(),selectionTitle=new Label(),hint=new Label(),galleryStatus=new Label(),currentCaption=new Label();readonly PictureBox currentPreview=new PictureBox();readonly Form chooser=new Form();readonly Button backToGrid=ArcadeTheme.Button("Back to gallery");readonly Button importArt=ArcadeTheme.Button("Use my image",true);readonly Button findArt=ArcadeTheme.Button("Find original art");readonly FlowLayoutPanel choices=new FlowLayoutPanel();
 readonly SemaphoreSlim altSlots=new SemaphoreSlim(6);readonly CancellationTokenSource lifetime=new CancellationTokenSource();
 CancellationTokenSource altToken,applyToken;bool chooserClosePending;public bool RepairRequested{get;private set;}Entry[] entries=new Entry[0];Entry current;List<Choice> alternatives=new List<Choice>();bool ready,closed,scanning,thumbLoading,applying,closePending,initializing=true;int inventoryGeneration,selectionGeneration;ApplyRequest queued;string actualSha;
 readonly Button undoButton=ArcadeTheme.Button("Undo");
 CommunityPresentation.ArtChange lastChange;
 Entry lastEntry;
 uint? scannedVolume;
 const int ThumbnailCacheLimit=192;long thumbnailClock;
 async void UndoLast(){
  if(applying||scanning||closed||lastChange==null||!CanModify)return;
  applying=true;undoButton.Enabled=false;
  var target=lastEntry;
  try{
   bool restored=await Task.Run(()=>lastChange.Undo());
   lastChange=null;lastEntry=null;
   if(closed)return;
   target.revision++;
   if(target.thumb!=null)target.thumb.Dispose();
   target.thumb=null;
   target.state=restored?(new FileInfo(target.path).Length==171930?ArtState.Present:ArtState.Invalid):ArtState.Missing;
   galleryStatus.Text="Undone: "+target.Title;
   Filter(true);
  }catch(Exception ex){if(!closed)galleryStatus.Text="Cannot undo: "+ex.Message;}
  finally{
   applying=false;
   if(!closed){undoButton.Enabled=lastChange!=null;if(closePending)Close();}
  }
 }
 public CommunityGalleryWindow(LibraryCore[] cores,string card,LibraryCore initial=null,bool testSandbox=false,bool allowOfficialRepair=false,Func<bool> canWrite=null){
  catalogue=cores??new LibraryCore[0];sd=card;sandbox=testSandbox;writeAllowed=canWrite;Text="BAZSET Pocket Manager | Marquee gallery";Icon=System.Drawing.Icon.ExtractAssociatedIcon(Application.ExecutablePath);StartPosition=FormStartPosition.CenterParent;WindowState=FormWindowState.Maximized;ClientSize=new Size(1300,840);MinimumSize=new Size(860,560);BackColor=ArcadeTheme.Bg;ForeColor=ArcadeTheme.Ink;Font=ArcadeTheme.Body(10);
  var layout=new TableLayoutPanel{Dock=DockStyle.Fill,Padding=new Padding(12,8,12,8),ColumnCount=1,RowCount=4,Margin=new Padding(0)};
  layout.RowStyles.Add(new RowStyle(SizeType.Absolute,48));layout.RowStyles.Add(new RowStyle(SizeType.Absolute,40));layout.RowStyles.Add(new RowStyle(SizeType.Percent,100));layout.RowStyles.Add(new RowStyle(SizeType.Absolute,36));Controls.Add(layout);
  var head=new TableLayoutPanel{Dock=DockStyle.Fill,ColumnCount=3,RowCount=1,Margin=new Padding(0)};head.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute,320));head.ColumnStyles.Add(new ColumnStyle(SizeType.Percent,100));head.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute,142));var title=ArcadeTheme.Label("MARQUEE GALLERY",ArcadeTheme.Cyan,ArcadeTheme.Font("Russo",19));title.Dock=DockStyle.Fill;head.Controls.Add(title,0,0);stats.Dock=DockStyle.Fill;stats.ForeColor=ArcadeTheme.Muted;stats.Font=ArcadeTheme.Body(9,FontStyle.Bold);stats.TextAlign=ContentAlignment.MiddleLeft;stats.Text="Reading Pocket inventory...";head.Controls.Add(stats,1,0);var back=ArcadeTheme.Button(allowOfficialRepair?"Back to Manager":"Back to Library");back.Dock=DockStyle.Fill;back.Margin=new Padding(4,5,0,5);back.Click+=(s,e)=>Close();head.Controls.Add(back,2,0);layout.Controls.Add(head,0,0);
  var toolbar=new FlowLayoutPanel{Dock=DockStyle.Fill,WrapContents=false,Margin=new Padding(0),BackColor=ArcadeTheme.Bg};
  var searchLabel=ArcadeTheme.Label("SEARCH",ArcadeTheme.Cyan,ArcadeTheme.Body(9,FontStyle.Bold));searchLabel.Size=new Size(58,28);searchLabel.Margin=new Padding(0,4,2,0);toolbar.Controls.Add(searchLabel);
  search.Size=new Size(180,26);search.Margin=new Padding(2,5,8,0);search.BackColor=ArcadeTheme.Panel;search.ForeColor=ArcadeTheme.Ink;search.AccessibleName="Search marquee gallery";toolbar.Controls.Add(search);
  installedOnly.Text="Installed only";installedOnly.AutoSize=true;installedOnly.ForeColor=ArcadeTheme.Ink;installedOnly.Margin=new Padding(2,7,8,0);installedOnly.Checked=true;toolbar.Controls.Add(installedOnly);
  SetupCombo(artFilter,new[]{"All artwork","Needs game art","Has game art","Missing only","Invalid only","Generic only"},130);toolbar.Controls.Add(artFilter);
  SetupCombo(density,new[]{"Compact grid","Larger grid"},115);
  var more=ArcadeTheme.Button("View options");more.AutoSize=false;more.Size=new Size(110,29);more.Margin=new Padding(6,2,0,0);var viewMenu=new ContextMenuStrip{BackColor=ArcadeTheme.Panel,ForeColor=ArcadeTheme.Ink,ShowImageMargin=false};var larger=new ToolStripMenuItem("Larger thumbnails"){CheckOnClick=true};larger.CheckedChanged+=(s,e)=>density.SelectedIndex=larger.Checked?1:0;var reload=new ToolStripMenuItem("Refresh SD inventory");reload.Click+=async(s,e)=>{if(!applying)await Scan(current==null?null:current.core,false);};viewMenu.Items.AddRange(new ToolStripItem[]{larger,reload});if(allowOfficialRepair){var repair=new ToolStripMenuItem("Repair official BAZSET artwork");repair.Click+=(s,e)=>{if(!CanModify)return;RepairRequested=true;Close();};viewMenu.Opening+=(s,e)=>repair.Enabled=CanModify;viewMenu.Items.Add(repair);}more.Click+=(s,e)=>viewMenu.Show(more,new Point(0,more.Height));toolbar.Controls.Add(more);layout.Controls.Add(toolbar,0,1);
  grid.Dock=DockStyle.Fill;grid.Margin=new Padding(0);layout.Controls.Add(grid,0,2);
  galleryStatus.Dock=DockStyle.Fill;galleryStatus.ForeColor=ArcadeTheme.Muted;galleryStatus.Font=ArcadeTheme.Body(9);galleryStatus.TextAlign=ContentAlignment.MiddleLeft;galleryStatus.Text="Click any marquee to change its artwork. Your selection is saved immediately.";var footer=new Panel{Dock=DockStyle.Fill,Margin=new Padding(0)};
  undoButton.Dock=DockStyle.Right;undoButton.Width=98;undoButton.Enabled=false;undoButton.Click+=(s,e)=>UndoLast();
  galleryStatus.AutoEllipsis=true;
  footer.Controls.Add(galleryStatus);footer.Controls.Add(undoButton);layout.Controls.Add(footer,0,3);
  chooser.Text="Change marquee";chooser.Icon=Icon;chooser.StartPosition=FormStartPosition.CenterParent;chooser.ShowInTaskbar=false;chooser.MinimizeBox=false;chooser.MaximizeBox=true;chooser.ClientSize=new Size(1000,580);chooser.MinimumSize=new Size(680,430);chooser.BackColor=ArcadeTheme.Bg;chooser.ForeColor=ArcadeTheme.Ink;chooser.Font=Font;chooser.KeyPreview=true;
  var picker=new TableLayoutPanel{Dock=DockStyle.Fill,ColumnCount=1,RowCount=4,Padding=new Padding(12),BackColor=ArcadeTheme.Bg};picker.RowStyles.Add(new RowStyle(SizeType.Absolute,44));picker.RowStyles.Add(new RowStyle(SizeType.Absolute,114));picker.RowStyles.Add(new RowStyle(SizeType.Percent,100));picker.RowStyles.Add(new RowStyle(SizeType.Absolute,32));chooser.Controls.Add(picker);
  var titleRow=new TableLayoutPanel{Dock=DockStyle.Fill,ColumnCount=4,RowCount=1,Margin=new Padding(0)};titleRow.ColumnStyles.Add(new ColumnStyle(SizeType.Percent,100));titleRow.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute,140));titleRow.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute,140));titleRow.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute,140));selectionTitle.Dock=DockStyle.Fill;selectionTitle.ForeColor=ArcadeTheme.Cyan;selectionTitle.Font=ArcadeTheme.Body(12,FontStyle.Bold);selectionTitle.TextAlign=ContentAlignment.MiddleLeft;titleRow.Controls.Add(selectionTitle,0,0);
  importArt.Dock=DockStyle.Fill;importArt.Margin=new Padding(4);titleRow.Controls.Add(importArt,1,0);backToGrid.Dock=DockStyle.Fill;backToGrid.Margin=new Padding(4);titleRow.Controls.Add(backToGrid,3,0);findArt.Dock=DockStyle.Fill;findArt.Margin=new Padding(4);titleRow.Controls.Add(findArt,2,0);findArt.Click+=(o,e)=>{if(current==null)return;try{string url=OriginalArtPage(current.core.platform_id);if(url==null)url="https://www.google.com/search?q="+Uri.EscapeDataString(current.Title+" original arcade marquee");System.Diagnostics.Process.Start(url);}catch(Exception ex){hint.Text="Could not open source: "+ex.Message;}};backToGrid.Click+=(s,e)=>chooser.Close();picker.Controls.Add(titleRow,0,0);
  importArt.Click+=(s,e)=>{if(current==null||!current.installed||!ready||applying||!CanModify)return;using(var f=new OpenFileDialog{Filter="Images|*.png;*.jpg;*.jpeg;*.bmp|All files|*.*",Title="Choose your own marquee image"})if(f.ShowDialog(chooser)==DialogResult.OK)Enqueue(new ApplyRequest{entry=current,custom=f.FileName});};
  var currentRow=new TableLayoutPanel{Dock=DockStyle.Fill,ColumnCount=2,RowCount=1,BackColor=ArcadeTheme.Card,Margin=new Padding(0,2,0,8),Padding=new Padding(5)};currentRow.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute,305));currentRow.ColumnStyles.Add(new ColumnStyle(SizeType.Percent,100));currentPreview.Dock=DockStyle.Fill;currentPreview.SizeMode=PictureBoxSizeMode.Zoom;currentPreview.BackColor=Color.Black;currentRow.Controls.Add(currentPreview,0,0);currentCaption.Dock=DockStyle.Fill;currentCaption.Padding=new Padding(12,0,0,0);currentCaption.TextAlign=ContentAlignment.MiddleLeft;currentCaption.ForeColor=ArcadeTheme.Ink;currentCaption.Font=ArcadeTheme.Body(10,FontStyle.Bold);currentRow.Controls.Add(currentCaption,1,0);picker.Controls.Add(currentRow,0,1);
  choices.Dock=DockStyle.Fill;choices.WrapContents=true;choices.AutoScroll=true;choices.FlowDirection=FlowDirection.LeftToRight;choices.BackColor=ArcadeTheme.Panel;choices.Margin=new Padding(0);picker.Controls.Add(choices,0,2);
  hint.Dock=DockStyle.Fill;hint.ForeColor=ArcadeTheme.Muted;hint.Font=ArcadeTheme.Body(9);hint.TextAlign=ContentAlignment.MiddleLeft;picker.Controls.Add(hint,0,3);
  chooser.KeyDown+=(s,e)=>{if(e.KeyCode==Keys.Escape){e.Handled=true;chooser.Close();}};
  chooser.FormClosing+=(s,e)=>{if(applying){e.Cancel=true;chooserClosePending=true;if(applyToken!=null)applyToken.Cancel();hint.Text="Stopping safely...";}};
  grid.Chosen+=SelectEntry;grid.ViewChanged+=LoadVisible;search.TextChanged+=(s,e)=>Filter(false);installedOnly.CheckedChanged+=(s,e)=>Filter(false);artFilter.SelectedIndexChanged+=(s,e)=>Filter(false);density.SelectedIndexChanged+=(s,e)=>grid.SetDensity(density.SelectedIndex==0);
  FormClosing+=(s,e)=>{if(applying){e.Cancel=true;closePending=true;queued=null;lifetime.Cancel();hint.Text="Finishing current verified artwork write...";return;}closed=true;lifetime.Cancel();if(altToken!=null)altToken.Cancel();};
  FormClosed+=(s,e)=>{closed=true;writeTimer.Stop();writeTimer.Dispose();foreach(var x in entries)if(x.thumb!=null)x.thumb.Dispose();DisposeChoices();if(currentPreview.Image!=null)currentPreview.Image.Dispose();chooser.Dispose();};
  writeTimer.Tick+=(s,e)=>{bool allowed=CanModify;if(allowed!=lastPermission){lastPermission=allowed;galleryStatus.Text=allowed?"Click a marquee to apply artwork immediately.":"Downloads active | Browse and preview freely; artwork edits unlock when finished.";}if(!applying){undoButton.Enabled=allowed&&lastChange!=null;importArt.Enabled=allowed&&ready&&current!=null&&current.installed;}};
   lastPermission=CanModify;if(!lastPermission)galleryStatus.Text="Downloads active | Browse and preview freely; artwork edits unlock when finished.";writeTimer.Start();
   Shown+=async(s,e)=>{await Scan(initial,true);};
  initializing=false;
 }
 static void SetupCombo(ComboBox box,string[] list,int width){box.DropDownStyle=ComboBoxStyle.DropDownList;box.BackColor=ArcadeTheme.Panel;box.ForeColor=ArcadeTheme.Ink;box.Width=width;box.Margin=new Padding(2,3,4,0);box.Items.AddRange(list);box.SelectedIndex=0;}
 static bool SafeId(string id){return !String.IsNullOrEmpty(id)&&System.Text.RegularExpressions.Regex.IsMatch(id,@"^[A-Za-z0-9_.-]+$")&&id!="."&&id!="..";}
 static Dictionary<string,object> Obj(object o){return o as Dictionary<string,object>;}
 static object Get(Dictionary<string,object> d,string k){object o;return d!=null&&d.TryGetValue(k,out o)?o:null;}
 Inventory BuildInventory(CancellationToken token){
  bool connected=sandbox?Directory.Exists(sd):LibraryDrive.Ready(sd);var installed=new HashSet<string>(StringComparer.OrdinalIgnoreCase);var artFiles=new Dictionary<string,long>(StringComparer.OrdinalIgnoreCase);var result=new List<Entry>();
  if(connected){try{foreach(string path in Directory.GetDirectories(Path.Combine(sd,"Cores"))){token.ThrowIfCancellationRequested();if(File.Exists(Path.Combine(path,"core.json")))installed.Add(Path.GetFileName(path));}}catch(OperationCanceledException){throw;}catch{}
   try{foreach(string path in Directory.EnumerateFiles(Path.Combine(sd,"Platforms","_images"),"*.bin")){token.ThrowIfCancellationRequested();try{artFiles[Path.GetFileNameWithoutExtension(path)]=new FileInfo(path).Length;}catch{}}}catch(OperationCanceledException){throw;}catch{}
  }
  var known=catalogue.Where(c=>c!=null&&SafeId(c.identifier)&&SafeId(c.platform_id)).GroupBy(c=>c.identifier+"|"+c.platform_id,StringComparer.OrdinalIgnoreCase).Select(g=>g.OrderByDescending(c=>c.release_date??"").First()).ToList();
  var knownKeys=new HashSet<string>(known.Select(k=>k.identifier+"|"+k.platform_id),StringComparer.OrdinalIgnoreCase);var installedKeys=new HashSet<string>(StringComparer.OrdinalIgnoreCase);var parsedIds=new HashSet<string>(StringComparer.OrdinalIgnoreCase);var names=new Dictionary<string,string>(StringComparer.OrdinalIgnoreCase);
  var json=new JavaScriptSerializer();foreach(var id in installed.Where(x=>SafeId(x))){token.ThrowIfCancellationRequested();try{
   var meta=Obj(Get(Obj(Get(Obj(json.DeserializeObject(File.ReadAllText(Manager.Safe(sd,"Cores/"+id+"/core.json")))),"core")),"metadata"));var platforms=Get(meta,"platform_ids") as IEnumerable;var author=Convert.ToString(Get(meta,"author"));if(platforms==null)continue;parsedIds.Add(id);
   foreach(var p in platforms){string pid=Convert.ToString(p);if(!SafeId(pid)||pid=="jtpatreon")continue;installedKeys.Add(id+"|"+pid);string name;if(!names.TryGetValue(pid,out name)){name=null;try{string file=Manager.Safe(sd,"Platforms/"+pid+".json");if(File.Exists(file)){var pl=Obj(Get(json.DeserializeObject(File.ReadAllText(file)) as Dictionary<string,object>,"platform"));name=Convert.ToString(Get(pl,"name"));}}catch{}names[pid]=name;}if(!knownKeys.Add(id+"|"+pid))continue;known.Add(new LibraryCore{identifier=id,platform_id=pid,platform=new LibraryPlatform{name=String.IsNullOrWhiteSpace(name)?CommunityPresentation.Friendly(pid)??pid:name},repository=new LibraryRepository{owner=author},version=Convert.ToString(Get(meta,"version"))});}
  }catch{}}
  Func<LibraryCore,bool> isInstalled=k=>installed.Contains(k.identifier)&&(!parsedIds.Contains(k.identifier)||installedKeys.Contains(k.identifier+"|"+k.platform_id));
  foreach(var group in known.GroupBy(c=>c.platform_id,StringComparer.OrdinalIgnoreCase)){token.ThrowIfCancellationRequested();var c=group.OrderByDescending(x=>isInstalled(x)).ThenBy(x=>x.Title,StringComparer.OrdinalIgnoreCase).First();bool hasCore=isInstalled(c);string actualName;names.TryGetValue(c.platform_id,out actualName);long length;bool hasFile=artFiles.TryGetValue(c.platform_id,out length);ArtState state=!connected?ArtState.NoCard:hasCore?(hasFile?(length==171930?ArtState.Present:ArtState.Invalid):ArtState.Missing):ArtState.NotInstalled;if(state==ArtState.Present&&c.identifier.StartsWith("jotego.",StringComparison.OrdinalIgnoreCase)&&CommunityPresentation.GenericJotego(CommunityPresentation.CurrentArtSha(CommunityPresentation.PathFor(c,sd))))state=ArtState.Generic;result.Add(new Entry{core=c,installed=hasCore,displayTitle=hasCore?actualName:null,state=state,path=connected?CommunityPresentation.PathFor(c,sd):null});}
  return new Inventory{rows=result.OrderBy(x=>x.Title,StringComparer.OrdinalIgnoreCase).ToArray(),ready=connected};
 }
 async Task Scan(LibraryCore selected,bool first){if(scanning||closed)return;scanning=true;ready=false;scannedVolume=null;lastChange=null;lastEntry=null;undoButton.Enabled=false;int gen=++inventoryGeneration;stats.Text="Reading Pocket inventory...";try{
  uint? volume=null;
  var inventory=await Task.Run(()=>{bool connected=sandbox?Directory.Exists(sd):LibraryDrive.Ready(sd);if(connected)volume=CommunityPresentation.ArtChange.Identity(sd);var r=BuildInventory(lifetime.Token);if(r.ready!=connected||(connected&&CommunityPresentation.ArtChange.Identity(sd)!=volume))throw new IOException("SD card changed during scanning. Refresh inventory.");return r;});if(closed||gen!=inventoryGeneration)return;
  foreach(var x in entries)if(x.thumb!=null)x.thumb.Dispose();entries=inventory.rows;scannedVolume=volume;lastChange=null;lastEntry=null;undoButton.Enabled=false;ready=inventory.ready;ClearAlternatives();current=null;if(first&&(!ready||!entries.Any(x=>x.installed)))installedOnly.Checked=false;Filter(false);var e=selected==null?null:entries.FirstOrDefault(x=>String.Equals(x.core.platform_id,selected.platform_id,StringComparison.OrdinalIgnoreCase));if(e!=null&&(!installedOnly.Checked||e.installed))grid.Highlight(e,true);
 }catch(OperationCanceledException){}catch(Exception e){if(!closed)stats.Text="Could not read SD: "+e.Message;}finally{scanning=false;if(!closed)LoadVisible();}}
 Entry[] FilterRows(){string term=search.Text.Trim();int state=artFilter.SelectedIndex;return entries.Where(x=>(!installedOnly.Checked||x.installed)&&(state!=1||x.state==ArtState.Missing||x.state==ArtState.Invalid||x.state==ArtState.Generic)&&(state!=2||x.state==ArtState.Present)&&(state!=3||x.state==ArtState.Missing)&&(state!=4||x.state==ArtState.Invalid)&&(state!=5||x.state==ArtState.Generic)&&(String.IsNullOrEmpty(term)||(x.Title+" "+x.core.platform_id+" "+x.core.identifier+" "+x.core.Author).IndexOf(term,StringComparison.OrdinalIgnoreCase)>=0)).ToArray();}
 void Filter(bool keepScroll){if(closed||initializing)return;var rows=FilterRows();grid.SetRows(rows,current,keepScroll);if(current!=null&&!rows.Contains(current)){current=null;ClearAlternatives();}UpdateStats(rows.Length);LoadVisible();}
 void UpdateStats(int count=-1){if(count<0)count=FilterRows().Length;int installed=entries.Count(x=>x.installed),has=entries.Count(x=>x.installed&&x.state==ArtState.Present),missing=entries.Count(x=>x.installed&&(x.state==ArtState.Missing||x.state==ArtState.Invalid||x.state==ArtState.Generic));stats.Text=ready?count+" shown  |  "+installed+" installed  |  "+has+" with game art  |  "+missing+" need art":count+" titles  |  Connect Pocket SD to see installed art";}
 static Bitmap ReadThumbnail(string file){using(var src=PocketArtwork.Decode(file)){if(src==null)return null;var dst=new Bitmap(300,95);using(var g=Graphics.FromImage(dst)){g.InterpolationMode=InterpolationMode.HighQualityBicubic;g.DrawImage(src,new Rectangle(0,0,300,95));}return dst;}}
 void TrimThumbnails(Entry[] visible){var keep=new HashSet<Entry>(visible);foreach(var x in visible)x.used=++thumbnailClock;int limit=Math.Max(ThumbnailCacheLimit,visible.Length*2);var cached=entries.Where(x=>x.thumb!=null).ToArray();foreach(var x in cached.Where(x=>!keep.Contains(x)).OrderBy(x=>x.used).Take(Math.Max(0,cached.Length-limit))){x.thumb.Dispose();x.thumb=null;}}
 async void LoadVisible(){if(closed||scanning||thumbLoading||!ready)return;var visible=grid.VisibleEntries();TrimThumbnails(visible);var batch=visible.Where(x=>(x.state==ArtState.Present||x.state==ArtState.Generic)&&x.thumb==null).Take(8).Select(x=>Tuple.Create(x,x.revision)).ToArray();if(batch.Length==0)return;thumbLoading=true;int gen=inventoryGeneration;
  bool retry=true;try{var loaded=await Task.Run(()=>{var list=new List<Tuple<Entry,int,Bitmap>>();foreach(var t in batch){if(lifetime.IsCancellationRequested)break;Bitmap img=null;try{img=ReadThumbnail(t.Item1.path);}catch{}list.Add(Tuple.Create(t.Item1,t.Item2,img));}return list;});foreach(var t in loaded){if(closed||gen!=inventoryGeneration||t.Item1.revision!=t.Item2){if(t.Item3!=null)t.Item3.Dispose();continue;}if(t.Item1.thumb!=null)t.Item1.thumb.Dispose();t.Item1.thumb=t.Item3;t.Item1.used=++thumbnailClock;if(t.Item3==null)t.Item1.state=ArtState.Invalid;}if(!closed){TrimThumbnails(grid.VisibleEntries());grid.Invalidate();if(artFilter.SelectedIndex>0&&loaded.Any(t=>t.Item3==null))Filter(true);else UpdateStats();}}
  catch(Exception){retry=false;if(!closed)galleryStatus.Text="Thumbnail read interrupted; refresh the gallery when ready.";}finally{thumbLoading=false;if(retry&&!closed&&!IsDisposed)LoadVisible();}
 }
 void DisposeChoices(){foreach(var c in alternatives){if(c.image.Image!=null){c.image.Image.Dispose();c.image.Image=null;}}foreach(Control c in choices.Controls.Cast<Control>().ToArray())c.Dispose();choices.Controls.Clear();alternatives.Clear();}
 void ClearAlternatives(){selectionGeneration++;if(altToken!=null){altToken.Cancel();altToken.Dispose();altToken=null;}DisposeChoices();actualSha=null;if(currentPreview.Image!=null){currentPreview.Image.Dispose();currentPreview.Image=null;}selectionTitle.Text="Change marquee";importArt.Enabled=false;hint.Text="Click an alternative to apply it immediately.";}
 void SelectEntry(Entry e){if(closed||scanning||e==null||chooser.Visible||applying)return;ClearAlternatives();current=e;findArt.Visible=!Manager.NetworkDisabled;chooserClosePending=false;chooser.DialogResult=DialogResult.None;chooser.Text="Change marquee | "+e.Title;choices.Enabled=true;if(e.thumb!=null)currentPreview.Image=new Bitmap(e.thumb);currentCaption.Text="CURRENT MARQUEE\r\n"+(e.state==ArtState.Present?"As installed on your Pocket":e.state==ArtState.Generic?"Jotego generic placeholder - needs game-specific art":e.state==ArtState.Invalid?"Invalid artwork":e.state==ArtState.Missing?"No marquee installed":"Not installed");importArt.Enabled=e.installed&&ready&&CanModify;int gen=selectionGeneration;var options=CommunityPresentation.Options(e.core).GroupBy(x=>x.sha,StringComparer.OrdinalIgnoreCase).Select(g=>g.First()).ToArray();selectionTitle.Text=e.Title.ToUpperInvariant()+"  |  "+options.Length+" CHOICES";hint.Text=!CanModify?"Downloads active: preview artwork now; edits unlock when finished.":!e.installed?"Install this platform to apply artwork. You can preview alternatives.":options.Length==0?"No indexed choices. Click Use my image to add your own.":"Click the artwork you want. It is saved immediately and you return to the gallery.";
  altToken=CancellationTokenSource.CreateLinkedTokenSource(lifetime.Token);var token=altToken.Token;
  foreach(var o in options){var c=new Choice{option=o,panel=new Panel{Size=new Size(299,113),Margin=new Padding(6),BackColor=ArcadeTheme.Card,Cursor=e.installed&&ready?Cursors.Hand:Cursors.Default},image=new PictureBox{Bounds=new Rectangle(4,4,291,86),SizeMode=PictureBoxSizeMode.Zoom,BackColor=Color.Black},label=new Label{Bounds=new Rectangle(6,91,287,20),AutoEllipsis=true,ForeColor=ArcadeTheme.Ink,Font=ArcadeTheme.Body(9),Text=o.label+" | Loading..."}};c.panel.Controls.AddRange(new Control[]{c.image,c.label});c.panel.Click+=(s,a)=>Choose(e,o);c.image.Click+=(s,a)=>Choose(e,o);c.label.Click+=(s,a)=>Choose(e,o);choices.Controls.Add(c.panel);alternatives.Add(c);LoadChoice(c,gen,token);}
  ReadCurrentSha(e,gen,token);if(e.thumb==null&&(e.state==ArtState.Present||e.state==ArtState.Generic))LoadCurrentPreview(e,gen,token);chooser.ShowDialog(this);ClearAlternatives();current=null;grid.Focus();if(artFilter.SelectedIndex>0)Filter(true);
 }
 async void LoadCurrentPreview(Entry e,int gen,CancellationToken token){Bitmap bm=null;try{bm=await Task.Run(()=>ReadThumbnail(e.path));if(closed||token.IsCancellationRequested||gen!=selectionGeneration){if(bm!=null)bm.Dispose();return;}currentPreview.Image=bm;}catch{if(bm!=null)bm.Dispose();}}
 async void ReadCurrentSha(Entry e,int gen,CancellationToken token){int rev=e.revision;try{string sha=await Task.Run(()=>(e.state==ArtState.Present||e.state==ArtState.Generic)?CommunityPresentation.CurrentArtSha(e.path):null);if(!closed&&!token.IsCancellationRequested&&gen==selectionGeneration&&rev==e.revision){actualSha=sha;PaintChoices();}}catch{}}
 async void LoadChoice(Choice c,int gen,CancellationToken token){Bitmap bm=null;bool acquired=false;try{await altSlots.WaitAsync(token);acquired=true;bm=await Task.Run(()=>ReadThumbnail(CommunityPresentation.GetArt(c.option,token)),token);if(closed||token.IsCancellationRequested||gen!=selectionGeneration){if(bm!=null)bm.Dispose();return;}c.image.Image=bm;c.unavailable=bm==null;PaintChoices();}catch(OperationCanceledException){if(bm!=null)bm.Dispose();}catch{if(!closed&&!token.IsCancellationRequested&&gen==selectionGeneration){c.unavailable=true;PaintChoices();}}finally{if(acquired)altSlots.Release();}}
 void PaintChoices(){foreach(var c in alternatives){bool applied=String.Equals(actualSha,c.option.sha,StringComparison.OrdinalIgnoreCase);bool pending=queued!=null&&queued.entry==current&&queued.art!=null&&queued.art.sha==c.option.sha;c.panel.BackColor=applied?Color.FromArgb(30,86,77):pending?Color.FromArgb(70,56,25):ArcadeTheme.Card;c.label.ForeColor=applied?ArcadeTheme.Cyan:pending?ArcadeTheme.Gold:ArcadeTheme.Ink;c.label.Text=(applied?"CHOSEN | ":pending?"APPLYING | ":c.unavailable?"UNAVAILABLE | ":c.image.Image==null?"LOADING | ":"")+c.option.label;}}
 static string OriginalArtPage(string id){switch(id.ToLowerInvariant()){
   case "jt88game":return "https://gamesdb.launchbox-app.com/games/images/8395-88-games";
   case "jtarblst":return "https://gamesdb.launchbox-app.com/games/images/28835-arbalester";
   case "jtblkout":return "https://gamesdb.launchbox-app.com/games/images/29008-block-out";
   case "jtddrbl":return "https://gamesdb.launchbox-app.com/games/images/35970-double-dribble";
   case "jtgals":return "https://gamesdb.launchbox-app.com/games/images/21976-gals-panic";
   case "jtmzone":return "https://gamesdb.launchbox-app.com/games/images/37574-mega-zone";
   case "jtpktgal":return "https://gamesdb.launchbox-app.com/games/images/23796-pocket-gal";
   case "jtroller":return "https://gamesdb.launchbox-app.com/games/images/38610-rollergames";
   case "jtvlfied":return "https://gamesdb.launchbox-app.com/games/images/40012-volfied";
   case "jtwardnr":return "https://gamesdb.launchbox-app.com/games/images/31575-pyros";
   default:return null;
  }}
  void Choose(Entry e,CommunityArtOption o){Enqueue(new ApplyRequest{entry=e,art=o});}
 async void Enqueue(ApplyRequest request){var target=request.entry;if(!CanModify){hint.Text="Downloads active: artwork edits unlock automatically when finished.";return;}if(scanning||applying||closed||!ready||!target.installed)return;applying=true;queued=request;PaintChoices();choices.Enabled=false;importArt.Enabled=false;string label=request.art==null?"Your grayscale marquee":request.art.label;hint.Text="Applying "+target.Title+" | "+label+"...";Bitmap bm=null;bool success=false;applyToken=CancellationTokenSource.CreateLinkedTokenSource(lifetime.Token);
  try{var token=applyToken.Token;CommunityPresentation.ArtChange receipt=null;bm=await Task.Run(()=>{if(!scannedVolume.HasValue)throw new IOException("Refresh the SD inventory.");
    receipt=request.art==null?CommunityPresentation.ApplyCustomArt(target.core,sd,request.custom,sandbox,token,scannedVolume):CommunityPresentation.ApplyArt(target.core,sd,request.art,sandbox,token,scannedVolume);return ReadThumbnail(CommunityPresentation.PathFor(target.core,sd));});if(closed){if(bm!=null)bm.Dispose();return;}target.revision++;if(target.thumb!=null)target.thumb.Dispose();if(receipt!=null){lastEntry=target;lastChange=receipt;undoButton.Enabled=true;}target.thumb=bm;target.used=++thumbnailClock;target.state=bm==null?ArtState.Invalid:ArtState.Present;actualSha=request.art==null?null:request.art.sha;galleryStatus.Text="Updated: "+target.Title+" | "+label;grid.Invalidate();UpdateStats();success=true;}
  catch(OperationCanceledException){if(bm!=null)bm.Dispose();hint.Text="Cancelled. Choose artwork again whenever you are ready.";}
  catch(Exception ex){if(!closed)hint.Text="Could not apply marquee: "+ex.Message;}
  finally{applying=false;queued=null;applyToken.Dispose();applyToken=null;if(!closed){choices.Enabled=true;importArt.Enabled=target.installed&&ready&&CanModify;PaintChoices();if(chooser.Visible&&(success||chooserClosePending))chooser.DialogResult=success?DialogResult.OK:DialogResult.Cancel;}if(closePending&&!closed){try{BeginInvoke(new Action(()=>Close()));}catch{}}}
 }
}

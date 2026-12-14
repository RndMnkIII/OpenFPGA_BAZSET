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
 internal enum ArtState { Missing, Present, Invalid, NotInstalled, NoCard }
 internal sealed class Entry {
  public LibraryCore core; public bool installed; public ArtState state; public string path; public Bitmap thumb; public int revision;
  public string Title{get{return CommunityPresentation.Title(core);}}
 }
 sealed class Inventory {public Entry[] rows;public bool ready;}
 sealed class Grid:Control {
  readonly VScrollBar scroll=new VScrollBar();readonly Font titleFont=ArcadeTheme.Body(8.5f,FontStyle.Bold),stateFont=ArcadeTheme.Body(7.5f,FontStyle.Bold);
  Entry[] rows=new Entry[0];Entry selected;int tileWidth=164,tileHeight=89;const int Gap=6;public event Action<Entry> Chosen;public event Action ViewChanged;
  public Grid(){SetStyle(ControlStyles.UserPaint|ControlStyles.OptimizedDoubleBuffer|ControlStyles.AllPaintingInWmPaint|ControlStyles.ResizeRedraw|ControlStyles.Selectable,true);TabStop=true;BackColor=ArcadeTheme.Bg;scroll.Dock=DockStyle.Right;Controls.Add(scroll);scroll.ValueChanged+=(s,e)=>{Invalidate();Changed();};Resize+=(s,e)=>Arrange();AccessibleName="Pocket marquee grid";}
  public int Columns{get{return Math.Max(1,(ClientSize.Width-scroll.Width-Gap)/(tileWidth+Gap));}}
  public int VisibleCapacity{get{return Columns*Math.Max(1,ClientSize.Height/(tileHeight+Gap));}}
  int Pitch{get{return tileHeight+Gap;}}
  int Offset{get{return scroll.Value;}}
  void Changed(){if(ViewChanged!=null)ViewChanged();}
  void Arrange(){int max=Math.Max(0,((rows.Length+Columns-1)/Columns)*Pitch+Gap-ClientSize.Height);scroll.Minimum=0;scroll.LargeChange=Math.Max(1,ClientSize.Height);scroll.SmallChange=Pitch;scroll.Maximum=max+scroll.LargeChange-1;scroll.Enabled=max>0;if(scroll.Value>max)scroll.Value=max;Invalidate();Changed();}
  public Entry[] VisibleEntries(){int first=Math.Max(0,Offset/Pitch*Columns),last=Math.Min(rows.Length,((Offset+ClientSize.Height)/Pitch+2)*Columns);return rows.Skip(first).Take(Math.Max(0,last-first)).ToArray();}
  public void SetRows(Entry[] next,Entry keep,bool retain=false){rows=next;selected=rows.Contains(keep)?keep:null;if(!retain)scroll.Value=0;Arrange();}
  public void SetDensity(bool compact){tileWidth=compact?164:204;tileHeight=compact?89:108;Arrange();}
  public void SelectEntry(Entry e,bool reveal){selected=e;int index=Array.IndexOf(rows,e);if(reveal&&index>=0){int y=(index/Columns)*Pitch;if(y<Offset||y+Pitch>Offset+ClientSize.Height)scroll.Value=Math.Max(0,Math.Min(scroll.Maximum-scroll.LargeChange+1,y));}Invalidate();if(Chosen!=null)Chosen(e);}
  protected override void OnPaint(PaintEventArgs e){var g=e.Graphics;g.Clear(ArcadeTheme.Bg);g.InterpolationMode=InterpolationMode.HighQualityBilinear;g.TextRenderingHint=System.Drawing.Text.TextRenderingHint.ClearTypeGridFit;
   if(rows.Length==0){ArcadeTheme.Text(g,"No matching titles",titleFont,ArcadeTheme.Muted,new RectangleF(10,10,ClientSize.Width-40,35),StringAlignment.Center);return;}
   int cols=Columns,first=Math.Max(0,Offset/Pitch*cols),last=Math.Min(rows.Length,((Offset+ClientSize.Height)/Pitch+2)*cols);
   for(int i=first;i<last;i++){var x=rows[i];int left=Gap+(i%cols)*(tileWidth+Gap),top=Gap+i/cols*Pitch-Offset;var rect=new Rectangle(left,top,tileWidth,tileHeight);
    bool active=x==selected;Color state=x.state==ArtState.Present?ArcadeTheme.Good:x.state==ArtState.Missing||x.state==ArtState.Invalid?ArcadeTheme.Gold:ArcadeTheme.Muted;
    using(var brush=new SolidBrush(active?Color.FromArgb(29,57,64):ArcadeTheme.Card))g.FillRectangle(brush,rect);
    using(var pen=new Pen(active?ArcadeTheme.Cyan:x.state==ArtState.Missing||x.state==ArtState.Invalid?Color.FromArgb(135,105,43):ArcadeTheme.Border,active?2:1))g.DrawRectangle(pen,rect);
    int imgH=tileHeight-37;var frame=new Rectangle(left+4,top+4,tileWidth-8,imgH);g.FillRectangle(Brushes.Black,frame);
    if(x.thumb!=null){float scale=Math.Min(frame.Width/(float)x.thumb.Width,frame.Height/(float)x.thumb.Height);int w=(int)(x.thumb.Width*scale),h=(int)(x.thumb.Height*scale);g.DrawImage(x.thumb,new Rectangle(frame.X+(frame.Width-w)/2,frame.Y+(frame.Height-h)/2,w,h));}
    else{string label=x.state==ArtState.Present?"Loading...":x.state==ArtState.Missing?"NO MARQUEE":x.state==ArtState.Invalid?"INVALID ART":x.state==ArtState.NoCard?"NO SD CARD":"NOT INSTALLED";ArcadeTheme.Text(g,label,stateFont,state,frame,StringAlignment.Center);}
    ArcadeTheme.Text(g,x.Title,titleFont,ArcadeTheme.Ink,new RectangleF(left+5,top+imgH+4,tileWidth-10,19));
    string note=x.state==ArtState.Present?"HAS ART":x.state==ArtState.Missing?"MISSING ART":x.state==ArtState.Invalid?"INVALID ART":x.state==ArtState.NoCard?"CONNECT SD":"NOT INSTALLED";
    using(var brush=new SolidBrush(state))g.FillEllipse(brush,left+6,top+tileHeight-11,6,6);
    ArcadeTheme.Text(g,note,stateFont,state,new RectangleF(left+16,top+tileHeight-15,tileWidth-21,14));
   }
  }
  protected override void OnMouseDown(MouseEventArgs e){base.OnMouseDown(e);Focus();int x=e.X-Gap,y=e.Y+Offset-Gap;if(x<0||y<0)return;int col=x/(tileWidth+Gap),row=y/Pitch;if(col>=Columns||x%(tileWidth+Gap)>=tileWidth||y%Pitch>=tileHeight)return;int i=row*Columns+col;if(i>=0&&i<rows.Length)SelectEntry(rows[i],false);}
  protected override void OnMouseWheel(MouseEventArgs e){int max=Math.Max(0,scroll.Maximum-scroll.LargeChange+1);scroll.Value=Math.Max(0,Math.Min(max,scroll.Value-Math.Sign(e.Delta)*Pitch*3));base.OnMouseWheel(e);}
  protected override bool IsInputKey(Keys k){var key=k&Keys.KeyCode;return key==Keys.Left||key==Keys.Right||key==Keys.Up||key==Keys.Down||key==Keys.PageDown||key==Keys.PageUp||base.IsInputKey(k);}
  protected override void OnKeyDown(KeyEventArgs e){int i=Array.IndexOf(rows,selected);if(rows.Length==0)return;if(i<0)i=0;switch(e.KeyCode){case Keys.Left:i--;break;case Keys.Right:i++;break;case Keys.Up:i-=Columns;break;case Keys.Down:i+=Columns;break;case Keys.PageUp:i-=VisibleCapacity;break;case Keys.PageDown:i+=VisibleCapacity;break;default:base.OnKeyDown(e);return;}e.Handled=true;SelectEntry(rows[Math.Max(0,Math.Min(rows.Length-1,i))],true);}
  protected override void Dispose(bool disposing){if(disposing){titleFont.Dispose();stateFont.Dispose();}base.Dispose(disposing);}
 }
 sealed class Choice {public CommunityArtOption option;public Panel panel;public PictureBox image;public Label label;}
 sealed class ApplyRequest {public Entry entry;public CommunityArtOption art;public string custom;}
 readonly LibraryCore[] catalogue;readonly string sd;readonly bool sandbox;
 readonly Grid grid=new Grid();readonly TextBox search=new TextBox();readonly CheckBox installedOnly=new CheckBox();readonly ComboBox artFilter=new ComboBox(),density=new ComboBox();
 readonly Label stats=new Label(),selectionTitle=new Label(),hint=new Label();readonly Button importArt=ArcadeTheme.Button("Use my image",true);readonly FlowLayoutPanel choices=new FlowLayoutPanel();
 readonly SemaphoreSlim altSlots=new SemaphoreSlim(6);readonly CancellationTokenSource lifetime=new CancellationTokenSource();
 CancellationTokenSource altToken;Entry[] entries=new Entry[0];Entry current;List<Choice> alternatives=new List<Choice>();bool ready,closed,scanning,thumbLoading,applying,closePending,initializing=true;int inventoryGeneration,selectionGeneration;ApplyRequest queued;string actualSha;
 public CommunityGalleryWindow(LibraryCore[] cores,string card,LibraryCore initial=null,bool testSandbox=false){
  catalogue=cores??new LibraryCore[0];sd=card;sandbox=testSandbox;Text="BAZSET Pocket Manager | Marquee gallery";Icon=System.Drawing.Icon.ExtractAssociatedIcon(Application.ExecutablePath);StartPosition=FormStartPosition.CenterParent;WindowState=FormWindowState.Maximized;ClientSize=new Size(1300,840);MinimumSize=new Size(860,560);BackColor=ArcadeTheme.Bg;ForeColor=ArcadeTheme.Ink;Font=ArcadeTheme.Body(10);
  var layout=new TableLayoutPanel{Dock=DockStyle.Fill,Padding=new Padding(12,8,12,8),ColumnCount=1,RowCount=4,Margin=new Padding(0)};
  layout.RowStyles.Add(new RowStyle(SizeType.Absolute,48));layout.RowStyles.Add(new RowStyle(SizeType.Absolute,40));layout.RowStyles.Add(new RowStyle(SizeType.Percent,100));layout.RowStyles.Add(new RowStyle(SizeType.Absolute,143));Controls.Add(layout);
  var head=new TableLayoutPanel{Dock=DockStyle.Fill,ColumnCount=3,RowCount=1,Margin=new Padding(0)};head.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute,320));head.ColumnStyles.Add(new ColumnStyle(SizeType.Percent,100));head.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute,142));var title=ArcadeTheme.Label("MARQUEE GALLERY",ArcadeTheme.Cyan,ArcadeTheme.Font("Russo",19));title.Dock=DockStyle.Fill;head.Controls.Add(title,0,0);stats.Dock=DockStyle.Fill;stats.ForeColor=ArcadeTheme.Muted;stats.Font=ArcadeTheme.Body(9,FontStyle.Bold);stats.TextAlign=ContentAlignment.MiddleLeft;stats.Text="Reading Pocket inventory...";head.Controls.Add(stats,1,0);var back=ArcadeTheme.Button("Back to Library");back.Dock=DockStyle.Fill;back.Margin=new Padding(4,5,0,5);back.Click+=(s,e)=>Close();head.Controls.Add(back,2,0);layout.Controls.Add(head,0,0);
  var toolbar=new FlowLayoutPanel{Dock=DockStyle.Fill,WrapContents=false,Margin=new Padding(0),BackColor=ArcadeTheme.Bg};
  var searchLabel=ArcadeTheme.Label("SEARCH",ArcadeTheme.Cyan,ArcadeTheme.Body(9,FontStyle.Bold));searchLabel.Size=new Size(58,28);searchLabel.Margin=new Padding(0,4,2,0);toolbar.Controls.Add(searchLabel);
  search.Size=new Size(180,26);search.Margin=new Padding(2,5,8,0);search.BackColor=ArcadeTheme.Panel;search.ForeColor=ArcadeTheme.Ink;search.AccessibleName="Search marquee gallery";toolbar.Controls.Add(search);
  installedOnly.Text="Installed only";installedOnly.AutoSize=true;installedOnly.ForeColor=ArcadeTheme.Ink;installedOnly.Margin=new Padding(2,7,8,0);installedOnly.Checked=true;toolbar.Controls.Add(installedOnly);
  SetupCombo(artFilter,new[]{"All artwork","Missing / invalid","Has artwork"},130);toolbar.Controls.Add(artFilter);
  SetupCombo(density,new[]{"Compact grid","Larger grid"},115);
  var more=ArcadeTheme.Button("View options");more.AutoSize=false;more.Size=new Size(110,29);more.Margin=new Padding(6,2,0,0);var viewMenu=new ContextMenuStrip{BackColor=ArcadeTheme.Panel,ForeColor=ArcadeTheme.Ink,ShowImageMargin=false};var larger=new ToolStripMenuItem("Larger thumbnails"){CheckOnClick=true};larger.CheckedChanged+=(s,e)=>density.SelectedIndex=larger.Checked?1:0;var reload=new ToolStripMenuItem("Refresh SD inventory");reload.Click+=async(s,e)=>{if(!applying)await Scan(current==null?null:current.core,false);};viewMenu.Items.AddRange(new ToolStripItem[]{larger,reload});more.Click+=(s,e)=>viewMenu.Show(more,new Point(0,more.Height));toolbar.Controls.Add(more);layout.Controls.Add(toolbar,0,1);
  grid.Dock=DockStyle.Fill;grid.Margin=new Padding(0);layout.Controls.Add(grid,0,2);
  var bottom=new TableLayoutPanel{Dock=DockStyle.Fill,ColumnCount=1,RowCount=3,BackColor=ArcadeTheme.Card,Margin=new Padding(0,5,0,0),Padding=new Padding(7,2,7,2)};bottom.RowStyles.Add(new RowStyle(SizeType.Absolute,25));bottom.RowStyles.Add(new RowStyle(SizeType.Percent,100));bottom.RowStyles.Add(new RowStyle(SizeType.Absolute,24));
  selectionTitle.Dock=DockStyle.Fill;selectionTitle.ForeColor=ArcadeTheme.Cyan;selectionTitle.Font=ArcadeTheme.Body(10,FontStyle.Bold);selectionTitle.Text="Select a title above";var choiceHeader=new TableLayoutPanel{Dock=DockStyle.Fill,ColumnCount=2,RowCount=1,Margin=new Padding(0)};choiceHeader.ColumnStyles.Add(new ColumnStyle(SizeType.Percent,100));choiceHeader.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute,128));choiceHeader.Controls.Add(selectionTitle,0,0);importArt.Dock=DockStyle.Fill;importArt.Margin=new Padding(2,0,0,0);importArt.Enabled=false;choiceHeader.Controls.Add(importArt,1,0);importArt.Click+=(s,e)=>{if(current==null||!current.installed||!ready)return;using(var f=new OpenFileDialog{Filter="Images|*.png;*.jpg;*.jpeg;*.bmp|All files|*.*",Title="Choose your own marquee image"})if(f.ShowDialog(this)==DialogResult.OK)Enqueue(new ApplyRequest{entry=current,custom=f.FileName});};bottom.Controls.Add(choiceHeader,0,0);
  choices.Dock=DockStyle.Fill;choices.WrapContents=false;choices.AutoScroll=true;choices.FlowDirection=FlowDirection.LeftToRight;choices.BackColor=ArcadeTheme.Panel;choices.Margin=new Padding(0);choices.MouseWheel+=(s,e)=>{int x=-choices.AutoScrollPosition.X;choices.AutoScrollPosition=new Point(Math.Max(0,x-Math.Sign(e.Delta)*156),0);};bottom.Controls.Add(choices,0,1);
  hint.Dock=DockStyle.Fill;hint.ForeColor=ArcadeTheme.Muted;hint.Font=ArcadeTheme.Body(8.5f);hint.Text="Click an alternative to apply it immediately. Previous artwork is backed up automatically.";bottom.Controls.Add(hint,0,2);layout.Controls.Add(bottom,0,3);
  grid.Chosen+=SelectEntry;grid.ViewChanged+=LoadVisible;search.TextChanged+=(s,e)=>Filter(false);installedOnly.CheckedChanged+=(s,e)=>Filter(false);artFilter.SelectedIndexChanged+=(s,e)=>Filter(false);density.SelectedIndexChanged+=(s,e)=>grid.SetDensity(density.SelectedIndex==0);
  FormClosing+=(s,e)=>{if(applying){e.Cancel=true;closePending=true;queued=null;lifetime.Cancel();hint.Text="Finishing current verified artwork write...";return;}closed=true;lifetime.Cancel();if(altToken!=null)altToken.Cancel();};
  FormClosed+=(s,e)=>{closed=true;foreach(var x in entries)if(x.thumb!=null)x.thumb.Dispose();DisposeChoices();};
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
  var knownIds=new HashSet<string>(known.Select(c=>c.identifier),StringComparer.OrdinalIgnoreCase);
  foreach(var id in installed.Where(x=>!knownIds.Contains(x)&&SafeId(x))){token.ThrowIfCancellationRequested();try{
   var json=new JavaScriptSerializer();var meta=Obj(Get(Obj(Get(Obj(json.DeserializeObject(File.ReadAllText(Manager.Safe(sd,"Cores/"+id+"/core.json")))),"core")),"metadata"));var platforms=Get(meta,"platform_ids") as IEnumerable;var author=Convert.ToString(Get(meta,"author"));if(platforms==null)continue;
   foreach(var p in platforms){string pid=Convert.ToString(p);if(!SafeId(pid)||pid=="jtpatreon")continue;string name=null;try{var pl=Obj(Get(json.DeserializeObject(File.ReadAllText(Manager.Safe(sd,"Platforms/"+pid+".json"))) as Dictionary<string,object>,"platform"));name=Convert.ToString(Get(pl,"name"));}catch{}known.Add(new LibraryCore{identifier=id,platform_id=pid,platform=new LibraryPlatform{name=String.IsNullOrWhiteSpace(name)?CommunityPresentation.Friendly(pid)??pid:name},repository=new LibraryRepository{owner=author},version=Convert.ToString(Get(meta,"version"))});}
  }catch{}}
  foreach(var group in known.GroupBy(c=>c.platform_id,StringComparer.OrdinalIgnoreCase)){token.ThrowIfCancellationRequested();var c=group.OrderByDescending(x=>installed.Contains(x.identifier)).ThenBy(x=>x.Title,StringComparer.OrdinalIgnoreCase).First();bool hasCore=installed.Contains(c.identifier);long length;bool hasFile=artFiles.TryGetValue(c.platform_id,out length);ArtState state=!connected?ArtState.NoCard:hasCore?(hasFile?(length==171930?ArtState.Present:ArtState.Invalid):ArtState.Missing):ArtState.NotInstalled;result.Add(new Entry{core=c,installed=hasCore,state=state,path=connected?CommunityPresentation.PathFor(c,sd):null});}
  return new Inventory{rows=result.OrderBy(x=>x.Title,StringComparer.OrdinalIgnoreCase).ToArray(),ready=connected};
 }
 async Task Scan(LibraryCore selected,bool first){if(scanning||closed)return;scanning=true;int gen=++inventoryGeneration;stats.Text="Reading Pocket inventory...";try{
  var inventory=await Task.Run(()=>BuildInventory(lifetime.Token));if(closed||gen!=inventoryGeneration)return;
  foreach(var x in entries)if(x.thumb!=null)x.thumb.Dispose();entries=inventory.rows;ready=inventory.ready;ClearAlternatives();current=null;if(first&&(!ready||!entries.Any(x=>x.installed)))installedOnly.Checked=false;Filter(false);var e=selected==null?null:entries.FirstOrDefault(x=>String.Equals(x.core.platform_id,selected.platform_id,StringComparison.OrdinalIgnoreCase));if(e!=null&&(!installedOnly.Checked||e.installed))grid.SelectEntry(e,true);
 }catch(OperationCanceledException){}catch(Exception e){if(!closed)stats.Text="Could not read SD: "+e.Message;}finally{scanning=false;if(!closed)LoadVisible();}}
 Entry[] FilterRows(){string term=search.Text.Trim();int state=artFilter.SelectedIndex;return entries.Where(x=>(!installedOnly.Checked||x.installed)&&(state!=1||x.state==ArtState.Missing||x.state==ArtState.Invalid)&&(state!=2||x.state==ArtState.Present)&&(String.IsNullOrEmpty(term)||(x.Title+" "+x.core.platform_id+" "+x.core.identifier+" "+x.core.Author).IndexOf(term,StringComparison.OrdinalIgnoreCase)>=0)).ToArray();}
 void Filter(bool keepScroll){if(closed||initializing)return;var rows=FilterRows();grid.SetRows(rows,current,keepScroll);if(current!=null&&!rows.Contains(current)){current=null;ClearAlternatives();}UpdateStats(rows.Length);LoadVisible();}
 void UpdateStats(int count=-1){if(count<0)count=FilterRows().Length;int installed=entries.Count(x=>x.installed),has=entries.Count(x=>x.installed&&x.state==ArtState.Present),missing=entries.Count(x=>x.installed&&(x.state==ArtState.Missing||x.state==ArtState.Invalid));stats.Text=ready?count+" shown  |  "+installed+" installed  |  "+has+" with art  |  "+missing+" missing / invalid":count+" titles  |  Connect Pocket SD to see installed art";}
 static Bitmap ReadThumbnail(string file){using(var src=PocketArtwork.Decode(file)){if(src==null)return null;var dst=new Bitmap(200,63);using(var g=Graphics.FromImage(dst)){g.InterpolationMode=InterpolationMode.HighQualityBicubic;g.DrawImage(src,new Rectangle(0,0,200,63));}return dst;}}
 async void LoadVisible(){if(closed||scanning||thumbLoading)return;var batch=grid.VisibleEntries().Where(x=>x.state==ArtState.Present&&x.thumb==null).Take(8).Select(x=>Tuple.Create(x,x.revision)).ToArray();if(batch.Length==0)return;thumbLoading=true;int gen=inventoryGeneration;
  try{var loaded=await Task.Run(()=>{var list=new List<Tuple<Entry,int,Bitmap>>();foreach(var t in batch){if(lifetime.IsCancellationRequested)break;Bitmap img=null;try{img=ReadThumbnail(t.Item1.path);}catch{}list.Add(Tuple.Create(t.Item1,t.Item2,img));}return list;});foreach(var t in loaded){if(closed||gen!=inventoryGeneration||t.Item1.revision!=t.Item2){if(t.Item3!=null)t.Item3.Dispose();continue;}if(t.Item1.thumb!=null)t.Item1.thumb.Dispose();t.Item1.thumb=t.Item3;if(t.Item3==null)t.Item1.state=ArtState.Invalid;}if(!closed){grid.Invalidate();UpdateStats();}}
  finally{thumbLoading=false;if(!closed)LoadVisible();}
 }
 void DisposeChoices(){foreach(var c in alternatives){if(c.image.Image!=null){c.image.Image.Dispose();c.image.Image=null;}}foreach(Control c in choices.Controls.Cast<Control>().ToArray())c.Dispose();choices.Controls.Clear();alternatives.Clear();}
 void ClearAlternatives(){selectionGeneration++;if(altToken!=null){altToken.Cancel();altToken.Dispose();altToken=null;}DisposeChoices();actualSha=null;selectionTitle.Text="Select a title above";importArt.Enabled=false;hint.Text="Click an alternative to apply it immediately. Previous artwork is backed up automatically.";}
 void SelectEntry(Entry e){if(closed||e==null)return;current=e;ClearAlternatives();importArt.Enabled=e.installed&&ready;int gen=selectionGeneration;var options=CommunityPresentation.Options(e.core).GroupBy(x=>x.sha,StringComparer.OrdinalIgnoreCase).Select(g=>g.First()).ToArray();selectionTitle.Text=e.Title.ToUpperInvariant()+"   |   "+options.Length+" ALTERNATIVES   |   CLICK ART TO APPLY";hint.Text=!e.installed?"Install this platform to apply artwork. You can preview alternatives.":options.Length==0?"No alternate artwork indexed for this platform.":"Click any alternative; the previous marquee is backed up automatically.";
  altToken=CancellationTokenSource.CreateLinkedTokenSource(lifetime.Token);var token=altToken.Token;
  foreach(var o in options){var c=new Choice{option=o,panel=new Panel{Size=new Size(156,66),Margin=new Padding(3),BackColor=ArcadeTheme.Card,Cursor=e.installed&&ready?Cursors.Hand:Cursors.Default},image=new PictureBox{Bounds=new Rectangle(3,3,150,47),SizeMode=PictureBoxSizeMode.Zoom,BackColor=Color.Black},label=new Label{Bounds=new Rectangle(4,50,148,16),AutoEllipsis=true,ForeColor=ArcadeTheme.Ink,Font=ArcadeTheme.Body(7.5f),Text=o.label}};c.panel.Controls.AddRange(new Control[]{c.image,c.label});c.panel.Click+=(s,a)=>Choose(e,o);c.image.Click+=(s,a)=>Choose(e,o);c.label.Click+=(s,a)=>Choose(e,o);choices.Controls.Add(c.panel);alternatives.Add(c);LoadChoice(c,gen,token);}
  ReadCurrentSha(e,gen,token);
 }
 async void ReadCurrentSha(Entry e,int gen,CancellationToken token){int rev=e.revision;try{string sha=await Task.Run(()=>e.state==ArtState.Present?CommunityPresentation.CurrentArtSha(e.path):null);if(!closed&&!token.IsCancellationRequested&&gen==selectionGeneration&&rev==e.revision){actualSha=sha;PaintChoices();}}catch{}}
 async void LoadChoice(Choice c,int gen,CancellationToken token){Bitmap bm=null;bool acquired=false;try{await altSlots.WaitAsync(token);acquired=true;bm=await Task.Run(()=>ReadThumbnail(CommunityPresentation.GetArt(c.option,token)),token);if(closed||token.IsCancellationRequested||gen!=selectionGeneration){if(bm!=null)bm.Dispose();return;}c.image.Image=bm;if(bm==null)c.label.Text="Not available";}catch(OperationCanceledException){if(bm!=null)bm.Dispose();}catch{if(!closed&&!token.IsCancellationRequested&&gen==selectionGeneration)c.label.Text="Unavailable | "+c.option.label;}finally{if(acquired)altSlots.Release();}}
 void PaintChoices(){foreach(var c in alternatives){bool applied=String.Equals(actualSha,c.option.sha,StringComparison.OrdinalIgnoreCase);bool pending=queued!=null&&queued.entry==current&&queued.art!=null&&queued.art.sha==c.option.sha;c.panel.BackColor=applied?Color.FromArgb(30,86,77):pending?Color.FromArgb(70,56,25):ArcadeTheme.Card;c.label.ForeColor=applied?ArcadeTheme.Cyan:pending?ArcadeTheme.Gold:ArcadeTheme.Ink;c.label.Text=(applied?"CHOSEN | ":pending?"QUEUED | ":"")+c.option.label;}}
 void Choose(Entry e,CommunityArtOption o){Enqueue(new ApplyRequest{entry=e,art=o});}
 async void Enqueue(ApplyRequest choice){var e=choice.entry;if(scanning){hint.Text="Reading the SD inventory; please wait a moment.";return;}if(closed||!ready||!e.installed){if(!closed)hint.Text="Connect the SD and install this platform to change artwork.";return;}queued=choice;PaintChoices();if(applying)return;applying=true;try{
  while(queued!=null&&!lifetime.IsCancellationRequested){var request=queued;queued=null;var target=request.entry;var art=request.art;string label=art==null?"Your grayscale marquee":art.label;hint.Text="Applying "+target.Title+" | "+label+"...";Bitmap bm=null;
   try{bm=await Task.Run(()=>{if(art==null)CommunityPresentation.ApplyCustomArt(target.core,sd,request.custom,sandbox,lifetime.Token);else CommunityPresentation.ApplyArt(target.core,sd,art,sandbox,lifetime.Token);return ReadThumbnail(CommunityPresentation.PathFor(target.core,sd));});if(closed){if(bm!=null)bm.Dispose();break;}target.revision++;if(target.thumb!=null)target.thumb.Dispose();target.thumb=bm;target.state=bm==null?ArtState.Invalid:ArtState.Present;if(current==target){actualSha=art==null?null:art.sha;hint.Text="Applied and verified | "+label;}grid.Invalidate();UpdateStats();if(artFilter.SelectedIndex==1){Filter(true);hint.Text="Applied and verified | "+label;}}
   catch(OperationCanceledException){if(bm!=null)bm.Dispose();}catch(Exception ex){if(!closed)hint.Text="Could not apply marquee: "+ex.Message;}if(!closed)PaintChoices();
  }
 }finally{applying=false;if(closePending&&!closed){try{BeginInvoke(new Action(()=>Close()));}catch{}}}}
}

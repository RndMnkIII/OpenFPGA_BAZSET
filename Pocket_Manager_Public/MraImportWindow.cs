using System;
using System.IO;
using System.Linq;
using System.Drawing;
using System.Windows.Forms;
using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;

internal sealed class MraImportWindow:Form {
 readonly Catalog catalog;
 readonly TextBox source=new TextBox(),output=new TextBox(),report=new TextBox();
 readonly ListBox files=new ListBox{SelectionMode=SelectionMode.MultiExtended,AllowDrop=true};
 readonly Button add=ArcadeTheme.Button("Import MRA files"),folder=ArcadeTheme.Button("Import folder"),remove=ArcadeTheme.Button("Remove selected"),clear=ArcadeTheme.Button("Clear"),build=ArcadeTheme.Button("Build ROMs",true),stop=ArcadeTheme.Button("Stop safely");
 readonly ProgressBar progress=new ProgressBar{Dock=DockStyle.Fill};
 readonly Button sourceBrowse=ArcadeTheme.Button("Browse"),outputBrowse=ArcadeTheme.Button("Browse");
 CancellationTokenSource active;
 List<string> runLog;
 static string Preferences{get{return Path.Combine(Manager.Data,"mra-import-list.txt");}}
 public MraImportWindow(Catalog c,string localMame){
  catalog=c;Text="BAZSET Pocket Manager | MRA Import";StartPosition=FormStartPosition.CenterParent;MinimumSize=new Size(720,530);ClientSize=new Size(900,620);BackColor=ArcadeTheme.Bg;ForeColor=ArcadeTheme.Ink;Font=ArcadeTheme.Body(10);AllowDrop=true;
  var table=new TableLayoutPanel{Dock=DockStyle.Fill,Padding=new Padding(14),ColumnCount=3,RowCount=9};
  table.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute,130));table.ColumnStyles.Add(new ColumnStyle(SizeType.Percent,100));table.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute,95));
  foreach(int h in new[]{32,32,34,34,42})table.RowStyles.Add(new RowStyle(SizeType.Absolute,h));
  table.RowStyles.Add(new RowStyle(SizeType.Percent,43));table.RowStyles.Add(new RowStyle(SizeType.Absolute,38));table.RowStyles.Add(new RowStyle(SizeType.Percent,57));table.RowStyles.Add(new RowStyle(SizeType.Absolute,20));
  var heading=ArcadeTheme.Label("Side-load MRA files",ArcadeTheme.Cyan,ArcadeTheme.Body(18,FontStyle.Bold));heading.Dock=DockStyle.Fill;table.Controls.Add(heading,0,0);table.SetColumnSpan(heading,3);
  var info=ArcadeTheme.Label("Export ROMs from your own MAME ZIPs. No downloads or automatic SD writes.",ArcadeTheme.Muted,ArcadeTheme.Body(10));info.Dock=DockStyle.Fill;table.Controls.Add(info,0,1);table.SetColumnSpan(info,3);
  source.Text=localMame??"";source.Dock=output.Dock=DockStyle.Fill;
  table.Controls.Add(ArcadeTheme.Label("MAME ZIP folder",ArcadeTheme.Ink,ArcadeTheme.Body(9)),0,2);table.Controls.Add(source,1,2);table.Controls.Add(sourceBrowse,2,2);
  table.Controls.Add(ArcadeTheme.Label("Export folder",ArcadeTheme.Ink,ArcadeTheme.Body(9)),0,3);table.Controls.Add(output,1,3);table.Controls.Add(outputBrowse,2,3);
  var tools=new FlowLayoutPanel{Dock=DockStyle.Fill,WrapContents=false,AutoScroll=true};tools.Controls.AddRange(new Control[]{add,folder,remove,clear});table.Controls.Add(tools,0,4);table.SetColumnSpan(tools,3);
  files.Dock=DockStyle.Fill;files.BackColor=ArcadeTheme.Panel;files.ForeColor=ArcadeTheme.Ink;files.HorizontalScrollbar=true;table.Controls.Add(files,0,5);table.SetColumnSpan(files,3);
  var actions=new FlowLayoutPanel{Dock=DockStyle.Fill,WrapContents=false};actions.Controls.AddRange(new Control[]{build,stop});table.Controls.Add(actions,0,6);table.SetColumnSpan(actions,3);stop.Enabled=false;
  report.Dock=DockStyle.Fill;report.Multiline=true;report.ReadOnly=true;report.ScrollBars=ScrollBars.Both;report.WordWrap=false;report.BackColor=ArcadeTheme.Panel;report.ForeColor=ArcadeTheme.Ink;report.Font=new Font("Consolas",9);table.Controls.Add(report,0,7);table.SetColumnSpan(report,3);
  table.Controls.Add(progress,0,8);table.SetColumnSpan(progress,3);Controls.Add(table);
  sourceBrowse.Click+=(s,e)=>Browse(source,"Choose your MAME ZIP directory");outputBrowse.Click+=(s,e)=>Browse(output,"Choose a folder for exported ROMs");
  add.Click+=(s,e)=>{using(var dialog=new OpenFileDialog{Filter="MiSTer arcade definitions (*.mra)|*.mra",Multiselect=true,CheckFileExists=true})if(dialog.ShowDialog(this)==DialogResult.OK)AddPaths(dialog.FileNames);};
  folder.Click+=(s,e)=>{using(var dialog=new FolderBrowserDialog{Description="Choose an MRA folder (including subfolders)"})if(dialog.ShowDialog(this)==DialogResult.OK)AddPaths(new[]{dialog.SelectedPath});};
  remove.Click+=(s,e)=>{foreach(var item in files.SelectedItems.Cast<object>().ToArray())files.Items.Remove(item);Remember();};
  clear.Click+=(s,e)=>{files.Items.Clear();Remember();};
  DragEventHandler drag=(s,e)=>e.Effect=active==null&&e.Data.GetDataPresent(DataFormats.FileDrop)?DragDropEffects.Copy:DragDropEffects.None;
  DragEventHandler drop=(s,e)=>{if(active==null&&e.Data.GetDataPresent(DataFormats.FileDrop))AddPaths((string[])e.Data.GetData(DataFormats.FileDrop));};
  DragEnter+=drag;DragDrop+=drop;files.DragEnter+=drag;files.DragDrop+=drop;
  stop.Click+=(s,e)=>{if(active!=null)active.Cancel();};build.Click+=async(s,e)=>await Run();
  FormClosing+=(s,e)=>{if(active!=null){e.Cancel=true;active.Cancel();}else Remember();};
  try{if(File.Exists(Preferences))foreach(string p in File.ReadAllLines(Preferences).Take(2000))if(File.Exists(p)&&String.Equals(Path.GetExtension(p),".mra",StringComparison.OrdinalIgnoreCase))files.Items.Add(p);}catch{}
  Log("Drop MRA files or folders here, choose an export folder, then Build ROMs.");
 }
 void Log(string s){report.AppendText(s+Environment.NewLine);if(runLog!=null)runLog.Add(DateTime.Now.ToString("HH:mm:ss")+" "+s);}
 void SaveRunLog(){
  if(runLog==null)return;var lines=runLog;runLog=null;
  try{string folder=Path.Combine(Manager.Data,"logs");Directory.CreateDirectory(folder);
   string path=Path.Combine(folder,"mra-"+DateTime.Now.ToString("yyyyMMdd-HHmmss")+"-"+Guid.NewGuid().ToString("N").Substring(0,6)+".txt");
   File.WriteAllLines(path,lines);Log("Activity log saved: "+path);
  }catch(Exception e){Log("Could not save activity log: "+e.Message);}
 }
 void Browse(TextBox box,string hint){using(var d=new FolderBrowserDialog{Description=hint,SelectedPath=box.Text})if(d.ShowDialog(this)==DialogResult.OK)box.Text=d.SelectedPath;}
 void Remember(){try{Directory.CreateDirectory(Manager.Data);File.WriteAllLines(Preferences,files.Items.Cast<string>().ToArray());}catch(Exception e){Log("Could not remember imports: "+e.Message);}}
 void AddPaths(IEnumerable<string> paths){try{var pending=new Stack<string>(paths.Reverse());int visited=0;while(pending.Count>0&&files.Items.Count<2000&&visited++<10000){string p=pending.Pop();if(Directory.Exists(p)){if((File.GetAttributes(p)&FileAttributes.ReparsePoint)!=0)continue;foreach(var f in Directory.EnumerateFiles(p,"*.mra"))pending.Push(f);foreach(var sub in Directory.EnumerateDirectories(p))pending.Push(sub);}else if(File.Exists(p)&&String.Equals(Path.GetExtension(p),".mra",StringComparison.OrdinalIgnoreCase)){p=Path.GetFullPath(p);if(!files.Items.Cast<string>().Contains(p,StringComparer.OrdinalIgnoreCase))files.Items.Add(p);}}if(pending.Count>0)Log("Import list limit reached; add remaining folders separately.");Remember();Log(files.Items.Count+" MRA file(s) in list.");}catch(Exception e){Log("Import: "+e.Message);}}
 void Lock(bool value){foreach(Control c in new Control[]{add,folder,remove,clear,build,source,output,sourceBrowse,outputBrowse,files})c.Enabled=!value;stop.Enabled=value;}
 async Task Run(){
  if(active!=null)return;string root=source.Text.Trim(),dest=output.Text.Trim();string[] selected=files.Items.Cast<string>().ToArray();
  if(selected.Length==0||!Directory.Exists(root)||!Directory.Exists(dest)){Log("Select MRA file(s), a MAME ZIP folder and an existing export folder.");return;}
  if(!LocalAgreement.Show(this))return;
  active=new CancellationTokenSource();var token=active.Token;Lock(true);progress.Maximum=selected.Length;progress.Value=0;int ok=0,failed=0;runLog=new List<string>();Log("MRA Import | Public v"+System.Reflection.Assembly.GetExecutingAssembly().GetName().Version+" | "+selected.Length+" recipe(s)");
  try{foreach(string p in selected){token.ThrowIfCancellationRequested();Log("BUILD "+Path.GetFileName(p));try{string summary=await Task.Run(()=>ImportedMra.Build(p,root,dest,catalog,token));Log(summary);ok++;}catch(OperationCanceledException){throw;}catch(Exception e){failed++;Log("FAILED: "+e.Message);}progress.Value=ok+failed;}Log("Finished: "+ok+" exported, "+failed+" failed.");}
  catch(OperationCanceledException){Log("Stopped. Completed exports were kept.");}finally{SaveRunLog();active.Dispose();active=null;Lock(false);}
 }
}

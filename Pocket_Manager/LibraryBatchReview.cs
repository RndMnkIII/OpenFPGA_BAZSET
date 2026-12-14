using System;
using System.IO;
using System.Linq;
using System.Drawing;
using System.Collections.Generic;
using System.Web.Script.Serialization;
using System.Windows.Forms;
public sealed class LibraryBatchPreferences {
 public string[] categories=new[]{"Arcade","Arcade Multi"}; public string[] excluded=new string[0];
 static string FileName{get{return Path.Combine(Manager.Data,"library-batch.json");}}
 public static LibraryBatchPreferences Load(){try{if(File.Exists(FileName)){var p=new JavaScriptSerializer().Deserialize<LibraryBatchPreferences>(File.ReadAllText(FileName));if(p!=null&&p.categories!=null&&p.excluded!=null)return p;}}catch{}return new LibraryBatchPreferences();}
 public void Save(){try{Directory.CreateDirectory(Manager.Data);string tmp=FileName+"."+Guid.NewGuid().ToString("N")+".tmp";File.WriteAllText(tmp,new JavaScriptSerializer().Serialize(this));if(File.Exists(FileName))File.Replace(tmp,FileName,null);else File.Move(tmp,FileName);}catch{}}
}
public static class LibraryBatchReview {
 public static LibraryCore[] Choose(IWin32Window owner,LibraryCore[] entries){var prefs=LibraryBatchPreferences.Load();var excluded=new HashSet<string>(prefs.excluded,StringComparer.OrdinalIgnoreCase);var all=LibraryService.LatestEligible(entries);using(var form=new Form{Text="Unattended Library batch",ClientSize=new Size(900,570),MinimumSize=new Size(850,540),StartPosition=FormStartPosition.CenterParent,BackColor=ArcadeTheme.Bg,ForeColor=ArcadeTheme.Ink,Font=ArcadeTheme.Body(10)}){
  var header=ArcadeTheme.Label("BUILD YOUR POCKET COLLECTION",ArcadeTheme.Cyan,ArcadeTheme.Font("Russo",20));header.SetBounds(16,10,868,38);var sub=ArcadeTheme.Label("Choose categories, then exclude any individual core. Only latest eligible packages are queued; current installs are skipped.",ArcadeTheme.Muted,ArcadeTheme.Body(9));sub.SetBounds(16,49,868,36);
  var categories=new CheckedListBox{Bounds=new Rectangle(16,92,250,386),BackColor=ArcadeTheme.Panel,ForeColor=ArcadeTheme.Ink,CheckOnClick=true};var cores=new CheckedListBox{Bounds=new Rectangle(278,92,605,386),BackColor=ArcadeTheme.Panel,ForeColor=ArcadeTheme.Ink,CheckOnClick=true};var categoryNames=all.Select(c=>c.Category).Distinct().OrderBy(c=>c=="Arcade"?0:c=="Arcade Multi"?1:2).ThenBy(c=>c).ToArray();
  foreach(var cat in categoryNames)categories.Items.Add(cat+" ("+all.Count(c=>c.Category==cat)+")",prefs.categories.Contains(cat,StringComparer.OrdinalIgnoreCase));var select=ArcadeTheme.Button("Include all shown");select.SetBounds(16,489,145,34);var none=ArcadeTheme.Button("Exclude all shown");none.SetBounds(169,489,145,34);var ok=ArcadeTheme.Button("Start batch",true);ok.SetBounds(595,489,170,34);var cancel=ArcadeTheme.Button("Cancel");cancel.SetBounds(773,489,111,34);cancel.DialogResult=DialogResult.Cancel;var summary=ArcadeTheme.Label("",ArcadeTheme.Gold,ArcadeTheme.Body(10,FontStyle.Bold));summary.SetBounds(16,535,868,26);
  LibraryCore[] visible=new LibraryCore[0];bool populating=false;Action count=()=>{summary.Text=cores.CheckedItems.Count+" core packages selected | Game files follow your configured asset source | Existing cores preserved";ok.Enabled=cores.CheckedItems.Count>0;};
  Action rebuild=()=>{populating=true;var cats=categories.CheckedIndices.Cast<int>().Select(i=>categoryNames[i]).ToArray();visible=all.Where(c=>cats.Contains(c.Category)).ToArray();cores.Items.Clear();foreach(var c in visible)cores.Items.Add(c.Title+" | "+c.Author+" | "+c.version+" | "+c.identifier.Split('.').Last(),!excluded.Contains(c.identifier));populating=false;count();};
  categories.ItemCheck+=(s,e)=>{if(form.IsHandleCreated)form.BeginInvoke(rebuild);};cores.ItemCheck+=(s,e)=>{if(populating)return;string id=visible[e.Index].identifier;if(e.NewValue==CheckState.Checked)excluded.Remove(id);else excluded.Add(id);if(form.IsHandleCreated)form.BeginInvoke(count);};select.Click+=(s,e)=>{for(int i=0;i<visible.Length;i++)cores.SetItemChecked(i,true);};none.Click+=(s,e)=>{for(int i=0;i<visible.Length;i++)cores.SetItemChecked(i,false);};ok.Click+=(s,e)=>{form.DialogResult=DialogResult.OK;form.Close();};form.Controls.AddRange(new Control[]{header,sub,categories,cores,select,none,ok,cancel,summary});rebuild();if(form.ShowDialog(owner)!=DialogResult.OK)return new LibraryCore[0];prefs.categories=categories.CheckedIndices.Cast<int>().Select(i=>categoryNames[i]).ToArray();prefs.excluded=excluded.ToArray();prefs.Save();return cores.CheckedIndices.Cast<int>().Select(i=>visible[i]).ToArray();
 }}
}

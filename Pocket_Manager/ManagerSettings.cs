using System;
using System.IO;
using System.Net;
using System.Drawing;
using System.Windows.Forms;
using System.Web.Script.Serialization;
class TimedWebClient:WebClient {protected override WebRequest GetWebRequest(Uri address){var r=base.GetWebRequest(address);r.Timeout=18000;r.CachePolicy=new System.Net.Cache.RequestCachePolicy(System.Net.Cache.RequestCacheLevel.NoCacheNoStore);var h=r as HttpWebRequest;if(h!=null)h.ReadWriteTimeout=30000;return r;}}
public sealed class ManagerSettings {
 public string sortOrder="title",tileSize="standard"; public bool offline;public bool onlineRoms=true;public string releaseFolder="";public string[] excluded=new string[0];public bool profileSelectionActive;public string[] profileSelected=new string[0];
 static string FileName{get{return Path.Combine(Manager.Data,"settings.json");}}
 public static ManagerSettings Load(){try{if(File.Exists(FileName))return new JavaScriptSerializer().Deserialize<ManagerSettings>(File.ReadAllText(FileName));}catch{}return new ManagerSettings();}
 public void Save(){Directory.CreateDirectory(Manager.Data);File.WriteAllText(FileName,new JavaScriptSerializer().Serialize(this));Manager.NetworkDisabled=offline;}
 public bool Edit(IWin32Window owner){using(var form=new Form{Text="BAZSET Pocket Manager - Offline & Updates",ClientSize=new Size(670,365),StartPosition=FormStartPosition.CenterParent,BackColor=ArcadeTheme.Bg,ForeColor=ArcadeTheme.Ink,Font=ArcadeTheme.Body(10),FormBorderStyle=FormBorderStyle.FixedDialog,MaximizeBox=false,MinimizeBox=false}){
 var h=ArcadeTheme.Label("OFFLINE & UPDATES",ArcadeTheme.Gold,ArcadeTheme.Font("Russo",20));h.SetBounds(20,14,630,34);form.Controls.Add(h);
 var check=new CheckBox{Text="Work offline - never contact GitHub",Checked=offline,ForeColor=ArcadeTheme.Ink,BackColor=ArcadeTheme.Bg,Font=ArcadeTheme.Body(11,FontStyle.Bold),UseCompatibleTextRendering=true,Bounds=new Rectangle(21,53,620,30)};form.Controls.Add(check);
 var desc=ArcadeTheme.Label("Use the last verified catalogue, cached release ZIPs and local converters. New downloads are skipped when unavailable.",ArcadeTheme.Muted,ArcadeTheme.Body(10));desc.AutoEllipsis=false;desc.SetBounds(20,87,630,47);form.Controls.Add(desc);
 var online=new CheckBox{Text="Online game files first (exact checksum; local MAME fallback)",Checked=onlineRoms,ForeColor=ArcadeTheme.Ink,Bounds=new Rectangle(21,137,630,32)};form.Controls.Add(online);var source=ArcadeTheme.Button("Game file source");source.SetBounds(20,307,150,35);source.Click+=(s,e)=>CommunitySourceConfig.Edit(form);form.Controls.Add(source);
 var title=ArcadeTheme.Label("LOCAL RELEASE ZIP FOLDER (OPTIONAL)",ArcadeTheme.Cyan,ArcadeTheme.Body(9,FontStyle.Bold));title.SetBounds(20,185,620,25);form.Controls.Add(title);
 var field=new TextBox{Text=releaseFolder??"",Font=ArcadeTheme.Body(11),BackColor=ArcadeTheme.Panel,ForeColor=ArcadeTheme.Ink,Bounds=new Rectangle(20,215,505,31),BorderStyle=BorderStyle.FixedSingle,AutoSize=false};form.Controls.Add(field);
 var browse=ArcadeTheme.Button("Browse...");browse.AutoSize=false;browse.SetBounds(536,214,113,33);browse.Click+=(s,e)=>{using(var d=new FolderBrowserDialog{Description="Select a folder containing official BAZSET release ZIP files",ShowNewFolderButton=false}){if(Directory.Exists(field.Text))d.SelectedPath=field.Text;if(d.ShowDialog()==DialogResult.OK)field.Text=d.SelectedPath;}};form.Controls.Add(browse);
 var note=ArcadeTheme.Label("Locally selected ZIPs are accepted only when their SHA-256 matches the catalogue.",ArcadeTheme.Muted,ArcadeTheme.Body(9));note.SetBounds(20,255,630,27);form.Controls.Add(note);
 var ok=ArcadeTheme.Button("SAVE SETTINGS",true);ok.AutoSize=false;ok.SetBounds(484,307,165,38);ok.DialogResult=DialogResult.OK;form.Controls.Add(ok);var cancel=ArcadeTheme.Button("Cancel");cancel.AutoSize=false;cancel.SetBounds(380,307,94,38);cancel.DialogResult=DialogResult.Cancel;form.Controls.Add(cancel);
 form.AcceptButton=ok;form.CancelButton=cancel;if(form.ShowDialog(owner)!=DialogResult.OK)return false;offline=check.Checked;onlineRoms=online.Checked;releaseFolder=field.Text.Trim();Save();return true;
 }}
}

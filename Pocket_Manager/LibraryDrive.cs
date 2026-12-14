using System;
using System.IO;
using System.Linq;
using System.Drawing;
using System.Collections.Generic;
using System.Windows.Forms;

public static class LibraryDrive {
 public static bool Ready(string path){try{LibraryService.ValidateSD(path,false);return true;}catch{return false;}}
 sealed class Choice {
  public string root,label,format;public long free;public bool recommended,supported;
  public override string ToString(){return root+"   "+(String.IsNullOrWhiteSpace(label)?"Unlabelled":label)+"   |   "+format+"   |   "+(free/1073741824.0).ToString("0.0")+" GB free"+(!supported?"   |   incompatible - FAT32/exFAT needed":recommended?"   |   Pocket / removable":"   |   confirm external drive");}
 }
 static Choice[] List(){var items=new List<Choice>();foreach(var drive in DriveInfo.GetDrives()){try{if(drive.DriveType!=DriveType.Fixed&&drive.DriveType!=DriveType.Removable)continue;string path=drive.RootDirectory.FullName;try{LibraryService.ValidateSD(path,false,false);}catch{continue;}bool pocket=Directory.Exists(Path.Combine(path,"Cores"))&&Directory.Exists(Path.Combine(path,"Platforms"));items.Add(new Choice{root=path,label=drive.VolumeLabel,format=drive.DriveFormat,free=drive.AvailableFreeSpace,supported=PocketCardSetup.SupportedFormat(drive.DriveFormat),recommended=pocket||drive.DriveType==DriveType.Removable});}catch{}}return items.OrderByDescending(x=>x.recommended).ThenBy(x=>x.root).ToArray();}
 public static string Suggest(){var items=List().Where(x=>x.recommended&&x.supported).ToArray();return items.Length==1?items[0].root:null;}
 public static string Choose(IWin32Window owner,string current){string result=null;using(var f=new Form{Text="Connect your Pocket SD card",ClientSize=new Size(590,330),MinimumSize=new Size(550,330),StartPosition=FormStartPosition.CenterParent,BackColor=ArcadeTheme.Bg,ForeColor=ArcadeTheme.Ink,Font=ArcadeTheme.Body(10),FormBorderStyle=FormBorderStyle.FixedDialog,MaximizeBox=false,MinimizeBox=false}){
  var head=ArcadeTheme.Label("SELECT POCKET SD CARD",ArcadeTheme.Cyan,ArcadeTheme.Font("Russo",19));head.SetBounds(18,12,555,37);
  var hint=ArcadeTheme.Label("",ArcadeTheme.Gold,ArcadeTheme.Body(9,FontStyle.Bold));hint.SetBounds(18,53,555,47);
  var list=new ListBox{Bounds=new Rectangle(18,106,554,133),BackColor=ArcadeTheme.Panel,ForeColor=ArcadeTheme.Ink,BorderStyle=BorderStyle.FixedSingle,Font=ArcadeTheme.Body(10)};
  var scan=ArcadeTheme.Button("Rescan drives");scan.SetBounds(18,258,140,34);var ok=ArcadeTheme.Button("Use selected drive",true);ok.SetBounds(264,258,155,34);var cancel=ArcadeTheme.Button("Cancel");cancel.SetBounds(430,258,140,34);
  f.Controls.AddRange(new Control[]{head,hint,list,scan,ok,cancel});f.CancelButton=cancel;cancel.DialogResult=DialogResult.Cancel;f.AcceptButton=ok;
  string lastSignature=null;Action refresh=()=>{var items=List();string signature=String.Join("|",items.Select(x=>x.root+x.label+x.format+x.recommended));if(signature!=lastSignature){string selected=(list.SelectedItem as Choice)==null?current:((Choice)list.SelectedItem).root;list.Items.Clear();list.Items.AddRange(items.Cast<object>().ToArray());int chosen=Array.FindIndex(items,x=>String.Equals(x.root,selected,StringComparison.OrdinalIgnoreCase));if(chosen<0&&items.Length==1)chosen=0;list.SelectedIndex=chosen;lastSignature=signature;}hint.Text=items.Length==0?"NO SD CARD DETECTED. Insert your Pocket SD card; this list refreshes automatically.":"Choose your Pocket card's drive letter. Windows system, network and optical drives are excluded.";hint.ForeColor=items.Length==0?ArcadeTheme.Gold:ArcadeTheme.Muted;var chosenItem=list.SelectedItem as Choice;if(chosenItem!=null&&!chosenItem.supported){hint.Text="This drive is "+chosenItem.format+". Pocket needs FAT32 or exFAT; format a blank card separately in Windows. No data will be erased here.";hint.ForeColor=ArcadeTheme.Gold;}ok.Enabled=chosenItem!=null&&chosenItem.supported;};
  list.SelectedIndexChanged+=(s,e)=>{var item=list.SelectedItem as Choice;ok.Enabled=item!=null&&item.supported;if(item!=null&&!item.supported){hint.Text="This drive is "+item.format+". Pocket needs FAT32 or exFAT; format a blank card separately in Windows. No data will be erased here.";hint.ForeColor=ArcadeTheme.Gold;}else if(item!=null){hint.Text="Select your Pocket card. Missing expected folders can be prepared automatically.";hint.ForeColor=ArcadeTheme.Muted;}};scan.Click+=(s,e)=>{lastSignature=null;refresh();};Action accept=()=>{var item=list.SelectedItem as Choice;if(item==null||!item.supported)return;if(!Ready(item.root)){refresh();return;}result=item.root;f.DialogResult=DialogResult.OK;f.Close();};ok.Click+=(s,e)=>accept();list.DoubleClick+=(s,e)=>accept();using(var timer=new System.Windows.Forms.Timer{Interval=1200}){timer.Tick+=(s,e)=>refresh();f.Shown+=(s,e)=>{refresh();timer.Start();};f.ShowDialog(owner);timer.Stop();}
 }return result;}
}

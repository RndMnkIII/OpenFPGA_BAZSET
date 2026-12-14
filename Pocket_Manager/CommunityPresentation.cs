using System;
using System.IO;
using System.Net;
using System.Linq;
using System.Drawing;
using System.Collections.Generic;
using System.Windows.Forms;
using System.Threading.Tasks;
using System.Text;
using System.Text.RegularExpressions;
using System.Security.Cryptography;
using System.Web.Script.Serialization;

public sealed class CommunityArtOption {
 public string label,repo,@ref,path,sha;
 public override string ToString(){return label;}
}
public sealed class CommunityArtIndex {
 public Dictionary<string,string> names;
 public Dictionary<string,CommunityArtOption[]> art;
}
public static class CommunityPresentation {
 static readonly Lazy<CommunityArtIndex> index=new Lazy<CommunityArtIndex>(()=>new JavaScriptSerializer{MaxJsonLength=8*1024*1024}.Deserialize<CommunityArtIndex>(File.ReadAllText(Path.Combine(Manager.Home,"theme","community-platform-art.json"))));
 static bool Id(string name){return !String.IsNullOrEmpty(name)&&Regex.IsMatch(name,@"^[A-Za-z0-9_.-]+$")&&name!="."&&name!="..";}
 public static string Friendly(string id){try{string title;if(Id(id)&&index.Value.names.TryGetValue(id.ToLowerInvariant(),out title))return title;}catch{}return null;}
 static bool Raw(string name,LibraryCore c){return String.IsNullOrWhiteSpace(name)||String.Equals(name,c.platform_id,StringComparison.OrdinalIgnoreCase)||String.Equals(name,c.identifier,StringComparison.OrdinalIgnoreCase)||String.Equals(name,c.identifier.Split('.').Last(),StringComparison.OrdinalIgnoreCase);}
 public static string Title(LibraryCore c){string name=c.platform==null?null:c.platform.name;return Raw(name,c)?Friendly(c.platform_id)??(String.IsNullOrWhiteSpace(name)?c.identifier:name):name;}
 public static string PathFor(LibraryCore c,string sd){if(!Id(c.platform_id))throw new Exception("Invalid platform ID.");return Manager.Safe(sd,"Platforms/_images/"+c.platform_id+".bin");}
 public static CommunityArtOption[] Options(LibraryCore c){try{CommunityArtOption[] a;if(Id(c.platform_id)&&index.Value.art.TryGetValue(c.platform_id.ToLowerInvariant(),out a))return a;}catch{}return new CommunityArtOption[0];}
 public static string Backup(string sd,string rel){string dest=Manager.Safe(sd,rel);if(!File.Exists(dest))return null;string dir=Path.Combine(Manager.Data,"library-backups","presentation-"+DateTime.Now.ToString("yyyyMMdd-HHmmss")+"-"+Guid.NewGuid().ToString("N").Substring(0,8));string backup=Manager.Safe(dir,rel);Directory.CreateDirectory(Path.GetDirectoryName(backup));string hash=Manager.Hash(dest);File.Copy(dest,backup);if(!Manager.Match(backup,hash))throw new Exception("Backup verification failed.");return backup;}
 // An exFAT/FAT-compatible same-directory replacement with an intact original until verification.
 public static void WriteVerified(string source,string dest,string hash, bool renameOnly=false){
  Directory.CreateDirectory(Path.GetDirectoryName(dest));string tmp=dest+".bpm-"+Guid.NewGuid().ToString("N")+".tmp",old=tmp+".original";bool moved=false,placed=false;
  try{File.Copy(source,tmp);if(!Manager.Match(tmp,hash))throw new Exception("SD copy integrity failed.");
   if(File.Exists(dest)){if(!renameOnly){try{File.Replace(tmp,dest,old);placed=true;moved=true;}catch(PlatformNotSupportedException){}catch(IOException){if(!File.Exists(tmp)||File.Exists(old)||!File.Exists(dest))throw;}}
    if(!placed){File.Move(dest,old);moved=true;File.Move(tmp,dest);placed=true;}
   }else{File.Move(tmp,dest);placed=true;}
   if(!Manager.Match(dest,hash))throw new Exception("Destination checksum failed.");if(moved)File.Delete(old);
  }catch{if(moved&&File.Exists(old)){if(placed&&File.Exists(dest))File.Delete(dest);File.Move(old,dest);}else if(placed&&File.Exists(dest))File.Delete(dest);throw;}finally{try{File.Delete(tmp);}catch{}}
 }
 public static bool ApplyName(LibraryCore c,string sd,Action<string> log){if(!Id(c.platform_id))return false;string title=Friendly(c.platform_id);if(String.IsNullOrWhiteSpace(title))return false;string rel="Platforms/"+c.platform_id+".json",dest=Manager.Safe(sd,rel);if(!File.Exists(dest))return false;
  var serializer=new JavaScriptSerializer();var obj=serializer.Deserialize<Dictionary<string,object>>(File.ReadAllText(dest));var data=(Dictionary<string,object>)obj["platform"];string old=data.ContainsKey("name")?Convert.ToString(data["name"]):null;if(!Raw(old,c)||old==title)return false;data["name"]=title;string tmp=Path.Combine(Path.GetTempPath(),"bpm-name-"+Guid.NewGuid().ToString("N")+".json");try{File.WriteAllText(tmp,serializer.Serialize(obj),new UTF8Encoding(false));Backup(sd,rel);WriteVerified(tmp,dest,Manager.Hash(tmp));log("Pocket display name: "+old+" -> "+title);return true;}finally{try{File.Delete(tmp);}catch{}}
 }
 static bool ValidateOption(CommunityArtOption a){return a!=null&&new[]{"dyreschlock/pocket-platform-images","Shissa43/Analogue-Pocket-Platform-Art","terminator2k2/Analogue-Pocket-Core-Art"}.Contains(a.repo)&&Regex.IsMatch(a.@ref??"","^[0-9a-f]{40}$")&&Regex.IsMatch(a.sha??"","^[0-9a-f]{40}$")&&!String.IsNullOrEmpty(a.path)&&a.path.Split('/').All(x=>Id(x))&&a.path.EndsWith(".bin",StringComparison.OrdinalIgnoreCase);}
 static string BlobHash(byte[] b){using(var h=SHA1.Create()){byte[] prefix=Encoding.ASCII.GetBytes("blob "+b.Length+"\0");h.TransformBlock(prefix,0,prefix.Length,prefix,0);h.TransformFinalBlock(b,0,b.Length);return BitConverter.ToString(h.Hash).Replace("-","").ToLowerInvariant();}}
 static bool Valid(string path,CommunityArtOption a){try{if(!File.Exists(path)||new FileInfo(path).Length!=171930)return false;byte[] b=File.ReadAllBytes(path);return BlobHash(b)==a.sha&&Enumerable.Range(0,b.Length/2).All(i=>b[i*2+1]==0);}catch{return false;}}
 public static string GetArt(CommunityArtOption a){if(!ValidateOption(a))throw new Exception("Invalid artwork source.");string dir=Path.Combine(Manager.Data,"community-art-cache"),dest=Manager.Safe(dir,a.sha+".bin");if(Valid(dest,a))return dest;if(Manager.NetworkDisabled)throw new Exception("Offline: this marquee is not cached.");Directory.CreateDirectory(dir);string tmp=dest+"."+Guid.NewGuid().ToString("N")+".tmp";try{ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;var req=(HttpWebRequest)WebRequest.Create("https://raw.githubusercontent.com/"+a.repo+"/"+a.@ref+"/"+String.Join("/",a.path.Split('/').Select(Uri.EscapeDataString)));req.UserAgent="BAZSET-Pocket-Manager";req.Timeout=20000;req.ReadWriteTimeout=20000;using(var resp=(HttpWebResponse)req.GetResponse()){if(resp.ResponseUri.Scheme!="https"||resp.ContentLength>171930)throw new Exception("Invalid art response.");using(var st=resp.GetResponseStream())using(var outp=new FileStream(tmp,FileMode.CreateNew)){byte[] buf=new byte[8192];int n,total=0;while((n=st.Read(buf,0,buf.Length))>0){total+=n;if(total>171930)throw new Exception("Wrong marquee size.");outp.Write(buf,0,n);}}}if(!Valid(tmp,a))throw new Exception("Marquee checksum or grayscale format is incorrect.");WriteVerified(tmp,dest,Manager.Hash(tmp));return dest;}finally{try{File.Delete(tmp);}catch{}}}
 public static void ApplyArt(LibraryCore c,string sd,CommunityArtOption option,bool sandbox=false){LibraryService.ValidateSD(sd,sandbox);if(String.IsNullOrEmpty(LibraryService.Installed(c,sd)))throw new Exception("Install the selected core before changing its artwork.");if(!Options(c).Any(x=>x.sha==option.sha&&x.repo==option.repo&&x.path==option.path))throw new Exception("Artwork does not belong to this platform.");string source=GetArt(option),dest=PathFor(c,sd);if(Manager.Match(dest,Manager.Hash(source)))return;Backup(sd,"Platforms/_images/"+c.platform_id+".bin");WriteVerified(source,dest,Manager.Hash(source));}
}
public sealed class CommunityArtWindow:Form {
 readonly LibraryCore core;readonly string sd;readonly ListBox choices=new ListBox();readonly PictureBox preview=new PictureBox();readonly Label hint=new Label();readonly Button apply,source;int selectionGeneration;bool writing;
 public CommunityArtWindow(LibraryCore c,string card){core=c;sd=card;Text="Marquee studio | "+c.Title;ClientSize=new Size(850,490);MinimumSize=new Size(720,450);StartPosition=FormStartPosition.CenterParent;BackColor=ArcadeTheme.Bg;ForeColor=ArcadeTheme.Ink;Font=ArcadeTheme.Body(10);var root=new TableLayoutPanel{Dock=DockStyle.Fill,Padding=new Padding(20),ColumnCount=1,RowCount=5};root.RowStyles.Add(new RowStyle(SizeType.Absolute,55));root.RowStyles.Add(new RowStyle(SizeType.Absolute,90));root.RowStyles.Add(new RowStyle(SizeType.Percent,100));root.RowStyles.Add(new RowStyle(SizeType.Absolute,48));root.RowStyles.Add(new RowStyle(SizeType.Absolute,48));Controls.Add(root);
 var heading=ArcadeTheme.Label(c.Title+" | MARQUEE STUDIO",ArcadeTheme.Cyan,ArcadeTheme.Font("Russo",20));heading.Dock=DockStyle.Fill;root.Controls.Add(heading,0,0);
 choices.Dock=DockStyle.Fill;choices.BackColor=ArcadeTheme.Panel;choices.ForeColor=ArcadeTheme.Ink;choices.BorderStyle=BorderStyle.FixedSingle;choices.Items.Add("Current artwork on SD card");foreach(var a in CommunityPresentation.Options(c))choices.Items.Add(a);root.Controls.Add(choices,0,1);
 preview.Dock=DockStyle.Fill;preview.BackColor=Color.Black;preview.SizeMode=PictureBoxSizeMode.Zoom;root.Controls.Add(preview,0,2);hint.Dock=DockStyle.Fill;hint.ForeColor=ArcadeTheme.Muted;root.Controls.Add(hint,0,3);
 var bar=new FlowLayoutPanel{Dock=DockStyle.Fill,WrapContents=false};apply=ArcadeTheme.Button("Apply marquee",true);source=ArcadeTheme.Button("Artist repository");var close=ArcadeTheme.Button("Back");bar.Controls.AddRange(new Control[]{apply,source,close});root.Controls.Add(bar,0,4);apply.Enabled=false;source.Enabled=false;
 choices.SelectedIndexChanged+=async(s,e)=>await PreviewSelection();close.Click+=(s,e)=>Close();source.Click+=(s,e)=>{var a=choices.SelectedItem as CommunityArtOption;if(a!=null)System.Diagnostics.Process.Start("https://github.com/"+a.repo);};apply.Click+=async(s,e)=>{var a=choices.SelectedItem as CommunityArtOption;if(a==null||writing)return;if(MessageBox.Show(this,"Use this marquee for "+c.Title+"? Other cores using the same platform will share it. Existing artwork is backed up.","Apply marquee",MessageBoxButtons.OKCancel,MessageBoxIcon.Question)!=DialogResult.OK)return;writing=true;choices.Enabled=false;apply.Enabled=false;try{await Task.Run(()=>CommunityPresentation.ApplyArt(c,sd,a));hint.Text="Installed and verified on "+sd+" | "+a.label;}catch(Exception ex){hint.Text=ex.Message;}finally{writing=false;choices.Enabled=true;apply.Enabled=true;}};FormClosing+=(s,e)=>{if(writing)e.Cancel=true;};FormClosed+=(s,e)=>{selectionGeneration++;if(preview.Image!=null)preview.Image.Dispose();};Shown+=(s,e)=>{choices.SelectedIndex=0;choices.Focus();};
 }
 async Task PreviewSelection(){int gen=++selectionGeneration;var a=choices.SelectedItem as CommunityArtOption;apply.Enabled=false;source.Enabled=a!=null;hint.Text=a==null?"Reading installed marquee...":"Loading verified 521 x 165 grayscale artwork from "+a.label+"...";if(preview.Image!=null){preview.Image.Dispose();preview.Image=null;}Bitmap bmp=null;try{bmp=await Task.Run(()=>{string file=a==null?CommunityPresentation.PathFor(core,sd):CommunityPresentation.GetArt(a);return PocketArtwork.Decode(file);});if(IsDisposed||gen!=selectionGeneration){if(bmp!=null)bmp.Dispose();return;}preview.Image=bmp;hint.Text=bmp==null?"No marquee on the selected SD card. Select an artist's variant.":a==null?"Current SD artwork (actual Pocket grayscale preview).":a.label+" | 521 x 165 | verified artwork";apply.Enabled=a!=null&&bmp!=null&&Directory.Exists(sd)&&!String.IsNullOrEmpty(LibraryService.Installed(core,sd));}catch(Exception ex){if(!IsDisposed&&gen==selectionGeneration)hint.Text=ex.Message;}}
}

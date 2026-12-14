using System;
using System.IO;
using System.Linq;
using System.Text;
using System.Drawing;
using System.Diagnostics;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
public static class CardMaintenance {
 public static string ValidateTarget(string sd){
  LibraryService.ValidateSD(sd,false,false);string root=Path.GetPathRoot(Path.GetFullPath(sd));var drive=new DriveInfo(root);
  if(drive.DriveType!=DriveType.Removable&&!(Directory.Exists(Path.Combine(root,"Cores"))&&Directory.Exists(Path.Combine(root,"Assets"))&&Directory.Exists(Path.Combine(root,"Platforms"))))throw new IOException("Select a removable Pocket card or a drive with the Pocket folder structure.");
  return root;
 }
 static string PS(string s){return "'"+s.Replace("'","''")+"'";}
 static string Encoded(string s){return Convert.ToBase64String(Encoding.Unicode.GetBytes(s));}
 static string SerialGuard(string root,uint serial){return "$ErrorActionPreference='Stop'; $v=Get-CimInstance Win32_LogicalDisk -Filter "+PS("DeviceID='"+root.Substring(0,2)+"'")+"; if(-not $v -or ($v.VolumeSerialNumber -replace '-','') -ne "+PS(serial.ToString("X8"))+"){throw 'Selected card changed or cannot be identified; operation refused.'}; ";}
 static bool Mounted(string root){try{return new DriveInfo(root).IsReady&&Directory.Exists(root);}catch{return false;}}
 static string LogPath(string kind){string dir=Path.Combine(Manager.Data,"logs");Directory.CreateDirectory(dir);return Path.Combine(dir,kind+"-"+DateTime.Now.ToString("yyyyMMdd-HHmmss")+"-"+Guid.NewGuid().ToString("N").Substring(0,6)+".txt");}
 static int RunCheck(string root,uint serial,string log,bool repair){
  // Elevated Windows CHKDSK; no force dismount, sector scan, or format. EOF declines interactive prompts.
  LibraryService.RequireCard(root,serial,false);
  string drive=root.Substring(0,2);string command="chkdsk.exe "+drive+(repair?" /F":"")+" <NUL";
  string script="try{"+SerialGuard(root,serial)+"$out="+PS(log)+"; & cmd.exe /d /c "+PS(command)+" 2>&1 | Out-File -LiteralPath $out -Append -Encoding utf8; exit $LASTEXITCODE}catch{ $_ | Out-File -LiteralPath "+PS(log)+" -Append -Encoding utf8; exit 99}";
  var info=new ProcessStartInfo("powershell.exe","-NoProfile -NonInteractive -EncodedCommand "+Encoded(script)){UseShellExecute=true,Verb="runas",WindowStyle=ProcessWindowStyle.Hidden};
  using(var child=Process.Start(info)){if(child==null)throw new IOException("Windows did not start CHKDSK.");child.WaitForExit();return child.ExitCode;}
 }
 public static void ShowCheck(IWin32Window owner,string sd,Action<string> log){
  string root;uint serial;try{root=ValidateTarget(sd);serial=CommunityPresentation.ArtChange.Identity(root);}catch(Exception e){MessageBox.Show(owner,e.Message,"Select Pocket card");return;}
  using(var f=new Form{Text="Pocket SD health check",ClientSize=new Size(740,490),MinimumSize=new Size(600,400),StartPosition=FormStartPosition.CenterParent,BackColor=ArcadeTheme.Bg,ForeColor=ArcadeTheme.Ink,Font=ArcadeTheme.Body(10)}){
   var head=ArcadeTheme.Label("CHECK POCKET SD  |  "+root,ArcadeTheme.Cyan,ArcadeTheme.Font("Russo",18));head.Dock=DockStyle.Top;head.Height=42;
   var status=ArcadeTheme.Label("Scan checks the filesystem without changing it. Repair can alter damaged filesystem structures; back up first.",ArcadeTheme.Gold,ArcadeTheme.Body(10));status.Dock=DockStyle.Top;status.Height=52;
   var body=new TextBox{Multiline=true,ReadOnly=true,ScrollBars=ScrollBars.Both,WordWrap=false,Dock=DockStyle.Fill,BackColor=ArcadeTheme.Panel,ForeColor=ArcadeTheme.Ink,Font=new Font("Consolas",10)};
   var bar=new FlowLayoutPanel{Dock=DockStyle.Bottom,Height=50,Padding=new Padding(8),FlowDirection=FlowDirection.LeftToRight};var scan=ArcadeTheme.Button("Scan only",true);var fix=ArcadeTheme.Button("Repair filesystem");var close=ArcadeTheme.Button("Close");bar.Controls.AddRange(new Control[]{scan,fix,close});
   f.Controls.Add(body);f.Controls.Add(bar);f.Controls.Add(status);f.Controls.Add(head);bool running=false;string current=null;long seen=-1;
   using(var timer=new System.Windows.Forms.Timer{Interval=600}){
    Action update=()=>{try{if(current==null||!File.Exists(current))return;long length=new FileInfo(current).Length;if(length==seen)return;seen=length;using(var fs=new FileStream(current,FileMode.Open,FileAccess.Read,FileShare.ReadWrite))using(var sr=new StreamReader(fs)){body.Text=sr.ReadToEnd();body.SelectionStart=body.TextLength;body.ScrollToCaret();}}catch{}};
    timer.Tick+=(s,e)=>update();f.FormClosing+=(s,e)=>{if(running){e.Cancel=true;status.Text="CHKDSK is still running. Keep the card connected until Windows finishes.";}};close.Click+=(s,e)=>f.Close();
    Func<bool,Task> run=async repair=>{
     if(running)return;if(repair&&MessageBox.Show(f,"Repair the filesystem on "+root+"? CHKDSK /F may recover, truncate or remove corrupted filesystem entries. Back up important saves and files first. No forced dismount or formatting will be performed.","Confirm filesystem repair",MessageBoxButtons.YesNo,MessageBoxIcon.Warning,MessageBoxDefaultButton.Button2)!=DialogResult.Yes)return;
     try{LibraryService.RequireCard(root,serial,false);current=LogPath(repair?"sd-repair":"sd-check");File.WriteAllText(current,DateTime.Now.ToString("s")+" | "+root+" | card "+serial.ToString("X8")+" | CHKDSK "+(repair?"/F":"read-only")+Environment.NewLine);seen=-1;running=true;scan.Enabled=fix.Enabled=close.Enabled=false;status.Text="Waiting for Windows administrator approval, then checking the SD card...";timer.Start();
      int code=await Task.Run(()=>RunCheck(root,serial,current,repair));update();status.Text="Windows CHKDSK returned exit code "+code+". Read the result below before ejecting. Log: "+current;log("SD "+(repair?"repair":"scan")+" exit "+code+" | "+current);
     }catch(Exception e){status.Text="CHKDSK did not complete: "+e.Message;log(status.Text);try{if(current!=null)File.AppendAllText(current,status.Text+Environment.NewLine);}catch{}update();}
     finally{running=false;timer.Stop();scan.Enabled=fix.Enabled=close.Enabled=true;}
    };
    scan.Click+=async(s,e)=>await run(false);fix.Click+=async(s,e)=>await run(true);f.ShowDialog(owner);
   }
  }
 }
 public static void ShowEject(IWin32Window owner,string sd,Action<string> log){
  string root;uint serial;try{root=ValidateTarget(sd);serial=CommunityPresentation.ArtChange.Identity(root);}catch(Exception e){MessageBox.Show(owner,e.Message,"Select Pocket card");return;}
  using(var f=new Form{Text="Safely eject Pocket SD",ClientSize=new Size(480,150),StartPosition=FormStartPosition.CenterParent,BackColor=ArcadeTheme.Bg,ForeColor=ArcadeTheme.Ink}){
   var label=ArcadeTheme.Label("Asking Windows to safely eject "+root+"...",ArcadeTheme.Cyan,ArcadeTheme.Body(11));label.Dock=DockStyle.Fill;f.Controls.Add(label);bool busy=true;f.FormClosing+=(s,e)=>{if(busy)e.Cancel=true;};
   f.Shown+=async(s,e)=>{string result;try{result=await Task.Run(()=>{
    LibraryService.RequireCard(root,serial,false);string script=SerialGuard(root,serial)+"$shell=New-Object -ComObject Shell.Application; $item=$shell.NameSpace(17).ParseName("+PS(root.Substring(0,2))+"); if(-not $item){throw 'Windows cannot identify this volume'}; $item.InvokeVerb('Eject');";
    var info=new ProcessStartInfo("powershell.exe","-NoProfile -NonInteractive -STA -EncodedCommand "+Encoded(script)){UseShellExecute=false,CreateNoWindow=true};using(var p=Process.Start(info)){if(p==null)throw new IOException("Windows eject helper failed.");if(!p.WaitForExit(10000))return "Windows did not confirm ejection. Use the Windows Safely Remove Hardware tray icon.";if(p.ExitCode!=0)return "Windows refused eject; close any applications using the card and try again.";}
    for(int i=0;i<32;i++){if(!Mounted(root))return "Windows has unmounted "+root+". It is safe to remove the card.";Thread.Sleep(250);}
    return "Windows did not confirm ejection. Do not remove the card yet; use the Windows Safely Remove Hardware tray icon.";
   });}catch(Exception ex){result="Eject failed: "+ex.Message;}busy=false;label.Text=result;log(result);try{File.WriteAllText(LogPath("sd-eject"),DateTime.Now.ToString("s")+" | "+result);}catch{};var close=ArcadeTheme.Button("Close");close.Dock=DockStyle.Bottom;close.Click+=(o,x)=>f.Close();f.Controls.Add(close);};
   f.ShowDialog(owner);
  }
 }
}

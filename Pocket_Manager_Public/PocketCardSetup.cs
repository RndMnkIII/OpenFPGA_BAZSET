using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using System.Threading;
using System.Windows.Forms;

// Only creates documented empty directories. Never formats, partitions, deletes,
// overwrites, generates proprietary system data, or installs firmware.
public static class PocketCardSetup {
 static readonly string[] Folders={
  "Assets","Cores","Platforms","Saves","Memories","Presets","Settings","GB Studio","System",
  "Assets/_none","Saves/_none","Platforms/_images","Memories/Beta","GB Studio/Saves","System/Library","System/Library/Images"
 };
 public static string[] RequiredFolders{get{return (string[])Folders.Clone();}}
 public static bool SupportedFormat(string format){return String.Equals(format,"FAT32",StringComparison.OrdinalIgnoreCase)||String.Equals(format,"exFAT",StringComparison.OrdinalIgnoreCase);}
 public static void RequireFormat(string format){if(!SupportedFormat(format))throw new Exception("Pocket requires FAT32 or exFAT (recommended). This drive is "+(String.IsNullOrEmpty(format)?"unformatted or unknown":format)+". Format a blank card separately in Windows; this manager never formats or erases drives.");}
 public static bool IsStandardDirectory(string rel){return Folders.Contains(rel,StringComparer.OrdinalIgnoreCase);}
 public static string[] Missing(string sd,bool sandbox=false){
  CardValidation.ValidateSD(sd,sandbox);var list=new List<string>();
  // All required paths are preflighted before creating any directory.
  foreach(string rel in Folders){var path=Manager.Safe(sd,rel);if(File.Exists(path))throw new Exception("Cannot prepare this card: a file is blocking folder "+rel+". No files were altered.");if(!Directory.Exists(path))list.Add(rel);}
  return list.ToArray();
 }
 public static int Prepare(string sd,Action<string> log,bool sandbox=false,CancellationToken token=default(CancellationToken),uint? serial=null){
  token.ThrowIfCancellationRequested();serial=CardGuard.Pin(sd,sandbox,serial);var missing=Missing(sd,sandbox);int made=0;
  foreach(var rel in missing){token.ThrowIfCancellationRequested();string path=Manager.Safe(sd,rel);if(!Directory.Exists(path)){CardGuard.Check(sd,serial);Directory.CreateDirectory(path);made++;}}
  CardGuard.Check(sd,serial);if(Missing(sd,sandbox).Length!=0)throw new Exception("Some Pocket folders could not be created.");
  if(made>0&&log!=null)log("Pocket SD prepared: "+made+" standard directories created. Existing data untouched.");
  return made;
 }
 public static string Describe(string sd){try{CardValidation.ValidateSD(sd,false);int missing=Missing(sd).Length;string format=new DriveInfo(Path.GetPathRoot(Path.GetFullPath(sd))).DriveFormat;return missing==0?format+" | Pocket folder layout ready":format+" | "+missing+" folders missing; auto-prepare on install";}catch(Exception e){return e.Message;}}
 public static bool PrepareWithDialog(IWin32Window owner,ref string sd,Action<string> log){
  if(!CardDrive.Ready(sd)){string chosen=CardDrive.Choose(owner,sd);if(chosen==null)return false;sd=chosen;}
  try{var serial=CardGuard.Pin(sd,false,null);var missing=Missing(sd);if(missing.Length==0){if(log!=null)log("Pocket SD is already prepared.");MessageBox.Show(owner,"All standard Pocket directories already exist on "+sd+". No files changed.","Pocket SD ready",MessageBoxButtons.OK,MessageBoxIcon.Information);return true;}
   var drive=new DriveInfo(Path.GetPathRoot(Path.GetFullPath(sd)));
   string label=String.IsNullOrWhiteSpace(drive.VolumeLabel)?"Unlabelled":drive.VolumeLabel;
   if(MessageBox.Show(owner,"Prepare "+sd+" ("+label+", "+drive.DriveFormat+") for Analogue Pocket?\r\n\r\nCreate "+missing.Length+" missing standard folders. No formatting, deletion, firmware installation or file replacement.","Prepare Pocket SD",MessageBoxButtons.OKCancel,MessageBoxIcon.Question)!=DialogResult.OK)return false;
   int made=Prepare(sd,log,serial:serial);MessageBox.Show(owner,"Pocket folder layout ready. "+made+" folders created. You can now install cores or restore a profile without first putting this card in the Pocket.\r\n\r\nPocketOS must already support your chosen cores. Any device-specific data is created by the Pocket itself.","Pocket SD ready",MessageBoxButtons.OK,MessageBoxIcon.Information);return true;
  }catch(Exception e){if(log!=null)log("SD preparation: "+e.Message);MessageBox.Show(owner,e.Message,"SD preparation stopped",MessageBoxButtons.OK,MessageBoxIcon.Warning);return false;}
 }
}

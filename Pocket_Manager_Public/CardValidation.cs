using System;
using System.IO;
using System.Linq;
using System.Drawing;
using System.Text;
using System.Text.RegularExpressions;
public static class CardValidation {
public static void ValidateSD(string sd,bool sandbox,bool requireCompatible=true){if(!Directory.Exists(sd))throw new Exception("Pocket SD card is not connected. Insert it or choose its drive.");string normalized=Path.GetFullPath(sd).TrimEnd('\\'),root=Path.GetPathRoot(Path.GetFullPath(sd)).TrimEnd('\\');if(!sandbox){if(!Regex.IsMatch(root,@"^[A-Za-z]:$")||!String.Equals(normalized,root,StringComparison.OrdinalIgnoreCase)||String.Equals(root,Path.GetPathRoot(Environment.SystemDirectory).TrimEnd('\\'),StringComparison.OrdinalIgnoreCase))throw new Exception("Choose the root of your Pocket SD card, not the Windows system drive or a subfolder.");var drive=new DriveInfo(root+"\\");if(!drive.IsReady||!(drive.DriveType==DriveType.Removable||drive.DriveType==DriveType.Fixed))throw new Exception("Pocket SD drive is not ready.");if(requireCompatible)PocketCardSetup.RequireFormat(drive.DriveFormat);}}
public static void RequireCard(string sd,uint? serial,bool sandbox){ValidateSD(sd,sandbox);if(serial.HasValue&&CardFiles.ArtChange.Identity(sd)!=serial.Value)throw new IOException("Pocket SD card changed; reconnect the original card and retry.");}
}
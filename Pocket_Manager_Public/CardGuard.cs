using System;
using System.IO;

// Pin a physical volume for the lifetime of an operation, including recovery.
// Explicit serials are also honored in folder-based regression tests.
internal static class CardGuard {
 internal static uint? Pin(string path,bool sandbox,uint? serial) {
  if(!serial.HasValue&&!sandbox) serial=CardFiles.ArtChange.Identity(path);
  Check(path,serial);
  return serial;
 }
 internal static void Check(string path,uint? serial) {
  if(serial.HasValue&&CardFiles.ArtChange.Identity(path)!=serial.Value)
   throw new IOException("The card changed. Reconnect the original card and rescan before retrying.");
 }
}

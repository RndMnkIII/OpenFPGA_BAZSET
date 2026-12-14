using System;
using System.IO;
using System.Diagnostics;
using System.Reflection;
public static class GalaxianManagerAdapter {
 static string Quote(string s) { return "\"" + s.TrimEnd('\\') + "\""; }
 static readonly string[] Sets = { "astrians", "azurian", "blkhole", "catacomb", "redufo", "galaxianm", "galaxian", "galaxiana", "luctoday", "moonaln", "moonal2", "mooncrst", "moonqsr", "orbitron", "pisces", "skybase", "streakng", "superg", "swarm", "tdpgal", "uniwars", "victoryc", "warofbug" };
 public static int Main(string[] a) {
  string temp = null;
  try {
   int index;
   if(a.Length!=3 || !Int32.TryParse(a[2],out index) || index<0 || index>=Sets.Length) throw new Exception("Usage: adapter ROM-directory stage game-index");
   var output=Path.Combine(Path.GetFullPath(a[1]),"Assets","galaxianhw","common"); Directory.CreateDirectory(output);
   temp=Path.Combine(Path.GetTempPath(),"bazset-galaxian-"+Guid.NewGuid().ToString("N"));Directory.CreateDirectory(temp);
   string executable=Path.Combine(temp,"builder.exe");
   using(var resource=Assembly.GetExecutingAssembly().GetManifestResourceStream("builder.exe")) using(var f=File.Create(executable)) resource.CopyTo(f);
   string args="--roms "+Quote(Path.GetFullPath(a[0]))+" --output "+Quote(output)+" --game "+Sets[index];
   var pi=new ProcessStartInfo(executable,args);pi.UseShellExecute=false;pi.CreateNoWindow=true;
   using(var p=Process.Start(pi)) { p.WaitForExit(); return p.ExitCode; }
  } catch(Exception e) { Console.Error.WriteLine(e.Message);return 2; }
  finally {if(temp!=null)try { Directory.Delete(temp,true); } catch {}}
 }
}
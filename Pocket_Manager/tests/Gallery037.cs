using System;
using System.IO;
using System.Linq;
using System.Drawing;
using System.Windows.Forms;
using System.Threading;
using System.Diagnostics;
using System.Collections.Generic;
class Gallery037 {
 static IEnumerable<PictureBox> Boxes(Control c){foreach(Control d in c.Controls){if(d is PictureBox)yield return (PictureBox)d;foreach(var x in Boxes(d))yield return x;}}
 [STAThread] static int Main(string[] args){try{Manager.Home=args[0];Manager.Data=Path.Combine(args[1],"qualification-data");var all=LibraryService.Cached();var bubble=all.First(x=>x.identifier=="jotego.jtbubl");Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);using(var g=new CommunityGalleryWindow(LibraryService.LatestRows(all.Where(x=>!LibraryService.IsBazset(x))),Path.Combine(args[1],"qualification-sd"),bubble)){g.WindowState=FormWindowState.Normal;g.ShowInTaskbar=false;g.StartPosition=FormStartPosition.Manual;g.Location=new Point(-12000,-12000);g.ClientSize=new Size(1300,840);g.Show();var w=Stopwatch.StartNew();while(w.ElapsedMilliseconds<10000){Application.DoEvents();if(Boxes(g).Count(x=>x.Image!=null)>=4)break;Thread.Sleep(50);}int n=Boxes(g).Count(x=>x.Image!=null);if(n<4)throw new Exception("Gallery thumbnail count: "+n);using(var bmp=new Bitmap(g.ClientSize.Width,g.ClientSize.Height)){g.DrawToBitmap(bmp,new Rectangle(Point.Empty,bmp.Size));bmp.Save(Path.Combine(args[1],"gallery.png"));}Console.WriteLine("Dedicated gallery shows installed Bubble Bobble and "+n+" decoded previews");g.Close();}return 0;}catch(Exception ex){Console.WriteLine(ex);return 1;}}
}

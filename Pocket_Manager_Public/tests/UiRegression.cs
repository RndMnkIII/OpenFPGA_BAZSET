using System;
using System.IO;
using System.Linq;
using System.Drawing;
using System.Reflection;
using System.Windows.Forms;
using System.Collections.Generic;
class UiRegression {
 static void Assert(bool b,string why){if(!b)throw new Exception(why);}
 static Control Find(Control root,string name){if(root.Name==name)return root;foreach(Control c in root.Controls){var hit=Find(c,name);if(hit!=null)return hit;}return null;}
 static T Field<T>(object x,string n){return (T)x.GetType().GetField(n,BindingFlags.Instance|BindingFlags.NonPublic).GetValue(x);}
 [STAThread] static void Main(string[] args){
  Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);
  Manager.Home=AppDomain.CurrentDomain.BaseDirectory;Manager.Data=Path.Combine(Path.GetTempPath(),"BPM-v0152-ui-test-"+Guid.NewGuid().ToString("N"));Directory.CreateDirectory(Manager.Data);
  try{
   var cat=Manager.Load(Path.Combine(Manager.Home,"catalogue.json"));Assert(cat.cores.Length==39,"39 released");
   Assert(cat.previews.Length==2&&cat.development.Length==2,"four preview tiles");
   foreach(var c in cat.Entries().Concat(cat.development)){
    var p=CatalogueArtwork.Local(c);Assert(p!=null,"Hash checked "+c.id);using(var im=Image.FromFile(p))Assert(im.Width==1042&&im.Height==330,"Exact art "+c.id);
   }
   foreach(var c in cat.Entries()){var p=Path.Combine(Manager.Home,"theme","native-marquees",c.platform_ids[0]+".bin");if(File.Exists(p)){var b=File.ReadAllBytes(p);Assert(b.Length==171930&&!b.Where((v,i)=>i%2==1).Any(v=>v!=0),"native "+c.id);}}
   new PublicSettings{offline=true,experimental=false,selected=new[]{cat.previews[0].id}}.Save();
   using(var win=new PublicWindow(cat)){
    win.ShowInTaskbar=false;win.StartPosition=FormStartPosition.Manual;win.Location=new Point(-25000,-25000);win.Show();Application.DoEvents();
    var header=Find(win,"managerHeader");var update=Find(win,"managerUpdateButton");var count=Find(win,"managerPackageCount");Assert(header!=null&&update!=null&&count!=null,"header controls");update.Visible=true;update.Text="Update 0.1.5.2";
    var rail=Field<Panel>(win,"rail");var buttons=rail.Controls.OfType<ArcadeButton>().OrderBy(x=>x.Top).ToArray();
    Assert(buttons.Select(b=>b.Text).SequenceEqual(new[]{"BAZSET Collection","Marquee Gallery","My Pocket","MRA Import","Settings"}),"nav order");
    foreach(var b in buttons){Assert(b.NavIcon!=null,"icon "+b.Text);Assert(b.BackColor==ArcadeTheme.Panel&&b.ForeColor==ArcadeTheme.Ink,"nav color "+b.Text);using(var g=b.CreateGraphics())Assert(g.MeasureString(b.Text,b.Font).Width<=b.Width-41,"nav text fit "+b.Text);}
    foreach(int width in new[]{920,1080,1210,1600}){
     win.Size=new Size(width,800);win.PerformLayout();Application.DoEvents();
     Assert(header.Right<=update.Left&&update.Right<=count.Left&&count.Right<=count.Parent.Width,"no overlap at "+width);
     Assert(TextRenderer.MeasureText(header.Text,header.Font).Width<=header.Width,"header fit at "+width);
     using(var g=update.CreateGraphics())Assert(g.MeasureString(update.Text,update.Font).Width<=update.Width-4,"update text fit");
     Console.WriteLine("HEADER PASS "+width+" "+header.Bounds+" "+update.Bounds+" "+count.Bounds);
    }
    var tiles=Field<FlowLayoutPanel>(win,"tiles");var previews=tiles.Controls.OfType<Panel>().ToArray();
    Assert(previews.Length==43,"43 tiles even disabled");
    Assert(tiles.Controls.OfType<Label>().Any(l=>l.Text=="In development & experimental"),"separate heading");
    foreach(var p in previews){var pb=p.Controls.OfType<PictureBox>().Single();Assert(pb.Image!=null&&pb.SizeMode==PictureBoxSizeMode.StretchImage,"fill tile");Assert(Math.Abs(pb.Width/(double)pb.Height-521d/165)<.03,"tile ratio");}
    Assert(previews.Count(p=>p.Controls.OfType<CheckBox>().Any())==39,"previews locked");Assert(!Field<Button>(win,"install").Enabled,"preview-only selection cannot install");
    buttons[4].PerformClick();Application.DoEvents();var cfg=Field<PublicSettings>(win,"cfg");
    var stack=new Stack<Control>();stack.Push(win);CheckBox experimental=null;
    while(stack.Count>0){var c=stack.Pop();var cb=c as CheckBox;if(cb!=null&&cb.Text=="Allow experimental BAZSET package downloads")experimental=cb;foreach(Control child in c.Controls)stack.Push(child);}
    Assert(experimental!=null,"new settings label");experimental.Checked=true;Assert(cfg.experimental,"setting saved");
    buttons[0].PerformClick();Application.DoEvents();Assert(tiles.Controls.OfType<Panel>().Count(p=>p.Controls.OfType<CheckBox>().Any())==41,"two installable previews; two remain informational");
    Assert(Field<Button>(win,"install").Enabled,"preview selection allowed now");
    win.Size=new Size(1210,790);win.PerformLayout();Application.DoEvents();Assert(!tiles.HorizontalScroll.Visible,"no horizontal scrollbar after narrowing");using(var b=new Bitmap(win.Width,win.Height)){win.DrawToBitmap(b,new Rectangle(0,0,b.Width,b.Height));b.Save(args[0],System.Drawing.Imaging.ImageFormat.Png);}
    win.Close();
   }
   Console.WriteLine("UI, all 43 artwork hashes, navigation, preview visibility and installation gating PASS");
  } finally {try{Directory.Delete(Manager.Data,true);}catch{}}
 }
}

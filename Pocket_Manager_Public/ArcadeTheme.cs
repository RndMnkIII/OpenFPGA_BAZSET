using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.Windows.Forms;
using System.Threading.Tasks;
using System.Diagnostics;
using System.Web.Script.Serialization;

public sealed class CardInfo { public string title,studio,description,marquee; }
public static class ArcadeTheme {
 public static readonly Color Bg=ColorTranslator.FromHtml("#090918"), Card=ColorTranslator.FromHtml("#131327"), Panel=ColorTranslator.FromHtml("#151429"), Border=ColorTranslator.FromHtml("#32304c"), Ink=ColorTranslator.FromHtml("#fff9e9"), Muted=ColorTranslator.FromHtml("#b5b4ce"), Gold=ColorTranslator.FromHtml("#ffcc34"), Cyan=ColorTranslator.FromHtml("#48f7ea"), Pink=ColorTranslator.FromHtml("#ff479b"), Good=ColorTranslator.FromHtml("#61e9ae");
 static PrivateFontCollection pfc=new PrivateFontCollection(); static Dictionary<string,FontFamily> faces=new Dictionary<string,FontFamily>();
 public static string Dir=Path.Combine(Manager.Home,"theme");
 public static Dictionary<string,CardInfo> Cards=new Dictionary<string,CardInfo>(); static Dictionary<string,Image> Cache=new Dictionary<string,Image>();
 static ArcadeTheme(){try{foreach(string f in Directory.GetFiles(Path.Combine(Dir,"fonts"),"*.ttf"))pfc.AddFontFile(f);foreach(var fam in pfc.Families)faces[fam.Name]=fam;}catch{}try{Cards=new JavaScriptSerializer().Deserialize<Dictionary<string,CardInfo>>(File.ReadAllText(Path.Combine(Dir,"cards.json")));}catch{}}
 public static Font Font(string face,float size,FontStyle style=FontStyle.Regular){try{foreach(var p in faces)if(p.Key.IndexOf(face,StringComparison.OrdinalIgnoreCase)>=0)return new Font(p.Value,size,style,GraphicsUnit.Point);}catch{}return new Font("Segoe UI",size,style);}
 public static Font Body(float size=10,FontStyle style=FontStyle.Regular){return new Font("Segoe UI",size,style);}
 public static Image Image(string rel){if(String.IsNullOrEmpty(rel)||rel.Contains("..")||Path.IsPathRooted(rel))return null;Image i;if(Cache.TryGetValue(rel,out i))return i;try{using(var original=System.Drawing.Image.FromFile(Path.Combine(Dir,rel.Replace('/','\\')))){i=new Bitmap(original);}Cache[rel]=i;return i;}catch{return null;}}
 public static CardInfo Info(Core c){CardInfo v;Cards.TryGetValue(c.id,out v);return new CardInfo{title=c.title,studio=c.studio??(v==null?"BAZSET arcade hardware":v.studio),description=c.description??(v==null?"":v.description),marquee="marquees/"+c.id+".jpg"};}
 public static Image CardArt(Core c){string p=CatalogueArtwork.Local(c);if(p==null)return Image(Info(c).marquee);Image i;string k="art:"+c.artwork_sha256;if(Cache.TryGetValue(k,out i))return i;try{using(var im=System.Drawing.Image.FromFile(p))i=new Bitmap(im);Cache[k]=i;return i;}catch{return Image(Info(c).marquee);}}
 public static GraphicsPath Round(Rectangle bounds,int r){int d=r*2;var p=new GraphicsPath();p.AddArc(bounds.X,bounds.Y,d,d,180,90);p.AddArc(bounds.Right-d,bounds.Y,d,d,270,90);p.AddArc(bounds.Right-d,bounds.Bottom-d,d,d,0,90);p.AddArc(bounds.X,bounds.Bottom-d,d,d,90,90);p.CloseFigure();return p;}
 public static Label Label(string text,Color color,Font font,ContentAlignment align=ContentAlignment.MiddleLeft){return new Label{Text=text,ForeColor=color,BackColor=Color.Transparent,Font=font,TextAlign=align,UseCompatibleTextRendering=true,AutoEllipsis=true,Margin=new Padding(0)};}
 public static Button Button(string text,bool primary=false){var b=new ArcadeButton{Text=text,Font=Body(10,FontStyle.Bold),FlatStyle=FlatStyle.Flat,ForeColor=primary?Bg:Ink,BackColor=primary?Gold:Panel,UseVisualStyleBackColor=false,UseCompatibleTextRendering=true,Cursor=Cursors.Hand,Height=33,Margin=new Padding(0,0,8,0),AutoSize=true,AutoSizeMode=AutoSizeMode.GrowAndShrink,Padding=new Padding(10,0,10,0)};b.FlatAppearance.BorderColor=primary?Gold:ColorTranslator.FromHtml("#655677");b.FlatAppearance.MouseOverBackColor=primary?ColorTranslator.FromHtml("#ffe473"):ColorTranslator.FromHtml("#292549");b.FlatAppearance.MouseDownBackColor=primary?ColorTranslator.FromHtml("#e9af24"):ColorTranslator.FromHtml("#302a55");return b;}
 public static void Text(Graphics g,string text,Font f,Color c,RectangleF r,StringAlignment align=StringAlignment.Near){using(var brush=new SolidBrush(c))using(var fmt=new StringFormat{Alignment=align,LineAlignment=StringAlignment.Center,Trimming=StringTrimming.EllipsisCharacter,FormatFlags=StringFormatFlags.NoWrap})g.DrawString(text,f,brush,r,fmt);}
}
public sealed class ArcadeButton:Button {
 public Image NavIcon{get;set;}
 bool over,down;public ArcadeButton(){SetStyle(ControlStyles.UserPaint|ControlStyles.OptimizedDoubleBuffer|ControlStyles.AllPaintingInWmPaint,true);}
 protected override void OnMouseEnter(EventArgs e){over=true;Invalidate();base.OnMouseEnter(e);}
 protected override void OnMouseLeave(EventArgs e){over=false;down=false;Invalidate();base.OnMouseLeave(e);}
 protected override void OnMouseDown(MouseEventArgs e){down=true;Invalidate();base.OnMouseDown(e);}
 protected override void OnMouseUp(MouseEventArgs e){down=false;Invalidate();base.OnMouseUp(e);}
 protected override void OnEnabledChanged(EventArgs e){Invalidate();base.OnEnabledChanged(e);}
 protected override void OnPaint(PaintEventArgs e){var g=e.Graphics;g.SmoothingMode=SmoothingMode.AntiAlias;g.TextRenderingHint=TextRenderingHint.AntiAliasGridFit;g.Clear(Parent==null?ArcadeTheme.Bg:Parent.BackColor);if(Width<4||Height<4)return;Color fill=!Enabled?ArcadeTheme.Card:down?FlatAppearance.MouseDownBackColor:over?FlatAppearance.MouseOverBackColor:BackColor;Color fg=Enabled?ForeColor:ArcadeTheme.Muted;using(var path=ArcadeTheme.Round(new Rectangle(1,1,Width-3,Height-3),5)){using(var b=new SolidBrush(fill))g.FillPath(b,path);using(var p=new Pen(!Enabled?ArcadeTheme.Border:FlatAppearance.BorderColor))g.DrawPath(p,path);}if(NavIcon==null)ArcadeTheme.Text(g,Text,Font,fg,new RectangleF(2,1,Width-4,Height-2),StringAlignment.Center);else{int size=Math.Min(21,Height-12);g.InterpolationMode=InterpolationMode.HighQualityBicubic;g.DrawImage(NavIcon,new Rectangle(10,(Height-size)/2,size,size));ArcadeTheme.Text(g,Text,Font,fg,new RectangleF(36,1,Width-41,Height-2));}if(Focused&&ShowFocusCues)ControlPaint.DrawFocusRectangle(g,new Rectangle(4,4,Width-8,Height-8),fg,fill);}
}

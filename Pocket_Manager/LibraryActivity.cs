using System;
using System.Drawing;
using System.Diagnostics;
using System.Windows.Forms;
public sealed class LibraryMeter:Panel {
 int val,max=100;bool marquee;readonly Timer animation=new Timer{Interval=70};readonly Color fill;int frame;
 public LibraryMeter(Color c){fill=c;SetStyle(ControlStyles.UserPaint|ControlStyles.OptimizedDoubleBuffer|ControlStyles.ResizeRedraw,true);animation.Tick+=(s,e)=>{frame++;Invalidate();};}
 public int Maximum{get{return max;}set{max=Math.Max(1,value);val=Math.Min(val,max);Invalidate();}}
 public int Value{get{return val;}set{val=Math.Max(0,Math.Min(max,value));Invalidate();}}
 public ProgressBarStyle Style{get{return marquee?ProgressBarStyle.Marquee:ProgressBarStyle.Continuous;}set{marquee=value==ProgressBarStyle.Marquee;if(marquee)animation.Start();else animation.Stop();Invalidate();}}
 protected override void OnPaint(PaintEventArgs e){var g=e.Graphics;g.Clear(ArcadeTheme.Bg);if(Width<2||Height<2)return;using(var b=new SolidBrush(fill)){if(marquee){int w=Math.Max(24,Width/5),x=(frame*9)%(Width+w)-w;g.FillRectangle(b,x,1,w,Height-2);}else g.FillRectangle(b,1,1,(int)((Width-2)*val/(double)max),Height-2);}using(var pen=new Pen(ArcadeTheme.Border))g.DrawRectangle(pen,0,0,Width-1,Height-1);}
 protected override void Dispose(bool disposing){if(disposing)animation.Dispose();base.Dispose(disposing);}
}
public sealed class LibraryActivity:Panel {
 readonly Label title,phase,totals;readonly LibraryMeter overall,current;readonly Button stop;readonly Stopwatch watch=new Stopwatch();readonly Timer timer=new Timer{Interval=1000};int done,total;bool running;public event EventHandler StopClicked;
 public LibraryActivity(){BackColor=ArcadeTheme.Card;Margin=new Padding(0,8,0,0);title=ArcadeTheme.Label("INSTALLATION ACTIVITY | READY",ArcadeTheme.Cyan,ArcadeTheme.Body(11,FontStyle.Bold));phase=ArcadeTheme.Label("Select a core or Batch install. Download and verification activity will appear here.",ArcadeTheme.Muted,ArcadeTheme.Body(9));totals=ArcadeTheme.Label("0% | Ready",ArcadeTheme.Gold,ArcadeTheme.Body(10,FontStyle.Bold));overall=new LibraryMeter(ArcadeTheme.Cyan);current=new LibraryMeter(ArcadeTheme.Gold);stop=ArcadeTheme.Button("Stop safely");stop.AutoSize=false;stop.Enabled=false;Controls.AddRange(new Control[]{title,totals,phase,overall,current,stop});stop.Click+=(s,e)=>{if(StopClicked!=null)StopClicked(this,EventArgs.Empty);};Resize+=(s,e)=>Arrange();timer.Tick+=(s,e)=>Summary();Arrange();}
 void Arrange(){int left=14,w=Math.Max(120,Width-160);title.SetBounds(left,3,w,25);totals.SetBounds(left,28,w,25);overall.SetBounds(left,53,w,13);phase.SetBounds(left,69,w,24);current.SetBounds(left,96,w,13);stop.SetBounds(Math.Max(left,Width-139),48,125,40);}
 static string Duration(double seconds){var t=TimeSpan.FromSeconds(Math.Max(0,Math.Min(8640000,seconds)));return t.TotalHours>=1?((int)t.TotalHours)+"h "+t.Minutes+"m":t.Minutes+"m "+t.Seconds+"s";}
 void Summary(){double elapsed=watch.Elapsed.TotalSeconds;int pct=total==0?0:done*100/total;string eta=!running?"":done==0?" | ETA estimating...":" | ETA ~"+Duration(elapsed/done*(total-done));totals.Text=pct+"% total | "+done+" / "+total+" cores | Elapsed "+Duration(elapsed)+eta;}
 public void Start(int count){done=0;total=count;running=true;watch.Restart();timer.Start();title.Text="BATCH / INSTALLATION | PREPARING";phase.Text="Preparing selected cores...";overall.Maximum=Math.Max(1,count);overall.Value=0;current.Style=ProgressBarStyle.Marquee;stop.Enabled=true;stop.Text="Stop safely";Summary();}
 public void Update(int position,int total,string name,int pct,string detail){title.Text="CORE "+position+" OF "+total+" | "+name;phase.Text=detail;if(pct<0){current.Style=ProgressBarStyle.Marquee;}else{current.Style=ProgressBarStyle.Continuous;current.Value=Math.Max(0,Math.Min(100,pct));}if(!stop.Enabled&&stop.Text=="Stopping...")phase.Text="Stopping after safe operation | "+detail;}
 public void CompleteItem(int completed,int count){done=completed;total=count;overall.Maximum=Math.Max(1,total);overall.Value=Math.Min(overall.Maximum,done);Summary();}
 public void RequestStop(){stop.Enabled=false;stop.Text="Stopping...";phase.Text="Stopping after current verified operation...";}
 public void Finish(int completed,int count,string detail){running=false;watch.Stop();timer.Stop();CompleteItem(completed,count);title.Text="INSTALLATION ACTIVITY | "+done+" of "+total+" processed";phase.Text=detail;current.Style=ProgressBarStyle.Continuous;current.Value=done==total?100:0;stop.Enabled=false;stop.Text="Stop safely";}
 protected override void Dispose(bool disposing){if(disposing)timer.Dispose();base.Dispose(disposing);}
}

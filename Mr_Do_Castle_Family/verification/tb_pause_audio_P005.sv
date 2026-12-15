module tb;
 reg clk=0;always #5 clk=~clk;
 reg enable=0,menu=0,pressed=0,vs=0,castle=1;reg signed [15:0] pcm=16'sd32767;
 wire pause;wire signed [15:0] audio;
 family_pause_latch p(.clk(clk),.enabled(enable),.menu(menu),.pressed(pressed),.paused(pause));
 family_audio_guard g(.clk(clk),.enable(enable),.pause(pause),.video_vs(vs),.castle_profile(castle),.pcm(pcm),.audio(audio));
 task tick;begin @(negedge clk);end endtask
 task frames(input integer n);integer i;begin for(i=0;i<n;i=i+1)begin vs=1;tick;vs=0;tick;if(audio!==0)$fatal(1,"audio before warmup");end end endtask
 task assert_pause(input bit expected);begin tick;if(pause!==expected)$fatal(1,"pause expected %d",expected);end endtask
 integer i,last;
 initial begin
 tick;pressed=1;tick;enable=1;assert_pause(0);pressed=0;tick;
 pressed=1;assert_pause(1);repeat(12)assert_pause(1);pressed=0;assert_pause(1);
 menu=1;pressed=1;assert_pause(1);pressed=0;assert_pause(1);menu=0;assert_pause(1);
 pressed=1;assert_pause(0);pressed=0;assert_pause(0);menu=1;assert_pause(1);frames(10);menu=0;assert_pause(0);
 frames(30);if(g.frames!=30||audio!==0)$fatal(1,"castle hold");
 last=0;
 for(i=0;i<32;i=i+1)begin repeat(49152)tick;if(audio<last||audio>pcm)$fatal(1,"ramp");last=audio;end
 if(audio!==pcm)$fatal(1,"unity gain");
 pcm=-16'sd32768;tick;if(audio!==pcm)$fatal(1,"negative unity");
 pressed=1;assert_pause(1);if(audio!==0)$fatal(1,"mute pause");pressed=0;tick;pressed=1;assert_pause(0);if(audio!==pcm)$fatal(1,"resume");
 enable=0;assert_pause(0);if(audio!==0)$fatal(1,"load mute");
 pressed=0;castle=0;enable=1;tick;frames(2);if(g.frames!=2)$fatal(1,"other profile");
 $display("PASS held-R startup, toggle presses, menu preserves latch, reload clears, 30/2-frame mute, monotonic 32-step ramp and exact signed unity audio");
 $finish;
 end
endmodule

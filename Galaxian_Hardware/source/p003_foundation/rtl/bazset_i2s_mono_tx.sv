// Generic mono-to-stereo I2S transmitter. No vendor-specific interface.
// MCLK/(2*HALF_DIV*64) sample frequency, 32-bit slots, 16-bit signed PCM.
// WS changes one bit before each channel MSB, data changes on BCLK falling
// edge. No generated clock used internally. Starts with silence; underflow
// after first input is sticky until reset. Silence inserted on missing frames.
module bazset_i2s_mono_tx #(parameter integer HALF_DIV=2)(
 input wire mclk,reset,input wire sample_valid,input wire [15:0] sample_data,
 output wire sample_ready,output reg bclk,ws,sd,
 output reg frame_ce,output reg underflow
);
 localparam integer W=(HALF_DIV<=1)?1:$clog2(HALF_DIV);
 reg [W-1:0] divider;
 reg [5:0] slot;
 reg [15:0] pending,active;
 reg pending_valid,started;
 wire half_tick=(divider==W'(HALF_DIV-1));
 wire boundary=half_tick&&bclk&&(slot==0);
 assign sample_ready=!reset&&(!pending_valid||boundary);
 wire accept=sample_valid&&sample_ready;
 always @(posedge mclk)begin
   if(reset)begin
     divider<=0;slot<=0;bclk<=0;ws<=0;sd<=0;frame_ce<=0;
     pending<=0;active<=0;pending_valid<=0;started<=0;underflow<=0;
   end else begin
     frame_ce<=0;
     if(boundary)begin
       if(pending_valid)begin
         active<=pending;pending_valid<=accept;
         if(accept)pending<=sample_data;
       end else if(accept)begin active<=sample_data;pending_valid<=0;end
       else begin active<=0;if(started)underflow<=1;end
       frame_ce<=1;
     end else if(accept)begin pending<=sample_data;pending_valid<=1;end
     if(accept)started<=1;
     if(half_tick)begin
       divider<=0;bclk<=!bclk;
       if(bclk)begin
         ws<=slot[5];slot<=slot+1'b1;
         if(slot[4:0]>=1&&slot[4:0]<=16)sd<=active[16-slot[4:0]];
         else sd<=0;
       end
     end else divider<=divider+1'b1;
   end
 end
endmodule

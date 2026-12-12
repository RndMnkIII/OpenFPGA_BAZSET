// MAME 0.289 HeliFire sound envelope approximation, Q16 with 1 kHz update.
module helifire_dac(input wire clk,reset,pause,input wire phase,input wire [7:0] dac,output reg signed [15:0] audio);
reg [15:0] ms=0,volume=65535;
wire [31:0] decay=volume*16'd65128;
wire [31:0] attack=(16'hffff-volume)*16'd53656;
wire [23:0] product=dac*volume;
wire [28:0] scaled=product*5'd19;
always @(posedge clk)begin
 if(reset)begin ms<=0;volume<=65535;audio<=0;end
 else if(!pause)begin
   if(ms==50399)begin ms<=0;volume<=phase?(16'hffff-attack[31:16]):decay[31:16];end
   else ms<=ms+1;
   audio<={3'd0,scaled[28:16]};
 end
end
endmodule

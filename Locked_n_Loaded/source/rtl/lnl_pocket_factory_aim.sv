

// Pocket already provides normalized 8-bit aim. Apply the exact native US
// factory ranges from working MiSTer LNL014, keeping Dragon Gun pass-through.
module lnl_pocket_factory_aim(
 input wire clk,reset,native_calibration,
 input wire [7:0] norm_x1,norm_x2,norm_y1,norm_y2,
 output wire [8:0] x1,x2,
 output wire [7:0] y1,y2
);
 function automatic [8:0] factory_x(input [7:0] n);
  reg [16:0] t;
  reg [9:0] fold;
  reg [8:0] q;
  begin
   t=n*17'd302+17'd127;
   fold={1'b0,t[16:8]}+{2'b0,t[7:0]};
   q=t[16:8]+(fold>=510?9'd2:fold>=255?9'd1:9'd0);
   factory_x=9'd40+q;
  end
 endfunction
 function automatic [7:0] factory_y(input [7:0] n);
  reg [15:0] t;
  reg carry;
  begin
   t=n*16'd239+16'd127;
   carry=t[7:0]>=~t[15:8];
   factory_y=8'd8+t[15:8]+carry;
  end
 endfunction
 reg [8:0] cal_x1,cal_x2;
 reg [7:0] cal_y1,cal_y2;
 always @(posedge clk) begin
  if(reset) begin
   cal_x1<=9'd191; cal_x2<=9'd191;
   cal_y1<=8'd128; cal_y2<=8'd128;
  end else begin
   cal_x1<=factory_x(norm_x1); cal_x2<=factory_x(norm_x2);
   cal_y1<=factory_y(norm_y1); cal_y2<=factory_y(norm_y2);
  end
 end
 assign x1=native_calibration?cal_x1:{1'b0,norm_x1};
 assign x2=native_calibration?cal_x2:{1'b0,norm_x2};
 assign y1=native_calibration?cal_y1:norm_y1;
 assign y2=native_calibration?cal_y2:norm_y2;
endmodule

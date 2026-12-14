// LEAN ORIGINAL GALAXIAN whitelist: retained control routes exactly match P114.
// Derivative profiles rejected by profile_valid.

// Original input router, only electrical pin/mask facts derived from MAME
// BSD-3-Clause galaxian.cpp (local pinned reference). No game data.
// Controller axes: player-relative U/D/L/R, no display rotation here.
// profile selects controls independently of board bus decoder. DIPs are
// masked, raw electrical levels (not normalized boolean controls).
// Unknown/protection logic is not synthesized here; the caller supplies
// asserted protection callbacks for two active-low protection pins.
module bazset_p005_controls(
 input wire [7:0] profile,
 input wire run_allowed, dip_override,
 input wire [7:0] dip0,dip1,dip2,dip3,
 input wire [3:0] joy1,joy2, // {down,up,right,left}, active-high
 input wire [1:0] fire1,fire2, // bit 0 primary, bit 1 secondary
 input wire [1:0] coin,start,
 input wire service_credit,service_mode,bill,
 input wire [1:0] protection_asserted,
 output reg [7:0] in0,in1,in2,in3,
 output reg [7:0] mask0,mask1,mask2,mask3,
 output reg [7:0] default0,default1,default2,default3,
 output reg [2:0] board_profile,
 output reg profile_valid
);
 wire [3:0] j1=run_allowed?joy1:0,j2=run_allowed?joy2:0;
 wire p1u=j1[2]&&!j1[3], p1d=j1[3]&&!j1[2];
 wire p2u=j2[2]&&!j2[3], p2d=j2[3]&&!j2[2];
 // Four-way default: vertical wins a diagonal, opposite directions cancel.
 // Caller may substitute physical gate behavior before this adapter.
 wire gate4=profile==8'd32;
 wire p1l=j1[0]&&!j1[1]&&(!gate4||!(p1u||p1d));
 wire p1r=j1[1]&&!j1[0]&&(!gate4||!(p1u||p1d));
 wire p2l=j2[0]&&!j2[1]&&(!gate4||!(p2u||p2d));
 wire p2r=j2[1]&&!j2[0]&&(!gate4||!(p2u||p2d));
 wire [1:0] f1=run_allowed?fire1:0,f2=run_allowed?fire2:0;
 wire [1:0] c=run_allowed?coin:0,s=run_allowed?start:0;
 wire cr=run_allowed&&service_credit,sm=run_allowed&&service_mode,b=run_allowed&&bill;
 always_comb begin
  profile_valid=1;board_profile=0;
  in0=0;in1=0;in2=0;in3=0;
  mask0=0;mask1=0;mask2=0;mask3=0;
  default0=0;default1=0;default2=0;default3=0;
  // Independent output routes share all identical Boolean expressions.
  case(profile)
   8'd0,8'd1,8'd7,8'd8,8'd9,8'd11,8'd12,8'd13,8'd14,8'd15,8'd18,8'd23,8'd24,8'd25,8'd30,8'd31,8'd32:profile_valid=1;
   default:profile_valid=0;
  endcase
  case(profile)
   8'd1,8'd18,8'd23,8'd30:board_profile=1;
   default:board_profile=0;
  endcase
  case(profile)
   8'd0,8'd18,8'd25:in0={cr,sm,1'b0,f1[0],p1r,p1l,c};
   8'd1,8'd7,8'd23:in0={3'b0,f1[0],p1r,p1l,c};
   8'd8:in0={p1u,p1d,p2d,f1[0],p1r,p1l,c};
   8'd9:in0={b,2'b0,f1[0],p1r,p1l,1'b0,c[0]};
   8'd12:in0={p1u,p1d,1'b0,f1[0],p1r,p1l,p2u,c[0]};
   8'd11:in0={3'b0,f1[0],p1r,p1l,1'b0,c[0]};
   8'd13:in0={1'b0,sm,1'b0,f1[0],p1r,p1l,c};
   8'd14:in0={1'b0,f2[0],f1[0],c[0],p1l,p1r,p1u,p1d};
   8'd15:in0={p1u,1'b0,p1d,f1[0],p1r,p1l,c};
   8'd24:in0={3'b0,f1[0],p1r,p1l,c[0],c[1]};
   8'd32:in0={p1u,p1d,2'b0,p1r,p1l,p2u,c[0]};
   8'd30:in0={2'b0,1'b1,f1[0],p1r,p1l,1'b0,c[0]};
   8'd31:in0={p1u,p2u,p1d,f1[0],p1r,p1l,p2d,c[0]};
   default:in0=8'hff;
  endcase
  case(profile)
   8'd0,8'd1,8'd7,8'd11,8'd13,8'd18,8'd23,8'd24,8'd25:in1={3'b0,f2[0],p2r,p2l,s};
   8'd8:in1={p2u,2'b0,f2[0],p2r,p2l,s};
   8'd9:in1={7'b0,s[0]};
   8'd12:in1={2'b0,p2d,f2[0],p2r,p2l,s};
   8'd14:in1={1'b0,1'b1,p2l,p2r,p2u,p2d,s};
   8'd15:in1={6'd0,s};
   8'd30:in1={2'b0,1'b0,f2[0],p2r,p2l,s};
   8'd31:in1={2'b11,c[1],f2[0],p2r,p2l,s};
   8'd32:in1={2'b01,p2d,1'b0,p2r,p2l,s};
   default:in1=8'hff;
  endcase
  case(profile)
   8'd0,8'd1,8'd7,8'd8,8'd9,8'd11,8'd12,8'd13,8'd14,8'd15,8'd18,8'd23,8'd24,8'd25,8'd31,8'd32:in2=0;
   8'd30:in2={f2[1],f1[1],6'b0};
   default:in2=8'hff;
  endcase
  case(profile)
   8'd0,8'd1,8'd7,8'd8,8'd9,8'd11,8'd12,8'd13,8'd14,8'd15,8'd18,8'd23,8'd24,8'd25,8'd30,8'd31,8'd32:in3=0;
   default:in3=8'hff;
  endcase
  case(profile)
   8'd0,8'd1,8'd18,8'd23,8'd25,8'd30,8'd32:mask0=8'h20;
   8'd7:mask0=8'he0;
   8'd15:mask0=8'h40;
   default:mask0=0;
  endcase
  case(profile)
   8'd0,8'd1,8'd11,8'd12,8'd13,8'd18,8'd23,8'd24,8'd25,8'd30,8'd31,8'd32:mask1=8'hc0;
   8'd7:mask1=8'he0;
   8'd8:mask1=8'h60;
   8'd14:mask1=8'h80;
   8'd15:mask1=8'hfc;
   default:mask1=0;
  endcase
  case(profile)
   8'd0,8'd1,8'd7,8'd8,8'd11,8'd12,8'd13,8'd18,8'd23,8'd24,8'd25,8'd30,8'd31,8'd32:mask2=8'h0f;
   8'd14:mask2=8'h0b;
   8'd15:mask2=8'hff;
   default:mask2=0;
  endcase
  case(profile)
   default:mask3=0;
  endcase
  case(profile)
   8'd30:default0=8'h20;
   default:default0=0;
  endcase
  case(profile)
   8'd1:default1=8'h80;
   8'd7,8'd8,8'd32:default1=8'h40;
   8'd13,8'd31:default1=8'hc0;
   default:default1=0;
  endcase
  case(profile)
   8'd0,8'd7:default2=8'h04;
   8'd25:default2=8'h01;
   8'd11:default2=8'h02;
   8'd12:default2=8'h0a;
   8'd31:default2=8'h07;
   8'd32:default2=8'h06;
   default:default2=0;
  endcase
  case(profile)
   default:default3=0;
  endcase
  in0=(in0&~mask0)|((dip_override?dip0:default0)&mask0);
  in1=(in1&~mask1)|((dip_override?dip1:default1)&mask1);
  in2=(in2&~mask2)|((dip_override?dip2:default2)&mask2);
  in3=(in3&~mask3)|((dip_override?dip3:default3)&mask3);
 end
endmodule










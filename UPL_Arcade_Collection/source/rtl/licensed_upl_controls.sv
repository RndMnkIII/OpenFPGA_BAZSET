// SPDX-License-Identifier: BSD-3-Clause
// Original UPL hardware control register implementation.
// Hardware behavior reference: MAME ninjakd2.cpp, see reference/NOTICE.md.
module licensed_upl_controls(
 input wire clk, reset, wr,
 input wire [4:0] profile,
 input wire [15:0] address,
 input wire [7:0] data, rom_bank_mask,
 input wire [9:0] vram_window_offset,
 input wire [1:0] vram_layer,
 output reg [7:0] rom_bank,
 output wire [22:0] banked_rom_address,
 output reg sound_reset, flip_screen, overdraw,
 output reg sound_command_valid,
 output reg [7:0] sound_command,
 output reg [47:0] scroll_x, scroll_y,
 output reg [2:0] layer_enable,
 output reg [8:0] vram_bank,
 output reg [12:0] vram_address
);
 wire [7:0] route;
 wire [15:0] offset;
 licensed_upl_route decode(profile,address,1'b1,route,offset);
 reg [1:0] layer;
 reg scroll_sel,bank_sel;
 always @* begin
  layer=0; scroll_sel=0; bank_sel=0;
  case(route)
   8'd12,8'd34,8'd47,8'd63: begin scroll_sel=1;layer=0;end
   8'd49,8'd66: begin scroll_sel=1;layer=1;end
   8'd51,8'd68: begin scroll_sel=1;layer=2;end
   8'd48,8'd64: begin bank_sel=1;layer=0;end
   8'd50,8'd67: begin bank_sel=1;layer=1;end
   8'd52,8'd69: begin bank_sel=1;layer=2;end
   default: begin end
  endcase
 end
 assign banked_rom_address=23'h010000+{1'b0,rom_bank,address[13:0]};
 always @* begin
  vram_address=0;
  case(vram_layer)
   0:vram_address={vram_bank[2:0],vram_window_offset};
   1:vram_address={vram_bank[5:3],vram_window_offset};
   2:vram_address={vram_bank[8:6],vram_window_offset};
   default:begin end
  endcase
 end
 always @(posedge clk) begin
  sound_command_valid<=0;
  if(reset) begin
   rom_bank<=0;sound_reset<=0;flip_screen<=0;overdraw<=0;
   sound_command<=0;scroll_x<=0;scroll_y<=0;layer_enable<=7;vram_bank<=0;
  end else if(wr) begin
   case(route)
    8'd8,8'd30,8'd42,8'd57: begin sound_command<=data;sound_command_valid<=1;end
    8'd9,8'd31,8'd43,8'd59: begin sound_reset<=data[4];flip_screen<=data[7];end
    8'd10,8'd32,8'd44,8'd60: rom_bank<=data & rom_bank_mask;
    8'd11,8'd33,8'd45,8'd61: overdraw<=data[0];
    default:begin end
   endcase
   if(scroll_sel) case(offset)
    0:scroll_x[16*layer+:8]<=data;
    1:scroll_x[16*layer+8+:8]<=data;
    2:scroll_y[16*layer+:8]<=data;
    3:scroll_y[16*layer+8+:8]<=data;
    4:layer_enable[layer]<=data[0];
    default:begin end
   endcase
   if(bank_sel) vram_bank[3*layer+:3]<=data[2:0] & (profile==2 ? 3'b001 : 3'b111);
  end
 end
endmodule


// Omega Fighter I/O controller behavioral model, BSD-3-Clause.
// Hardware reference: MAME ninjakd2.cpp (Roberto Ventura et al.).
// The unknown C1E7 input remains high, as in the reference.
module licensed_upl_omega_io(
 input wire clk,reset,wr,rd,
 input wire [1:0] offset,
 input wire [7:0] data,dip1,dip2,pad1,pad2,
 output reg [7:0] result
);
 reg [7:0] command,mode,strobe,latched_input;
 reg tick;
 always @(posedge clk)begin
  if(reset)begin command<=0;mode<=0;strobe<=0;latched_input<=0;tick<=0;end
  else begin
   if(wr)case(offset)
    0:command<=data;
    1:mode<=data;
    2:begin if(data[0]&&!strobe[0])latched_input<=command;strobe<=data;end
    default:;
   endcase
   if(rd&&offset==1&&mode[1:0]==0&&command[7:5]==0)tick<=!tick;
  end
 end
 always @*begin
  result=8'hff;
  case(mode[1:0])
   0:if(offset==1)case(command[7:5])
    0:if(tick)result=0;else case(latched_input)
      8'h00:result=8'h82;8'h8c:result=8'h9f;8'h89:result=8'h8b;default:result=8'hff;
      endcase
    1:result=8'hc7;
    3:result=0;
    4:result={3'b001,latched_input[4:0]};
    6:result={3'b011,latched_input[4:0]};
    default:;
   endcase
   1:case(offset)0:result=dip1;1:result=dip2;2:result=2;default:;endcase
   2:case(offset)0:result=pad1;1:result=pad2;2:result=1;default:;endcase
   default:;
  endcase
 end
endmodule

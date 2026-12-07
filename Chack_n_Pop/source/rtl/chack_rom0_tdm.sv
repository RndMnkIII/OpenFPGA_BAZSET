// SPDX-License-Identifier: GPL-3.0-or-later
// Chack'n Pop ORIGINAL-ROM MRA0 6-client time-division read arbiter.
// 48 MHz fabric /8 slots -> 6 MHz refresh per client, so the 3MHz Z80 &
// 3MHz P5 can safely observe stable data only if CPU CEN/WAIT scheduling
// supplies the required lead-in latency. No actual CPU WAIT claims here.
// Actual original MRA0 packed offsets from MAME 0.289:
// Z80 0-9fff, P5 a000-a7ff, sprites a800-e7ff,
// chars e800-127ff, PROM-low 12800-12bff, PROM-high 12c00-12fff.
module chack_rom0_tdm (
  input  logic clk_sys,
  input  logic reset,
  input  logic rom0_ready,
  input  logic [16:0] z80_addr,
  input  logic [10:0] p5_addr,
  input  logic [13:0] sprite_addr,
  input  logic [13:0] char_addr,
  input  logic [9:0] prom_addr,
  output logic rd_req,
  output logic [16:0] rd_addr,
  input  logic [7:0] rd_data,
  input  logic rd_valid,
  output logic [7:0] z80_data,p5_data,sprite_data,char_data,prom0_data,prom1_data,
  output logic [5:0] lane_valid,
  output logic [5:0] lane_strobe // one-cycle pulse: registered read byte returned to client
);
  logic [2:0] slot,slot_delay;
  logic request_delay;
  always_comb begin
    rd_req=rom0_ready && !reset && slot<3'd6;
    case(slot)
      3'd0: rd_addr=z80_addr;
      3'd1: rd_addr=17'h0a000+{6'd0,p5_addr};
      3'd2: rd_addr=17'h0a800+{3'd0,sprite_addr};
      3'd3: rd_addr=17'h0e800+{3'd0,char_addr};
      3'd4: rd_addr=17'h12800+{7'd0,prom_addr};
      3'd5: rd_addr=17'h12c00+{7'd0,prom_addr};
      default:rd_addr=17'd0;
    endcase
  end
  always_ff @(posedge clk_sys) begin
    if(reset || !rom0_ready) begin
      slot<=0;
      slot_delay<=0;
      request_delay<=0;
      lane_valid<=0;
      lane_strobe<=0;
      z80_data<=8'hff;
      p5_data<=8'hff;
      sprite_data<=8'hff;
      char_data<=8'hff;
      prom0_data<=8'hff;
      prom1_data<=8'hff;
    end else begin
      slot<=slot+3'd1;
      slot_delay<=slot;
      request_delay<=rd_req;
      lane_strobe<=0;
      // Loader has a one-cycle *registered* data/valid output. This
      // demultiplexer sees those registered outputs at the next posedge.
      if(rd_valid && request_delay)begin
        case(slot_delay)
          3'd0:begin z80_data<=rd_data;lane_valid[0]<=1;lane_strobe[0]<=1;end
          3'd1:begin p5_data<=rd_data;lane_valid[1]<=1;lane_strobe[1]<=1;end
          3'd2:begin sprite_data<=rd_data;lane_valid[2]<=1;lane_strobe[2]<=1;end
          3'd3:begin char_data<=rd_data;lane_valid[3]<=1;lane_strobe[3]<=1;end
          3'd4:begin prom0_data<=rd_data;lane_valid[4]<=1;lane_strobe[4]<=1;end
          3'd5:begin prom1_data<=rd_data;lane_valid[5]<=1;lane_strobe[5]<=1;end
          default:;
        endcase
      end
    end
  end
endmodule

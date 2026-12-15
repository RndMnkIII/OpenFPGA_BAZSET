// SPDX-License-Identifier: GPL-3.0-only
// Unified CPU-owned VIEW2, sprite and palette RAM wipe on game-profile
// transitions. Ensures the same BRAM banks cannot leak previous-title data.
// Clears BOTH 8K-word VIEW2 windows in parallel, then 4K sprite words,
// then ALL 32K palette words (Tier1 aliases low 2K).
// Total exact 8,192 + 4,096 + 32,768 = 45,056 48MHz clock cycles (~0.94ms).
// Frontend MUST hold the shared CPU and all video consumers in reset until
// busy=0 and done=1. Controller shares existing CPU write port; one RAM
// instance, never a second video memory. Do NOT synthesize reset on arrays.
module kaneko_unified_vmem_scrub(
  input wire clk48,
  input wire reset,
  input wire start,
  output wire busy,
  output reg done,
  output wire [14:0] cpu_addr,
  output wire [15:0] cpu_din,
  output wire we_vram0,
  output wire we_vram1,
  output wire we_spr,
  output wire we_pal,
  output wire uds,
  output wire lds
);
  localparam [1:0] IDLE=0,CLEAR_VIEW2=1,CLEAR_SPR=2,CLEAR_PAL=3;
  reg [1:0] state;
  reg [14:0] address;
  assign busy = state!=IDLE;
  assign cpu_din=16'h0000;
  assign uds=busy;
  assign lds=busy;
  assign cpu_addr=address;
  assign we_vram0=(state==CLEAR_VIEW2);
  assign we_vram1=(state==CLEAR_VIEW2);
  assign we_spr=(state==CLEAR_SPR);
  assign we_pal=(state==CLEAR_PAL);

  always @(posedge clk48) begin
    if(reset)begin
      state<=IDLE;
      address<=0;
      done<=0;
    end else begin
      done<=0;
      case (state)
        IDLE: if(start)begin state<=CLEAR_VIEW2;address<=0;end
        CLEAR_VIEW2: if(address==15'd8191)begin
          state<=CLEAR_SPR;address<=0;
        end else address<=address+15'd1;
        CLEAR_SPR: if(address==15'd4095)begin
          state<=CLEAR_PAL;address<=0;
        end else address<=address+15'd1;
        CLEAR_PAL: if(address==15'd32767)begin
          state<=IDLE;address<=0;done<=1;
        end else address<=address+15'd1;
        default:begin state<=IDLE;address<=0;end
      endcase
    end
  end
endmodule

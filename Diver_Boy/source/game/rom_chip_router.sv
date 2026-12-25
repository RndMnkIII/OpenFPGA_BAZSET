// Address-only routing into a sequential archive-chip backing store.
// No data bytes stored in this module. Each logical region has a bounded window.
module rom_chip_router(
 input wire [2:0] region,
 input wire [20:0] logical_addr,
 output reg [21:0] raw_addr,
 output reg valid
);
 localparam MAIN=3'd0, SOUND=3'd1, GFX_A=3'd2, GFX_B=3'd3, SAMPLE=3'd4;
 wire [21:0] half_addr={2'b00,logical_addr[20:1]};
 always @* begin
  raw_addr=0;valid=0;
  case(region)
   MAIN: if(logical_addr<21'h040000) begin
    valid=1;raw_addr=(logical_addr[0]?22'h020000:22'h000000)+half_addr;
   end
   SOUND: if(logical_addr<21'h008000) begin
    valid=1;raw_addr=22'h0e8000+{1'b0,logical_addr};
   end
   GFX_A: if(logical_addr<21'h100000) begin
    valid=1;raw_addr=(logical_addr[0]?22'h1b0000:22'h130000)+half_addr;
   end
   GFX_B: if(logical_addr<21'h080000) begin
    valid=1;
    if(logical_addr[18]) raw_addr=(logical_addr[0]?22'h250000:22'h0f0000)+{5'b0,logical_addr[17:1]};
    else raw_addr=(logical_addr[0]?22'h230000:22'h110000)+{5'b0,logical_addr[17:1]};
   end
   SAMPLE: if(logical_addr<21'h100000) begin
    valid=1;
    if(logical_addr[17]) raw_addr=22'h0c0000+{5'b0,logical_addr[16:0]};
    else raw_addr=22'h040000+{3'b0,logical_addr[19:18],logical_addr[16:0]};
   end
   default:;
  endcase
 end
endmodule

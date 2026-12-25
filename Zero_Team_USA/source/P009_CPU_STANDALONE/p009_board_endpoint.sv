// SPDX-License-Identifier: GPL-3.0-or-later
// BAZSET board transaction endpoint; independent candidate, not yet wired to board.
// Source request stays asserted through response. Board address and byte lanes
// remain stable across latched read selection and the ROM/COP settling window.
module p009_board_endpoint(
 input logic clk,reset,pause,rom_wait,
 input logic req,wr,io, input logic [19:0] addr,
 input logic [1:0] be,input logic [15:0] wdata,
 output logic ready,output logic [15:0] rdata,
 output logic [19:0] bus_addr,output logic [1:0] bus_be,
 output logic bus_read,bus_write,output logic [15:0] bus_dout,
 input logic [15:0] bus_din
);
 typedef enum logic[2:0] {IDLE,ISSUE,SETTLE1,SETTLE2,WAIT_STABLE,RESP} state_t;
 state_t st;
 logic write_op;
 assign bus_write=st==ISSUE && write_op && !reset;
 assign bus_read=(st==ISSUE || st==SETTLE1 || st==SETTLE2 || st==WAIT_STABLE) && !write_op && !reset;
 assign ready=st==RESP && !reset;
 always_ff @(posedge clk or posedge reset)begin
  if(reset)begin st<=IDLE;bus_addr<=0;bus_be<=0;bus_dout<=0;write_op<=0;rdata<=0;end
  else case(st)
   IDLE:if(req && !pause && !rom_wait)begin
    if(io)begin rdata<=16'hffff;st<=RESP;end
    else begin bus_addr<=addr;bus_be<=be;bus_dout<=wdata;write_op<=wr;st<=ISSUE;end
   end
   ISSUE:st<=SETTLE1;
   SETTLE1:st<=SETTLE2;
   SETTLE2:st<=WAIT_STABLE;
   WAIT_STABLE:if(!rom_wait)begin rdata<=bus_din;st<=RESP;end
   RESP:if(req)st<=IDLE;
   default:st<=IDLE;
  endcase
 end
endmodule

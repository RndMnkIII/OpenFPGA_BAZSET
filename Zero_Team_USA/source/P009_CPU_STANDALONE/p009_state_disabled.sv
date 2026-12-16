// SPDX-License-Identifier: GPL-3.0-or-later
// BAZSET independent Pocket-only disabled state interface.
// Supports no save/load features. Only connects ordinary live memory signals.
// The names/ports are compatibility boundaries, not imported savestate implementation.
interface ssbus_if();
 logic [63:0] data,data_out;
 logic [31:0] addr;
 logic [7:0] select;
 logic write,read,query,ack;
 function automatic logic access(input int idx);
  return 1'b0;
 endfunction
 modport master(output data,addr,select,write,read,query,input data_out,ack);
 modport slave(input data,addr,select,write,read,query,output data_out,ack,import access);
endinterface
module auto_save_adaptor #(parameter N_BITS=16, SS_IDX=-1)(
 input logic clk, ssbus_if.slave ssbus,input logic [N_BITS-1:0] bits_in,
 output logic [N_BITS-1:0] bits_out, output logic bits_wr
);
 assign bits_out='0;
 assign bits_wr=0;
 assign ssbus.data_out=0;
 assign ssbus.ack=0;
endmodule
module ss_ram16_adaptor #(parameter WIDTHAD=15,SS_IDX=-1)(
 input logic clk,we_lo_in,we_hi_in,
 input logic [WIDTHAD-1:0] addr_in,input logic [15:0] wdata_in,
 output logic we_lo_out,we_hi_out,output logic [WIDTHAD-1:0] addr_out,
 output logic [15:0] wdata_out,input logic [15:0] q_in,ssbus_if.slave ssbus
);
 assign {we_lo_out,we_hi_out,addr_out,wdata_out}={we_lo_in,we_hi_in,addr_in,wdata_in};
 assign ssbus.data_out=0;
 assign ssbus.ack=0;
endmodule
module ss_ram_adaptor #(parameter WIDTH=8,WIDTHAD=13,SS_IDX=-1)(
 input logic clk,wren_in,input logic [WIDTHAD-1:0] addr_in,input logic [WIDTH-1:0] wdata_in,
 output logic wren_out,output logic [WIDTHAD-1:0] addr_out,output logic [WIDTH-1:0] wdata_out,
 input logic [WIDTH-1:0] q_in,ssbus_if.slave ssbus
);
 assign {wren_out,addr_out,wdata_out}={wren_in,addr_in,wdata_in};
 assign ssbus.data_out=0;
 assign ssbus.ack=0;
endmodule

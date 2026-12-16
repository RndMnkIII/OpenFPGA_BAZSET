// SPDX-License-Identifier: GPL-3.0-or-later
// BAZSET original independent split-bus adapter. Same clock only.
// Downstream ready completes exactly one request; no board-specific assumptions.
module p009_split_bus (
 input logic clk, reset,
 input logic i_req, input logic [18:0] i_addr,
 output logic i_ack, output logic [15:0] i_rdata,
 input logic d_req, input logic [18:0] d_addr,
 input logic d_wr, d_io, input logic [1:0] d_be, input logic [15:0] d_wdata,
 output logic d_ack, output logic [15:0] d_rdata,
 output logic bus_valid, input logic bus_ready,
 output logic [19:0] bus_addr, output logic bus_wr, bus_io,
 output logic [1:0] bus_be, output logic [15:0] bus_wdata,
 input logic [15:0] bus_rdata
);
 typedef enum logic [1:0] {IDLE, ACTIVE, RESPONSE} state_t;
 state_t state;
 logic owner_data, last_data;
 assign bus_valid = (state==ACTIVE) && !reset;
 assign i_ack = (state==RESPONSE) && !owner_data && !reset;
 assign d_ack = (state==RESPONSE) && owner_data && !reset;
 always_ff @(posedge clk) begin
  if (reset) begin
   state<=IDLE; owner_data<=0; last_data<=0; bus_addr<=0; bus_wr<=0;
   bus_io<=0; bus_be<=0; bus_wdata<=0; i_rdata<=0; d_rdata<=0;
  end else case(state)
   IDLE: begin
    if(d_req && (!i_req || !last_data)) begin
     owner_data<=1; bus_addr<={d_addr,1'b0}; bus_wr<=d_wr; bus_io<=d_io;
     bus_be<=d_be; bus_wdata<=d_wdata; state<=ACTIVE;
    end else if(i_req) begin
     owner_data<=0; bus_addr<={i_addr,1'b0}; bus_wr<=0; bus_io<=0;
     bus_be<=2'b11; bus_wdata<=0; state<=ACTIVE;
    end
   end
   ACTIVE: if(bus_ready) begin
    if(owner_data) d_rdata<=bus_rdata; else i_rdata<=bus_rdata;
    last_data<=owner_data; state<=RESPONSE;
   end
   RESPONSE: state<=IDLE;
   default: state<=IDLE;
  endcase
 end
endmodule

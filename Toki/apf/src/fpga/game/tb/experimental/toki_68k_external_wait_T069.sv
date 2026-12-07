// Copyright (c) 2026 BAZSET. T069 isolated original Toki 68000
// external-memory wait-state adapter to T067 client 0.
// NOT YET WIRED to production FX68K CPU or original ROM SDRAM.
// External memory ONLY: internal RAM/IO and level-1 autovector 68000
// acknowledge MUST retain separate original board decoding.
// Original FPGA prototype currently responds DTACK immediately; that
// path cannot safely access arbitrary-latency SDRAM without this hold.
// Active-low source CPU ASn and UDSn/LDSn; eRWn high=read low=write.
// A request address/data/mask is captured once per ASn assertion,
// held until grant; DTACKn stays high until full backend response,
// then low until ASn releases. Do NOT ack at mere arbiter accept.
module toki_68k_external_wait_T069 #(
  parameter integer ADDR_W=20
)(
  input wire clk_sys,reset,
  input wire cpu_as_n,cpu_rw_n,cpu_uds_n,cpu_lds_n,
  input wire external_memory_select,
  input wire [ADDR_W-1:0] cpu_address,
  input wire [15:0] cpu_write_data,
  output wire client_request,
  output reg client_write,
  output reg [ADDR_W-1:0] client_address,
  output reg [15:0] client_write_data,
  output reg [1:0] client_byte_en,
  input wire client_accept,
  input wire client_response_valid,
  input wire [15:0] client_response_data,
  output wire cpu_dtack_n,
  output reg [15:0] cpu_read_data,
  output reg cycle_completed,
  output reg [31:0] requests_started,requests_completed,
  output reg [31:0] unexpected_responses,
  output wire pending
);
 localparam [1:0] IDLE=2'd0,ISSUE=2'd1,WAIT_REPLY=2'd2,ACK=2'd3;
 reg [1:0] state;
 wire real_68000_bus_access=(!cpu_as_n)&&
                           ((!cpu_uds_n)||(!cpu_lds_n));
 assign client_request=(state==ISSUE)&&!reset;
 assign cpu_dtack_n=!(state==ACK);
 assign pending=(state==ISSUE || state==WAIT_REPLY);
 always @(posedge clk_sys)begin
  if(reset)begin
   state<=IDLE;
   client_write<=0;client_address<=0;client_write_data<=0;
   client_byte_en<=0;cpu_read_data<=16'hffff;
   cycle_completed<=0;requests_started<=0;requests_completed<=0;
   unexpected_responses<=0;
  end else begin
   cycle_completed<=0;
   if(client_response_valid && state!=WAIT_REPLY)
     unexpected_responses<=unexpected_responses+1'b1;
   case(state)
   IDLE:begin
    if(real_68000_bus_access && external_memory_select)begin
     client_address<=cpu_address;
     client_write_data<=cpu_write_data;
     client_byte_en<={~cpu_uds_n,~cpu_lds_n};
     client_write<=!cpu_rw_n;
     requests_started<=requests_started+1'b1;
     state<=ISSUE;
    end
   end
   ISSUE:begin
     if(client_accept)state<=WAIT_REPLY;
   end
   WAIT_REPLY:begin
     if(client_response_valid)begin
       cpu_read_data<=client_response_data;
       requests_completed<=requests_completed+1'b1;
       cycle_completed<=1;
       state<=ACK;
     end
   end
   ACK:begin
     if(cpu_as_n)state<=IDLE;
   end
   endcase
  end
 end
endmodule

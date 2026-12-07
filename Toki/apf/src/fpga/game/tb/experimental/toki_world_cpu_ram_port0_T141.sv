// Copyright (c) 2026 BAZSET. Original Toki World 68000
// COHERENT work-RAM physical SDRAM PORT0 request/ACK adapter.
//
// Input from source T069 68000 external wait-state bridge:
// it holds the CPU in DTACK wait until THIS adapter acknowledges
// completion, not merely because its physical request was accepted.
// T140 maps 68000 EAB word addresses 060000..06ffff to
// physical SDRAM word addresses 40000..47fff.
//
// MiSTer donor physical SDRAM port0: req0/ack0 TOGGLE,
// wrl0 lower data lane and wrh0 upper lane, both held
// stable until actual ACK; no guess about SDRAM refresh/CDC.
// Each read/write response sent once after real physical ACK.
// Does not copy Sorgelig GPL source or modify original ROM.
// No actual physical SDRAM controller clock-domain crossing.
// This module requires SAME clock for T141 & SDRAM controller.
module toki_world_cpu_ram_port0_T141 (
 input wire clk_sys,reset,
 input wire client_request,
 input wire client_write,
 input wire [19:0] client_address,
 input wire [15:0] client_write_data,
 input wire [1:0] client_byte_en,
 output wire client_accept,
 output reg client_response_valid,
 output reg [15:0] client_response_data,
 output reg [24:1] addr0,
 output reg wrl0,wrh0,
 output reg [15:0] din0,
 output reg req0,
 input wire ack0,
 input wire [15:0] dout0,
 output wire busy,
 output reg [31:0] accepted_reads,
 output reg [31:0] accepted_writes,
 output reg [31:0] completed_reads,
 output reg [31:0] completed_writes,
 output reg [31:0] rejected_offers,
 output reg [31:0] unexpected_acks
);
 localparam [1:0] IDLE=0,LAUNCH=1,WAIT_ACK=2,COMPLETE=3;
 reg [1:0] state;
 reg saved_write;
 wire legal_address=(client_address>=20'h40000 &&
                     client_address<=20'h47fff);
 wire legal_offer=legal_address &&
      (!client_write || (client_byte_en!=2'b00));
 assign client_accept=state==IDLE && !reset &&
                      client_request && legal_offer;
 assign busy=state!=IDLE;
 always @(posedge clk_sys)begin
  if(reset)begin
   state<=IDLE; saved_write<=0;
   addr0<=0;wrl0<=0;wrh0<=0;din0<=0;req0<=0;
   client_response_valid<=0;client_response_data<=16'hffff;
   accepted_reads<=0;accepted_writes<=0;
   completed_reads<=0;completed_writes<=0;
   rejected_offers<=0;unexpected_acks<=0;
  end else begin
   client_response_valid<=0;
   if(client_request && state==IDLE && !legal_offer)
      rejected_offers<=rejected_offers+1'b1;
   case(state)
    IDLE:if(client_accept)begin
      addr0<=24'(client_address);
      din0<=client_write_data;
      wrl0<=client_write && client_byte_en[0];
      wrh0<=client_write && client_byte_en[1];
      saved_write<=client_write;
      if(client_write)accepted_writes<=accepted_writes+1'b1;
      else accepted_reads<=accepted_reads+1'b1;
      state<=LAUNCH;
    end
    LAUNCH:if(req0==ack0)begin
      req0<=~req0;
      state<=WAIT_ACK;
    end
    WAIT_ACK:if(req0==ack0)begin
      // Ack0 is known to have toggled from the previously
      // opposite phase. dout0 from donor is now stable.
      client_response_data<=saved_write?16'h0000:dout0;
      if(saved_write)completed_writes<=completed_writes+1'b1;
      else completed_reads<=completed_reads+1'b1;
      client_response_valid<=1'b1;
      state<=COMPLETE;
    end
    COMPLETE:begin
      // Write-data/lane mask is maintained through ACK and
      // cleared only when the next original CPU offer may start.
      wrl0<=0;wrh0<=0;
      state<=IDLE;
    end
    default:state<=IDLE;
   endcase
  end
 end
endmodule

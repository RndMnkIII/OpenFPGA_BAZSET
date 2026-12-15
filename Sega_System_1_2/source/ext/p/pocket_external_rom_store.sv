// P001 candidate: translate the existing byte-exact legacy ROM download
// into external graphics words. No bitstream/physical controller assumption.
// 0x00000..0x0ffff WORD addresses: tile row {bank, index}[14:0]*2
//     word0 = {plane1,plane0}, word1 = {8'h00,plane2}
// 0x10000..0x1ffff WORD addresses: little-endian sprite byte pairs.
// Everything else remains a simultaneous local ROM byte destination.
// ext_ready accepts a write, not necessarily durable; ext_done acknowledges
// the accepted flush only after ALL earlier writes are durably readable.
// Reset means transaction reset; backend must discard/drain canceled work.
// sink_ready is address-independent because slot-router sink_addr is only
// presented while sink_write (which itself depends on sink_ready).
module pocket_external_rom_store(
 input wire clk,reset,sink_write,sink_flush,
 input wire [24:0] sink_addr,
 input wire [7:0] sink_byte,
 output wire sink_ready,sink_done,sink_fault,
 output wire local_write,
 output wire [24:0] local_addr,
 output wire [7:0] local_byte,
 output wire ext_write,
 output reg [16:0] ext_word_addr,
 output reg [15:0] ext_data,
 output reg [1:0] ext_be,
 input wire ext_ready,
 output wire ext_flush,
 input wire ext_flush_ready,ext_done,ext_fault
);
 localparam IDLE=3'd0, WRITE=3'd1, FLUSH_REQ=3'd2,
            FLUSH_WAIT=3'd3, ACK=3'd4, CLOSED=3'd5;
 reg [2:0] state;
 reg fault;
 wire tile=(sink_addr>=25'h40000 && sink_addr<25'h58000);
 wire sprite=(sink_addr>=25'h20000 && sink_addr<25'h40000);
 wire [2:0] bank_plane=sink_addr[16:14]; // 0/1 plane0, 2/3 plane1, 4/5 plane2.
 assign sink_fault=fault||ext_fault;
 assign sink_ready=!reset&&!sink_fault&&state==IDLE&&!sink_flush;
 assign local_write=sink_write&&sink_ready&&!tile&&!sprite;
 assign local_addr=sink_addr;
 assign local_byte=sink_byte;
 assign ext_write=!reset&&!sink_fault&&state==WRITE;
 assign ext_flush=!reset&&!sink_fault&&state==FLUSH_REQ;
 assign sink_done=!reset&&!sink_fault&&state==ACK&&sink_flush;
 always @(posedge clk or posedge reset) begin
  if(reset)begin state<=IDLE;fault<=0;ext_word_addr<=0;ext_data<=0;ext_be<=0;end
  else if(ext_fault||fault)fault<=1;
  else if((sink_write&&!sink_ready) ||
          (ext_done&&!(state==FLUSH_WAIT||(state==FLUSH_REQ&&ext_flush_ready))) ||
          ((state==FLUSH_REQ||state==FLUSH_WAIT||state==ACK)&&!sink_flush))fault<=1;
  else case(state)
   IDLE:begin
    if(sink_flush)state<=FLUSH_REQ;
    else if(sink_write&&(tile||sprite))begin
     state<=WRITE;
     if(tile)begin
      ext_word_addr<={1'b0,sink_addr[14],sink_addr[13:0],bank_plane[2]};
      case(bank_plane[2:1])
       2'd0:begin ext_data<={8'h00,sink_byte};ext_be<=2'b01;end
       2'd1:begin ext_data<={sink_byte,8'h00};ext_be<=2'b10;end
       // Last plane writes the padded upper byte as zero every load epoch.
       default:begin ext_data<={8'h00,sink_byte};ext_be<=2'b11;end
      endcase
     end else begin
      ext_word_addr<={1'b1,sink_addr[16:1]};
      ext_data<=sink_addr[0]?{sink_byte,8'h00}:{8'h00,sink_byte};
      ext_be<=sink_addr[0]?2'b10:2'b01;
     end
    end
   end
   WRITE:if(ext_ready)state<=IDLE;
   FLUSH_REQ:if(ext_flush_ready)state<=ext_done?ACK:FLUSH_WAIT;
   FLUSH_WAIT:if(ext_done)state<=ACK;
   ACK:state<=CLOSED;
   CLOSED:if(sink_flush)begin end // held level after completion is harmless
   default:begin state<=CLOSED;fault<=1;end
  endcase
 end
endmodule

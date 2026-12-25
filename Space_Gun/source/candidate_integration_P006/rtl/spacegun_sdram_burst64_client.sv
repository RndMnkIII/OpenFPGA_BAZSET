// SGJOY76 four-beat 64-bit planar sprite row fetch for original World ROM.
// Exactly one 4x16-bit port3 transaction for both 32-bit word halves.
// Separate module: all other 1/2-word production clients remain untouched.
module spacegun_sdram_burst64_client #(parameter bit COMPACT_PAYLOAD=0)(
 input logic clk,reset,
 input logic read_req,
 input logic [24:1] read_addr,
 output logic [63:0] read_data,
 output logic read_done,
 output logic client_req,
 input logic client_ack,
 input logic client_grant,
 output logic [24:1] client_addr,
 output logic [3:0] client_len,
 input logic [15:0] burst_data,
 input logic burst_valid
);
 logic waiting,done;
 logic [2:0] beat_count;
 logic [15:0] beat0,beat1,beat2;
 assign client_addr=read_addr;
 assign client_len=4'd4;
 assign read_done=done;
 always_ff @(posedge clk)begin
  if(reset)begin
   waiting<=0;done<=0;
   beat_count<=0;beat0<=0;beat1<=0;beat2<=0;
   client_req<=0;read_data<=0;
  end else begin
   if(done && !read_req)done<=0;
   if(!waiting && !done && read_req)begin
    client_req<=~client_ack;
    beat_count<=0;
    waiting<=1;
   end
   if(waiting && client_grant && burst_valid)begin
    case(beat_count)
     0:if(COMPACT_PAYLOAD)read_data[15:0]<=burst_data;else beat0<=burst_data;
     1:if(COMPACT_PAYLOAD)read_data[31:16]<=burst_data;else beat1<=burst_data;
     2:if(COMPACT_PAYLOAD)read_data[47:32]<=burst_data;else beat2<=burst_data;
     3:if(COMPACT_PAYLOAD)read_data[63:48]<=burst_data;else read_data<={burst_data,beat2,beat1,beat0};
     default:;
    endcase
    beat_count<=beat_count+1'b1;
   end
   // Completion is only OUR arbiter client ACK, not global SDRAM ACK.
   if(waiting && client_ack == client_req)begin
    waiting<=0;done<=1;
   end
  end
 end
endmodule

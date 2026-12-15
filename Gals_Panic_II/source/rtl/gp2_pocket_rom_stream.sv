// Native GP2 ROM stream adaptor. One 16-bit word per valid/ready beat.
// The platform must assemble header words big-endian and payload words in
// the ORIGINAL B06 wide-ioctl order (physical byte-lane oracle pending).
// No buffering beyond 64-bit descriptor; downstream B06 loader owns FIFO.
// On any protocol error the session is locked until reset. Game reset must
// remain asserted while !complete || failed || !game_ready at board level.
module gp2_pocket_rom_stream(
 input wire clk, reset,
 input wire begin_load,
 input wire [31:0] asset_bytes,
 input wire in_valid,
 input wire [15:0] in_word,
 input wire in_last,
 input wire abort_load,
 output wire in_ready,
 output wire busy,
 output reg complete, failed,
 input wire ioctl_wait,
 output wire ioctl_download, ioctl_wr,
 output wire [15:0] ioctl_index, ioctl_dout,
 output wire [26:0] ioctl_addr
);
 localparam IDLE=0, HEADER=1, VALIDATE=2, META=3, GAP=4, PAYLOAD=5, DONE=6, ERROR=7;
 reg [2:0] state;
 reg [1:0] header_word;
 reg [63:0] descriptor;
 reg [31:0] size_q;
 reg [26:0] payload_addr,payload_size;
 wire meta_accepted,meta_rejected,meta_download,meta_wr;
 wire [26:0] meta_addr,meta_payload;
 wire [15:0] meta_idx,meta_dout;
 gp2_pocket_meta_replay metadata(
  .clk(clk),.reset(reset),.start(state==VALIDATE&&!abort_load&&!begin_load),
  .asset_bytes(size_q),.descriptor(descriptor),
  .payload_bytes(meta_payload),.accepted(meta_accepted),.rejected(meta_rejected),
  .ioctl_download(meta_download),.ioctl_wr(meta_wr),.ioctl_index(meta_idx),
  .ioctl_dout(meta_dout),.ioctl_addr(meta_addr)
 );
 wire payload_last = payload_addr+27'd2==payload_size;
 wire protocol_ok = !reset && !abort_load && !begin_load;
 wire payload_phase = state==PAYLOAD;
 wire header_phase = state==HEADER;
 assign in_ready=protocol_ok&&(header_phase||(payload_phase&&!ioctl_wait));
 wire transfer=in_valid&&in_ready;
 // A wrongly marked final word is never forwarded. A premature end
 // leaves B06's length checker unsatisfied; an overrun is not accepted.
 assign ioctl_download=protocol_ok&&((state==META&&meta_download)||payload_phase);
 assign ioctl_wr=protocol_ok&&((state==META&&meta_wr)||
             (payload_phase&&transfer&&(in_last==payload_last)));
 assign ioctl_index=payload_phase?16'd0:meta_idx;
 assign ioctl_dout=payload_phase?in_word:meta_dout;
 assign ioctl_addr=payload_phase?payload_addr:meta_addr;
 assign busy=state!=IDLE&&state!=DONE&&state!=ERROR;
 always @(posedge clk) begin
  if(reset) begin
   state<=IDLE;header_word<=0;descriptor<=0;size_q<=0;
   payload_addr<=0;payload_size<=0;complete<=0;failed<=0;
  end else if(abort_load||(begin_load&&state!=IDLE)) begin
   state<=ERROR;failed<=1;complete<=0;
  end else case(state)
   IDLE: if(begin_load) begin
    if(asset_bytes!=32'h02a00008&&asset_bytes!=32'h02a80008&&asset_bytes!=32'h02ac0008)begin
     state<=ERROR;failed<=1;
    end else begin state<=HEADER;size_q<=asset_bytes;header_word<=0; end
   end
   HEADER: if(transfer) begin
    if(in_last) begin state<=ERROR;failed<=1; end
    else begin
     descriptor<={descriptor[47:0],in_word};
     if(header_word==3)state<=VALIDATE;
     else header_word<=header_word+1'b1;
    end
   end
   VALIDATE: state<=META;
   META: begin
    if(meta_rejected) begin state<=ERROR;failed<=1;end
    else if(meta_accepted)begin state<=GAP;payload_size<=meta_payload;end
   end
   GAP: begin state<=PAYLOAD;payload_addr<=0;end
   PAYLOAD: if(transfer)begin
    if(in_last!=payload_last)begin state<=ERROR;failed<=1;end
    else if(payload_last)begin state<=DONE;complete<=1;end
    else payload_addr<=payload_addr+27'd2;
   end
   DONE: begin end
   ERROR: begin end
   default: begin state<=ERROR;failed<=1;complete<=0;end
  endcase
 end
endmodule

// GP2 P001: descriptor-only bridge; not yet integrated into APF or game.
// Candidate .rom begins with 8-byte big-endian descriptor (6 B06 MRA bytes + 2 zero).
// This validates the descriptor, not payload integrity or transfer completion.
module gp2_pocket_meta_replay(
 input wire clk, reset, start,
 input wire [31:0] asset_bytes,
 input wire [63:0] descriptor,
 output reg [26:0] payload_bytes,
 output reg accepted, rejected,
 output wire ioctl_download, ioctl_wr,
 output wire [15:0] ioctl_index, ioctl_dout,
 output wire [26:0] ioctl_addr
);
 reg [2:0] state;
 reg [47:0] meta;
 wire match_profile =
   ((descriptor==64'hba4002a000000000)&&(asset_bytes==32'h02a00008)) ||
   ((descriptor==64'hba4102a800000000)&&(asset_bytes==32'h02a80008)) ||
   ((descriptor==64'hba4202ac00000000)&&(asset_bytes==32'h02ac0008));
 assign ioctl_download=(state>=1&&state<=3);
 assign ioctl_wr=ioctl_download;
 assign ioctl_index=16'd1;
 assign ioctl_addr=(state==1)?27'd0:(state==2)?27'd2:27'd4;
 assign ioctl_dout=(state==1)?meta[47:32]:(state==2)?meta[31:16]:meta[15:0];
 always @(posedge clk) begin
  if(reset) begin state<=0;meta<=0;payload_bytes<=0;accepted<=0;rejected<=0;end
  else if(start) begin
   accepted<=0;rejected<=0;payload_bytes<=0;
   if(state!=0 || !match_profile) begin rejected<=1;state<=0;end
   else begin meta<=descriptor[63:16];payload_bytes<=asset_bytes[26:0]-27'd8;state<=1;end
  end else if(state==3) begin state<=0;accepted<=1;end
  else if(state!=0) state<=state+1'b1;
 end
endmodule


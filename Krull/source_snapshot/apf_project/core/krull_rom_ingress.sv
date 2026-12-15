// Host-to-game ROM stream: one acknowledged word at a time. Any
// overflow, out-of-order address or bad CRC prevents game release.
module krull_rom_ingress (
 input wire host_clk, game_clk, reset_n, host_reset_n,
 input wire request, input wire [15:0] slot_id, input wire [31:0] slot_size,
 input wire bridge_wr, input wire [31:0] bridge_addr, bridge_data,
 input wire allcomplete,
 output reg slot_ack=0, slot_ok=0,
 output reg ready=0, fault=0,
 output wire rom_wr, output wire [17:0] rom_addr, output wire [7:0] rom_data,
 output wire loading
);
 localparam [31:0] BASE=32'h10000000, BYTES=32'h22000;
 reg seen=0, receiving=0, completion=0;
 reg [31:0] count=0, crc=32'hffffffff;
 reg req=0, ack=0;
 reg [31:0] held=0;
 reg [17:0] held_addr=0;
 (* async_reg="true" *) reg [1:0] ack_sync=0, req_sync=0;
 (* async_reg="true" *) reg [1:0] game_rst=0;
 always @(posedge game_clk or negedge reset_n)
   if(!reset_n) game_rst<=0; else game_rst<={game_rst[0],1'b1};
 function automatic [31:0] crc32_word(input [31:0] old, input [31:0] word_data);
   reg [31:0] c; integer i;
   begin c=old; for(i=31;i>=0;i=i-1) begin
      // Process bytes MSB first, bits LSB first within each byte.
      c=(c>>1)^((c[0]^word_data[(i/8)*8+7-(i%8)])?32'hedb88320:32'd0);
   end crc32_word=c; end
 endfunction
 wire pending=req!=ack_sync[1];
 always @(posedge host_clk or negedge reset_n) begin
   if(!reset_n) begin
     seen<=0; receiving<=0; completion<=0; count<=0; crc<=32'hffffffff;
     slot_ack<=0; slot_ok<=0; ready<=0; fault<=0; req<=0; held<=0; held_addr<=0; ack_sync<=0;
   end else begin
     ack_sync<={ack_sync[0],ack};
     if(!request) begin seen<=0;slot_ack<=0;slot_ok<=0;end
     else if(!seen) begin
       seen<=1;slot_ack<=1;
       slot_ok<=slot_id==16'h0010 && slot_size==BYTES && !host_reset_n && !pending && !receiving && !fault;
       if(slot_id==16'h0010 && slot_size==BYTES && !host_reset_n && !pending && !receiving && !fault) begin
         ready<=0; receiving<=1; completion<=0; count<=0; crc<=32'hffffffff;
       end
     end
     if(receiving && bridge_wr && bridge_addr[31:24]==BASE[31:24]) begin
       if(pending || count>=BYTES || bridge_addr!=BASE+count) begin fault<=1;receiving<=0;ready<=0;end
       else begin held<=bridge_data;held_addr<=count[17:0];req<=~req;count<=count+4;crc<=crc32_word(crc,bridge_data);end
     end
     if(receiving && allcomplete && !completion) begin
       completion<=1;
       if(count!=BYTES || crc!=32'hd5ef82e8) begin fault<=1;receiving<=0; ready<=0;end
     end
     if(receiving && completion && !pending && !fault) begin ready<=1;receiving<=0;end
     if(host_reset_n && !ready) begin fault<=1;receiving<=0;end
   end
 end
 reg active=0, settle=0;
 reg [31:0] game_word=0; reg [17:0] game_addr=0;
 reg [1:0] lane=0;
 always @(posedge game_clk) begin
   if(!game_rst[1]) begin req_sync<=0;ack<=0;active<=0;settle<=0;lane<=0;game_word<=0;game_addr<=0;end
   else begin
     req_sync<={req_sync[0],req};
     if(active) begin
       if(lane==3) begin active<=0;ack<=req_sync[1];lane<=0;end
       else lane<=lane+1'b1;
     end else if(req_sync[1]!=ack) begin
       if(settle) begin game_word<=held;game_addr<=held_addr;active<=1;settle<=0;lane<=0;end else settle<=1;
     end else settle<=0;
   end
 end
 assign rom_wr=active;
 assign loading=active;
 assign rom_addr=game_addr+{16'd0,lane};
 assign rom_data=lane==0 ? game_word[31:24] : lane==1 ? game_word[23:16] : lane==2 ? game_word[15:8] : game_word[7:0];
endmodule



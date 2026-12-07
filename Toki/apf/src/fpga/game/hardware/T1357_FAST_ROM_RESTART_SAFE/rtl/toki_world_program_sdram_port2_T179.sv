// Copyright (c) 2026 BAZSET.
// T179 original World 68000 delayed program-ROM -> dedicated SDRAM port2.
// Physical ROM WORD 00000..2FFFF, no byte swap (MSB first).
// One outstanding transaction, req/ack toggle; complete only on real ACK.
// Same clk domain as SDRAM controller REQUIRED; no CDC implemented.
// Neither a video renderer nor a full MiSTer core by itself.
module toki_world_program_sdram_port2_T179(
 input wire clk_sys,reset,rom_ready,
 input wire ext_rom_request,
 input wire [19:0] ext_rom_word_addr,
 output wire ext_rom_accept,
 output reg ext_rom_response_valid,
 output reg [15:0] ext_rom_response_data,
 output reg [24:1] phy_addr2,
 output reg phy_req2,
 input wire phy_ack2,
 input wire [15:0] phy_dout2,
 output wire pending,
 output reg invalid_request,
 output reg [31:0] accepted_reads,
 output reg [31:0] completed_reads
);
 // V3-734 isolated immutable program ROM cache experiment.
 // A 512-word direct-mapped cache avoids repeated physical SDRAM reads.
 // No change to FX68K enables, address range, byte ordering, or DTACK bridge.
 localparam [1:0] IDLE=0,LOOKUP=1,MISS=2;
 reg [1:0] state=IDLE;
 reg [19:0] held_addr;
 // Group ownership is cleared instantly on reset; masks are lazily reinitialized.
 reg [31:0] valid_groups=0;
 (* ramstyle="MLAB, no_rw_check" *) reg [15:0] valid_mask[0:31];
 reg [15:0] mask_q;
 reg group_q;
 wire [15:0] mask_updated=(group_q?mask_q:16'd0)|(16'b1<<held_addr[3:0]);
 (* ramstyle = "M10K" *) reg [26:0] cache_mem [0:511];
 reg [26:0] lookup_q;
 wire address_valid=(ext_rom_word_addr<=20'h2ffff);
 assign ext_rom_accept=ext_rom_request && rom_ready && !reset &&
                       state==IDLE && address_valid && !invalid_request;
 assign pending=state!=IDLE;
 always @(posedge clk_sys) begin
   if(ext_rom_accept) begin
     lookup_q<=cache_mem[ext_rom_word_addr[8:0]];
     mask_q<=valid_mask[ext_rom_word_addr[8:4]];
     group_q<=valid_groups[ext_rom_word_addr[8:4]];
   end
   if(!reset && state==MISS && phy_ack2==phy_req2) begin
     cache_mem[held_addr[8:0]]<={held_addr[19:9],phy_dout2};
     valid_mask[held_addr[8:4]]<=mask_updated;
   end
 end
 always @(posedge clk_sys) begin
   if(reset) begin
     phy_addr2<=0;phy_req2<=0;state<=IDLE;held_addr<=0;
     valid_groups<=0;
     ext_rom_response_valid<=0;ext_rom_response_data<=16'hffff;
     invalid_request<=0;accepted_reads<=0;completed_reads<=0;
   end else begin
     ext_rom_response_valid<=0;
     if(ext_rom_request && rom_ready && !address_valid) invalid_request<=1;
     case(state)
       IDLE:if(ext_rom_accept)begin
         held_addr<=ext_rom_word_addr;state<=LOOKUP;
         accepted_reads<=accepted_reads+1'b1;
       end
       LOOKUP:begin
         if(group_q && mask_q[held_addr[3:0]] && lookup_q[26:16]==held_addr[19:9])begin
           ext_rom_response_data<=lookup_q[15:0];ext_rom_response_valid<=1;
           completed_reads<=completed_reads+1'b1;state<=IDLE;
         end else begin
           phy_addr2<={4'd0,held_addr};phy_req2<=~phy_req2;state<=MISS;
         end
       end
       MISS:if(phy_ack2==phy_req2)begin
         valid_groups[held_addr[8:4]]<=1;
         ext_rom_response_data<=phy_dout2;ext_rom_response_valid<=1;
         completed_reads<=completed_reads+1'b1;state<=IDLE;
       end
       default:state<=IDLE;
     endcase
   end
 end
endmodule

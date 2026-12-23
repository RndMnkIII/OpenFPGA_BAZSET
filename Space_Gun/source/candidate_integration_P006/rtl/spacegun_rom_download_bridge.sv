// Production MRA-to-SDRAM write bridge. Router inputs are region-local;
// this module adds the verified flat-image SDRAM base for each region.
module spacegun_rom_download_bridge (
    input logic clk, input logic reset,
    input logic main_wr, input logic [18:0] main_addr,
    input logic z80_wr, input logic [17:0] z80_addr,
    input logic tile_wr, input logic [18:0] tile_addr,
    input logic sprite_wr, input logic [21:0] sprite_addr,
    input logic spritemap_wr, input logic [18:0] spritemap_addr,
    input logic adpcm_a_wr, input logic [18:0] adpcm_a_addr,
    input logic adpcm_b_wr, input logic [18:0] adpcm_b_addr,
    input logic [7:0] data,
    output logic [6:0] ready,
    output logic [24:1] sdram_addr,
    output logic sdram_wrl, output logic sdram_wrh,
    output logic [15:0] sdram_din, output logic sdram_req,
    input logic sdram_ack
);
    logic [6:0] req, ack;
    logic [6:0][24:1] addr;
    logic [6:0] wrl, wrh;
    logic [6:0][15:0] din;
    logic [26:0] byte_addr [0:6];

    assign byte_addr[0] = {8'h00, main_addr};
    assign byte_addr[1] = {9'h000, z80_addr};
    assign byte_addr[2] = {8'h00, tile_addr};
    assign byte_addr[3] = {5'h00, sprite_addr};
    assign byte_addr[4] = {8'h00, spritemap_addr};
    assign byte_addr[5] = {8'h00, adpcm_a_addr};
    assign byte_addr[6] = {8'h00, adpcm_b_addr};

    othunder_sdram_write_client #(.BASE(27'h000000)) u_main
      (clk,reset,main_wr,byte_addr[0],data,ready[0],ack[0],addr[0],wrl[0],wrh[0],din[0],req[0]);
    othunder_sdram_write_client #(.BASE(27'h000000)) u_z80
      (clk,reset,z80_wr,byte_addr[1]+27'h080000,data,ready[1],ack[1],addr[1],wrl[1],wrh[1],din[1],req[1]);
    othunder_sdram_write_client #(.BASE(27'h000000)) u_tile
      (clk,reset,tile_wr,byte_addr[2]+27'h0c0000,data,ready[2],ack[2],addr[2],wrl[2],wrh[2],din[2],req[2]);
    othunder_sdram_write_client #(.BASE(27'h000000)) u_sprite
      (clk,reset,sprite_wr,byte_addr[3]+27'h140000,data,ready[3],ack[3],addr[3],wrl[3],wrh[3],din[3],req[3]);
    othunder_sdram_write_client #(.BASE(27'h000000)) u_spritemap
      (clk,reset,spritemap_wr,byte_addr[4]+27'h540000,data,ready[4],ack[4],addr[4],wrl[4],wrh[4],din[4],req[4]);
    othunder_sdram_write_client #(.BASE(27'h000000)) u_adpcm_a
      (clk,reset,adpcm_a_wr,byte_addr[5]+27'h5c0000,data,ready[5],ack[5],addr[5],wrl[5],wrh[5],din[5],req[5]);
    othunder_sdram_write_client #(.BASE(27'h000000)) u_adpcm_b
      (clk,reset,adpcm_b_wr,byte_addr[6]+27'h640000,data,ready[6],ack[6],addr[6],wrl[6],wrh[6],din[6],req[6]);

    othunder_sdram_arbiter #(.CLIENTS(7)) u_arbiter (
        .clk(clk), .reset(reset), .client_req(req), .client_ack(ack),
        .client_addr(addr), .client_wrl(wrl), .client_wrh(wrh),
        .client_din(din), .sdram_addr(sdram_addr), .sdram_wrl(sdram_wrl),
        .sdram_wrh(sdram_wrh), .sdram_din(sdram_din), .sdram_req(sdram_req),
        .sdram_ack(sdram_ack));
endmodule


// Pocket-only flat sequential stream specialization. The runtime ingest
// increments address solely on accepted bytes and resets with this bridge.
// Every region contains at least two bytes. The legacy fixed-lowest-pending
// arbiter finishes an older region before a second byte in the next region.
// Hence at most two adjacent region payloads are simultaneously live.
// Keep all seven original pending/ACK toggles and the exact original arbiter.
// This module is not a general random-region writer; use legacy bridge there.
module spacegun_flat_rom_download_bridge(
 input logic clk,reset,
 input logic [6:0] region_wr,
 input logic [26:0] flat_byte_addr,
 input logic [7:0] data,
 output logic [6:0] ready,
 output logic [24:1] sdram_addr,
 output logic sdram_wrl,sdram_wrh,
 output logic [15:0] sdram_din,
 output logic sdram_req,input logic sdram_ack
);
 logic [6:0] pending,ack_seen;
 logic [6:0] ack,req;
 // Latest accepted byte is sufficient for newest pending region; the
 // only possible older live region owns its exact last byte.
 logic [22:0] held_addr_latest;
 logic [7:0] held_data_even,held_data_odd;
 wire [6:0] accepted=region_wr&~pending;
 assign ready=~pending;
 assign req=pending^ack_seen;
 always_ff @(posedge clk)begin
  if(reset)begin
   held_addr_latest<=0;
   held_data_even<=0;held_data_odd<=0;
  end else begin
   if(|accepted)held_addr_latest<=flat_byte_addr[22:0];
   if(|(accepted&7'b1010101))held_data_even<=data;
   if(|(accepted&7'b0101010))held_data_odd<=data;
  end
 end
 genvar gv_g_region;
 generate
 for(gv_g_region=0;gv_g_region<7;gv_g_region=gv_g_region+1)begin:g_region
  always_ff @(posedge clk)begin
   if(reset)begin pending[gv_g_region]<=0;ack_seen[gv_g_region]<=0;end
   else if(pending[gv_g_region]&&(ack[gv_g_region]==req[gv_g_region]))begin pending[gv_g_region]<=0;ack_seen[gv_g_region]<=ack[gv_g_region];end
   else if(!pending[gv_g_region]&&region_wr[gv_g_region])pending[gv_g_region]<=1;
  end
 end
 endgenerate
 spacegun_flat_rom_payload_arbiter u_arbiter(
  .clk(clk),.reset(reset),.client_req(req),.client_ack(ack),
  .pending(pending),.held_addr_latest(held_addr_latest),
  .held_data_even(held_data_even),.held_data_odd(held_data_odd),
  .sdram_addr(sdram_addr),.sdram_wrl(sdram_wrl),.sdram_wrh(sdram_wrh),
  .sdram_din(sdram_din),.sdram_req(sdram_req),.sdram_ack(sdram_ack));
`ifndef SYNTHESIS
 // Fail fast on a violated Pocket-only contract; no synthesized diagnostics.
 always @(posedge clk)if(!reset)begin
  if((accepted!=0)&&flat_byte_addr>=27'h6c0000)$fatal(1,"flat ROM address outside exact image");
  if((region_wr&(region_wr-7'd1))!=0)$fatal(1,"flat ROM non-onehot region");
  if((pending&7'b1010101)!=0 && (accepted&7'b1010101)!=0)$fatal(1,"flat ROM even payload overwrite");
  if((pending&7'b0101010)!=0 && (accepted&7'b0101010)!=0)$fatal(1,"flat ROM odd payload overwrite");
  if(|pending && |accepted && (flat_byte_addr[22:0]!=(held_addr_latest+23'd1) || flat_byte_addr[17:0]!=18'd0))
   $fatal(1,"flat ROM latest-address specialization requires exact boundary transition");
 end
`endif
endmodule


// Pocket flat specialization: same owner/ACK/priority registers and transitions
// as othunder_sdram_arbiter, but select one payload before byte-lane placement.
// Legacy general multi-client arbiter and bridge are unchanged.
module spacegun_flat_rom_payload_arbiter(
 input logic clk,reset,
 input logic [6:0] client_req,pending,
 output logic [6:0] client_ack,
 input logic [22:0] held_addr_latest,
 input logic [7:0] held_data_even,held_data_odd,
 output logic [24:1] sdram_addr,
 output logic sdram_wrl,sdram_wrh,
 output logic [15:0] sdram_din,
 output logic sdram_req,input logic sdram_ack
);
    localparam integer CLIENTS=7;
    logic busy;
    logic ack_start;
    logic req_drive;
    logic [CLIENTS-1:0] ack_state;
    localparam integer LAST_OWNER = CLIENTS-1;
    logic [$clog2(CLIENTS)-1:0] owner;
    integer k;


    wire [6:0] older_by_owner;
    genvar gv_g_older;
    generate
    for(gv_g_older=0;gv_g_older<7;gv_g_older=gv_g_older+1)begin:g_older
        assign older_by_owner[gv_g_older]=|(pending>>(gv_g_older+1));
    end
    endgenerate
    // The seven region endpoints have their lower 18 bits all set.
    logic [4:0] endpoint_hi;
    always_comb begin
        case(owner)
            3'd0:endpoint_hi=5'd1;
            3'd1:endpoint_hi=5'd2;
            3'd2:endpoint_hi=5'd4;
            3'd3:endpoint_hi=5'd20;
            3'd4:endpoint_hi=5'd22;
            3'd5:endpoint_hi=5'd24;
            3'd6:endpoint_hi=5'd26;
            default:endpoint_hi=5'bx;
        endcase
    end
    wire [22:0] selected_addr = older_by_owner[owner] ?
                                   {endpoint_hi,18'h3ffff}:held_addr_latest;
    wire [7:0] selected_data=owner[0]?held_data_odd:held_data_even;
    always_comb begin
        client_ack=ack_state;
        sdram_addr='0;sdram_wrl=1'b0;sdram_wrh=1'b0;
        sdram_din=16'h0000;sdram_req=sdram_ack;
        if(busy)begin
            sdram_addr={2'b00,selected_addr[22:1]};
            sdram_wrl=pending[owner]&&!selected_addr[0];
            sdram_wrh=pending[owner]&&selected_addr[0];
            sdram_din=selected_addr[0]?{selected_data,8'h00}:{8'h00,selected_data};
            sdram_req=req_drive;
`ifndef SYNTHESIS
            // Original packed-vector dynamic selection returns X for an
            // unknown/out-of-range owner. Preserve that simulation behavior.
            if((^owner===1'bx)||owner==3'd7)begin
                sdram_addr='x;sdram_wrl=1'bx;sdram_wrh=1'bx;sdram_din='x;
            end
`endif
        end
    end
    always_ff @(posedge clk) begin
        if (reset) begin
            busy <= 1'b0;
            owner <= '0;
            ack_start <= 1'b0;
            req_drive <= 1'b0;
            ack_state <= '0;
        end else if (busy) begin
            if (sdram_ack != ack_start) begin
                busy <= 1'b0;
                owner <= (owner == LAST_OWNER) ? '0 : owner + 1'b1;
                ack_state[owner] <= client_req[owner];
            end
        end else begin
            for (k = CLIENTS-1; k >= 0; k = k - 1) begin
                if (client_req[k] != ack_state[k]) begin
                    owner <= k[$clog2(CLIENTS)-1:0];
                    ack_start <= sdram_ack;
                    req_drive <= ~sdram_ack;
                    busy <= 1'b1;
                end
            end
        end
    end
endmodule

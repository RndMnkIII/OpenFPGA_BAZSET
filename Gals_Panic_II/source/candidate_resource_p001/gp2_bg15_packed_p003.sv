// M295 SOURCE-ONLY first 4 x real MAME BG15 plane SDRAM line prefetch.
// Separate original 512x256 planes, 0x1800000+layer*0x20000 WORDS.
// Four independent double-banked M10K row buffers, ONE shared physical SDRAM
// read request port; capture all four planes before declaring line ready.
// Standalone research core component; NOT selected in production RBF/QIP.
// Match MAME original 0x42/0x0b scroll origin and 512/256 wrapping.
// Current production 320x240 mirror still exists until complete parity proven.
module gp2_bg15_fourplane_line_dma_m295(
 input wire clk,reset,active,
 input wire frame_prime,line_start,
 input wire special_profile,
 input wire[7:0]raster_y,
 input wire[8:0]raster_x,
 input wire[3:0][15:0]scrollx,scrolly,
 // M415 source: only prefetch planes enabled by original C02 bit0.
 input wire[3:0]plane_enable,
 output reg sdr_req,
 output reg[24:0]sdr_addr,
 input wire sdr_ack,
 input wire[63:0]sdr_data,
 output wire[3:0][15:0]pixel_word,
 output wire[3:0]pixel_valid,
 output reg[15:0]line_late,lines_completed,
 output wire fetch_busy
);
initial begin sdr_req=0;sdr_addr=0;line_late=0;lines_completed=0;end
localparam[1:0]IDLE=0,REQ=1,DROP=2;
reg[1:0]state=IDLE,layer=0;
reg[3:0]fetch_enable=0,ready_enable=0,display_enable=0,display_enable_d=0;
wire[1:0]first_enabled=plane_enable[0]?2'd0:
  plane_enable[1]?2'd1:plane_enable[2]?2'd2:2'd3;
reg[3:0]later_enable;
always @*begin
 case(layer)
  2'd0:later_enable=fetch_enable&4'b1110;
  2'd1:later_enable=fetch_enable&4'b1100;
  2'd2:later_enable=fetch_enable&4'b1000;
  default:later_enable=0;
 endcase
end
wire[1:0]next_enabled=later_enable[1]?2'd1:
  later_enable[2]?2'd2:2'd3;
reg[6:0]fetch_ix=0;
reg[7:0]fetch_y=0,ready_y=0,display_y=0;
// M582 one-deep newest row while all four planes share a physical
// SDRAM port. Never preempt an ACKed, in-flight 64bit burst.
reg pending_valid=0;
reg [7:0] pending_y=0;
reg [3:0] pending_enable=0;
reg [3:0][15:0]pending_sx=0,pending_sy=0;
wire [1:0]pending_first=pending_enable[0]?2'd0:
    pending_enable[1]?2'd1:pending_enable[2]?2'd2:2'd3;

reg[3:0][15:0]fetch_sx=0,fetch_sy=0;
reg[3:0][1:0]ready_offset=0,display_offset=0;
reg readbank=0,fillbank=1,readybank=0,ready=0,read_valid=0;
reg read_valid_d=0;
wire[15:0]active_sx=fetch_sx[layer],active_sy=fetch_sy[layer];
wire[8:0] start_x=active_sx[8:0]+9'h042;
wire[7:0] start_y=fetch_y+active_sy[7:0]+8'h0b;
wire[8:0] burst_x=(start_x&9'h1fc)+{fetch_ix,2'b00};
wire[24:0] burst_addr=25'h1800000+{6'd0,layer,17'd0}+
 {8'd0,start_y,9'd0}+{16'd0,burst_x};
wire[6:0] p3_first=special_profile?7'd8:7'd12;
wire[6:0] p3_last=special_profile?7'd71:7'd75;
wire[8:0] p3_origin=special_profile?9'd32:9'd48;
wire last_beat=(fetch_ix==(layer==2'd3 ? (p3_last+{6'd0,(start_x[1:0]!=0)}) : (start_x[1:0]==0 ? 7'd79 : 7'd80)));
// M500: precompute NEXT physical tile-port burst only. No CPU/ROM/SDRAM
// ownership change. Registered one-beat request still drops on ACK.
wire[6:0] advance_ix=fetch_ix+7'd1;
wire[8:0] next_same_x=(start_x&9'h1fc)+{advance_ix,2'b00};
wire[24:0] next_same_addr=25'h1800000+{6'd0,layer,17'd0}+
 {8'd0,start_y,9'd0}+{16'd0,next_same_x};
wire[15:0] next_layer_sx=fetch_sx[next_enabled];
wire[15:0] next_layer_sy=fetch_sy[next_enabled];
wire[8:0] next_layer_start_x=next_layer_sx[8:0]+9'h042;
wire[7:0] next_layer_start_y=fetch_y+next_layer_sy[7:0]+8'h0b;
wire[8:0] next_layer_first_x=(next_layer_start_x&9'h1fc)+(next_enabled==2'd3 ? p3_origin : 9'd0);
wire[24:0] next_layer_first_addr=25'h1800000+
 {6'd0,next_enabled,17'd0}+{8'd0,next_layer_start_y,9'd0}+
 {16'd0,next_layer_first_x};

wire enabled=active&&!reset;
// Each completed row belongs to the scroll snapshot used for its fetch.
// Fetch coordinates remain unchanged throughout ready lifetime.
wire [3:0] ready_scroll_match;
genvar k;
generate for(k=0;k<4;k=k+1)begin: epoch_check
 assign ready_scroll_match[k]=(fetch_sx[k][8:0]==scrollx[k][8:0]) &&
                             (fetch_sy[k][7:0]==scrolly[k][7:0]);
end endgenerate
wire [3:0] ready_qualified=ready_enable & ready_scroll_match & plane_enable;
wire line_match=ready&&ready_y==raster_y;
assign fetch_busy=state!=IDLE;
reg p3_field_d=0,p3_field_dd=0;
always @(posedge clk)begin
 p3_field_d <= raster_x>=p3_origin && raster_x<(p3_origin+9'd256);
 p3_field_dd <= p3_field_d;
end
assign pixel_valid={4{read_valid_d}} & display_enable_d & {p3_field_dd,3'b111};
// M401 only: one central registered snapshot shared by all four plane RAMs.
reg [63:0] sdr_write_data_q=0;
reg [6:0] sdr_write_addr_q=0;
always @(posedge clk) begin
 if(enabled&&state==REQ&&sdr_req&&sdr_ack) begin
  sdr_write_data_q<=sdr_data;
  sdr_write_addr_q<=fetch_ix;
 end
end
genvar p;
generate for(p=0;p<4;p=p+1)begin: real_four_planes
 // M310: separate M10K inference boundary. Old monolithic generated
 // arrays mapped to ~41K registers and ~20,305 ALMs in failed M300 FIT.
 wire[63:0]read_word;
 reg[1:0]rdlane=0;
 reg[15:0]pix=0;
 wire[8:0]offset_x={1'b0,raster_x}+{7'd0,display_offset[p]};
 wire[6:0]rdbeat=offset_x[8:2];
 wire[1:0]word_lane=offset_x[1:0];
 wire write_this_plane=enabled&&state==REQ&&sdr_req&&sdr_ack&&(layer==p);
 // M401: real transaction snapshot, one slow/core clock before M10K writes.
 // ACK-gated payload capture, with bank/write enable captured atomically.
 // BRAM now sees only one-frequency registered write-data inputs.
 reg wr0_q=0,wr1_q=0;
 always @(posedge clk) begin
  wr0_q<=write_this_plane&&!fillbank;
  wr1_q<=write_this_plane&&fillbank;
 end
 gp2_bg15_packed_double_line_p003 u_real_M10K_doubleline(
  .clk(clk),.read_bank(readbank),.read_addr(rdbeat),.read_word(read_word),
  .wr0(wr0_q),.wr1(wr1_q),
  .write_addr(sdr_write_addr_q),.write_data(sdr_write_data_q));
 assign pixel_word[p]=pix;
 always @(posedge clk)begin
  rdlane<=word_lane;
  pix<=read_word[{rdlane,4'b0}+:16];
 end
end endgenerate
always @(posedge clk)begin
 display_enable_d<=display_enable;
 read_valid_d<=enabled&&read_valid&&display_y==raster_y;
 if(!enabled)begin
  state<=IDLE;layer<=0;fetch_ix<=0;fetch_y<=0;
  sdr_req<=0;sdr_addr<=0;
  readbank<=0;fillbank<=1;readybank<=0;
  fetch_enable<=0;ready_enable<=0;display_enable<=0;display_enable_d<=0;
  ready<=0;read_valid<=0;ready_y<=0;display_y<=0;
  fetch_sx<=0;fetch_sy<=0;ready_offset<=0;display_offset<=0;
  pending_valid<=0;pending_y<=0;pending_enable<=0;
  pending_sx<=0;pending_sy<=0;

  line_late<=0;lines_completed<=0;
 end else begin
  if(frame_prime||line_start)begin
   if(line_start)begin
    if(!( |plane_enable ))begin
     read_valid<=0;display_enable<=0;ready<=0;
    end else if(line_match)begin
     readbank<=readybank;
     display_y<=raster_y;
     display_offset<=ready_offset;
     display_enable<=ready_qualified;
     read_valid<=1;
     ready<=0;
    end else begin
     read_valid<=0;display_enable<=0;
     if(line_late!=16'hffff)line_late<=line_late+1'b1;
    end
   end
   // M528: no phantom plane-3 prefetch when the original C02 enable mask
   // is zero. Keep DMA active for the *existing* outstanding read, then
   // suppress subsequent bursts. Never abandon a request without ACK.
   if(state!=IDLE)begin
    // Coalesce missed rows while busy. The latest requested row wins.
    // Mask==0 invalidates pending work, but original in-flight request
    // still drains physically in REQ/DROP before IDLE.
    pending_valid<=|plane_enable;
    pending_y<=frame_prime ? 8'd0 : (raster_y==8'd239 ? 8'd0 : raster_y+8'd1);
    pending_enable<=plane_enable;
    pending_sx<=scrollx;pending_sy<=scrolly;
   end
   if(state==IDLE && (|plane_enable))begin
    pending_valid<=0;
    fetch_y<=frame_prime ? 8'd0 : (raster_y==8'd239 ? 8'd0 : raster_y+8'd1);
    fetch_sx<=scrollx;fetch_sy<=scrolly;
    fillbank<=frame_prime?~readbank:(line_match?~readybank:~readbank);
    // Snapshot original enable at fetch start; skip disabled planes.
    fetch_enable<=plane_enable;
    layer<=first_enabled;fetch_ix<=first_enabled==2'd3 ? p3_first : 7'd0;ready<=0;state<=REQ;
   end
  end
  case(state)
   IDLE:if(!frame_prime && !line_start && pending_valid)begin
    // Row missed while active read was in flight. Start automatically on
    // first truly idle cycle, rather than waiting a further scanline.
    pending_valid<=0;
    if((|pending_enable) && (|plane_enable))begin
     fetch_y<=pending_y;
     fetch_sx<=pending_sx;fetch_sy<=pending_sy;
     fetch_enable<=pending_enable;
     fillbank<=~fillbank; // previously completed row remains in readybank
     layer<=pending_first;fetch_ix<=pending_first==2'd3 ? p3_first : 7'd0;ready<=0;state<=REQ;
    end
   end
   REQ:begin
    if(!sdr_req)begin
     sdr_addr<=burst_addr;
     sdr_req<=1;
    end
    if(sdr_req&&sdr_ack)begin
     sdr_req<=0;
     state<=DROP;
    end
   end
   DROP:if(!sdr_ack)begin
    // M529: plane mask turned all-off midflight. Finish the ACK already
    // granted, then suppress every remaining obsolete burst. Never drop
    // an SDRAM request while its physical ACK is still pending.
    if(!( |plane_enable ))begin
     state<=IDLE;ready<=0;read_valid<=0;display_enable<=0;
     pending_valid<=0; // no stale refill when original C02 all-off
    end else if(last_beat)begin
     if(later_enable==0)begin
      state<=IDLE;ready<=1;readybank<=fillbank;ready_y<=fetch_y;
      ready_enable<=fetch_enable;
      if(lines_completed!=16'hffff)lines_completed<=lines_completed+1'b1;
      // Four independent scroll offsets captured from original registers.
      ready_offset[0]<=fetch_sx[0][1:0]+2'd2;
      ready_offset[1]<=fetch_sx[1][1:0]+2'd2;
      ready_offset[2]<=fetch_sx[2][1:0]+2'd2;
      ready_offset[3]<=fetch_sx[3][1:0]+2'd2;
     end else begin
      layer<=next_enabled;fetch_ix<=next_enabled==2'd3 ? p3_first : 7'd0;state<=REQ;
      // Previous req was low for full ACK-retraction interval.
      // Launch next-layer request on the ACK-low edge, avoiding an
      // unnecessary REQ setup clock on every 64-bit burst.
      sdr_addr<=next_layer_first_addr;sdr_req<=1;
     end
    end else begin
     fetch_ix<=advance_ix;state<=REQ;
     sdr_addr<=next_same_addr;sdr_req<=1;
    end
   end
   default:begin end
  endcase
 end
end
endmodule


// The original reader consumes exactly ONE bank per clock and the two
// registered write enables are mutually exclusive by construction. A
// single 256x64 SDP RAM combines both 81-beat rows using bank as address
// bit 7. Output timing is identical to selecting readbank_d after read.
module gp2_bg15_packed_double_line_p003(
 input wire clk,read_bank,
 input wire [6:0] read_addr,
 output reg [63:0] read_word,
 input wire wr0,wr1,
 input wire [6:0] write_addr,
 input wire [63:0] write_data
);
 (* ramstyle="M10K, no_rw_check" *) reg [63:0] packed_line[0:255];
 wire [7:0] rd={read_bank,read_addr},wr={wr1,write_addr};
 always @(posedge clk)begin
  read_word<=packed_line[rd];
  if((wr0||wr1)&&write_addr<=7'd80)packed_line[wr]<=write_data;
 end
endmodule

// U769 PRIVATE three-client extension of authentic GP2 one-port dual ROM
// arbiter: old 2 program CPU sources plus independent sub banked DATA ROM.
// ONE physical MiSTer SDRAM ROM port9; shares original 64bit burst CDC.
module gp2_three_client_port9_rom_arbiter #(parameter BAD_MAIN_PRIORITY=0)(
 input wire clk,reset,gp2_active,rom_loaded,
 input wire main_req,input wire[23:1]main_word_addr,
 input wire sub_req,input wire[23:1]sub_word_addr,
 input wire subdata_req,input wire[26:0]subdata_abs_byte,
 output wire main_invalid,sub_invalid,subdata_invalid,
 output wire main_ack,sub_ack,subdata_ack,
 output wire[63:0]main_raw_burst,sub_raw_burst,subdata_raw_burst,
 output wire[1:0]main_word_lane,sub_word_lane,subdata_lane,
 output wire sdram_req,output wire[26:0]sdram_byte_addr_aligned,
 input wire sdram_ack,input wire[63:0]sdram_raw_burst,
 output wire busy,output wire[1:0]owner_debug
);
wire main_valid_addr=(main_word_addr[23:20]==0);
wire sub_valid_addr=(sub_word_addr[23:18]==0);
wire data_valid_addr=(subdata_abs_byte>=27'h0140000)&&
 (subdata_abs_byte<27'h2140000)&&!subdata_abs_byte[0];
assign main_invalid=gp2_active&&rom_loaded&&main_req&&!main_valid_addr;
assign sub_invalid=gp2_active&&rom_loaded&&sub_req&&!sub_valid_addr;
assign subdata_invalid=gp2_active&&rom_loaded&&subdata_req&&!data_valid_addr;
wire m_raw_ok=gp2_active&&rom_loaded&&main_req&&main_valid_addr;
wire m_ok=m_raw_ok&&!side_main;
wire s_raw_ok=gp2_active&&rom_loaded&&sub_req&&sub_valid_addr;
wire s_ok=s_raw_ok&&!side_sub;
wire d_ok=gp2_active&&rom_loaded&&subdata_req&&data_valid_addr;
wire[26:0]m_abs={7'd0,main_word_addr[19:1],1'b0};
wire[26:0]s_abs=27'h0100000+{9'd0,sub_word_addr[17:1],1'b0};
wire[26:0]d_abs=subdata_abs_byte;
reg pending=0,answered=0;
reg[1:0]owner=0,last_owner=2;
reg[26:0]accepted_byte=0;
reg[63:0]saved_data=0;
// U1863 exact 64bit burst lookaside: independent cache tags/data per owner.
// Two MAIN lines and one each SUB/SUBDATA; no alias or speculative ACK.
// Keeps four 16bit original MAME words after a physical ROM9 burst.
reg [2:0]cache_valid=3'b000;
reg [26:3]cache_tag0=0,cache_tag1=0,cache_tag2=0;
reg [63:0]cache_data0=0,cache_data1=0,cache_data2=0;
reg[15:0]physical_reads=0,cache_hits=0;
// M385: MAIN CPU needs two 64-bit code lines for the original MAME
// 0x8516..0x851E watchdog DBRA loop. A single line thrashes each iteration.
// Preserve one independent original line each for SUB and banked SUBDATA.
reg main_second_valid=0;
reg [26:3]main_second_tag=0;
reg [63:0]main_second_data=0;
reg main_mru_second=0,main_fill_second=0;
// GP2 SUB 1AA6 MOVE.L D1,(A0)+ and 1AA8 DBRA D0 straddle
// adjacent 8-byte lines; preserve both to avoid two physical ROM reads
// on every original program clear-loop iteration. Source-only experiment.
reg sub_second_valid=0;
reg [26:3]sub_second_tag=0;
reg [63:0]sub_second_data=0;
reg sub_mru_second=0,sub_fill_second=0;
// GP2-135 SUB program code executes 1D18..1D4F across up to eight
// distinct 8-byte lines. M436 64line cache also contains larger code loops.
// Source-only 16x64bit SUB-ONLY ROM9: index bit6 also, preventing
// repeatedly observed original-ROM 0x1CDC <-> 0x1D18 tag eviction.
// Legacy sub8_* signal names retained for regression test hierarchy.
wire sub8_valid;
// GP2-151 private; reuse same correct SUB8 tag/index/accepted-request fill
// for independent MAIN CPU ROM, to measure actual dual-68000 ROM9 contention.
// M436: original program ROM MAIN and SUB caches now independent
// 64x64bit direct-mapped per CPU, SUBDATA remains 1. Real MAME recorded
// 88.7m ROM read events; predicted 68% fewer physical program ROM misses.
// No fake CPU ACK; all misses still require authentic SDRAM PHY reply.

wire main8_valid;
// Pack tag and data together: identical read/write address and timing.
(* ramstyle = "M10K, no_rw_check" *) reg [73:0] main8_line[0:127];

// Pack tag and data together: identical read/write address and timing.
(* ramstyle = "M10K, no_rw_check" *) reg [71:0] sub8_line[0:127];
// Declare owner and address ahead of the cache comparators (Icarus).
reg[1:0]chosen_owner;
wire[26:0]chosen_abs=chosen_owner==0?m_abs:chosen_owner==1?s_abs:d_abs;
wire main_hit0=cache_valid[0] && cache_tag0==chosen_abs[26:3];
wire main_hit1=main_second_valid && main_second_tag==chosen_abs[26:3];
wire sub_hit0=cache_valid[1] && cache_tag1==chosen_abs[26:3];
wire[6:0] main8_index=m_abs[9:3];
 reg[6:0] main8_read_idx;
 reg[9:0] main8_read_tag;
 reg[63:0] main8_read_data;
 always @(posedge clk) begin
  main8_read_idx<=main8_index;
  {main8_read_tag,main8_read_data}<=main8_line[main8_index];
 end
wire main8_hit=main8_valid && (main8_read_tag==m_abs[19:10]);
wire sub_hit1=sub_second_valid && sub_second_tag==chosen_abs[26:3];
wire[6:0] sub8_index=s_abs[9:3];
 reg[6:0] sub8_read_idx;
 reg[7:0] sub8_read_tag;
 reg[63:0] sub8_read_data;
 always @(posedge clk) begin
  sub8_read_idx<=sub8_index;
  {sub8_read_tag,sub8_read_data}<=sub8_line[sub8_index];
 end
wire sub8_hit=sub8_valid && (sub8_read_tag==s_abs[17:10]);
wire cached_line_hit=(chosen_owner==0) ? main8_hit :
 (chosen_owner==1) ? sub8_hit :
 (cache_valid[2] && cache_tag2==chosen_abs[26:3]);
wire[63:0]cached_line_data=chosen_owner==0 ?
 main8_read_data :
 (chosen_owner==1) ? sub8_read_data:cache_data2;
reg[1:0]saved_lane=0;
always @*begin
 // Round robin: each banked subdata ROM request survives infinite main ROM
 // traffic; BAD_MAIN_PRIORITY mutation simulates starvation.
 chosen_owner=0;
 if(BAD_MAIN_PRIORITY&&m_ok)chosen_owner=0;
 else case(last_owner)
  0:chosen_owner=s_ok?1:d_ok?2:0;
  1:chosen_owner=d_ok?2:m_ok?0:1;
  default:chosen_owner=m_ok?0:s_ok?1:2;
 endcase
end

reg side_main=0,side_sub=0;
reg[26:0] side_m_addr=0,side_s_addr=0;

wire side_m_ack=side_main&&m_raw_ok&&m_abs==side_m_addr;
wire side_s_ack=side_sub&&s_raw_ok&&s_abs==side_s_addr;
wire side_m_hit=main8_read_idx==main8_index&&main8_hit;
wire side_s_hit=sub8_read_idx==sub8_index&&sub8_hit;
always @(posedge clk)begin
 if(reset||!gp2_active||!rom_loaded)begin side_main<=0;side_sub<=0;end
 else begin
  if(side_main)begin if(!side_m_ack)side_main<=0;end
  else if(pending&&owner!=0&&m_raw_ok&&side_m_hit)begin
   side_main<=1;side_m_addr<=m_abs;
  end
  if(side_sub)begin if(!side_s_ack)side_sub<=0;end
  else if(pending&&owner!=1&&s_raw_ok&&side_s_hit)begin
   side_sub<=1;side_s_addr<=s_abs;
  end
 end
end
wire owner_cycle_valid=owner==0 ? (m_ok&&m_abs==accepted_byte):
 owner==1 ? (s_ok&&s_abs==accepted_byte):
             (d_ok&&d_abs==accepted_byte);
assign sdram_req=pending&&!answered;
assign sdram_byte_addr_aligned={accepted_byte[26:3],3'b000};
assign main_ack=side_m_ack||(pending&&answered&&owner==0&&owner_cycle_valid);
assign sub_ack=side_s_ack||(pending&&answered&&owner==1&&owner_cycle_valid);
assign subdata_ack=pending&&answered&&owner==2&&owner_cycle_valid;
assign main_raw_burst=side_m_ack?main8_read_data:main_ack?saved_data:64'd0;
assign sub_raw_burst=side_s_ack?sub8_read_data:sub_ack?saved_data:64'd0;
assign subdata_raw_burst=subdata_ack?saved_data:64'd0;
assign main_word_lane=side_m_ack?side_m_addr[2:1]:main_ack?saved_lane:2'd0;
assign sub_word_lane=side_s_ack?side_s_addr[2:1]:sub_ack?saved_lane:2'd0;
assign subdata_lane=subdata_ack?saved_lane:2'd0;
assign busy=pending||side_main||side_sub;
assign owner_debug=owner;
// Only main bytes 0..0xfffff and sub bytes 0x100000..0x13ffff
// may fill. The upper tag bits are therefore constant per cache.
// Valid groups clear immediately on reset; the 128-entry payload is unchanged.
wire cache_clear=reset||!gp2_active||!rom_loaded;
wire physical_fill=!cache_clear&&pending&&!answered&&sdram_ack&&owner_cycle_valid;
gp2_rom_valid_groups_p004 main_valid_map(.clk(clk),.clear(cache_clear),.lookup_ix(main8_index),
 .fill_ix(accepted_byte[9:3]),.fill(physical_fill&&owner==0),.valid(main8_valid));
gp2_rom_valid_groups_p004 sub_valid_map(.clk(clk),.clear(cache_clear),.lookup_ix(sub8_index),
 .fill_ix(accepted_byte[9:3]),.fill(physical_fill&&owner==1),.valid(sub8_valid));
always @(posedge clk) if(!reset&&gp2_active&&rom_loaded&&pending&&!answered&&sdram_ack&&owner_cycle_valid&&owner==0)begin
 main8_line[accepted_byte[9:3]]<={accepted_byte[19:10],sdram_raw_burst};
end
always @(posedge clk) if(!reset&&gp2_active&&rom_loaded&&pending&&!answered&&sdram_ack&&owner_cycle_valid&&owner==1)begin
 sub8_line[accepted_byte[9:3]]<={accepted_byte[17:10],sdram_raw_burst};
end
always @(posedge clk)begin
 if(reset||!gp2_active||!rom_loaded)begin
  pending<=0;answered<=0;owner<=0;last_owner<=2;
  accepted_byte<=0;saved_data<=0;saved_lane<=0;
  cache_valid<=0;cache_tag0<=0;cache_tag1<=0;cache_tag2<=0;
  cache_data0<=0;cache_data1<=0;cache_data2<=0;
  main_second_valid<=0;main_second_tag<=0;main_second_data<=0;
  main_mru_second<=0;main_fill_second<=0;
  sub_second_valid<=0;sub_second_tag<=0;sub_second_data<=0;
  sub_mru_second<=0;sub_fill_second<=0;


  physical_reads<=0;cache_hits<=0;
 end else if(!pending)begin
  if((m_ok||s_ok||d_ok)&&
    ((chosen_owner==0 && main8_read_idx==main8_index) ||
     (chosen_owner==1 && sub8_read_idx==sub8_index) || chosen_owner==2))begin
   owner<=chosen_owner;
   accepted_byte<=chosen_abs;
   saved_lane<=chosen_abs[2:1];
   pending<=1;answered<=cached_line_hit;
   if(chosen_owner==0)begin
    if(cached_line_hit)main_mru_second<=main_hit1;
    else main_fill_second<=!cache_valid[0] ? 1'b0 :
      !main_second_valid ? 1'b1 : !main_mru_second;
   end
   // SUB8 direct-mapped uses original address low line bits; no
   // per-hit write or replacement state. MAIN MRU logic unchanged.
    if(cached_line_hit)begin
     saved_data<=cached_line_data;
     if(cache_hits!=16'hffff)cache_hits<=cache_hits+1'b1;
    end else if(physical_reads!=16'hffff)
     physical_reads<=physical_reads+1'b1;
  end
 end else if(!answered)begin
  if(sdram_ack)begin
   if(owner_cycle_valid)begin
    saved_data<=sdram_raw_burst;
    answered<=1;
    case(owner)
     0:begin
       // Fill only the accepted MAIN address. Deliberately ignore any
       // competing sub/subdata request changing while ROM9 ACK completes.
       // P004 validity write is shared with physical tag/data fill.

      end
     1:begin
       // CRITICAL: fill address must be *accepted* CPU address,
       // never combinational chosen_abs after a competing client
       // changes while SDRAM response is in flight.
       // P004 validity write is shared with physical tag/data fill.

      end
     2:begin cache_valid[2]<=1;cache_tag2<=accepted_byte[26:3];cache_data2<=sdram_raw_burst;end
    endcase
   end else begin
    // Aborted address change is drained and can NEVER report an old ACK.
    last_owner<=owner;pending<=0;answered<=0;
   end
  end
 end else if(!owner_cycle_valid)begin
  last_owner<=owner;pending<=0;answered<=0;
 end
end
endmodule

// Exact async valid lookup, independent read view for fill read-modify-write.
module gp2_rom_valid_groups_p004(input wire clk,clear,input wire [6:0] lookup_ix,fill_ix,
 input wire fill,output wire valid);
 reg [7:0] groups=0;
 wire [15:0] lookup_q,fill_q;
 wire [2:0] lg=lookup_ix[6:4],fg=fill_ix[6:4];
 wire [15:0] old_word=groups[fg]?fill_q:16'd0;
 wire [15:0] new_word=old_word|(16'd1<<fill_ix[3:0]);
 assign valid=groups[lg]&&lookup_q[lookup_ix[3:0]];
 gp2_p011_valid_mlab #(.WIDTH(16),.VIEWS(2)) cache_valid_ram(
 .clk(clk),.clear(clear),.we(fill),.wa({2'b0,fg}),.wd(new_word),
 .ra({2'b0,fg,2'b0,lg}),.rd({fill_q,lookup_q}));
 always @(posedge clk)begin
  if(clear)groups<=0;
  else if(fill)begin
   groups[fg]<=1;

  end
 end
endmodule

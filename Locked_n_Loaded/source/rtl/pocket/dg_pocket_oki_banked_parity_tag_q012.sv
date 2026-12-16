// Two-bank Dragon Gun OKI1/2 scheduled read path. Both bank table entries
// and both banks' initial sample bytes are prepared before a start command.
// Prefetch both banks for every active voice so a CT1/CT2 bank transition
// can take effect at the very next sample tick. One outstanding ROM byte.
module dg_pocket_oki_banked_shared_tag_p005(
 input wire clk,reset,quiesce,pause,sample_enable,output wire pause_ready,input wire bank,
 input wire command_valid,input wire [7:0] command,output wire command_ready,
 output wire [7:0] status,output wire signed [15:0] pcm,output wire pcm_valid,output wire [3:0] busy,
 output reg mem_req,output reg [18:0] mem_addr,
 input wire mem_done,mem_fault,input wire [7:0] mem_data,
 output reg fault,output reg [31:0] deadline_misses
);
 wire [19:0] table_addr,voice_addr[0:3];
 // Only the low 18 bits of each 24-bit ROM pointer reach the chip.
 reg [35:0] tables[0:1];
 wire [35:0] selected_table=tables[bank];
 wire [47:0] expanded_table={6'b0,selected_table[35:18],6'b0,selected_table[17:0]};
 reg [7:0] seeds[0:1][0:1];
 reg cmd_pending;
 reg [4:0] prep_count;
 reg [3:0] cache_valid[0:1];
 // Q012: every active address either matches the cached address or is one byte ahead.
 // All sample ticks are gated by the current bank's hit and every decoded low
 // nibble increments the byte address by exactly one. Both cache banks are
 // seeded at each accepted launch BEFORE the voice becomes busy, so arbitrary
 // nonlinear launch addresses cannot alias. Inactive voices do not use the hit.
 // Preserve the FULL outstanding-address comparison on every ROM response,
 // including delayed responses racing with a new voice launch or a bank change.
 reg cache_parity[0:3];
 reg [7:0] cache_data[0:1][0:3];
 wire [3:0] hit[0:1];
 wire all_ready=(&(hit[bank]|~busy));
 assign pause_ready=pause&&(&(hit[0]|~busy))&&(&(hit[1]|~busy))&&(!cmd_pending||prep_count==16)&&!mem_req&&!fault;
 assign command_ready=!pause&&!quiesce&&!fault&&(!cmd_pending||prep_count==16);
 wire fire=command_valid&&command_ready;
 genvar b,i;
 generate
 for(b=0;b<2;b=b+1)begin:bank_hit
  for(i=0;i<4;i=i+1)begin:voice_hit
   assign hit[b][i]=cache_valid[b][i]&&cache_parity[i]==voice_addr[i][0];
  end
 end
 endgenerate
 deco32_oki_banked chip(.clk(clk),.reset(reset),.sample_enable(sample_enable&&!pause&&!quiesce&&all_ready&&!fault),
 .command_write(fire),.command(command),.bank({1'b0,bank}),.table_addr(table_addr),.table_data(expanded_table),
 .addr0(voice_addr[0]),.addr1(voice_addr[1]),.addr2(voice_addr[2]),.addr3(voice_addr[3]),
 .data0(cache_data[bank][0]),.data1(cache_data[bank][1]),.data2(cache_data[bank][2]),.data3(cache_data[bank][3]),
 .status(status),.pcm(pcm),.pcm_valid(pcm_valid),.busy(busy));
 reg found,chosen_prep,owner_prep;
 reg chosen_bank;
 // Only consumed on non-prep return, where chosen_addr[18] was chosen_bank.
 wire owner_bank=mem_addr[18];
 reg [1:0] chosen_voice,owner_voice;
 reg [18:0] chosen_addr;
 wire [2:0] table_offset=prep_count<6?prep_count[2:0]:prep_count[2:0]-3'd6;
 wire table_bank=prep_count>=6;
 always @*begin
  found=0;chosen_prep=0;chosen_bank=0;chosen_voice=0;chosen_addr=0;
  // Current bank first, then alternate bank; static vectors instead of indexed scan.
  // Each voice address selection occurs once.
  if(|(busy & ~hit[bank])) begin
   found=1;chosen_bank=bank;
  end else if(|(busy & ~hit[!bank])) begin
   found=1;chosen_bank=!bank;
  end
  if(found) begin
   casez(busy & ~hit[chosen_bank])
    4'b???1:chosen_voice=0;
    4'b??10:chosen_voice=1;
    4'b?100:chosen_voice=2;
    default:chosen_voice=3;
   endcase
   chosen_addr={chosen_bank,voice_addr[chosen_voice][17:0]};
  end
  if(!found&&cmd_pending&&prep_count<16)begin
   found=1;chosen_prep=1;
   if(prep_count<12)chosen_addr={prep_count>=6,{table_addr[17:3],table_offset}};
   else chosen_addr={prep_count[0],tables[prep_count[1]][35:18]};
  end
 end
 always @(posedge clk)begin
  if(reset)begin
   cmd_pending<=0;prep_count<=0;tables[0]<=0;tables[1]<=0;mem_req<=0;mem_addr<=0;owner_prep<=0;owner_voice<=0;fault<=0;deadline_misses<=0;
   for(integer b=0;b<2;b=b+1)begin
    cache_valid[b]<=0;
    for(integer i=0;i<4;i=i+1)begin if(b==0)cache_parity[i]<=0;cache_data[b][i]<=0;end
    seeds[b][0]<=0;seeds[b][1]<=0;
   end
  end else begin
   if(sample_enable&&!pause&&!quiesce&&!all_ready)begin fault<=1;deadline_misses<=deadline_misses+1'b1;end
   if(mem_req)begin
    if(mem_done)begin
     mem_req<=0;
     if(mem_fault)fault<=1;
     else if(owner_prep)begin
      if(prep_count<12)begin
       case(table_offset)
        3'd0: tables[table_bank][35:34]<=mem_data[1:0];
        3'd1: tables[table_bank][33:26]<=mem_data;
        3'd2: tables[table_bank][25:18]<=mem_data;
        3'd3: tables[table_bank][17:16]<=mem_data[1:0];
        3'd4: tables[table_bank][15:8]<=mem_data;
        3'd5: tables[table_bank][7:0]<=mem_data;
        default: ;
       endcase
      end
      else seeds[prep_count[1]][prep_count[0]]<=mem_data;
      prep_count<=prep_count+1'b1;
     end else if(busy[owner_voice]&&voice_addr[owner_voice][17:0]==mem_addr[17:0])begin
      cache_valid[owner_bank][owner_voice]<=1;cache_parity[owner_voice]<=mem_addr[0];
      if(cache_parity[owner_voice]!=mem_addr[0]) cache_valid[!owner_bank][owner_voice]<=0;cache_data[owner_bank][owner_voice]<=mem_data;
     end
    end
   end else if(found&&!fault&&!quiesce)begin
    mem_req<=1;mem_addr<=chosen_addr;owner_prep<=chosen_prep;owner_voice<=chosen_voice;
   end
   if(fire)begin
    if(cmd_pending)begin
     cmd_pending<=0;prep_count<=0;
     for(integer b=0;b<2;b=b+1)for(integer i=0;i<4;i=i+1)if(command[4+i]&&!busy[i])begin
      cache_valid[b][i]<=1;if(b==0)cache_parity[i]<=tables[bank][18];cache_data[b][i]<=seeds[bank][b];
     end
    end else if(command[7])begin cmd_pending<=1;prep_count<=0;tables[0]<=0;tables[1]<=0;end
   end
  end
 end
endmodule

// L001: owner-tested LNL014/LNL015 B01 US-conversion four-bank scheduler.
// Exact module body from MiSTer release source, renamed only for the Pocket fork.
module dg_l001_oki2_fourbank(
 input wire clk,reset,quiesce,pause,sample_enable,output wire pause_ready,input wire [1:0] bank,
 input wire command_valid,input wire [7:0] command,output wire command_ready,
 output wire [7:0] status,output wire signed [15:0] pcm,output wire pcm_valid,output wire [3:0] busy,
 output reg mem_req,output reg [19:0] mem_addr,
 input wire mem_done,mem_fault,input wire [7:0] mem_data,
 output reg fault,output reg [31:0] deadline_misses
);
 wire [19:0] table_addr,voice_addr[0:3];
 reg [35:0] tables[0:3];
 wire [35:0] selected_table=tables[bank];
 wire [47:0] expanded_table={6'b0,selected_table[35:18],6'b0,selected_table[17:0]};
 reg [7:0] seeds[0:3][0:3];
 reg cmd_pending;
 // 24 table bytes then 16 seed bytes.
 reg [5:0] prep_count;
 reg [3:0] cache_valid[0:3];
 reg [17:0] cache_addr[0:3][0:3];
 reg [7:0] cache_data[0:3][0:3];
 wire [3:0] hit[0:3];
 wire all_ready=(&(hit[bank]|~busy));
 assign pause_ready=pause&&(&(hit[0]|~busy))&&(&(hit[1]|~busy))&&(&(hit[2]|~busy))&&(&(hit[3]|~busy))&&(!cmd_pending||prep_count==40)&&!mem_req&&!fault;
 assign command_ready=!pause&&!quiesce&&!fault&&(!cmd_pending||prep_count==40);
 wire fire=command_valid&&command_ready;
 genvar b,i;
 generate
 for(b=0;b<4;b=b+1)begin:bank_hit
  for(i=0;i<4;i=i+1)begin:voice_hit
   assign hit[b][i]=cache_valid[b][i]&&cache_addr[b][i]==voice_addr[i][17:0];
  end
 end
 endgenerate
 deco32_oki_banked chip(.clk(clk),.reset(reset),.sample_enable(sample_enable&&!pause&&!quiesce&&all_ready&&!fault),
 .command_write(fire),.command(command),.bank(bank),.table_addr(table_addr),.table_data(expanded_table),
 .addr0(voice_addr[0]),.addr1(voice_addr[1]),.addr2(voice_addr[2]),.addr3(voice_addr[3]),
 .data0(cache_data[bank][0]),.data1(cache_data[bank][1]),.data2(cache_data[bank][2]),.data3(cache_data[bank][3]),
 .status(status),.pcm(pcm),.pcm_valid(pcm_valid),.busy(busy));
 reg found,chosen_prep,owner_prep;
 reg [1:0] chosen_bank,owner_bank,chosen_voice,owner_voice;
 reg [19:0] chosen_addr;
 // Separate counters are explicit modulo-6 table phase; no synthesized divider.
 reg [1:0] table_bank;
 reg [2:0] table_offset;
 wire [3:0] seed_index=prep_count[3:0]-4'd8;
 // 24..39 -> 0..15. Upper pair chooses start address, low pair the ROM bank.
 wire [1:0] seed_start_bank=seed_index[3:2],seed_read_bank=seed_index[1:0];
 always @*begin
  found=0;chosen_prep=0;chosen_bank=0;chosen_voice=0;chosen_addr=0;
  for(integer n=0;n<4;n=n+1)for(integer i=0;i<4;i=i+1)
   if(!found&&busy[i]&&!hit[bank+n[1:0]][i])begin
    found=1;chosen_bank=bank+n[1:0];chosen_voice=i;chosen_addr={chosen_bank,voice_addr[i][17:0]};
   end
  if(!found&&cmd_pending&&prep_count<40)begin
   found=1;chosen_prep=1;
   if(prep_count<24)chosen_addr={table_bank,{table_addr[17:3],table_offset}};
   else chosen_addr={seed_read_bank,tables[seed_start_bank][35:18]};
  end
 end
 always @(posedge clk)begin
  if(reset)begin
   cmd_pending<=0;prep_count<=0;table_bank<=0;table_offset<=0;
   mem_req<=0;mem_addr<=0;owner_prep<=0;owner_bank<=0;owner_voice<=0;fault<=0;deadline_misses<=0;
   for(integer b=0;b<4;b=b+1)begin
    tables[b]<=0;cache_valid[b]<=0;
    for(integer i=0;i<4;i=i+1)begin cache_addr[b][i]<=0;cache_data[b][i]<=0;seeds[b][i]<=0;end
   end
  end else begin
   if(sample_enable&&!pause&&!quiesce&&!all_ready)begin fault<=1;deadline_misses<=deadline_misses+1'b1;end
   if(mem_req)begin
    if(mem_done)begin
     mem_req<=0;
     if(mem_fault)fault<=1;
     else if(owner_prep)begin
      if(prep_count<24)begin
       case(table_offset)
        3'd0: tables[table_bank][35:34]<=mem_data[1:0];
        3'd1: tables[table_bank][33:26]<=mem_data;
        3'd2: tables[table_bank][25:18]<=mem_data;
        3'd3: tables[table_bank][17:16]<=mem_data[1:0];
        3'd4: tables[table_bank][15:8]<=mem_data;
        3'd5: tables[table_bank][7:0]<=mem_data;
        default: ;
       endcase
       if(table_offset==5)begin table_bank<=table_bank+1'b1;table_offset<=0;end
       else table_offset<=table_offset+1'b1;
      end
      else seeds[seed_start_bank][seed_read_bank]<=mem_data;
      prep_count<=prep_count+1'b1;
     end else if(busy[owner_voice]&&voice_addr[owner_voice][17:0]==mem_addr[17:0])begin
      cache_valid[owner_bank][owner_voice]<=1;cache_addr[owner_bank][owner_voice]<=mem_addr[17:0];cache_data[owner_bank][owner_voice]<=mem_data;
     end
    end
   end else if(found&&!fault&&!quiesce)begin
    mem_req<=1;mem_addr<=chosen_addr;owner_prep<=chosen_prep;owner_bank<=chosen_bank;owner_voice<=chosen_voice;
   end
   if(fire)begin
    if(cmd_pending)begin
     cmd_pending<=0;prep_count<=0;
     for(integer b=0;b<4;b=b+1)for(integer i=0;i<4;i=i+1)if(command[4+i]&&!busy[i])begin
      cache_valid[b][i]<=1;cache_addr[b][i]<=tables[bank][35:18];cache_data[b][i]<=seeds[bank][b];
     end
    end else if(command[7])begin
     cmd_pending<=1;prep_count<=0;table_bank<=0;table_offset<=0;
     for(integer b=0;b<4;b=b+1)tables[b]<=0;
    end
   end
  end
 end
endmodule

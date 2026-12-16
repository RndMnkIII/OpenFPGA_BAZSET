// Scheduled, immutable OKI3 sample ROM access. A command write is a
// ready/valid transaction; the caller must stall the CPU until accepted.
// Prefetch six table bytes and the initial ADPCM byte before accepting
// the second start command. Current voice bytes have priority.
// The original sample cadence never stretches: a late byte is a sticky
// fault, not a silently repeated sample. Coordinated reset drains backend.
module deco32_oki3_scheduled_drain_pause(
 input wire clk,reset,quiesce,pause,sample_enable,output wire pause_ready,input wire japan,
 input wire command_valid,input wire [7:0] command,output wire command_ready,
 output wire [7:0] status,output wire signed [15:0] pcm,output wire pcm_valid,output wire [3:0] busy,
 output reg mem_req,output reg [18:0] mem_addr,
 input wire mem_done,mem_fault,input wire [7:0] mem_data,
 output reg fault,output reg [31:0] deadline_misses
);
 wire [18:0] table_addr,voice_addr[0:3];
 reg [35:0] table_data;
 wire [47:0] expanded_table={6'b0,table_data[35:18],6'b0,table_data[17:0]};
 reg cmd_pending,seed_valid;
 reg [2:0] table_count,owner;
 reg [7:0] seed_data;
 wire [18:0] seed_addr={!japan,table_data[35:18]};
 reg [3:0] cache_valid;
 // Q012: retain region-bank bit, but a live byte only ever advances +1 before refill.
 // Launch writes seed tag before playing asserts; idle tags are never required.
 // The outstanding return still compares full address, including bank, to avoid
 // accepting stale data after a start, stop or live Japan region transition.
 reg [1:0] cache_tag[0:3];
 reg [7:0] cache_data[0:3];
 wire [3:0] hit;
 wire all_ready=(&(hit|~busy));
 assign pause_ready=pause&&all_ready&&(!cmd_pending||seed_valid)&&!mem_req&&!fault;
 assign command_ready=!pause&&!quiesce&&!fault&&(!cmd_pending||seed_valid);
 wire fire=command_valid&&command_ready;
 genvar i;
 generate
 for(i=0;i<4;i=i+1)begin:g
  assign hit[i]=cache_valid[i]&&cache_tag[i]=={voice_addr[i][18],voice_addr[i][0]};
 end
 endgenerate
 deco32_oki3 chip(.clk(clk),.reset(reset),.sample_enable(sample_enable&&!pause&&!quiesce&&all_ready&&!fault),
 .command_write(fire),.command(command),.japan(japan),.table_addr(table_addr),.table_data(expanded_table),
 .addr0(voice_addr[0]),.addr1(voice_addr[1]),.addr2(voice_addr[2]),.addr3(voice_addr[3]),
 .data0(cache_data[0]),.data1(cache_data[1]),.data2(cache_data[2]),.data3(cache_data[3]),
 .status(status),.pcm(pcm),.pcm_valid(pcm_valid),.busy(busy));
 reg found;reg [2:0] chosen;reg [18:0] chosen_addr;
 always @*begin
  found=0;chosen=0;chosen_addr=0;
  // Static priority picks the same first missing voice, with one address mux.
  if(|(busy&~hit))begin
   found=1;
   casez(busy&~hit)
    4'b???1: chosen=0;
    4'b??10: chosen=1;
    4'b?100: chosen=2;
    default: chosen=3;
   endcase
   chosen_addr=voice_addr[chosen[1:0]];
  end
  if(!found&&cmd_pending&&!seed_valid)begin
   found=1;
   if(table_count<6)begin chosen=4;chosen_addr={table_addr[18:3],table_count};end
   else begin chosen=5;chosen_addr=seed_addr;end
  end
 end
 always @(posedge clk)begin
  if(reset)begin
   cmd_pending<=0;seed_valid<=0;table_count<=0;table_data<=0;seed_data<=0;cache_valid<=0;
   mem_req<=0;mem_addr<=0;owner<=0;fault<=0;deadline_misses<=0;
   for(integer i=0;i<4;i=i+1)begin cache_tag[i]<=0;cache_data[i]<=0;end
  end else begin
   if(sample_enable&&!pause&&!quiesce&&!all_ready)begin fault<=1;deadline_misses<=deadline_misses+1'b1;end
   if(mem_req)begin
    if(mem_done)begin
     mem_req<=0;
     if(mem_fault)fault<=1;
     else if(owner<4)begin
      if(busy[owner]&&voice_addr[owner]==mem_addr)begin
       cache_valid[owner]<=1;cache_tag[owner]<={mem_addr[18],mem_addr[0]};cache_data[owner]<=mem_data;
      end
     end else if(owner==4)begin
      case(table_count)
        3'd0: table_data[35:34]<=mem_data[1:0];
        3'd1: table_data[33:26]<=mem_data;
        3'd2: table_data[25:18]<=mem_data;
        3'd3: table_data[17:16]<=mem_data[1:0];
        3'd4: table_data[15:8]<=mem_data;
        3'd5: table_data[7:0]<=mem_data;
        default: ;
       endcase
       table_count<=table_count+1'b1;
     end else begin seed_data<=mem_data;seed_valid<=1;end
    end
   end else if(found&&!fault&&!quiesce)begin mem_req<=1;owner<=chosen;mem_addr<=chosen_addr;end
   if(fire)begin
    if(cmd_pending)begin
     cmd_pending<=0;seed_valid<=0;
     for(integer i=0;i<4;i=i+1)if(command[4+i]&&!busy[i])begin
      cache_valid[i]<=1;cache_tag[i]<={seed_addr[18],seed_addr[0]};cache_data[i]<=seed_data;
     end
    end else if(command[7])begin cmd_pending<=1;seed_valid<=0;table_count<=0;table_data<=0;end
   end
  end
 end
endmodule


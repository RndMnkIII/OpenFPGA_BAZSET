// Provisional 32 MiB unified memory fabric, all addresses below in bytes
// except DVI and backend word addresses as documented. One burst in flight.
// Four runtime clients round robin, bounded urgent graphics preference.
// Upload exclusively owns bus once existing runtime burst drains.
module deco32_memory_fabric_v3 #(parameter integer FAST_UPLOAD=0,OKI2_EXTRA=0)(
 input wire clk,reset,upload_mode,gfx_urgent,
 input wire arm_req,arm_ram,arm_write,input wire [20:0] arm_addr,
 input wire [31:0] arm_wdata,input wire [3:0] arm_mask,
 output wire arm_done,arm_fault,output wire [31:0] arm_data,output wire [63:0] arm_line,
 input wire dvi_req,dvi_write,input wire [21:0] dvi_addr,
 input wire [31:0] dvi_wdata,input wire [3:0] dvi_mask,
 output wire dvi_done,dvi_fault,output wire [31:0] dvi_data,
 input wire gfx_req,input wire [23:0] gfx_addr,input wire [2:0] gfx_words,
 output wire gfx_done,gfx_fault,output wire [63:0] gfx_data,
 input wire audio_req,input wire [1:0] audio_region,input wire [18:0] audio_addr,
 output wire audio_done,audio_fault,output wire [7:0] audio_data,
 input wire upload_req,input wire [23:0] upload_addr,input wire [15:0] upload_word,
 input wire [2:0] upload_words,input wire [63:0] upload_wdata,
 output wire upload_done,upload_fault,
 output reg mem_req,mem_write,output reg [23:0] mem_addr,
 output reg [2:0] mem_words,output reg [63:0] mem_wdata,output reg [7:0] mem_mask,
 input wire mem_done,mem_fault,input wire [63:0] mem_data,
 output wire idle
);
 reg [2:0] owner,chosen;
 reg [1:0] rr;
 reg [2:0] urgent_streak;
 reg owner_urgent,chosen_urgent;
 reg found,error_reply,byte_lane,chosen_error,chosen_write;
 reg [23:0] chosen_addr;
 reg [2:0] chosen_words;
 reg [63:0] chosen_wdata;
 reg [7:0] chosen_mask;
 wire [3:0] requests={audio_req,gfx_req,dvi_req,arm_req};
 reg [8:0] audio_base;
 always @* case(audio_region)
  0:audio_base=9'h022;
  1:audio_base=9'h023;
  2:audio_base=9'h02b;
  3:audio_base=9'h033;
 endcase
 wire [8:0] audio_upper=audio_base+{6'b0,audio_addr[18:16]};
 wire [23:0] dvi_word_addr=24'h900000+{1'b0,dvi_addr,1'b0};
 wire [23:0] audio_word_addr={audio_upper,audio_addr[15:1]};


 // Six immutable aligned 64-bit lines: ARM ROM, DVI ROM, four audio regions.
 reg [5:0] line_valid;
 reg [17:0] arm_tag;
 reg [20:0] dvi_tag;
 reg [12:0] snd_tag;
 reg [15:0] sample_tag[0:2];
 reg [63:0] cache_data[0:15];
 // OKI2 only: full physical bank-inclusive tags, eight immutable 64-bit lines.
 reg [7:0] ok2_valid;
 reg [15:0] ok2_tag[0:7];

 wire [15:0] ok2_key=audio_word_addr[17:2];
 wire [2:0] ok2_index=ok2_key[2:0]^ok2_key[5:3];
 wire [15:0] ok2_fill_key=mem_addr[17:2];
 wire [2:0] ok2_fill_index=ok2_fill_key[2:0]^ok2_fill_key[5:3];
 reg [2:0] ok2_saved_index;
 wire ok2_hit=ok2_valid[ok2_index]&&ok2_tag[ok2_index]==ok2_key;
 always @(posedge clk)begin
  if(reset||upload_mode)ok2_valid<=0;
  else if(OKI2_EXTRA&&owner==3&&owner_slot==4&&owner_cacheable&&mem_req&&mem_done&&!mem_fault)begin
   ok2_valid[ok2_fill_index]<=1;
   ok2_tag[ok2_fill_index]<=ok2_fill_key;

  end
  if(idle&&found)ok2_saved_index<=ok2_index;
 end

 reg cache_reply,owner_cacheable,chosen_cacheable,chosen_cached;
 reg [2:0] owner_slot,chosen_slot;
 reg [1:0] owner_shift,chosen_shift;
 // Tag comparisons operate in parallel before arbitration selects a client.
 wire arm_hit=!arm_ram&&!arm_write&&!(|arm_addr[1:0])&&line_valid[0]&&(arm_tag==arm_addr[20:3]);
 wire dvi_hit=dvi_addr>=22'h40000&&dvi_addr<22'h340000&&!dvi_write&&line_valid[1]&&(dvi_tag==dvi_word_addr[22:2]);
 wire audio_hit=(audio_region==0)?(audio_addr<19'h10000&&line_valid[2]&&(snd_tag==audio_word_addr[14:2])):
                (audio_region==1)?(line_valid[3]&&(sample_tag[0]==audio_word_addr[17:2])):
                (audio_region==2)?(OKI2_EXTRA?ok2_hit:(line_valid[4]&&(sample_tag[1]==audio_word_addr[17:2]))):
                                  (line_valid[5]&&(sample_tag[2]==audio_word_addr[17:2]));

 // Cache line remains stable throughout cache_reply; no concurrent refill.
 wire [3:0] cache_read_addr=(OKI2_EXTRA&&chosen_slot==4)?{1'b1,ok2_index}:{1'b0,chosen_slot};
 reg [63:0] cache_read_data;
 always @(posedge clk) cache_read_data<=cache_data[cache_read_addr];
 wire [63:0] response_data=(cache_reply?cache_read_data:mem_data)>>(owner_shift*16);
 wire response_fault=error_reply||(mem_req&&mem_done&&mem_fault);
 wire complete=error_reply||cache_reply||(mem_req&&mem_done);
 assign idle=!mem_req&&!error_reply&&!cache_reply;
 assign arm_done=complete&&owner==0;assign arm_fault=arm_done&&response_fault;assign arm_data=response_fault?32'b0:response_data[31:0];
 assign arm_line=response_fault?64'b0:response_data;
 assign dvi_done=complete&&owner==1;assign dvi_fault=dvi_done&&response_fault;assign dvi_data=response_fault?32'b0:response_data[31:0];
 assign gfx_done=complete&&owner==2;assign gfx_fault=gfx_done&&response_fault;assign gfx_data=response_fault?64'b0:mem_data;
 assign audio_done=complete&&owner==3;assign audio_fault=audio_done&&response_fault;assign audio_data=response_fault?8'b0:byte_lane?response_data[15:8]:response_data[7:0];
 assign upload_done=complete&&owner==4;assign upload_fault=upload_done&&response_fault;
 always @*begin
  found=0;chosen=0;chosen_urgent=0;
  if(upload_mode)begin found=upload_req;chosen=4;end
  else begin
   if(gfx_req&&gfx_urgent&&urgent_streak<4)begin found=1;chosen=2;chosen_urgent=1;end
   else begin
    // First prioritize requests at or above rr, then wrap to low clients.
    // Fixed bit tests replace indexed 32-bit integer arithmetic.
    found=|requests;
    if(rr==0&&requests[0])chosen=0;
    else if(rr<=1&&requests[1])chosen=1;
    else if(rr<=2&&requests[2])chosen=2;
    else if(requests[3])chosen=3;
    else if(requests[0])chosen=0;
    else if(requests[1])chosen=1;
    else if(requests[2])chosen=2;
   end
  end
  chosen_cacheable=0;chosen_cached=0;chosen_slot=0;chosen_shift=0;chosen_error=0;chosen_write=0;chosen_addr=0;chosen_words=2;chosen_wdata=0;chosen_mask=8'h0f;
  case(chosen)
  0:begin
   chosen_addr={3'b0,arm_ram,arm_addr[20:1]};chosen_cached=arm_hit;
   chosen_error=|arm_addr[1:0]||(arm_ram&&arm_addr>=21'h20000)||(!arm_ram&&arm_write);
   chosen_cacheable=!arm_ram&&!arm_write;chosen_slot=0;chosen_write=arm_write;chosen_wdata={32'b0,arm_wdata};chosen_mask={4'b0,arm_mask};
  end
  1:begin
   chosen_addr=dvi_word_addr;chosen_cached=dvi_hit;
   chosen_error=dvi_addr>=22'h340000||(dvi_write&&dvi_addr>=22'h40000);
   chosen_cacheable=dvi_addr>=22'h40000&&!dvi_write;chosen_slot=1;chosen_write=dvi_write;chosen_wdata={32'b0,dvi_wdata};chosen_mask={4'b0,dvi_mask};
  end
  2:begin
   chosen_addr=24'h200000+{1'b0,gfx_addr[23:1]};
   chosen_words=gfx_words;chosen_mask=8'hff;
   chosen_error=(gfx_words!=2&&gfx_words!=4) || |gfx_addr[1:0]||
    (gfx_addr>=24'hd40000)||(gfx_words==4 && (gfx_addr[23:2]==22'h34ffff || &gfx_addr[9:2]));
  end
  3:begin
   chosen_addr=audio_word_addr;chosen_cached=audio_hit;
   chosen_cacheable=1;chosen_slot=2+{1'b0,audio_region};chosen_words=1;chosen_mask=8'h03;chosen_error=audio_region==0&&audio_addr>=19'h10000;
  end
  4:begin
   chosen_addr=upload_addr;chosen_words=FAST_UPLOAD?upload_words:3'd1;
   chosen_write=1;chosen_mask=FAST_UPLOAD&&upload_words==4?8'hff:8'h03;
   chosen_wdata=FAST_UPLOAD?upload_wdata:{48'b0,upload_word};
   chosen_error=FAST_UPLOAD&&((upload_words!=1&&upload_words!=4)||(upload_words==4 && upload_addr[8:0]>9'd508));
  end
  default:chosen_error=1;
  endcase
  if(chosen_cacheable&&!chosen_error)begin
   chosen_shift=chosen_addr[1:0];

   chosen_addr[1:0]=0;chosen_words=4;chosen_mask=8'hff;
  end
 end
 always @(posedge clk)begin
  if(reset)begin line_valid<=0;cache_reply<=0;owner_cacheable<=0;owner_slot<=0;owner_shift<=0;owner<=0;owner_urgent<=0;rr<=0;urgent_streak<=0;error_reply<=0;byte_lane<=0;mem_req<=0;mem_write<=0;mem_addr<=0;mem_words<=0;mem_wdata<=0;mem_mask<=0;end
  else if(complete)begin
   if(upload_mode)line_valid<=0;
   else if(owner_cacheable&&mem_req&&mem_done&&!response_fault)begin
    line_valid[owner_slot]<=1;case(owner_slot)
     0:arm_tag<=mem_addr[19:2];
     1:dvi_tag<=mem_addr[22:2];
     2:snd_tag<=mem_addr[14:2];
     3:sample_tag[0]<=mem_addr[17:2];
     4:sample_tag[1]<=mem_addr[17:2];
     5:sample_tag[2]<=mem_addr[17:2];
     default:;
    endcase
    cache_data[(OKI2_EXTRA&&owner_slot==4)?{1'b1,ok2_fill_index}:{1'b0,owner_slot}]<=mem_data;
   end
   mem_req<=0;error_reply<=0;cache_reply<=0;
   if(owner<4)begin
    if(owner_urgent)begin if(urgent_streak<4)urgent_streak<=urgent_streak+1'b1;end
    else begin urgent_streak<=0;rr<=owner[1:0]+1'b1;end
   end
  end else if(idle&&found)begin
   if(upload_mode)line_valid<=0;
   owner_cacheable<=chosen_cacheable;owner_slot<=chosen_slot;owner_shift<=chosen_shift;

   cache_reply<=chosen_cached;
   owner<=chosen;owner_urgent<=chosen_urgent;byte_lane<=audio_addr[0];error_reply<=chosen_error;
   mem_req<=!chosen_error&&!chosen_cached;mem_write<=chosen_write;mem_addr<=chosen_addr;mem_words<=chosen_words;mem_wdata<=chosen_wdata;mem_mask<=chosen_mask;
  end else if(upload_mode)line_valid<=0;
 end
endmodule




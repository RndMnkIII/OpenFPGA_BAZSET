// Native MAME 0.289 hiscore.dat regions, verified against native boot RAM.
// Original 128-byte EEPROM prefix is retained. KH07 extension is game-specific.
module kaneko_family_hiscore(
 input wire clk,reset,erase,input wire [2:0] game_id,input wire save_req,
 input wire download,upload,host_we,input wire [26:0] host_addr,
 input wire [15:0] host_data,output wire [15:0] host_q,
 output reg upload_req,output wire busy,output reg restored,saved,refused,
 output wire ram_req,output wire [14:0] ram_addr,
 output wire [7:0] ram_data,output wire ram_hi,ram_lo,
 input wire ram_grant,input wire [15:0] ram_q
);
 localparam WAIT=0,CHECK_ADDR=1,CHECK_DATA=2,VALID_ADDR=3,VALID_DATA=4,
  LOAD_ADDR=5,LOAD_WRITE=6,IDLE=7,SAVE_ADDR=8,SAVE_DATA=9,WAIT_UPLOAD=10,UPLOADING=11;
 reg [3:0] state=WAIT;reg [10:0] idx=0;reg [2:0] guard_idx=0;
 reg [15:0] poll=0;reg save_d=0;
 // Four 8-bit single-write/single-read RAM banks replace a 592-word
 // 3-port asynchronous-write/register inference that cost 8,249 Cyclone-V
 // ALMs. Independent payload/host copies preserve TWO simultaneous read
 // addresses. Both copies receive identical CPU-host + save writes.
 (* ramstyle="M10K, no_rw_check" *) reg [7:0] blob_payload_lo[0:591];
 (* ramstyle="M10K, no_rw_check" *) reg [7:0] blob_payload_hi[0:591];
 (* ramstyle="M10K, no_rw_check" *) reg [7:0] blob_host_lo[0:591];
 (* ramstyle="M10K, no_rw_check" *) reg [7:0] blob_host_hi[0:591];
 reg [15:0] payload_q,host_payload_q;
 reg [9:0] received=0;reg bad_file=0,loaded=0,valid_payload=0;
 reg [2:0] header_ok=0,blob_game=7;
 wire [10:0] length=game_id==0?11'd39:game_id==4?11'd1184:game_id==5?11'd148:11'd414;
 wire [9:0] words=(length+1'b1)>>1;
 wire [2:0] last_guard=game_id==5?3'd4:game_id==4?3'd3:3'd1;
 wire [26:0] header_addr=27'd128+({17'd0,words}<<1);
 function automatic [15:0] byte_address(input [10:0] n,input [2:0] mode);
  case(mode)
   0:byte_address=16'h6862+n;
   1:byte_address=16'h2df2+n;
   2,3:byte_address=16'h35fa+n;
   4:byte_address=n<416?16'h3b1c+n:16'h3cfc+(n-416);
   default:byte_address=n<92?16'h32e0+n:n<147?16'h634b+(n-92):16'h32f7;
  endcase
 endfunction
 function automatic [10:0] guard_offset(input [2:0] n,input [2:0] mode,input [10:0] count);
  if(mode==5)case(n)
   0:guard_offset=0;1:guard_offset=91;2:guard_offset=92;3:guard_offset=146;default:guard_offset=147;
  endcase
  else if(mode==4)case(n)
   0:guard_offset=0;1:guard_offset=415;2:guard_offset=416;default:guard_offset=1183;
  endcase
  else guard_offset=n==0?0:count-1'b1;
 endfunction
 function automatic [7:0] guard_value(input [2:0] n,input [2:0] mode);
  if(mode==0)guard_value=n==0?8'h00:8'h4b;
  else if(mode==5)case(n)
   0,1:guard_value=0;2:guard_value=8'h60;3:guard_value=8'h50;default:guard_value=8'h80;
  endcase
  else if(mode==4)case(n)
   0:guard_value=8'h59;1:guard_value=1;2:guard_value=8'h4d;default:guard_value=8'h2e;
  endcase
  else guard_value=n==0?8'h59:8'h80;
 endfunction
 wire checking=state==CHECK_ADDR||state==CHECK_DATA;
 wire validating=state==VALID_ADDR||state==VALID_DATA;
 wire [10:0] payload_index=validating?guard_offset(guard_idx,game_id,length):idx;
 wire [15:0] addr=byte_address(checking?guard_offset(guard_idx,game_id,length):idx,game_id);
 wire [7:0] read_byte=addr[0]?ram_q[7:0]:ram_q[15:8];
 wire [7:0] payload_byte=payload_index[0]?payload_q[15:8]:payload_q[7:0];
 wire [26:0] file_word=(host_addr-128)>>1;
wire [9:0] host_blob_index=
  (file_word<27'd592)?file_word[9:0]:10'd0;
wire [9:0] payload_blob_index=payload_index[10:1];
// An exact single write port for each byte bank, shared by CPU host restores
// and game-RAM saves, preserving original download-priority semantics.
wire host_blob_write=download&&host_we&&
 host_addr>=27'd128&&host_addr<header_addr&&
 !host_addr[0]&&(file_word=={17'd0,received});
wire save_blob_write=!(download&&host_we)&&
 (state==SAVE_DATA)&&!reset&&!erase;
wire [9:0] blob_write_index=host_blob_write?
 file_word[9:0]:idx[10:1];
wire blob_write_low=host_blob_write||
 (save_blob_write&&!idx[0]);
wire blob_write_high=host_blob_write||
 (save_blob_write&&(idx[0] || idx==length-11'd1));
wire [7:0] blob_write_low_data=host_blob_write?
 host_data[7:0]:read_byte;
wire [7:0] blob_write_high_data=host_blob_write?
 host_data[15:8]:idx[0]?read_byte:8'h00;
// No reset loop for RAM: a reset must never erase battery-backed high scores.
// Read-before-write cycles retain the original nonblocking-array semantics.
always @(posedge clk)begin
 payload_q<={blob_payload_hi[payload_blob_index],
             blob_payload_lo[payload_blob_index]};
 host_payload_q<={blob_host_hi[host_blob_index],
                  blob_host_lo[host_blob_index]};
 if(blob_write_low)begin
  blob_payload_lo[blob_write_index]<=blob_write_low_data;
  blob_host_lo[blob_write_index]<=blob_write_low_data;
 end
 if(blob_write_high)begin
  blob_payload_hi[blob_write_index]<=blob_write_high_data;
  blob_host_hi[blob_write_index]<=blob_write_high_data;
 end
end

 assign host_q=erase||!valid_payload||blob_game!=game_id?16'd0:
  host_addr>=128&&host_addr<header_addr?host_payload_q:
  host_addr==header_addr?16'h484b:host_addr==header_addr+2?16'h3730:
  host_addr==header_addr+4?{13'd0,game_id}:host_addr==header_addr+6?{5'd0,length}:16'd0;
 assign ram_addr=addr[15:1];assign ram_data=payload_byte;
 assign ram_req=state==CHECK_ADDR||state==LOAD_ADDR||state==LOAD_WRITE||state==SAVE_ADDR;
 assign ram_hi=state==LOAD_WRITE&&!addr[0];assign ram_lo=state==LOAD_WRITE&&addr[0];
 assign busy=state>=CHECK_ADDR&&state<=SAVE_DATA&&state!=IDLE;
 always @(posedge clk)begin
  saved<=0;refused<=0;
  // Downloads survive CPU reset. Sequential word count rejects missing/duplicate words.
  if(download&&host_we)begin
   if(host_addr==0)begin received<=0;header_ok<=0;loaded<=0;valid_payload<=0;bad_file<=0;end
   if(host_addr>=128&&host_addr<header_addr)begin
    if(!host_addr[0]&&file_word==received)begin received<=received+1'b1;end
    else bad_file<=1;
   end
   if(host_addr==header_addr)header_ok[0]<=host_data==16'h484b;
   if(host_addr==header_addr+2)header_ok[1]<=host_data==16'h3730;
   if(host_addr==header_addr+4)header_ok[2]<=host_data=={13'd0,game_id};
   if(host_addr==header_addr+6)begin loaded<=(&header_ok)&&!bad_file&&received==words&&host_data=={5'd0,length};blob_game<=game_id;end
  end
  if(erase)begin loaded<=0;valid_payload<=0;received<=0;header_ok<=0;bad_file<=0;end
  if(reset||download||erase)begin
   state<=WAIT;idx<=0;guard_idx<=0;poll<=0;save_d<=0;upload_req<=0;restored<=0;
  end else begin
   save_d<=save_req;
   if(save_req&&!save_d&&(state!=IDLE||upload))refused<=1;
   case(state)
    WAIT:if(poll==0)begin guard_idx<=0;state<=CHECK_ADDR;end else poll<=poll-1'b1;
    CHECK_ADDR:if(ram_grant)state<=CHECK_DATA;
    CHECK_DATA:if(read_byte!=guard_value(guard_idx,game_id))begin poll<=16'hffff;state<=WAIT;end
     else if(guard_idx==last_guard)begin
      idx<=0;guard_idx<=0;
      if(loaded&&blob_game==game_id)state<=VALID_ADDR;else begin restored<=1;state<=IDLE;end
     end else begin guard_idx<=guard_idx+1'b1;state<=CHECK_ADDR;end
    VALID_ADDR:state<=VALID_DATA;
    VALID_DATA:if(payload_byte!=guard_value(guard_idx,game_id))begin loaded<=0;valid_payload<=0;restored<=1;state<=IDLE;end
     else if(guard_idx==last_guard)begin idx<=0;valid_payload<=1;state<=LOAD_ADDR;end
     else begin guard_idx<=guard_idx+1'b1;state<=VALID_ADDR;end
    LOAD_ADDR:if(ram_grant)state<=LOAD_WRITE;
    LOAD_WRITE:if(ram_grant)begin
     if(idx==length-1'b1)begin restored<=1;state<=IDLE;end
     else begin idx<=idx+1'b1;state<=LOAD_ADDR;end
    end
    IDLE:if(save_req&&!save_d&&!upload)begin idx<=0;valid_payload<=0;state<=SAVE_ADDR;end
    SAVE_ADDR:if(ram_grant)state<=SAVE_DATA;
    SAVE_DATA:if(idx==length-1'b1)begin valid_payload<=1;loaded<=1;blob_game<=game_id;upload_req<=1;state<=WAIT_UPLOAD;end
     else begin idx<=idx+1'b1;state<=SAVE_ADDR;end
    WAIT_UPLOAD:if(upload)begin upload_req<=0;state<=UPLOADING;end
    UPLOADING:if(!upload)begin saved<=1;state<=IDLE;end
    default:state<=WAIT;
   endcase
  end
 end
endmodule

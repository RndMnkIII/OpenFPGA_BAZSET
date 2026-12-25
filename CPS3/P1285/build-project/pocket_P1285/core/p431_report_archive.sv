// Isolated P515 candidate: preserve all 15 fields, move presentation to PC.
// Same 16 physical slots / up to SLOTS new captures / deferred restore.
// 64-byte big-endian record; header BZ, schema1, core revision (12 bits).
module p431_report_archive #(
 parameter integer SLOTS=8,
 parameter logic [11:0] CORE_REV=12'd515
)(
 input logic clk,rst,begin_capture,
 input logic dynamic_mode,dynamic_release,
 input logic allocate_valid,input logic [3:0] allocate_page,
 input logic commit_allow,commit_abort,
 input logic [31:0] fields[0:14],
 input logic upload_begin,upload_cancel,upload_write,input logic [3:0] upload_page,upload_write_page,
 input logic [11:0] upload_offset,input logic [31:0] upload_data,
 output logic [15:0] uploaded_present,
 output wire busy,output wire commit,output wire failed,output wire capture_full,output wire [3:0] queued_count,
 output logic [3:0] commit_page,latest_page,
 output logic [15:0] capture_present,
 input logic [3:0] read_page,input logic [6:0] read_word,
 output wire [31:0] read_data,output logic read_page_valid
);
 localparam logic [31:0] HEADER={20'h425A1,CORE_REV};
 localparam logic [1:0] IDLE=0,WRITE=1,WAIT_COMMIT=2;
 localparam SW=$clog2(SLOTS+1);
 logic [1:0] state;
 logic [SW-1:0] used;
 logic [3:0] pending_page,store_word;
 logic upload_active;
 logic [15:0] upload_seen;
 logic [3:0] upload_count;
 wire [3:0] upload_index=upload_offset[5:2];
 wire upload_address_ok=upload_write_page==pending_page&&upload_offset>=12'h400&&upload_offset<12'h440&&upload_offset[1:0]==0;
 wire upload_schema_ok=upload_index!=0||upload_data[31:12]==20'h425A1;
 wire upload_word_ok=upload_active&&state==IDLE&&upload_write&&upload_address_ok&&upload_schema_ok&&!upload_seen[upload_index]&&!upload_begin&&!upload_cancel&&!begin_capture;
 wire reserve=state==IDLE&&begin_capture&&allocate_valid&&!capture_full&&!capture_present[allocate_page]&&!uploaded_present[allocate_page];
 // Preserve host-domain latch and asynchronous source settling contract.
 // Do not sample the game-domain bus serially or reset the latch.
 logic [31:0] host_sealed_fields[0:14];
 always_ff @(posedge clk) if(!rst&&reserve)
  for(integer f=0;f<15;f++)host_sealed_fields[f]<=fields[f];
 (* ramstyle="M10K" *) logic [31:0] snapshots[0:255];
 wire [31:0] store_data=(store_word==0)?HEADER:host_sealed_fields[store_word-1'b1];
 logic [31:0] raw_word;
 assign busy=state!=IDLE;
 assign capture_full=dynamic_mode?(used!=0):(used==SLOTS);
 assign queued_count=4'(used);
 assign commit=state==WAIT_COMMIT&&commit_allow&&!commit_abort;
 assign failed=busy&&commit_abort;
 assign read_data=read_page_valid?raw_word:32'b0;
 always_ff @(posedge clk) begin
  if(!rst&&state==WRITE&&!commit_abort)snapshots[{commit_page,store_word}]<=store_data;
  else if(!rst&&upload_word_ok)snapshots[{pending_page,upload_index}]<=upload_data;
  raw_word<=snapshots[{read_page,read_word[3:0]}];
 end
 always_ff @(posedge clk) begin
  if(rst)begin
   state<=IDLE;used<=0;capture_present<=0;uploaded_present<=0;upload_active<=0;pending_page<=0;upload_seen<=0;upload_count<=0;
   commit_page<=0;latest_page<=0;store_word<=0;read_page_valid<=0;
  end else begin
   read_page_valid<=(capture_present[read_page]||uploaded_present[read_page])&&read_word<16;
   if(upload_begin)begin
    upload_active<=state==IDLE&&!begin_capture&&!capture_present[upload_page]&&!uploaded_present[upload_page];
    pending_page<=upload_page;upload_seen<=0;upload_count<=0;
   end else if(upload_cancel||begin_capture)upload_active<=0;
   else if(upload_active&&upload_write)begin
    if(!upload_word_ok)upload_active<=0;
    else begin
     upload_seen[upload_index]<=1;
     upload_count<=upload_count+1'b1;
     if(upload_count==15)begin uploaded_present[pending_page]<=1;upload_active<=0;end
    end
   end
   if(dynamic_mode&&dynamic_release&&state==IDLE)begin capture_present[0]<=0;used<=0;end
   if(busy&&commit_abort)state<=IDLE;
   else case(state)
    IDLE:if(reserve)begin commit_page<=allocate_page;store_word<=0;state<=WRITE;end
    WRITE:if(store_word==15)state<=WAIT_COMMIT;
          else store_word<=store_word+1'b1;
    WAIT_COMMIT:if(commit)begin
      latest_page<=commit_page;capture_present[commit_page]<=1;used<=used+1'b1;state<=IDLE;
    end
    default: state<=IDLE;
   endcase
  end
 end
endmodule

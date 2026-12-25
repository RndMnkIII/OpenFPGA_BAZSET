// APF nonvolatile save slot transport. One 448-byte BRAM staging image.
// All signals are in gfx_clk (native bridge host domain), NOT CPU clock.
// BRIDGE writes cannot be stalled: receive image before narrow host restore.
// BRIDGE reads require synchronous one-cycle response: prefetch snapshot first.
// Data words are big-endian on APF physical bus, little-endian on native ioctl.
// Complete upload only after all 112 host reads plus 008F, then issue the
// historical native sentinel word at byte 448; it is never exposed to APF.
// A malformed/incomplete APF transfer never commits or clears dirty.
// Original serial bridge must use APF_ON_DEMAND=1.
module dg_pocket_apf_nvram #(
 parameter [31:0] BASE=32'h30000000,
 parameter bit BRIDGE_LITTLE_ENDIAN=0,
 parameter integer WAIT_BITS=20
)(
 input wire clk,reset,
 input wire aux_cmd_valid,aux_cmd_write,input wire [47:0] aux_cmd_size,
 output reg aux_cmd_done,output reg [15:0] aux_cmd_result,
 input wire aux_complete,output reg aux_complete_done,output reg [15:0] aux_complete_result,
 input wire bridge_rd,bridge_wr,input wire [31:0] bridge_addr,bridge_wr_data,
 output wire aux_selected,output reg [31:0] aux_rd_data,
 input wire restore_admit,save_admit,
 output wire restore_hold,output reg fault,
 output wire ioctl_download,ioctl_upload,ioctl_wr,ioctl_rd,manual_save,
 output wire [15:0] ioctl_index,ioctl_dout,output wire [26:0] ioctl_addr,
 input wire [15:0] ioctl_din,input wire ioctl_upload_req,
 input wire [7:0] ioctl_upload_index,
 input wire nvram_restore_busy,nvram_load_ok,nvram_save_ok,nvram_fault
);
 localparam IDLE=0,W_RX=1,W_PRIME=2,W_LO=3,W_HI=4,W_CLOSE=5,W_WAIT=6,
            R_REQUEST=7,R_OFFER=8,R_BEGIN=9,R_PRIME=10,R_LO=11,
            R_GAP=12,R_HI=13,R_TX=14,R_SENTINEL=15,R_CLOSE=16,R_WAIT=17;
 reg [4:0] state;
 reg [6:0] host_words; // 0..112 inclusive
 reg [6:0] size_words;
 reg [7:0] serial_word; // 0..224 inclusive
 reg [WAIT_BITS-1:0] wait_count;
 reg read_success;
 reg [15:0] half_low;
 (* ramstyle="M10K" *) reg [31:0] ram[0:127];
 reg [31:0] ram_q;
 wire [31:0] offset=bridge_addr-BASE;
 assign aux_selected=bridge_addr>=BASE&&bridge_addr<BASE+32'd448;
 wire host_write=aux_selected&&bridge_wr;
 wire host_read=aux_selected&&bridge_rd;
 wire write_ok=(state==W_RX)&&!fault&&host_words<size_words&&offset=={23'b0,host_words,2'b0};
 wire read_ok=(state==R_TX)&&!fault&&host_words<112&&offset=={23'b0,host_words,2'b0};
 wire [31:0] wr_little=BRIDGE_LITTLE_ENDIAN?bridge_wr_data:
       {bridge_wr_data[7:0],bridge_wr_data[15:8],bridge_wr_data[23:16],bridge_wr_data[31:24]};
 function automatic [31:0] host_endian(input [31:0] x);
   host_endian=BRIDGE_LITTLE_ENDIAN?x:{x[7:0],x[15:8],x[23:16],x[31:24]};
 endfunction
 // Capture or receive port, and single synchronous read port. No full reset.
 wire ram_we=(host_write&&write_ok)||state==R_HI;
 wire [6:0] ram_wa=state==R_HI?serial_word[7:1]:host_words;
 wire [31:0] ram_wd=state==R_HI?{ioctl_din,half_low}:wr_little;
 // Native restore prefetch and host read are mutually exclusive.
 wire [6:0] ram_ra=state==R_TX?offset[8:2]:serial_word[7:1];
 always @(posedge clk)begin
   if(ram_we) ram[ram_wa]<=ram_wd;
   ram_q<=ram[ram_ra];
 end
 // Host read data valid immediately after its synchronous RAM edge.
 reg host_read_valid;
 always @(posedge clk)begin
   if(reset)host_read_valid<=0;
   else host_read_valid<=host_read&&read_ok;
 end
 always @* aux_rd_data=host_read_valid?host_endian(ram_q):32'b0;
 assign restore_hold=state>=W_RX&&state<=W_WAIT;
 assign ioctl_download=state>=W_PRIME&&state<=W_HI;
 assign ioctl_upload=state>=R_BEGIN&&state<=R_SENTINEL;
 assign ioctl_wr=state==W_LO||state==W_HI;
 assign ioctl_rd=state==R_LO||state==R_HI||state==R_SENTINEL;
 assign ioctl_dout=state==W_HI?ram_q[31:16]:ram_q[15:0];
 assign ioctl_addr={18'b0,serial_word,1'b0};
 assign ioctl_index=16'd2;
 assign manual_save=state==R_REQUEST;
 wire timed_out=&wait_count;
 task automatic cmd_done(input [15:0] result);begin
   aux_cmd_done<=1;aux_cmd_result<=result;
 end endtask
 task automatic complete_done(input [15:0] result);begin
   aux_complete_done<=1;aux_complete_result<=result;
 end endtask
 always @(posedge clk)begin
   if(reset)begin
    state<=IDLE;host_words<=0;size_words<=0;serial_word<=0;wait_count<=0;
    read_success<=0;half_low<=0;fault<=0;
    aux_cmd_done<=0;aux_cmd_result<=0;aux_complete_done<=0;aux_complete_result<=0;
   end else begin
    aux_cmd_done<=0;aux_complete_done<=0;
    if(nvram_fault)fault<=1;
    if(host_write)begin
     if(write_ok)host_words<=host_words+1'b1;
     else fault<=1;
    end
    if(host_read)begin
     if(read_ok)host_words<=host_words+1'b1;
     else fault<=1;
    end
    if(aux_cmd_valid&&state!=IDLE)cmd_done(2);
    case(state)
     IDLE:begin
      host_words<=0;serial_word<=0;wait_count<=0;read_success<=0;
      if(aux_complete)complete_done(fault||nvram_fault?16'd1:16'd0);
      if(aux_cmd_valid)begin
       if(fault||nvram_fault)cmd_done(1);
       else if(aux_cmd_write)begin
        // An existing empty save is equivalent to no save: no native restore or dirty-state change.
        if(aux_cmd_size==48'd0)begin
         if(!restore_admit||nvram_restore_busy)cmd_done(2);else cmd_done(0);
        end else if(aux_cmd_size!=48'd128&&aux_cmd_size!=48'd448)cmd_done(1);
        else if(!restore_admit||nvram_restore_busy)cmd_done(2);
        else begin
         size_words<=aux_cmd_size==48'd128 ? 7'd32 : 7'd112;
         state<=W_RX;cmd_done(0);
        end
       end else if(!save_admit||nvram_restore_busy)cmd_done(2);
       else state<=R_REQUEST;
      end
     end
     W_RX:if(aux_complete)begin
       if(host_words!=size_words||fault||nvram_fault||!restore_admit)begin
        fault<=1;state<=IDLE;complete_done(1);
       end else begin serial_word<=0;state<=W_PRIME;end
     end
     W_PRIME:state<=W_LO;
     W_LO:begin serial_word<=serial_word+1'b1;state<=W_HI;end
     W_HI:begin
       if(serial_word=={size_words,1'b0}-8'd1)state<=W_CLOSE;
       else begin serial_word<=serial_word+1'b1;state<=W_PRIME;end
     end
     W_CLOSE:begin wait_count<=0;state<=W_WAIT;end
     W_WAIT:begin
      wait_count<=wait_count+1'b1;
      if(nvram_load_ok&&!fault&&!nvram_fault)begin state<=IDLE;complete_done(0);end
      else if(nvram_fault||fault||timed_out)begin state<=IDLE;fault<=1;complete_done(1);end
     end
     R_REQUEST:begin wait_count<=0;state<=R_OFFER;end
     R_OFFER:begin
      wait_count<=wait_count+1'b1;
      if(ioctl_upload_req&&ioctl_upload_index==8'd2&&!fault&&!nvram_fault)begin
       serial_word<=0;state<=R_BEGIN;
      end else if(timed_out||nvram_fault||fault)begin
       // A late irrevocable native offer cannot safely be retried. Hard fail.
       fault<=1;state<=IDLE;cmd_done(1);
      end
     end
     R_BEGIN:state<=R_PRIME;
     R_PRIME:state<=R_LO;
     R_LO:begin half_low<=ioctl_din;serial_word<=serial_word+1'b1;state<=R_GAP;end
     R_GAP:state<=R_HI;
     R_HI:begin
      serial_word<=serial_word+1'b1;
      if(serial_word==223)begin host_words<=0;state<=R_TX;cmd_done(fault||nvram_fault?16'd1:16'd0);end
      else state<=R_PRIME;
     end
     R_TX:if(aux_complete)begin
      read_success<=host_words==112&&!fault&&!nvram_fault;
      if(host_words==112&&!fault&&!nvram_fault)state<=R_SENTINEL;
      else begin fault<=1;state<=R_CLOSE;end
     end
     R_SENTINEL:state<=R_CLOSE;
     R_CLOSE:begin wait_count<=0;state<=R_WAIT;end
     R_WAIT:begin
      wait_count<=wait_count+1'b1;
      if(!read_success||nvram_fault||fault||timed_out)begin
       state<=IDLE;fault<=1;complete_done(1);
      end else if(nvram_save_ok)begin state<=IDLE;complete_done(0);end
     end
     default:begin fault<=1;state<=IDLE;end
    endcase
   end
 end
endmodule

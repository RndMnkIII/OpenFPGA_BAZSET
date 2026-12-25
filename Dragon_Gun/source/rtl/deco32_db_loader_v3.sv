// i82750DB register list loader, reference MAME i82750db.cpp (BSD-3-Clause).
// Active/staging bank swap is atomic only after checksum passes.
// External memory response is one outstanding request, address in bytes.
// Global reset initializes CLUT; display reset clears registers, retains CLUT.
// Display reset immediately disables output and aborts a register load;
// any outstanding request is drained without committing staging data.
module deco32_db_loader_v3(
 input wire clk,reset,display_reset,load_req,
 input wire [31:0] table_ptr,
 output wire mem_req,
 output reg [31:0] mem_addr,
 input wire mem_valid,mem_fault,
 input wire [31:0] mem_data,
 output wire busy,
 output reg done,enabled,shutdown,needs_load,
 input wire [6:0] reg_index,
 output wire [23:0] reg_data,
 input wire [7:0] index_y,index_v,index_u,
 output wire [7:0] clut_y,clut_v,clut_u
);
 localparam INIT=0,IDLE=1,COPY=2,READ=3,CHECK=4,SOFT=5,ABORT=6;
 reg [2:0] state;
 reg bank;
 reg [8:0] copy_idx;
 reg [9:0] count;
 reg [31:0] checksum;
 // Decode the memory operation once, rather than synthesizing separate
 // dynamic write decoders and data muxes for each state of the loader.
 wire [7:0] idx=mem_data[31:24];
 wire [23:0] reg_read[0:1];
 wire [7:0] bank_y[0:1],bank_v[0:1],bank_u[0:1],base64[0:1];
 wire [7:0] ci=idx|base64[!bank];
 wire step_ok=!reset&&!(display_reset&&state!=INIT&&state!=SOFT&&state!=ABORT)
              &&!(mem_valid&&mem_fault&&(state==READ||state==CHECK));
 wire init_wr=step_ok&&state==INIT;
 wire soft_wr=step_ok&&state==SOFT;
 wire copy_wr=step_ok&&state==COPY;
 wire table_wr=step_ok&&state==READ&&mem_valid&&idx<96;
 // Local, same-address bank-to-bank copy. No dynamic copy read mux.
 // Each register and CLUT entry remains fully available at its original port.
 reg [23:0] regs[0:1][0:95];
 reg [23:0] clut[0:1][0:255];
 genvar b,g,c;
 generate for(b=0;b<2;b=b+1)begin:storage
   for(g=0;g<96;g=g+1)begin:reg_word
     always @(posedge clk)begin
       if((init_wr||(soft_wr&&bank==b))&&copy_idx==g)regs[b][g]<=24'b0;
       else if(copy_wr&&bank!=b&&copy_idx==g)regs[b][g]<=regs[1-b][g];
       else if(table_wr&&bank!=b&&idx>=64&&idx==g)regs[b][g]<=mem_data[23:0];
     end
   end
   for(c=0;c<256;c=c+1)begin:clut_word
     always @(posedge clk)begin
       if(init_wr&&copy_idx==c)clut[b][c]<=24'b0;
       else if(copy_wr&&bank!=b&&copy_idx==c)clut[b][c]<=clut[1-b][c];
       else if(table_wr&&bank!=b&&idx<64&&ci==c)clut[b][c]<=mem_data[23:0];
     end
   end
   assign reg_read[b]=reg_index<96?regs[b][reg_index]:24'b0;
   assign base64[b]=regs[b][64][7:0];
   assign bank_y[b]=clut[b][index_y][7:0];
   assign bank_v[b]=clut[b][index_v][15:8];
   assign bank_u[b]=clut[b][index_u][23:16];
 end endgenerate
 assign busy=state!=IDLE;
 assign mem_req=state==READ||state==CHECK||state==ABORT;
 assign reg_data=reg_read[bank];
 assign clut_y=bank_y[bank];
 assign clut_v=bank_v[bank];
 assign clut_u=bank_u[bank];
 always @(posedge clk)begin
  done<=0;
  if(reset)begin state<=INIT;bank<=0;copy_idx<=0;count<=0;checksum<=0;mem_addr<=0;enabled<=0;shutdown<=0;needs_load<=1;done<=0;end
  else if(display_reset && state!=INIT && state!=SOFT && state!=ABORT)begin
   enabled<=0;shutdown<=0;needs_load<=1;copy_idx<=0;
   if((state==READ||state==CHECK)&&!mem_valid)state<=ABORT;else state<=SOFT;
  end
  else if(mem_valid&&mem_fault&&(state==READ||state==CHECK))begin enabled<=0;shutdown<=1;needs_load<=1;done<=1;state<=IDLE;end
  else case(state)
   INIT:begin
    
    
    if(copy_idx==255)state<=IDLE;else copy_idx<=copy_idx+1'b1;
   end
   IDLE:if(display_reset)begin enabled<=0;shutdown<=0;needs_load<=1;copy_idx<=0;state<=SOFT;end
    else if(load_req&&!shutdown)begin
     if(table_ptr[31:2]==0)done<=1;
     else begin mem_addr<={table_ptr[31:2],2'b0};copy_idx<=0;checksum<=0;count<=0;state<=COPY;end
    end
   ABORT:if(mem_valid)begin copy_idx<=0;state<=SOFT;end
   SOFT:begin
    
    if(copy_idx==95)state<=IDLE;else copy_idx<=copy_idx+1'b1;
   end
   COPY:begin
    
    
    if(copy_idx==255)state<=READ;else copy_idx<=copy_idx+1'b1;
   end
   READ:if(mem_valid)begin
    checksum<=checksum^mem_data;
    if(idx==255)begin mem_addr<=mem_addr+4;state<=CHECK;end
    else begin
     
     
     if(count==1023)begin done<=1;state<=IDLE;end
     else begin count<=count+1'b1;mem_addr<=mem_addr+4;end
    end
   end
   CHECK:if(mem_valid)begin
    if(checksum==mem_data)begin bank<=!bank;enabled<=1;needs_load<=0;end
    else begin enabled<=0;shutdown<=1;end
    done<=1;state<=IDLE;
   end
   default:state<=INIT;
  endcase
 end
endmodule


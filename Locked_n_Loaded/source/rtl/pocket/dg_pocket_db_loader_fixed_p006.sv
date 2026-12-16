// i82750DB register list loader, reference MAME i82750db.cpp (BSD-3-Clause).
// Active/staging bank swap is atomic only after checksum passes.
// External memory response is one outstanding request, address in bytes.
// Global reset initializes CLUT; display reset clears registers, retains CLUT.
// Display reset immediately disables output and aborts a register load;
// any outstanding request is drained without committing staging data.
module dg_pocket_db_loader_fixed_p006(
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
 reg [9:0] phase_idx;
 reg [31:0] checksum;
 // Pocket native only observes DB register 0x49 and does not use CLUT.
 // Keep every original memory request, checksum operation, COPY/INIT/SOFT
 // cycle and bank transaction lifetime; specialize storage only.
 wire [7:0] idx=mem_data[31:24];
 wire step_ok=!reset&&!(display_reset&&state!=INIT&&state!=SOFT&&state!=ABORT)
              &&!(mem_valid&&mem_fault&&(state==READ||state==CHECK));
 reg [23:0] r49[0:1];
 genvar b;
 generate for(b=0;b<2;b=b+1)begin:fixed_store
   always @(posedge clk)begin
      if(step_ok&&(state==INIT||(state==SOFT&&bank==b))&&phase_idx==73)r49[b]<=0;
      else if(step_ok&&state==COPY&&bank!=b&&phase_idx==73)r49[b]<=r49[1-b];
      else if(step_ok&&state==READ&&mem_valid&&bank!=b&&idx==73)r49[b]<=mem_data[23:0];
   end
 end endgenerate
 assign busy=state!=IDLE;
 assign mem_req=state==READ||state==CHECK||state==ABORT;
 assign reg_data=reg_index==7'h49 ? r49[bank]:24'd0;
 assign clut_y=8'd0;
 assign clut_v=8'd0;
 assign clut_u=8'd0;
 always @(posedge clk)begin
  done<=0;
  if(reset)begin state<=INIT;bank<=0;phase_idx<=0;checksum<=0;mem_addr<=0;enabled<=0;shutdown<=0;needs_load<=1;done<=0;end
  else if(display_reset && state!=INIT && state!=SOFT && state!=ABORT)begin
   enabled<=0;shutdown<=0;needs_load<=1;phase_idx<=0;
   if((state==READ||state==CHECK)&&!mem_valid)state<=ABORT;else state<=SOFT;
  end
  else if(mem_valid&&mem_fault&&(state==READ||state==CHECK))begin enabled<=0;shutdown<=1;needs_load<=1;done<=1;state<=IDLE;end
  else case(state)
   INIT:begin
    
    
    if(phase_idx==255)state<=IDLE;else phase_idx<=phase_idx+1'b1;
   end
   IDLE:if(display_reset)begin enabled<=0;shutdown<=0;needs_load<=1;phase_idx<=0;state<=SOFT;end
    else if(load_req&&!shutdown)begin
     if(table_ptr[31:2]==0)done<=1;
     else begin mem_addr<={table_ptr[31:2],2'b0};phase_idx<=0;checksum<=0;state<=COPY;end
    end
   ABORT:if(mem_valid)begin phase_idx<=0;state<=SOFT;end
   SOFT:begin
    
    if(phase_idx==95)state<=IDLE;else phase_idx<=phase_idx+1'b1;
   end
   COPY:begin
    
    
    if(phase_idx==255)begin state<=READ;phase_idx<=0;end else phase_idx<=phase_idx+1'b1;
   end
   READ:if(mem_valid)begin
    checksum<=checksum^mem_data;
    if(idx==255)begin mem_addr<=mem_addr+4;state<=CHECK;end
    else begin
     
     
     if(phase_idx==1023)begin done<=1;state<=IDLE;end
     else begin phase_idx<=phase_idx+1'b1;mem_addr<=mem_addr+4;end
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


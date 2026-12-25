// Functional Intel 82750PB execution candidate, based on pinned BSD-3-Clause

// MAME i750.cpp by R. Belmont. Host loading still limited to idle microcode/RAM.

// Sequential source/destination phases preserve side effects and memory stalls.

// No claim of original cycle timing, complete host behavior or FMV parity.

module deco32_i750_exec_v6_lean(

 input wire clk,reset,quiesce,output wire pb_idle,input wire start,input wire [8:0] start_pc,

 input wire load_code,load_ram,input wire [8:0] load_addr,input wire [47:0] load_word,

 output reg busy,stopped,output reg [2:0] stop_reason,output reg [8:0] pc,

 output wire mem_req,output wire [31:0] mem_addr,output wire mem_write,

 output wire [15:0] mem_wdata,output wire mem_byte,

 output wire [31:0] input1_addr,output1_addr,output2_addr,

 input wire mem_valid,mem_fault,input wire [15:0] mem_data,

 output reg retired,output reg [8:0] trace_pc,output reg [47:0] trace_word,

 output reg [15:0] trace_av,trace_bv,output wire [31:0] input_addr,

 output reg [15:0] alu,cc,output wire [15:0] cnt,output wire [35:0] ptrs,

 output reg micro_irq_event,prof_state,

 input wire host_req,host_wr,input wire [7:0] host_reg,input wire [15:0] host_wdata,

 output wire host_ready,output reg host_done,output reg [15:0] host_rdata,

 input wire vblank_event,shutdown_event,output wire irq,

 output wire [31:0] db_y,db_yodd,db_vu,db_vptr,output wire [15:0] db_yp,db_vup,db_vp

);

 `include "rtl/deco32_i750_regmap.vh"

 localparam IDLE=0,FETCH=1,DECODE=2,SRC_A=3,SRC_B=4,DST_A=5,DST_B=6,

 MEM_RD=7,MEM_WR=8,STAT_WAIT=9,RETIRE=10;

 reg [3:0] state;

 reg host_mode;

 reg [6:0] host_id;

 reg [15:0] host_value,control,irq_flags;

 reg [15:0] ptr_mem[0:10];

 wire [34:0] stat_position;

 wire [15:0] irq_enable={control[4],control[3],control[2],control[5],1'b0,control[6],control[7],9'b0};

 wire running=control[15]&&(!control[0]||control[1]);

 assign irq=|(irq_flags&irq_enable);

 assign host_ready=!reset&&!host_mode&&!host_done&&(state==IDLE||state==FETCH);

 wire host_accept=host_req&&host_ready;

 assign pb_idle=quiesce&&!host_mode&&!host_req&&!host_done&&!mem_req&&(state==IDLE||state==FETCH);

 wire host_clear=host_accept&&!host_wr&&host_reg==8'h80;

 wire [15:0] irq_events=(vblank_event?16'h4000:16'b0)|(shutdown_event?16'h1000:16'b0)|

 (state==RETIRE&&alu_irq?(irq_flags[13]?16'h2800:16'h2000):16'b0);

 assign db_y={regs[REG_YEVEN_HI],regs[REG_YEVEN_LO]};

 assign db_yodd={regs[REG_YODD_HI],regs[REG_YODD_LO]};

 assign db_vu={regs[REG_VU_HI],regs[REG_VU_LO]};

 assign db_vptr={regs[REG_VPTR_HI],regs[REG_VPTR_LO]};

 assign db_yp=regs[REG_YPITCH];assign db_vup=regs[REG_VUPITCH];assign db_vp=regs[REG_VPITCH];

 function automatic [6:0] pointer_id(input [4:0] x);

 case(x)

 2:pointer_id=REG_OUT1_LO;3:pointer_id=REG_OUT1_HI;

 6:pointer_id=REG_OUT2_LO;7:pointer_id=REG_OUT2_HI;

 10:pointer_id=REG_IN1_LO;11:pointer_id=REG_IN1_HI;

 14:pointer_id=REG_IN2_LO;15:pointer_id=REG_IN2_HI;

 20:pointer_id=REG_YEVEN_LO;21:pointer_id=REG_YEVEN_HI;

 22:pointer_id=REG_YODD_LO;23:pointer_id=REG_YODD_HI;

 24:pointer_id=REG_YPITCH;26:pointer_id=REG_VU_LO;27:pointer_id=REG_VU_HI;

 28:pointer_id=REG_VUPITCH;29:pointer_id=REG_VPITCH;30:pointer_id=REG_VPTR_LO;31:pointer_id=REG_VPTR_HI;

 default:pointer_id=REG_RESERVED;

 endcase

 endfunction

 function automatic [3:0] ptr_slot(input [4:0] x);

 case(x)

 5'd0:ptr_slot=4'd0;

 5'd1:ptr_slot=4'd1;

 5'd4:ptr_slot=4'd2;

 5'd5:ptr_slot=4'd3;

 5'd8:ptr_slot=4'd4;

 5'd9:ptr_slot=4'd5;

 5'd12:ptr_slot=4'd6;

 5'd13:ptr_slot=4'd7;

 5'd16:ptr_slot=4'd8;

 5'd17:ptr_slot=4'd9;

 5'd25:ptr_slot=4'd10;

 default:ptr_slot=4'd15;

 endcase

 endfunction

 wire [3:0] slot=ptr_slot(host_reg[4:0]);

 wire [15:0] host_ptr_word=slot<11?ptr_mem[slot]:16'b0;

 wire [15:0] host_reg_word=regs[pointer_id(host_reg[4:0])];

 function automatic [15:0] pointer_value(input [4:0] x);

 case(x)

 2:pointer_value=out_ptr[0][15:0];3:pointer_value=out_ptr[0][31:16];

 6:pointer_value=out_ptr[1][15:0];7:pointer_value=out_ptr[1][31:16];

 10:pointer_value=in_ptr[0][15:0];11:pointer_value=in_ptr[0][31:16];

 14:pointer_value=in_ptr[1][15:0];15:pointer_value=in_ptr[1][31:16];

 18:pointer_value=stat_position[18:3];19:pointer_value=stat_position[34:19];

 default:pointer_value=pointer_id(x)==REG_RESERVED?host_ptr_word:host_reg_word;

 endcase

 endfunction

 reg [47:0] code[0:511],insn;

 (* ramstyle="M10K" *) reg [15:0] ram[0:511];

 reg [15:0] regs[0:REG_REG_COUNT-1];

 

 reg [8:0] snap[0:3];

 reg [31:0] in_ptr[0:1],out_ptr[0:1];

 reg [15:0] av,bv,a_old,b_old;

 reg [8:0] branch_pc,pending_pc,retire_pc;

 reg pending_valid,src_second,dst_second,port_q,byte_q;

 reg [31:0] ext_addr;

 reg [15:0] ext_data;

 wire literal=insn[37],lc=insn[47];

 wire [6:0] asrc=map_a_src(insn[17:12]),bsrc=map_b_src(insn[29:24]),adst=map_a_dst(insn[23:18]),bdst=map_b_dst(insn[35:30]);

 wire [6:0] source_id=host_mode?host_id:state==SRC_A?asrc:bsrc;

 wire [6:0] dest_id=host_mode?host_id:state==DST_A?adst:bdst;

 wire [15:0] dest_value=host_mode?host_value:state==DST_A?av:bv;
 // Share one right barrel shifter, with reversal for left shifts.
 wire shift_left=dest_id==REG_SHIFT_L;
 wire shift_fill=dest_id==REG_SHIFT_R&&bv[15];
 wire [15:0] shift_in,shift_out,shift_reversed;
 genvar shbit;
 generate for(shbit=0;shbit<16;shbit=shbit+1)begin:shared_shift_bits
  assign shift_in[shbit]=shift_left?bv[15-shbit]:bv[shbit];
  assign shift_reversed[shbit]=shift_out[15-shbit];
 end endgenerate
 wire [16:0] shift_signed=$signed({shift_fill,shift_in})>>>dest_value[3:0];
 assign shift_out=shift_signed[15:0];
 wire [15:0] shared_shift=shift_left?shift_reversed:shift_out;


 wire [6:0] count_id=lc?REG_CNT2:REG_CNT;

 wire [7:0] flags={regs[REG_R0][15],regs[REG_R0][0],regs[count_id]==0,cc[4:1],1'b0};

 wire [2:0] cond=literal?0:insn[11:9];

 wire [8:0] next_branch=flags[cond]?{insn[8:1],1'b0}:insn[8:0];

 assign cnt=regs[REG_CNT];

 assign ptrs={regs[REG_DRAM1][8:0],regs[REG_DRAM2][8:0],regs[REG_DRAM3][8:0],regs[REG_DRAM4][8:0]};

 assign input1_addr=in_ptr[0];assign input_addr=in_ptr[1];assign output1_addr=out_ptr[0];assign output2_addr=out_ptr[1];

 wire is_source=state==SRC_A||state==SRC_B;

 wire actual_source=is_source&&(host_mode||(!(state==SRC_A&&literal)&&!(state==SRC_B&&!literal&&asrc==bsrc)));

 wire is_dest=state==DST_A||state==DST_B;

 wire stat_request=actual_source&&(source_id==REG_STAT||source_id==REG_STAT_STOP);

 wire stat_done,stat_fault,stat_req;

 wire [15:0] stat_result;

 wire [31:0] stat_addr;

 deco32_i750_stat stat(.clk(clk),.reset(reset),.ctl_we(is_dest&&dest_id==REG_STAT_C),.table_we(is_dest&&dest_id==REG_STAT_RAM),

 .hi_we(is_dest&&dest_id==REG_STAT_HI),.lo_we(is_dest&&dest_id==REG_STAT_LO),.request(stat_request),.stop_read(source_id==REG_STAT_STOP),

 .wdata(dest_value),.busy(),.done(stat_done),.fault(stat_fault),.value(stat_result),.mem_req(stat_req),.mem_addr(stat_addr),

 .mem_valid(state==STAT_WAIT&&mem_valid),.mem_fault(mem_fault),.mem_data(mem_data[7:0]),.bit_position(stat_position),.table_index(),.buffer_valid());

 wire [15:0] pixel_value;

 deco32_i750_pixint_lean pix(.clk(clk),.reset(reset),.ctl_we(is_dest&&dest_id==REG_PIXINT_C),.pixel_we(is_dest&&dest_id==REG_PIXINT),

 .pixel_rd(actual_source&&source_id==REG_PIXINT),.read_effects(1'b1),.wdata(dest_value),.rdata(pixel_value),.count(),.previous());

 assign mem_req=state==MEM_RD||state==MEM_WR||(state==STAT_WAIT&&stat_req);

 assign mem_addr=state==STAT_WAIT?stat_addr:ext_addr;

 assign mem_write=state==MEM_WR;

 assign mem_byte=state==STAT_WAIT||byte_q;

 assign mem_wdata=ext_data;

 wire [15:0] alu_a,alu_b,alu_result;

 wire [4:1] alu_flags;wire alu_irq,alu_prof;

 deco32_i750_alu u_alu(.op(insn[44:40]),.sel(insn[39:38]),.av(av),.bv(bv),.a_old(a_old),.b_old(b_old),.alu_old(alu),

 .cc_old(cc[4:1]),.a_next(alu_a),.b_next(alu_b),.alu_next(alu_result),.cc_next(alu_flags),.micro_irq(alu_irq),.prof_toggle(alu_prof));

 function automatic [1:0] ram_port(input [6:0] id);

 case(id)

 REG_RAM1,REG_RAM1_INC,REG_RAM1_DEC:ram_port=0;

 REG_RAM2,REG_RAM2_INC,REG_RAM2_DEC:ram_port=1;

 REG_RAM3,REG_RAM3_INC,REG_RAM3_DEC:ram_port=2;

 REG_RAM4,REG_RAM4_INC,REG_RAM4_DEC:ram_port=3;

 default:ram_port=0;

 endcase endfunction

 function automatic [1:0] ram_mode(input [6:0] id);

 case(id)

 REG_RAM1_INC,REG_RAM2_INC,REG_RAM3_INC,REG_RAM4_INC:ram_mode=1;

 REG_RAM1_DEC,REG_RAM2_DEC,REG_RAM3_DEC,REG_RAM4_DEC:ram_mode=2;

 default:ram_mode=0;

 endcase endfunction

 // The existing DECODE/host acceptance phase supplies the A address.

 // The A phase (including external wait) supplies B from immutable snapshots.

 // No extra source phase or retirement latency is introduced.

 wire [6:0] host_src_id=host_reg[6]?map_b_src(host_reg[5:0]):map_a_src(host_reg[5:0]);

 wire [6:0] prefetch_id=host_accept?host_src_id:state==DECODE?asrc:bsrc;

 wire [1:0] prefetch_port=ram_port(prefetch_id);

 wire [8:0] prefetch_addr=(host_accept||state==DECODE)?regs[REG_DRAM1+prefetch_port][8:0]:snap[prefetch_port];

 reg [15:0] ram_read_word;

 wire ram_read_valid;

 wire ram_load_we=!reset&&!host_accept&&state==IDLE&&load_ram;

 wire ram_dest_we=!reset&&!host_accept&&is_dest&&dest_id>=REG_RAM1&&dest_id<=REG_RAM4_DEC;

 wire [8:0] ram_write_addr=ram_load_we?load_addr:snap[ram_port(dest_id)];

 wire [15:0] ram_write_data=ram_load_we?load_word[15:0]:dest_value;

 always @(posedge clk)begin

  if(ram_load_we||ram_dest_we)ram[ram_write_addr]<=ram_write_data;

  ram_read_word<=ram[prefetch_addr];



 end

 wire code_load_we=!reset&&!host_accept&&state==IDLE&&load_code;

 wire code_dest_we=!reset&&!host_accept&&is_dest&&dest_id==REG_MADDR;

 wire [8:0] code_write_addr=code_load_we?load_addr:dest_value[8:0];

 wire code_initialized;

 wire [8:0] code_prefetch=host_accept?pc:

 (state==IDLE&&start&&!quiesce)?start_pc:

 (is_dest&&dest_id==REG_PC&&host_mode)?dest_value[8:0]:

 state==RETIRE?retire_pc:pc;

 deco32_i750_valid_packed #(.FORWARD(1)) code_init(.clk(clk),.reset(reset),.we(code_load_we||code_dest_we),.wa(code_write_addr),.ra(code_prefetch),.valid(code_initialized));

 deco32_i750_valid_packed #(.FORWARD(0)) ram_init(.clk(clk),.reset(reset),.we(ram_load_we||ram_dest_we),.wa(ram_write_addr),.ra(prefetch_addr),.valid(ram_read_valid));

 wire [47:0] code_read_word=code[pc];

 wire [15:0] reg_read_word=regs[source_id];

 function automatic [15:0] source_value(input [6:0] id);

 begin

  if(id>=REG_RAM1&&id<=REG_RAM4_DEC)source_value=ram_read_valid?ram_read_word:16'b0;

  else if(id>=REG_IMM0&&id<=REG_IMM7)source_value=id-REG_IMM0;

  else case(id)

   REG_NUL,REG_RESERVED:source_value=16'hffff;

   REG_HWID:source_value=16'hfffc;

   REG_ALU:source_value=alu;

   REG_CC:source_value={8'b0,flags};

   REG_PC:source_value={7'b0,pc};

   REG_MCODE1:source_value=host_mode?code_read_word[47:32]:insn[47:32];

   REG_MCODE2:source_value=host_mode?code_read_word[31:16]:insn[31:16];

   REG_MCODE3:source_value=host_mode?code_read_word[15:0]:insn[15:0];

   REG_PIXINT:source_value=pixel_value;

   REG_PROF:source_value=0;

   default:source_value=reg_read_word;

  endcase

 end endfunction

 task automatic src_finish(input [15:0] v,input second);

 begin if(host_mode)begin host_rdata<=v;host_done<=1;host_mode<=0;state<=running?FETCH:IDLE;end else if(second)begin bv<=v;state<=(adst==REG_NUL||adst==REG_RESERVED)?((bdst==REG_NUL||bdst==REG_RESERVED)?RETIRE:DST_B):DST_A;end else begin
 av<=v;
 // No second read or side effects for these source classes. Preserve duplicate-source semantics.
 if((!literal&&asrc==bsrc)||bsrc==REG_NUL||bsrc==REG_RESERVED||(bsrc>=REG_IMM0&&bsrc<=REG_IMM7))begin
  bv<=(!literal&&asrc==bsrc)?v:((bsrc>=REG_IMM0&&bsrc<=REG_IMM7)?{9'b0,bsrc}-16'(REG_IMM0):16'hffff);
  state<=(adst==REG_NUL||adst==REG_RESERVED)?((bdst==REG_NUL||bdst==REG_RESERVED)?RETIRE:DST_B):DST_A;
 end else state<=SRC_B;
 end end endtask

 task automatic ram_effect(input [6:0] id);

 reg [1:0] p,m;begin p=ram_port(id);m=ram_mode(id);

 if(m!=0)regs[REG_DRAM1+p]<={7'b0,(m==1?snap[p]+9'd1:snap[p]-9'd1)};

 end endtask

 function automatic [31:0] move_in(input [31:0] addr,input [15:0] ctl);

 reg [31:0] step;begin step=ctl[3]?4:ctl[0]?1:2;move_in=ctl[1]?addr-step:addr+step;end endfunction

 function automatic [31:0] move_out(input [31:0] addr,input [15:0] ctl);

 reg [31:0] step,nxt;begin step=ctl[5]?4:ctl[0]?1:2;nxt=ctl[1]?addr-step:addr+step;move_out=ctl[2]?{addr[31:3],nxt[2:0]}:nxt;end endfunction

 wire [15:0] src_ctl=regs[source_id==REG_IN2?REG_IN2_C:REG_IN1_C];

 wire [15:0] dst_ctl=regs[(dest_id==REG_OUT2||dest_id==REG_OUT2_INC)?REG_OUT2_C:REG_OUT1_C];

 wire [15:0] in_ctl_q=regs[port_q?REG_IN2_C:REG_IN1_C];

 wire [15:0] out_ctl_q=regs[port_q?REG_OUT2_C:REG_OUT1_C];

 task automatic dst_finish(input second);begin if(host_mode)begin host_done<=1;host_mode<=0;state<=running?FETCH:IDLE;end else state<=(second||bdst==REG_NUL||bdst==REG_RESERVED)?RETIRE:DST_B;end endtask

 task automatic fault_stop;begin stopped<=1;busy<=0;stop_reason<=3;state<=IDLE;if(host_mode)begin host_done<=1;host_rdata<=16'hffff;host_mode<=0;end end endtask

 integer i;

 always @(posedge clk)begin

 retired<=0;micro_irq_event<=0;host_done<=0;irq_flags<=(host_clear?16'b0:irq_flags)|irq_events;

 if(reset)begin

  state<=IDLE;busy<=0;stopped<=0;stop_reason<=0;pc<=0;

  host_mode<=0;host_id<=0;host_value<=0;host_rdata<=0;host_done<=0;control<=1;irq_flags<=0;

  for(i=0;i<11;i=i+1)ptr_mem[i]<=i==10?16'h3fff:0;

  insn<=0;av<=0;bv<=0;a_old<=0;b_old<=0;alu<=0;cc<=0;pending_valid<=0;pending_pc<=0;branch_pc<=0;retire_pc<=0;

  src_second<=0;dst_second<=0;port_q<=0;byte_q<=0;ext_addr<=0;ext_data<=0;prof_state<=0;

  for(i=0;i<REG_REG_COUNT;i=i+1)regs[i]<=0;

  for(i=0;i<4;i=i+1)snap[i]<=0;

  in_ptr[0]<=0;in_ptr[1]<=0;out_ptr[0]<=0;out_ptr[1]<=0;

 end else if(host_accept)begin

  for(i=0;i<4;i=i+1)snap[i]<=regs[REG_DRAM1+i][8:0];

  if(host_reg==8'h80)begin

   if(host_wr)begin

    control<=host_wdata;busy<=host_wdata[15]&&(!host_wdata[0]||host_wdata[1]);

    state<=host_wdata[15]&&(!host_wdata[0]||host_wdata[1])?FETCH:IDLE;

   end else host_rdata<=irq_flags;

   host_done<=1;

  end else if(host_reg>=8'h80&&host_reg<8'hc0)begin

   host_rdata<=host_reg==8'h81 ? ({control[7:2],7'b0,prof_state,1'b0,control[0]}):16'hffff;

   host_done<=1;

  end else if(host_reg>=8'hc0&&!host_wr)begin host_rdata<=pointer_value(host_reg[4:0]);host_done<=1;end

  else begin

   host_mode<=1;host_value<=host_wdata;

   if(host_reg>=8'hc0)begin host_id<=pointer_id(host_reg[4:0]);if(slot<11)ptr_mem[slot]<=host_wdata;end

   else host_id<=host_wr?(host_reg[6]?map_b_dst(host_reg[5:0]):map_a_dst(host_reg[5:0])):(host_reg[6]?map_b_src(host_reg[5:0]):map_a_src(host_reg[5:0]));

   state<=host_wr?DST_A:SRC_A;

  end

 end else case(state)

 IDLE:begin

  if(load_code)begin code[load_addr]<=load_word;end

  

  if(start&&!quiesce)begin control<=16'h8000;pc<=start_pc;busy<=1;stopped<=0;stop_reason<=0;state<=FETCH;end

 end

 FETCH:if(quiesce)begin end else if(!code_initialized)begin stopped<=1;busy<=0;stop_reason<=1;state<=IDLE;end else begin insn<=code_read_word;state<=DECODE;end

 DECODE:begin

  for(i=0;i<4;i=i+1)snap[i]<=regs[REG_DRAM1+i][8:0];

  branch_pc<=next_branch;retire_pc<=pending_valid?pending_pc:next_branch;pending_valid<=0;state<=SRC_A;

 end

 SRC_A,SRC_B:begin

  if(!host_mode&&state==SRC_A&&literal)src_finish({7'b0,insn[17:9]},0);

  else if(!host_mode&&state==SRC_B&&!literal&&asrc==bsrc)src_finish(av,1);

  else if(source_id==REG_IN1||source_id==REG_IN2)begin

   port_q<=source_id==REG_IN2;ext_addr<=in_ptr[source_id==REG_IN2];byte_q<=src_ctl[0];src_second<=state==SRC_B;state<=MEM_RD;

  end else if(source_id==REG_STAT||source_id==REG_STAT_STOP)begin src_second<=state==SRC_B;state<=STAT_WAIT;end

  else begin

   if(source_id>=REG_RAM1&&source_id<=REG_RAM4_DEC)ram_effect(source_id);

   if(source_id==REG_PROF)prof_state<=!prof_state;

   src_finish(source_value(source_id),state==SRC_B);

  end

 end

 MEM_RD:if(mem_valid)begin if(mem_fault)fault_stop;else begin in_ptr[port_q]<=move_in(in_ptr[port_q],in_ctl_q);src_finish(byte_q?{8'b0,mem_data[7:0]}:mem_data,src_second);end end

 STAT_WAIT:if(stat_done)begin if(stat_fault)fault_stop;else src_finish(stat_result,src_second);end

 DST_A,DST_B:begin

  if(dest_id>=REG_RAM1&&dest_id<=REG_RAM4_DEC)begin ram_effect(dest_id);dst_finish(state==DST_B);end

  else if(dest_id==REG_OUT1||dest_id==REG_OUT2)begin

   port_q<=dest_id==REG_OUT2;ext_addr<=out_ptr[dest_id==REG_OUT2];byte_q<=dst_ctl[0];

   ext_data<=dst_ctl[4]?((dest_value&16'hfefe)|(dst_ctl[3]?16'h0101:0)):dest_value;

   dst_second<=state==DST_B;state<=MEM_WR;

  end else begin

   case(dest_id)

    REG_NUL,REG_RESERVED:;

    REG_MADDR:begin code[dest_value[8:0]]<={regs[REG_MCODE1],regs[REG_MCODE2],regs[REG_MCODE3]};end

    REG_PC:begin if(host_mode)begin pc<=dest_value[8:0];pending_valid<=0;end else begin pending_valid<=1;pending_pc<=dest_value[8:0];end end

    REG_CC:cc<=dest_value&16'h001e;

    REG_OUT1_INC:out_ptr[0]<=move_out(out_ptr[0],dst_ctl);

    REG_OUT2_INC:out_ptr[1]<=move_out(out_ptr[1],dst_ctl);
    REG_SHIFT_L,REG_SHIFT_R,REG_SHIFT_RL:regs[REG_SHIFT]<=shared_shift;

    

    

    

    REG_IN1_LO:begin regs[dest_id]<=dest_value;in_ptr[0]<={regs[REG_IN1_HI],dest_value};end

    REG_IN2_LO:begin regs[dest_id]<=dest_value;in_ptr[1]<={regs[REG_IN2_HI],dest_value};end

    REG_OUT1_LO:begin regs[dest_id]<=dest_value;out_ptr[0]<={regs[REG_OUT1_HI],dest_value};end

    REG_OUT2_LO:begin regs[dest_id]<=dest_value;out_ptr[1]<={regs[REG_OUT2_HI],dest_value};end

    REG_OUT1_HI:begin regs[dest_id]<=dest_value;out_ptr[0]<={dest_value,regs[REG_OUT1_LO]};end

    REG_OUT2_HI:begin regs[dest_id]<=dest_value;out_ptr[1]<={dest_value,regs[REG_OUT2_LO]};end

    default:regs[dest_id]<=dest_id>=REG_DRAM1&&dest_id<=REG_DRAM4?{7'b0,dest_value[8:0]}:dest_value;

   endcase

   dst_finish(state==DST_B);

  end

 end

 MEM_WR:if(mem_valid)begin if(mem_fault)fault_stop;else begin out_ptr[port_q]<=move_out(out_ptr[port_q],out_ctl_q);dst_finish(dst_second);end end

 RETIRE:begin

  if(insn[36])regs[count_id]<=regs[count_id]-1'b1;

  case(insn[46:45])

   1:regs[REG_R0]<=$signed(regs[REG_R0])>>>1;

   2:regs[REG_R0]<=regs[REG_R0]<<1;

   3:if(adst==REG_R0||bdst==REG_R0)regs[REG_R0]<={regs[REG_R0][7:0],regs[REG_R0][15:8]};

   default:;

  endcase

  a_old<=alu_a;b_old<=alu_b;alu<=alu_result;cc<={11'b0,alu_flags,1'b0};

  micro_irq_event<=alu_irq;if(alu_prof)prof_state<=!prof_state;

  retired<=1;trace_pc<=pc;trace_word<=insn;trace_av<=av;trace_bv<=bv;pc<=retire_pc;

  if(control[1])begin control<=(control&16'hfffd)|1;busy<=0;state<=IDLE;end else state<=FETCH;

 end

 default:state<=IDLE;

 endcase

 end

endmodule











// A logical write takes effect immediately in the group ownership bitmap.

// Its physical mask write is committed on the next edge, after the

// synchronous read of the old group. Two copies provide independent

// consumer and read-modify-write read addresses. Colliding reads see the

// pending value through explicit forwarding, never the RAM output.

module deco32_i750_valid_packed #(parameter FORWARD=0)(input wire clk,reset,we,input wire [8:0] wa,ra,output wire valid);

 reg [31:0] groups;

 (* ramstyle="MLAB, no_rw_check" *) reg [15:0] read_masks[0:31];

 (* ramstyle="MLAB, no_rw_check" *) reg [15:0] write_masks[0:31];

 reg [15:0] read_q,write_q,read_bypass,write_bypass;

 reg read_hit,write_hit,read_group_valid,write_group_valid;

 reg [3:0] read_lane,pending_lane;

 reg [4:0] pending_group;

 reg pending,forward_q;

 wire [15:0] old_write_mask=!write_group_valid?16'b0:write_hit?write_bypass:write_q;

 wire [15:0] pending_mask=old_write_mask|(16'b1<<pending_lane);

 wire [15:0] effective_read_mask=read_hit?read_bypass:read_q;

 assign valid=forward_q||(read_group_valid&&effective_read_mask[read_lane]);

 always @(posedge clk)begin

  if(!reset&&pending)begin

   read_masks[pending_group]<=pending_mask;

   write_masks[pending_group]<=pending_mask;

  end

  read_q<=read_masks[ra[8:4]];

  write_q<=write_masks[wa[8:4]];

  read_hit<=pending&&pending_group==ra[8:4];

  write_hit<=pending&&pending_group==wa[8:4];

  read_bypass<=pending_mask;

  write_bypass<=pending_mask;

  read_group_valid<=groups[ra[8:4]];

  write_group_valid<=groups[wa[8:4]];

  read_lane<=ra[3:0];pending_lane<=wa[3:0];pending_group<=wa[8:4];

  if(reset)begin groups<=0;pending<=0;forward_q<=0;end

  else begin

   pending<=we;

   if(we)groups[wa[8:4]]<=1;

   forward_q<=FORWARD&&we&&wa==ra;

  end

 end

endmodule


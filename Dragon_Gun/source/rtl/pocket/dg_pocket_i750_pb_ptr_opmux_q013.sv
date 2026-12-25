// P007 isolated source; no Quartus mapping claim.
// Functional Intel 82750PB execution candidate, based on pinned BSD-3-Clause
// MAME i750.cpp by R. Belmont. Host loading still limited to idle microcode/RAM.
// Sequential source/destination phases preserve side effects and memory stalls.
// No claim of original cycle timing, complete host behavior or FMV parity.
module dg_pocket_i750_pb_step_p005 #(parameter GPR_MLAB=1, HOST_VALUE_REUSE=0, POINTER_VALUE_REUSE=0, STAT_ROM_BYTE_REUSE=0)(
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
 `include "rtl/pocket/dg_pocket_i750_regmap_compact.vh"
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
 wire [15:0] host_ptr_word;
 // Host pointer read uses fixed readable register lanes.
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
 // Host acceptance occurs only in IDLE/FETCH, never in an executing
 // source/destination/retire phase. Reuse decoded microcode maps for host
 // commands; preserve separate A/B selectors during microcode execution.
 wire host_a=host_accept&&!host_reg[6];
 wire host_b=host_accept&&host_reg[6];
 wire [6:0] asrc=map_a_src(host_a?host_reg[5:0]:insn[17:12]);
 wire [6:0] bsrc=map_b_src(host_b?host_reg[5:0]:insn[29:24]);
 wire [6:0] adst=map_a_dst(host_a?host_reg[5:0]:insn[23:18]);
 wire [6:0] bdst=map_b_dst(host_b?host_reg[5:0]:insn[35:30]);
 // Source and destination side effects are mutually exclusive.
 // Share the active operand decoder as well as the read-data path.
 wire [6:0] operand_id=host_mode?host_id:
      state==SRC_A?asrc:state==SRC_B?bsrc:state==DST_A?adst:bdst;
 wire [6:0] source_id=operand_id;
 wire [6:0] dest_id=operand_id;
 wire [15:0] dest_value=(!HOST_VALUE_REUSE&&host_mode)?host_value:state==DST_A?av:bv;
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
 // CNT selection and update are explicit; no general array address.
 wire [15:0] count_value=lc?regs[REG_CNT2]:regs[REG_CNT];
 wire [7:0] flags={regs[REG_R0][15],regs[REG_R0][0],count_value==0,cc[4:1],1'b0};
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
 deco32_i750_stat #(.ROM_BYTE_REUSE(STAT_ROM_BYTE_REUSE)) stat(.clk(clk),.reset(reset),.ctl_we(is_dest&&dest_id==REG_STAT_C),.table_we(is_dest&&dest_id==REG_STAT_RAM),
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
 wire [6:0] host_src_id=host_reg[6]?bsrc:asrc;
 wire [6:0] prefetch_id=host_accept?host_src_id:state==DECODE?asrc:bsrc;
 wire [1:0] prefetch_port=ram_port(prefetch_id);
 reg [8:0] prefetch_dram;
 always @* begin
  case(prefetch_port)
   2'd0:prefetch_dram=regs[REG_DRAM1][8:0];
   2'd1:prefetch_dram=regs[REG_DRAM2][8:0];
   2'd2:prefetch_dram=regs[REG_DRAM3][8:0];
   2'd3:prefetch_dram=regs[REG_DRAM4][8:0];
   default:prefetch_dram=9'bx;
  endcase
 end
 wire [8:0] prefetch_addr=(host_accept||state==DECODE)?prefetch_dram:snap[prefetch_port];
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
 dg_pocket_i750_valid_packed_step_p005 #(.FORWARD(1)) code_init(.clk(clk),.reset(reset),.we(code_load_we||code_dest_we),.wa(code_write_addr),.ra(code_prefetch),.valid(code_initialized));
 dg_pocket_i750_valid_packed_step_p005 #(.FORWARD(0)) ram_init(.clk(clk),.reset(reset),.we(ram_load_we||ram_dest_we),.wa(ram_write_addr),.ra(prefetch_addr),.valid(ram_read_valid));
 wire [47:0] code_read_word=code[pc];
 // Q009: GPRs, host-only pointer shadows and registers with no fixed
 // parallel read sink share one 32x16 async-read MLAB. Host pointer
 // shadow transactions happen only in host_accept; ordinary writes
 // happen only in DST_A/B. Read mux selects host pointer ONLY at accept.
 // R0, DRAM pointers, counts, pointer/control and DB outputs stay fixed.
 function automatic [4:0] ordinary_slot(input [6:0] id);
 begin
  if(id>=REG_R1&&id<=REG_R15)ordinary_slot={1'b0,id[3:0]};
  else case(id)
   REG_LCNT:ordinary_slot=5'd27;
   REG_SHIFT,REG_SHIFT_L,REG_SHIFT_R,REG_SHIFT_RL:ordinary_slot=5'd28;
   REG_STAT_C:ordinary_slot=5'd29;
   REG_STAT_HI:ordinary_slot=5'd30;
   REG_STAT_LO:ordinary_slot=5'd31;
   default:ordinary_slot=5'd0;
  endcase
 end endfunction
 wire [15:0] gpr_word;
 generate if(GPR_MLAB)begin:compact_gpr
  reg [31:1] valid;
  wire [4:0] ds=ordinary_slot(dest_id);
  wire hp_write=host_accept&&host_wr&&host_reg>=8'hc0&&slot<11;
  wire hp_read=host_accept&&!host_wr&&host_reg>=8'hc0;
  wire ordinary_write=!host_accept&&is_dest&&ds!=0;
  wire [4:0] wa=hp_write?{1'b1,slot}:ds;
  wire [4:0] ra=hp_read?{1'b1,slot}:ordinary_slot(source_id);
  wire write_shift=dest_id==REG_SHIFT_L||dest_id==REG_SHIFT_R||dest_id==REG_SHIFT_RL;
  wire [15:0] wd=hp_write?host_wdata:write_shift?shared_shift:dest_value;
  wire [15:0] raw;
  dg_q009_pb_register_mlab storage(.clk(clk),.we(!reset&&(hp_write||ordinary_write)),.wa(wa),.ra(ra),.wd(wd),.q(raw));
  wire [15:0] val=(ra!=0&&valid[ra])?raw:16'b0;
  always @(posedge clk)begin
   if(reset)valid<=0;
   else if(hp_write||ordinary_write)valid[wa]<=1;
  end
  assign gpr_word=val;
  // Host-only read IDs 96..127 select exact ptr_slot 0..10; share existing valid read.
  assign host_ptr_word=slot==10&&!valid[ra]?16'h3fff:val;
 end else begin:legacy_gpr
  assign gpr_word=regs[{3'b0,source_id[3:0]}];
  assign host_ptr_word=slot<11?ptr_mem[slot]:16'b0;
 end endgenerate
 // Host pointer reads and execution source reads are mutually exclusive.
 // Flatten their former separate case networks into a single 128-code
 // mux. Original IDs occupy 0..94, and the host pointer decode occupies
 // 96..127, so the mode bit never aliases an ordinary register.
 wire [6:0] read_id=(host_accept&&!host_wr&&host_reg>=8'hc0)?
                      {2'b11,host_reg[4:0]}:source_id;
 reg [15:0] shared_read_word;
 always @* begin
  case(read_id)
   REG_R1,REG_R2,REG_R3,REG_R4,REG_R5,REG_R6,REG_R7,REG_R8,REG_R9,REG_R10,REG_R11,REG_R12,REG_R13,REG_R14,REG_R15:shared_read_word=gpr_word;
   REG_R0:shared_read_word=regs[REG_R0];
   REG_DRAM1:shared_read_word=regs[REG_DRAM1];
   REG_DRAM2:shared_read_word=regs[REG_DRAM2];
   REG_DRAM3:shared_read_word=regs[REG_DRAM3];
   REG_DRAM4:shared_read_word=regs[REG_DRAM4];
   REG_CNT:shared_read_word=regs[REG_CNT];
   REG_CNT2:shared_read_word=regs[REG_CNT2];
   REG_IN1_C,REG_IN1_HI,REG_IN1_LO,REG_IN2_C,REG_IN2_HI,REG_IN2_LO,REG_OUT1_C,REG_OUT1_HI,REG_OUT1_LO,REG_OUT2_C,REG_OUT2_HI,REG_OUT2_LO:shared_read_word=pointer_shadow_word;
   REG_LCNT:shared_read_word=GPR_MLAB?gpr_word:regs[REG_LCNT];
   REG_SHIFT:shared_read_word=GPR_MLAB?gpr_word:regs[REG_SHIFT];
   REG_STAT_C:shared_read_word=GPR_MLAB?gpr_word:regs[REG_STAT_C];
   REG_STAT_HI:shared_read_word=GPR_MLAB?gpr_word:regs[REG_STAT_HI];
   REG_STAT_LO:shared_read_word=GPR_MLAB?gpr_word:regs[REG_STAT_LO];
   REG_NUL,REG_RESERVED:shared_read_word=16'hffff;
   REG_HWID:shared_read_word=16'hfffc;
   REG_ALU:shared_read_word=alu;
   REG_CC:shared_read_word={8'b0,flags};
   REG_PC:shared_read_word={7'b0,pc};
   REG_MCODE1:shared_read_word=host_mode?code_read_word[47:32]:insn[47:32];
   REG_MCODE2:shared_read_word=host_mode?code_read_word[31:16]:insn[31:16];
   REG_MCODE3:shared_read_word=host_mode?code_read_word[15:0]:insn[15:0];
   REG_PIXINT:shared_read_word=pixel_value;
   REG_PROF:shared_read_word=0;
   7'd98:shared_read_word=out_ptr[0][15:0];
   7'd99:shared_read_word=out_ptr[0][31:16];
   7'd102:shared_read_word=out_ptr[1][15:0];
   7'd103:shared_read_word=out_ptr[1][31:16];
   7'd106:shared_read_word=in_ptr[0][15:0];
   7'd107:shared_read_word=in_ptr[0][31:16];
   7'd110:shared_read_word=in_ptr[1][15:0];
   7'd111:shared_read_word=in_ptr[1][31:16];
   7'd114:shared_read_word=stat_position[18:3];
   7'd115:shared_read_word=stat_position[34:19];
   7'd116:shared_read_word=regs[REG_YEVEN_LO];
   7'd117:shared_read_word=regs[REG_YEVEN_HI];
   7'd118:shared_read_word=regs[REG_YODD_LO];
   7'd119:shared_read_word=regs[REG_YODD_HI];
   7'd120:shared_read_word=regs[REG_YPITCH];
   7'd122:shared_read_word=regs[REG_VU_LO];
   7'd123:shared_read_word=regs[REG_VU_HI];
   7'd124:shared_read_word=regs[REG_VUPITCH];
   7'd125:shared_read_word=regs[REG_VPITCH];
   7'd126:shared_read_word=regs[REG_VPTR_LO];
   7'd127:shared_read_word=regs[REG_VPTR_HI];
   7'd96,7'd97,7'd100,7'd101,7'd104,7'd105,7'd108,7'd109,7'd112,7'd113,7'd121:shared_read_word=host_ptr_word;
   REG_RAM1,REG_RAM1_INC,REG_RAM1_DEC,REG_RAM2,REG_RAM2_INC,REG_RAM2_DEC,REG_RAM3,REG_RAM3_INC,REG_RAM3_DEC,REG_RAM4,REG_RAM4_INC,REG_RAM4_DEC:shared_read_word=ram_read_valid?ram_read_word:16'b0;
   REG_IMM0,REG_IMM1,REG_IMM2,REG_IMM3,REG_IMM4,REG_IMM5,REG_IMM6,REG_IMM7:shared_read_word={13'b0,read_id[2:0]};
   default:shared_read_word=16'b0;
  endcase
 end
 task automatic src_finish(input [15:0] v,input second);
 begin if(host_mode)begin host_rdata<=v;host_done<=1;host_mode<=0;state<=running?FETCH:IDLE;end else if(second)begin bv<=v;state<=(adst==REG_NUL||adst==REG_RESERVED)?((bdst==REG_NUL||bdst==REG_RESERVED)?RETIRE:DST_B):DST_A;end else begin
 av<=v;
 // No second read or side effects for these source classes. Preserve duplicate-source semantics.
 if((!literal&&asrc==bsrc)||bsrc==REG_NUL||bsrc==REG_RESERVED||(bsrc>=REG_IMM0&&bsrc<=REG_IMM7))begin
  bv<=(!literal&&asrc==bsrc)?v:((bsrc>=REG_IMM0&&bsrc<=REG_IMM7)?{13'b0,bsrc[2:0]}:16'hffff);
  state<=(adst==REG_NUL||adst==REG_RESERVED)?((bdst==REG_NUL||bdst==REG_RESERVED)?RETIRE:DST_B):DST_A;
 end else state<=SRC_B;
 end end endtask
 wire [6:0] ram_step_id=is_source?source_id:dest_id;
 wire [1:0] ram_step_port=ram_port(ram_step_id);
 wire [8:0] ram_step_value=snap[ram_step_port]+(ram_mode(ram_step_id)==1?9'd1:9'h1ff);
 task automatic ram_effect(input [6:0] id);
 reg [1:0] p,m;begin p=ram_port(id);m=ram_mode(id);
 if(m!=0)begin
  case(p)
   2'd0:regs[REG_DRAM1]<={7'b0,ram_step_value};
   2'd1:regs[REG_DRAM2]<={7'b0,ram_step_value};
   2'd2:regs[REG_DRAM3]<={7'b0,ram_step_value};
   2'd3:regs[REG_DRAM4]<={7'b0,ram_step_value};
  endcase
 end
 end endtask
 // Q013: 12 pointer shadow/control words share one asynchronous 32x16
 // MLAB. Each physical pointer value remains in its original register.
 // Bank slot = {direction, port, C/HI/LO}. Shadow reads preserve old values
 // on low/high address updates; controls are read only in transfer phases.
 wire step_read=state==MEM_RD;
 wire step_mem_wr=state==MEM_WR;
 wire active_input=step_read||is_source;
 wire active_port=(step_read||step_mem_wr)?port_q:
                  is_source?(source_id==REG_IN2):
                  (dest_id==REG_OUT2||dest_id==REG_OUT2_INC);
 wire [31:0] step_addr=active_input?in_ptr[active_port]:out_ptr[active_port];
 wire use_pointer_control=step_read||step_mem_wr||
          (is_source&&(source_id==REG_IN1||source_id==REG_IN2))||
          (is_dest&&(dest_id==REG_OUT1||dest_id==REG_OUT2||
                     dest_id==REG_OUT1_INC||dest_id==REG_OUT2_INC));
 function automatic [3:0] pointer_slot(input [6:0] id);
 case(id)
  REG_IN1_C:pointer_slot=4'd0;
  REG_IN1_HI:pointer_slot=4'd1;
  REG_IN1_LO:pointer_slot=4'd2;
  REG_IN2_C:pointer_slot=4'd4;
  REG_IN2_HI:pointer_slot=4'd5;
  REG_IN2_LO:pointer_slot=4'd6;
  REG_OUT1_C:pointer_slot=4'd8;
  REG_OUT1_HI:pointer_slot=4'd9;
  REG_OUT1_LO:pointer_slot=4'd10;
  REG_OUT2_C:pointer_slot=4'd12;
  REG_OUT2_HI:pointer_slot=4'd13;
  REG_OUT2_LO:pointer_slot=4'd14;
  default:pointer_slot=4'd15;
 endcase
 endfunction
 wire [3:0] ptr_wa=pointer_slot(dest_id);
 wire ptr_we=!reset&&!host_accept&&is_dest&&ptr_wa!=15;
 wire read_hi_of_pair=is_dest&&(ptr_wa[1:0]==2'd2);
 wire read_lo_of_pair=is_dest&&(ptr_wa==4'd9||ptr_wa==4'd13);
 wire [3:0] ptr_ra=use_pointer_control?{!active_input,active_port,2'b00}:
           read_hi_of_pair?{ptr_wa[3:2],2'b01}:
           read_lo_of_pair?{ptr_wa[3:2],2'b10}:pointer_slot(source_id);
 reg [15:0] pointer_valid;
 reg last_pointer_we;
 reg [3:0] last_pointer_wa;
 reg [15:0] last_pointer_wd;
 wire [15:0] pointer_raw;
 always @(posedge clk)begin
  if(reset)begin pointer_valid<=0;last_pointer_we<=0;end
  else begin
   last_pointer_we<=ptr_we;
   if(ptr_we)begin
     pointer_valid[ptr_wa]<=1;
     last_pointer_wa<=ptr_wa;
     if(!POINTER_VALUE_REUSE)last_pointer_wd<=dest_value;
   end
  end
 end
 dg_q009_pb_register_mlab pointer_shadow_mlab(.clk(clk),.we(ptr_we),
     .wa({1'b0,ptr_wa}),.ra({1'b0,ptr_ra}),.wd(dest_value),.q(pointer_raw));
 wire [15:0] pointer_shadow_word=(last_pointer_we&&last_pointer_wa==ptr_ra)?
      (POINTER_VALUE_REUSE?ext_data:last_pointer_wd):pointer_valid[ptr_ra]?pointer_raw:16'd0;
 wire [15:0] step_ctl=pointer_shadow_word;
 wire step_4=step_read?step_ctl[3]:step_ctl[5];
 wire step_byte=step_ctl[0];
 // Sign extension of 3-bit negative magnitudes including -4.
 wire [31:0] step_delta=step_ctl[1]?
     (step_4?32'hfffffffc:step_byte?32'hffffffff:32'hfffffffe):
     (step_4?32'd4:step_byte?32'd1:32'd2);
 wire [31:0] step_sum=step_addr+step_delta;
 wire [31:0] step_next=!step_read&&step_ctl[2]?{step_addr[31:3],step_sum[2:0]}:step_sum;
 task automatic dst_finish(input second);begin if(host_mode)begin host_done<=1;host_mode<=0;state<=running?FETCH:IDLE;end else state<=(second||bdst==REG_NUL||bdst==REG_RESERVED)?RETIRE:DST_B;end endtask
 task automatic fault_stop;begin stopped<=1;busy<=0;stop_reason<=3;state<=IDLE;if(host_mode)begin host_done<=1;host_rdata<=16'hffff;host_mode<=0;end end endtask
 integer i;
 always @(posedge clk)begin
 // Pointer-shadow writes and external output transfers occupy disjoint
 // destination IDs/states. During pointer forwarding, ext_data is not
 // being sent on a write request; a following MEM_WR installs its own
 // payload before asserting mem_write. Generic default keeps old register.
 if(POINTER_VALUE_REUSE&&ptr_we)ext_data<=dest_value;
 retired<=0;micro_irq_event<=0;host_done<=0;irq_flags<=(host_clear?16'b0:irq_flags)|irq_events;
 if(reset)begin
  state<=IDLE;busy<=0;stopped<=0;stop_reason<=0;pc<=0;
  host_mode<=0;host_id<=0;if(!HOST_VALUE_REUSE)host_value<=0;host_rdata<=0;host_done<=0;control<=1;irq_flags<=0;
  if(!GPR_MLAB)for(i=0;i<11;i=i+1)ptr_mem[i]<=i==10?16'h3fff:0;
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
  end else if(host_reg>=8'hc0&&!host_wr)begin host_rdata<=shared_read_word;host_done<=1;end
  else begin
   host_mode<=1;if(!HOST_VALUE_REUSE)host_value<=host_wdata;else if(host_wr)av<=host_wdata;
   if(host_reg>=8'hc0)begin host_id<=pointer_id(host_reg[4:0]);if(!GPR_MLAB&&slot<11)ptr_mem[slot]<=host_wdata;end
   else host_id<=host_wr?(host_reg[6]?bdst:adst):host_src_id;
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
   port_q<=source_id==REG_IN2;ext_addr<=step_addr;byte_q<=step_ctl[0];src_second<=state==SRC_B;state<=MEM_RD;
  end else if(source_id==REG_STAT||source_id==REG_STAT_STOP)begin src_second<=state==SRC_B;state<=STAT_WAIT;end
  else begin
   if(source_id>=REG_RAM1&&source_id<=REG_RAM4_DEC)ram_effect(source_id);
   if(source_id==REG_PROF)prof_state<=!prof_state;
   src_finish(shared_read_word,state==SRC_B);
  end
 end
 MEM_RD:if(mem_valid)begin if(mem_fault)fault_stop;else begin in_ptr[port_q]<=step_next;src_finish(byte_q?{8'b0,mem_data[7:0]}:mem_data,src_second);end end
 STAT_WAIT:if(stat_done)begin if(stat_fault)fault_stop;else src_finish(stat_result,src_second);end
 DST_A,DST_B:begin
  if(dest_id>=REG_RAM1&&dest_id<=REG_RAM4_DEC)begin ram_effect(dest_id);dst_finish(state==DST_B);end
  else if(dest_id==REG_OUT1||dest_id==REG_OUT2)begin
   port_q<=dest_id==REG_OUT2;ext_addr<=step_addr;byte_q<=step_ctl[0];
   ext_data<=step_ctl[4]?((dest_value&16'hfefe)|(step_ctl[3]?16'h0101:0)):dest_value;
   dst_second<=state==DST_B;state<=MEM_WR;
  end else begin
   case(dest_id)
    REG_NUL,REG_RESERVED:;
    REG_MADDR:begin code[dest_value[8:0]]<={regs[REG_MCODE1],regs[REG_MCODE2],regs[REG_MCODE3]};end
    REG_PC:begin if(host_mode)begin pc<=dest_value[8:0];pending_valid<=0;end else begin pending_valid<=1;pending_pc<=dest_value[8:0];end end
    REG_CC:cc<=dest_value&16'h001e;
    REG_OUT1_INC:out_ptr[0]<=step_next;
    REG_OUT2_INC:out_ptr[1]<=step_next;
    REG_SHIFT_L,REG_SHIFT_R,REG_SHIFT_RL:if(!GPR_MLAB)regs[REG_SHIFT]<=shared_shift;
    
    
    
    REG_IN1_LO:in_ptr[0]<={pointer_shadow_word,dest_value};
    REG_IN2_LO:in_ptr[1]<={pointer_shadow_word,dest_value};
    REG_OUT1_LO:out_ptr[0]<={pointer_shadow_word,dest_value};
    REG_OUT2_LO:out_ptr[1]<={pointer_shadow_word,dest_value};
    REG_OUT1_HI:out_ptr[0]<={dest_value,pointer_shadow_word};
    REG_OUT2_HI:out_ptr[1]<={dest_value,pointer_shadow_word};
    REG_CNT:regs[REG_CNT]<=dest_value;
    REG_CNT2:regs[REG_CNT2]<=dest_value;
    REG_DRAM1:regs[REG_DRAM1]<={7'b0,dest_value[8:0]};
    REG_DRAM2:regs[REG_DRAM2]<={7'b0,dest_value[8:0]};
    REG_DRAM3:regs[REG_DRAM3]<={7'b0,dest_value[8:0]};
    REG_DRAM4:regs[REG_DRAM4]<={7'b0,dest_value[8:0]};
    REG_LCNT:if(!GPR_MLAB)regs[REG_LCNT]<=dest_value;
    REG_MCODE1:regs[REG_MCODE1]<=dest_value;
    REG_MCODE2:regs[REG_MCODE2]<=dest_value;
    REG_MCODE3:regs[REG_MCODE3]<=dest_value;
    REG_R0:regs[REG_R0]<=dest_value;
    REG_SHIFT:if(!GPR_MLAB)regs[REG_SHIFT]<=dest_value;
    REG_STAT_C:if(!GPR_MLAB)regs[REG_STAT_C]<=dest_value;
    REG_STAT_HI:if(!GPR_MLAB)regs[REG_STAT_HI]<=dest_value;
    REG_STAT_LO:if(!GPR_MLAB)regs[REG_STAT_LO]<=dest_value;
    REG_VPITCH:regs[REG_VPITCH]<=dest_value;
    REG_VPTR_HI:regs[REG_VPTR_HI]<=dest_value;
    REG_VPTR_LO:regs[REG_VPTR_LO]<=dest_value;
    REG_VUPITCH:regs[REG_VUPITCH]<=dest_value;
    REG_VU_HI:regs[REG_VU_HI]<=dest_value;
    REG_VU_LO:regs[REG_VU_LO]<=dest_value;
    REG_YEVEN_HI:regs[REG_YEVEN_HI]<=dest_value;
    REG_YEVEN_LO:regs[REG_YEVEN_LO]<=dest_value;
    REG_YODD_HI:regs[REG_YODD_HI]<=dest_value;
    REG_YODD_LO:regs[REG_YODD_LO]<=dest_value;
    REG_YPITCH:regs[REG_YPITCH]<=dest_value;
    REG_R1:if(!GPR_MLAB)regs[REG_R1]<=dest_value;
    REG_R2:if(!GPR_MLAB)regs[REG_R2]<=dest_value;
    REG_R3:if(!GPR_MLAB)regs[REG_R3]<=dest_value;
    REG_R4:if(!GPR_MLAB)regs[REG_R4]<=dest_value;
    REG_R5:if(!GPR_MLAB)regs[REG_R5]<=dest_value;
    REG_R6:if(!GPR_MLAB)regs[REG_R6]<=dest_value;
    REG_R7:if(!GPR_MLAB)regs[REG_R7]<=dest_value;
    REG_R8:if(!GPR_MLAB)regs[REG_R8]<=dest_value;
    REG_R9:if(!GPR_MLAB)regs[REG_R9]<=dest_value;
    REG_R10:if(!GPR_MLAB)regs[REG_R10]<=dest_value;
    REG_R11:if(!GPR_MLAB)regs[REG_R11]<=dest_value;
    REG_R12:if(!GPR_MLAB)regs[REG_R12]<=dest_value;
    REG_R13:if(!GPR_MLAB)regs[REG_R13]<=dest_value;
    REG_R14:if(!GPR_MLAB)regs[REG_R14]<=dest_value;
    REG_R15:if(!GPR_MLAB)regs[REG_R15]<=dest_value;
    default:;
   endcase
   dst_finish(state==DST_B);
  end
 end
 MEM_WR:if(mem_valid)begin if(mem_fault)fault_stop;else begin out_ptr[port_q]<=step_next;dst_finish(dst_second);end end
 RETIRE:begin
  if(insn[36])begin if(lc)regs[REG_CNT2]<=count_value-1'b1;else regs[REG_CNT]<=count_value-1'b1;end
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
// Q012: native MLAB asynchronous read ports with edge capture. One MLAB
// mirrors the old mask for read/modify/write, the other mirrors consumer mask.
// Logical state updates on the actual we edge; read sees the preceding state
// plus explicit same-edge forwarding only for FORWARD=1. No bypass buffers
// or delayed-write ownership needed. All groups lazily invalidated on reset.
module dg_pocket_i750_valid_packed_step_p005 #(parameter FORWARD=0)(input wire clk,reset,we,input wire [8:0] wa,ra,output reg valid);
 reg [31:0] groups;
 wire [15:0] old_raw,read_raw;
 wire [15:0] mask=(groups[wa[8:4]]?old_raw:16'b0)|(16'b1<<wa[3:0]);
 wire write_enable=we&&!reset;
 dg_q009_pb_register_mlab update_masks(.clk(clk),.we(write_enable),.wa(wa[8:4]),.ra(wa[8:4]),.wd(mask),.q(old_raw));
 dg_q009_pb_register_mlab consumer_masks(.clk(clk),.we(write_enable),.wa(wa[8:4]),.ra(ra[8:4]),.wd(mask),.q(read_raw));
 always @(posedge clk)begin
  if(reset)groups<=0;
  else if(we)groups[wa[8:4]]<=1;
  valid<=(FORWARD&&write_enable&&wa==ra)||(groups[ra[8:4]]&&read_raw[ra[3:0]]);
 end
endmodule

module dg_q009_pb_register_mlab(input wire clk,we,input wire [4:0] wa,ra,input wire [15:0] wd,output wire [15:0] q);
`ifdef SIMULATION
 reg [15:0] mem[0:31];
 always @(posedge clk)if(we)mem[wa]<=wd;
 assign q=mem[ra];
`else
 altdpram #(.width(16),.widthad(5),.numwords(32),
   .intended_device_family("Cyclone V"),.ram_block_type("MLAB"),
   .lpm_type("altdpram"),.use_eab("ON"),
   .indata_reg("INCLOCK"),.wraddress_reg("INCLOCK"),.wrcontrol_reg("INCLOCK"),
   .rdaddress_reg("UNREGISTERED"),.rdcontrol_reg("UNREGISTERED"),
   .outdata_reg("UNREGISTERED"),.read_during_write_mode_mixed_ports("DONT_CARE"),
   .width_byteena(1)) ram(
   .wren(we),.data(wd),.wraddress(wa),.inclock(clk),.inclocken(1'b1),
   .rden(1'b1),.rdaddress(ra),.wraddressstall(1'b0),.rdaddressstall(1'b0),
   .byteena(1'b1),.outclock(clk),.outclocken(1'b1),.aclr(1'b0),.sclr(1'b0),.q(q));
`endif
endmodule

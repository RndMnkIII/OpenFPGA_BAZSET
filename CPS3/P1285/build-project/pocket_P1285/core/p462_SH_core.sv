`ifndef VERILATOR_KEEP_CPU
/* verilator tracing_off */
`endif
module SH_core
#(
	parameter bit VER=1,             // 0-SH1, 1-SH2
	parameter bit PHASE_LONG_PATHS=0
)
 (
	input             CLK,
	input             RST_N,
	input             CE,
	input             EN,
	
	input             RES_N,
	input             NMI_N,
	
	output     [31:0] BUS_A,
	input      [31:0] BUS_DI,
	output     [31:0] BUS_DO,
	output            BUS_WR,
	output      [3:0] BUS_BA,
	output            BUS_REQ,
	output            BUS_ID,	//instruction=1,data=0
	output            BUS_TAS,
	input             BUS_WAIT,
	
	output      [1:0] MAC_SEL,
	output      [3:0] MAC_OP,
	output            MAC_S,
	output            MAC_WE,
	
	input       [3:0] INT_LVL,
	input       [7:0] INT_VEC,
	input             INT_REQ,
	output      [3:0] INT_MASK,
	output            INT_ACK,
	output            INT_ACP,
	
	output            VECT_REQ,
	input             VECT_WAIT,
	
	output            SLEEP
`ifdef DEBUG
	                  ,
	output     [31:0] DBG_BUS_A,
	output			   ILI,
	
	input       [4:0] DBG_REGN,
	output     [31:0] DBG_REGQ,
	input             DBG_RUN,
	output            DBG_BREAK
`endif
);
	
	import SH2_PKG::*;

	//CPU registers
	bit [31: 0] PC;
	bit [31: 0] GBR;
	bit [31: 0] VBR;
	SR_t        SR;

`ifdef VERILATOR_KEEP_CPU
	bit [31:0] R0_RAW;
	bit [31:0] R1_RAW;
	bit [31:0] R2_RAW;
	bit [31:0] R3_RAW;
	bit [31:0] R4_RAW;
	bit [31:0] R5_RAW;
	bit [31:0] R6_RAW;
	bit [31:0] R7_RAW;
	bit [31:0] R8_RAW;
	bit [31:0] R9_RAW;
	bit [31:0] R10_RAW;
	bit [31:0] R11_RAW;
	bit [31:0] R12_RAW;
	bit [31:0] R13_RAW;
	bit [31:0] R14_RAW;
	bit [31:0] R15_RAW;
	bit [31:0] PR_RAW;
`endif
	
	PipelineState_t PIPE;
	bit         IF_STALL;
	bit         ID_STALL;
	bit         EX_STALL;
	bit [31: 0] RD_SAVE;
	bit [ 2: 0] STATE;
	DecInstr_t  ID_DECI;
	bit [ 2: 0] ID_LST;
	bit         ID_SLP;
	bit         SLP;
	bit [31: 0] ALU_RES;
	bit         ALU_T;
	SR_t        SR_NEW;
	bit         SR_T;
	bit         INT_REQ_LATCH;
	bit [ 3: 0] INT_LVL_LATCH;
	
	bit         MA_ACTIVE;
	bit         IF_ACTIVE;
	bit         VECT_ACTIVE;
	bit         INST_SPLIT;
	bit         MAWB_STALL;
	bit         IFID_STALL;
	bit         BR_COND;
	// synopsys translate_off
	bit         LOAD_SPLIT;
	// synopsys translate_on
	
	
	//Register file
	bit [ 4: 0] REGS_RAN;
	bit [ 4: 0] REGS_RBN;
	bit [31: 0] REGS_RAQ;
	bit [31: 0] REGS_RBQ;
	bit [31: 0] REGS_R0Q;
	
	bit [ 4: 0] REGS_WAN;
	bit [31: 0] REGS_WAD;
	bit         REGS_WAE;
	bit [ 4: 0] REGS_WBN;
	bit [31: 0] REGS_WBD;
	bit         REGS_WBE;
	
`ifdef DEBUG
	assign REGS_RAN = EN ? ID_DECI.RA.N : DBG_REGN;
`else
	assign REGS_RAN = ID_DECI.RA.N;
`endif
	assign REGS_RBN = ID_DECI.RB.N;
	
	SH2_regfile regfile (
		.CLK     ( CLK      ),
		.RST_N   ( RST_N    ),
		.CE      ( CE       ),
		.EN      ( EN       ),
		.WA_ADDR ( REGS_WAN ),
		.WA_D    ( REGS_WAD ),
		.WAE     ( REGS_WAE ),
		.WB_ADDR ( REGS_WBN ),
		.WB_D    ( REGS_WBD ),
		.WBE     ( REGS_WBE ),
		.RA_ADDR ( REGS_RAN ),
		.RA_Q    ( REGS_RAQ ),
		.RB_ADDR ( REGS_RBN ),
		.RB_Q    ( REGS_RBQ ),
		.R0_Q    ( REGS_R0Q )
`ifdef VERILATOR_KEEP_CPU
	                  ,
		.TRACE_R0 ( R0_RAW  ),
		.TRACE_R1 ( R1_RAW  ),
		.TRACE_R2 ( R2_RAW  ),
		.TRACE_R3 ( R3_RAW  ),
		.TRACE_R4 ( R4_RAW  ),
		.TRACE_R5 ( R5_RAW  ),
		.TRACE_R6 ( R6_RAW  ),
		.TRACE_R7 ( R7_RAW  ),
		.TRACE_R8 ( R8_RAW  ),
		.TRACE_R9 ( R9_RAW  ),
		.TRACE_R10( R10_RAW ),
		.TRACE_R11( R11_RAW ),
		.TRACE_R12( R12_RAW ),
		.TRACE_R13( R13_RAW ),
		.TRACE_R14( R14_RAW ),
		.TRACE_R15( R15_RAW ),
		.TRACE_PR ( PR_RAW  )
`endif
	);

	
	//**********************************************************
	//PC
	//**********************************************************
	wire PC_STALL = (MA_ACTIVE & BUS_WAIT) | (IF_ACTIVE & BUS_WAIT) | (VECT_ACTIVE & VECT_WAIT) | INST_SPLIT | IFID_STALL;
	bit [31: 0] NPC;
	always @(posedge CLK or negedge RST_N) begin
		if (!RST_N) begin
			NPC <= '0;
		end
		else if (!RES_N) begin
			NPC <= '0;
		end
		else if (EN && CE) begin
			if (PIPE.EX.DI.PCW && !EX_STALL) begin
				NPC <= PHASE_LONG_PATHS ? p21_pc_target : ALU_RES;
			end else if (!PC_STALL && !ID_SLP && !SLP) begin
				NPC <= PC + 2;
			end
		end
	end
	
	assign PC = NPC;

	wire LOAD_ISSUE = (PIPE.EX.DI.MEM.R | (PIPE.EX.DI.MAC.R & ~PIPE.EX.DI.MEM.W)) & ((PIPE.EX.DI.RA.W & PIPE.EX.DI.RA.N == ID_DECI.RA.N & ID_DECI.RA.R) |
	                                                                                 (PIPE.EX.DI.RA.W & PIPE.EX.DI.RA.N == ID_DECI.RB.N & ID_DECI.RB.R) |
	                                                                                 (PIPE.EX.DI.RA.W & PIPE.EX.DI.RA.N ==         5'd0 & ID_DECI.R0R));
	wire INST_ISSUE = ((IFID_STALL & ~PC[1]) | ~PIPE.ID.PC[1]) & (PIPE.EX.DI.MEM.R | PIPE.EX.DI.MEM.W | PIPE.EX.DI.MAC.R | PIPE.EX.DI.MAC.W) & ~(ID_DECI.BR.BI & ID_DECI.BR.BT == UCB & ID_DECI.IMMT == SIMM12);
	
	always @(posedge CLK or negedge RST_N) begin
		if (!RST_N) begin
			MA_ACTIVE <= 0;
			IF_ACTIVE <= 0;
			VECT_ACTIVE <= 0;
			INST_SPLIT <= 0;
			MAWB_STALL <= 0;
			// synopsys translate_off
			LOAD_SPLIT <= 0;
			// synopsys translate_on
		end
		else if (!RES_N) begin
			MA_ACTIVE <= 0;
			IF_ACTIVE <= 0;
			INST_SPLIT <= 0;
			MAWB_STALL <= 0;
		end
		else if (EN && CE) begin
			// synopsys translate_off
			if (LOAD_ISSUE && !INST_SPLIT && (!MA_ACTIVE || !BUS_WAIT) && (STATE == 3'd0) && !EX_STALL) begin
				LOAD_SPLIT <= 1;
			end else if (INST_SPLIT && (!MA_ACTIVE || !BUS_WAIT)) begin
				LOAD_SPLIT <= 0;
			end
			// synopsys translate_on
			
			if ((PIPE.EX.DI.MEM.R || PIPE.EX.DI.MEM.W || PIPE.EX.DI.MAC.R || PIPE.EX.DI.MAC.W) && !INST_SPLIT && (!IF_ACTIVE || !BUS_WAIT) && !(VECT_ACTIVE && VECT_WAIT)) begin
				MA_ACTIVE <= 1;
			end else if (!BUS_WAIT && MA_ACTIVE) begin
				MA_ACTIVE <= 0;
			end
			
			if ((PC[1] && (!MA_ACTIVE || !BUS_WAIT) && !IFID_STALL && !EX_STALL) || (PIPE.EX.BC && (!MA_ACTIVE || !BUS_WAIT))) begin
				IF_ACTIVE <= 1;
			end else if (!BUS_WAIT && IF_ACTIVE && !PC_STALL) begin
				IF_ACTIVE <= 0;
			end
			
			if (PIPE.EX.DI.VECR && !INST_SPLIT && (!IF_ACTIVE || !BUS_WAIT) && (!MA_ACTIVE || !BUS_WAIT)) begin
				VECT_ACTIVE <= 1;
			end else if (!VECT_WAIT && VECT_ACTIVE) begin
				VECT_ACTIVE <= 0;
			end
			
			if ((INST_ISSUE && !INST_SPLIT && (!MA_ACTIVE || !BUS_WAIT) && (!IFID_STALL || STATE == ID_LST)) ||
				 (LOAD_ISSUE && !INST_SPLIT && (!MA_ACTIVE || !BUS_WAIT) && (STATE == 3'd0) && !EX_STALL)) begin
				INST_SPLIT <= 1;
			end else if (INST_SPLIT && (!MA_ACTIVE || !BUS_WAIT)) begin
				INST_SPLIT <= 0;
			end
			
			if (INST_SPLIT && (!MA_ACTIVE || !BUS_WAIT)) begin
				MAWB_STALL <= 1;
			end else if (MAWB_STALL && (!IF_ACTIVE || !BUS_WAIT)) begin
				MAWB_STALL <= 0;
			end
		end
	end
	
	wire BUS_STALL = (MA_ACTIVE & BUS_WAIT) | (IF_ACTIVE & BUS_WAIT) | (VECT_ACTIVE & VECT_WAIT);
	
	
	//**********************************************************
	// IF stage
	//**********************************************************
	assign IF_STALL = BUS_STALL | INST_SPLIT | IFID_STALL;
	
	wire       INT_BLOCKED = PIPE.EX.DI.IBI;
	IFtoID_t   SAVE_ID;
	always @(posedge CLK or negedge RST_N) begin
		bit [15: 0] SAVE_IR;
		bit [15: 0] NEW_IR;
		
		if (!RST_N) begin
			PIPE.ID.IR <= 16'h0009;
			PIPE.ID.PC <= '0;
			SAVE_IR <= '0;
			INT_REQ_LATCH <= 0;
			INT_LVL_LATCH <= '0;
		end
		else if (!RES_N) begin
			PIPE.ID.IR <= {8'hF0,6'b000000,NMI_N,1'b0};
			PIPE.ID.PC <= '0;
			SAVE_IR <= '0;
			INT_REQ_LATCH <= 0;
			INT_LVL_LATCH <= '0;
		end
		else if (EN && CE) begin
			if (!PC[1] || PIPE.MA.BC) begin
				NEW_IR = PC[1] ? BUS_DI[15:0] : BUS_DI[31:16];
			end
			else begin
				NEW_IR = SAVE_IR;
			end
			
			if (ID_SLP || SLP) begin
				NEW_IR = 16'h0009;
			end
				
			if (!IF_STALL) begin
				if (!PC[1] || PIPE.MA.BC) begin
					SAVE_IR <= BUS_DI[15:0];
				end
				
				if (ID_LST == 3'd0) begin
					PIPE.ID.IR <= NEW_IR;
					PIPE.ID.PC <= PC;
				end
				else begin
					SAVE_ID.IR <= NEW_IR;
					SAVE_ID.PC <= PC;
				end
				
			end
			
			if (!ID_STALL) begin
				if (INT_REQ && !INT_BLOCKED && !ID_DELAY_SLOT && !IFID_STALL && !INT_REQ_LATCH) begin
					INT_REQ_LATCH <= 1;
					INT_LVL_LATCH <= INT_LVL;
				end else if (STATE == 3'd5 && INT_REQ_LATCH) begin
					INT_REQ_LATCH <= 0;
				end
			
				if ((ID_LST != 3'd0) && (STATE == ID_LST)) begin
					PIPE.ID <= SAVE_ID;
				end
			end
		end
	end

	//**********************************************************
	//ID stage
	//**********************************************************
	assign ID_STALL = BUS_STALL | INST_SPLIT;
	
	wire ID_DELAY_SLOT = ~PIPE.EX.DI.BR.BI & (PIPE.EX.DI.BR.BT == CB | PIPE.EX.DI.BR.BT == UCB);
	
	// In phased integrations INT_REQ is resolved and registered on CE_F.  Do
	// not drive it through the complete ID/ALU/PIPE.ID cone into the following
	// CE_R boundary.  The existing architectural request/level latch captures
	// it at that CE_R instruction boundary and injects it on the next one.  An
	// asynchronous interrupt may therefore be recognized one instruction later,
	// which is architecturally legal; once latched, exception sequencing is
	// unchanged.  Non-phased users retain the original zero-added-latency path.
	wire INT_INJECT = ((PHASE_LONG_PATHS ? 1'b0 : INT_REQ && !INT_BLOCKED) ||
	                   INT_REQ_LATCH) && !ID_DELAY_SLOT && !IFID_STALL;
	wire [15:0] DEC_IR_NORM = PIPE.EX.DI.ILI ? 16'hF204 :
									ID_DELAY_SLOT && !PIPE.EX.DI.BR.BD ? 16'h0009 :
									IFID_STALL ? PIPE.EX.IR : PIPE.ID.IR;
	wire [15:0] DEC_IR = INT_INJECT ? 16'hF100 : DEC_IR_NORM;

	// Keep the constant interrupt pseudo-opcode out of the variable decoder
	// cone.  This is equivalent to Decode(DEC_IR): the F100 branch ignores BC
	// and VER, but it shortens the CE_F INT_REQ -> CE_R pipeline path from a
	// full instruction decode to a mux over the eight exception states.
	DecInstr_t ID_DECI_NORM_RAW, ID_DECI_NORM, ID_DECI_INT;
	wire BR_COND_NORM, BR_COND_INT;
	assign ID_DECI_NORM_RAW = Decode(DEC_IR_NORM, STATE, 1'b0, VER);
	assign ID_DECI_INT = Decode(16'hF100, STATE, 1'b0, VER);

	// F100 never has a conditional (CB) branch.  Keep the normal instruction's
	// bypass and branch-decode cone independent of INT_INJECT; otherwise the
	// CE_F interrupt request traverses the normal decoder twice before the next
	// CE_R.  The interrupt branch is UCB only (STATE 6), so selecting its already
	// decoded condition afterwards is cycle-for-cycle equivalent.
	// P664: capture the EX-produced T bit on the intervening fabric edge.
	// Only the forwarded conditional branch uses it; architectural SR write
	// and nonphased configurations are unchanged.
	(* preserve *) logic p664_forward_t_q;
	always @(posedge CLK or negedge RST_N) begin
	    if (!RST_N) p664_forward_t_q <= 1'b0;
	    else p664_forward_t_q <= SR_NEW.T;
	end
`ifdef SIMULATION
	always @(posedge CLK) if (PHASE_LONG_PATHS && RST_N && RES_N && EN && CE && BP_T_EXID)
	    if (p664_forward_t_q !== SR_NEW.T)
	        $fatal(1,"P664 forwarded branch T not stable at CE");
`endif
	wire BP_T_EXID = ID_DECI_NORM_RAW.BR.BI & ID_DECI_NORM_RAW.BR.BT == CB & PIPE.EX.DI.CTRL.W & PIPE.EX.DI.CTRL.S == SR_;
	always_comb begin
		if (BP_T_EXID) begin
			SR_T = PHASE_LONG_PATHS ? p664_forward_t_q : SR_NEW.T;
		end
		else begin
			SR_T = SR.T;
		end
	end
	assign BR_COND_NORM = ID_DECI_NORM_RAW.BR.BI &
	                      ((SR_T == ID_DECI_NORM_RAW.BR.BCV) |
	                       (ID_DECI_NORM_RAW.BR.BT == UCB));
	// F100 asserts BI only for its unconditional STATE-6 branch.
	assign BR_COND_INT = ID_DECI_INT.BR.BI;
	assign BR_COND = INT_INJECT ? BR_COND_INT : BR_COND_NORM;
	always_comb begin
		ID_DECI_NORM = ID_DECI_NORM_RAW;
		if (ID_DECI_NORM_RAW.BR.BI && ID_DECI_NORM_RAW.BR.BT == CB) begin
			ID_DECI_NORM.PCW = BR_COND_NORM;
			ID_DECI_NORM.LST = {2'b00,BR_COND_NORM};
		end
	end
	assign ID_DECI = INT_INJECT ? ID_DECI_INT : ID_DECI_NORM;
	// The IF-stage controls are the only decoded fields feeding back into the
	// ID input registers on this same CE.  Express the F100 values explicitly
	// instead of routing INT_INJECT through the complete DecInstr_t mux: the
	// interrupt pseudo-op is never SLEEP and always has last state seven.
	assign ID_LST = INT_INJECT ? 3'd7 : ID_DECI_NORM.LST;
	assign ID_SLP = !INT_INJECT && ID_DECI_NORM.SLP;

	wire [ 2: 0] NEXT_STATE = STATE == ID_LST ? 3'd0 : STATE + 3'd1;
	always @(posedge CLK or negedge RST_N) begin
		bit INT_REQ_OLD;
		
		if (!RST_N) begin
			PIPE.EX.IR <= '0;
			PIPE.EX.PC <= '0;
			PIPE.EX.DI <= DECI_RESET;
			PIPE.EX.RA <= '0;
			PIPE.EX.RB <= '0;
			PIPE.EX.R0 <= '0;
			PIPE.EX.BC <= 0;
			STATE <= '0;
			IFID_STALL <= 0;
			SLP <= 1;
		end
		else if (!RES_N) begin
			PIPE.EX.IR <= '0;
			PIPE.EX.PC <= '0;
			PIPE.EX.DI <= DECI_RESET;
			PIPE.EX.RA <= '0;
			PIPE.EX.RB <= '0;
			PIPE.EX.R0 <= '0;
			PIPE.EX.BC <= 0;
			STATE <= '0;
			IFID_STALL <= 0;
			SLP <= 0;
		end
		else if (EN && CE) begin
			if (!ID_STALL) begin
				PIPE.EX.IR <= DEC_IR;
				PIPE.EX.PC <= PIPE.ID.PC;
				PIPE.EX.DI <= ID_DECI;
				PIPE.EX.RA <= REGS_RAQ;
				PIPE.EX.RB <= REGS_RBQ;
				PIPE.EX.R0 <= REGS_R0Q;
				PIPE.EX.BC <= BR_COND;
				STATE <= NEXT_STATE;
				IFID_STALL <= |NEXT_STATE;
				
				if (ID_SLP) SLP <= 1;
				if (SLP && INT_REQ) SLP <= 0;
			end
		end
	end
	
	//**********************************************************
	//EX stage
	//**********************************************************
	//Bypassing datapath
	wire BP_A_EXEX_raw = ((PIPE.EX.DI.RA.N == PIPE.MA.DI.RA.N) & PIPE.EX.DI.RA.R & PIPE.MA.DI.RA.W & !((PIPE.MA.DI.MEM.R & !PIPE.MA.DI.MAC.W) | (PIPE.MA.DI.MAC.R & !PIPE.MA.DI.MEM.W))) |
						  ((PIPE.EX.DI.RA.N == PIPE.MA.DI.RB.N) & PIPE.EX.DI.RA.R & PIPE.MA.DI.RB.W & (PIPE.MA.DI.RA.N != PIPE.MA.DI.RB.N | !PIPE.MA.DI.RA.W));
	wire BP_B_EXEX_raw = ((PIPE.EX.DI.RB.N == PIPE.MA.DI.RA.N) & PIPE.EX.DI.RB.R & PIPE.MA.DI.RA.W & !((PIPE.MA.DI.MEM.R & !PIPE.MA.DI.MAC.W) | (PIPE.MA.DI.MAC.R & !PIPE.MA.DI.MEM.W))) |
						  ((PIPE.EX.DI.RB.N == PIPE.MA.DI.RB.N) & PIPE.EX.DI.RB.R & PIPE.MA.DI.RB.W & (PIPE.MA.DI.RA.N != PIPE.MA.DI.RB.N | !PIPE.MA.DI.RA.W));
	wire BP_C_EXEX_raw = ((5'd0            == PIPE.MA.DI.RA.N) & PIPE.EX.DI.R0R  & PIPE.MA.DI.RA.W & !((PIPE.MA.DI.MEM.R & !PIPE.MA.DI.MAC.W) | (PIPE.MA.DI.MAC.R & !PIPE.MA.DI.MEM.W))) |
						  ((5'd0            == PIPE.MA.DI.RB.N) & PIPE.EX.DI.R0R  & PIPE.MA.DI.RB.W & (PIPE.MA.DI.RA.N != 5'd0            | !PIPE.MA.DI.RA.W));
	
	wire BP_A_MAEX_raw = ((PIPE.EX.DI.RA.N == PIPE.WB.DI.RA.N) & PIPE.EX.DI.RA.R & PIPE.WB.DI.RA.W & !((PIPE.WB.DI.MEM.R & !PIPE.WB.DI.MAC.W) | (PIPE.WB.DI.MAC.R & !PIPE.WB.DI.MEM.W))) |
						  ((PIPE.EX.DI.RA.N == PIPE.WB.DI.RB.N) & PIPE.EX.DI.RA.R & PIPE.WB.DI.RB.W);
	wire BP_B_MAEX_raw = ((PIPE.EX.DI.RB.N == PIPE.WB.DI.RA.N) & PIPE.EX.DI.RB.R & PIPE.WB.DI.RA.W & !((PIPE.WB.DI.MEM.R & !PIPE.WB.DI.MAC.W) | (PIPE.WB.DI.MAC.R & !PIPE.WB.DI.MEM.W))) |
						  ((PIPE.EX.DI.RB.N == PIPE.WB.DI.RB.N) & PIPE.EX.DI.RB.R & PIPE.WB.DI.RB.W);
	wire BP_C_MAEX_raw = ((5'd0            == PIPE.WB.DI.RA.N) & PIPE.EX.DI.R0R  & PIPE.WB.DI.RA.W & !((PIPE.WB.DI.MEM.R & !PIPE.WB.DI.MAC.W) | (PIPE.WB.DI.MAC.R & !PIPE.WB.DI.MEM.W))) |
						  ((5'd0            == PIPE.WB.DI.RB.N) & PIPE.EX.DI.R0R  & PIPE.WB.DI.RB.W);
	
	wire BP_A_WBEXA_raw = (PIPE.EX.DI.RA.N == PIPE.WB2.DI.RA.N) & PIPE.EX.DI.RA.R & PIPE.WB2.DI.RA.W;
	wire BP_A_WBEXB_raw = (PIPE.EX.DI.RA.N == PIPE.WB2.DI.RB.N) & PIPE.EX.DI.RA.R & PIPE.WB2.DI.RB.W;  
	wire BP_B_WBEXA_raw = (PIPE.EX.DI.RB.N == PIPE.WB2.DI.RA.N) & PIPE.EX.DI.RB.R & PIPE.WB2.DI.RA.W;
	wire BP_B_WBEXB_raw = (PIPE.EX.DI.RB.N == PIPE.WB2.DI.RB.N) & PIPE.EX.DI.RB.R & PIPE.WB2.DI.RB.W;
	wire BP_C_WBEXA_raw = (5'd0            == PIPE.WB2.DI.RA.N) & PIPE.EX.DI.R0R  & PIPE.WB2.DI.RA.W;
	wire BP_C_WBEXB_raw = (5'd0            == PIPE.WB2.DI.RB.N) & PIPE.EX.DI.R0R  & PIPE.WB2.DI.RB.W;
	
	wire BP_A_MALD_raw = (PIPE.EX.DI.RA.N == PIPE.MA.DI.RA.N)  & PIPE.EX.DI.RA.R & PIPE.MA.DI.RA.W & ((PIPE.MA.DI.MEM.R & !PIPE.MA.DI.MAC.W) | (PIPE.MA.DI.MAC.R & !PIPE.MA.DI.MEM.W));
	wire BP_B_MALD_raw = (PIPE.EX.DI.RB.N == PIPE.MA.DI.RA.N)  & PIPE.EX.DI.RB.R & PIPE.MA.DI.RA.W & ((PIPE.MA.DI.MEM.R & !PIPE.MA.DI.MAC.W) | (PIPE.MA.DI.MAC.R & !PIPE.MA.DI.MEM.W));
	wire BP_C_MALD_raw = (5'd0            == PIPE.MA.DI.RA.N)  & PIPE.EX.DI.R0R  & PIPE.MA.DI.RA.W & ((PIPE.MA.DI.MEM.R & !PIPE.MA.DI.MAC.W) | (PIPE.MA.DI.MAC.R & !PIPE.MA.DI.MEM.W));
						  
	wire BP_A_WBLD_raw = (PIPE.EX.DI.RA.N == PIPE.WB.DI.RA.N)  & PIPE.EX.DI.RA.R & PIPE.WB.DI.RA.W & ((PIPE.WB.DI.MEM.R & !PIPE.WB.DI.MAC.W) | (PIPE.WB.DI.MAC.R & !PIPE.WB.DI.MEM.W));
	wire BP_B_WBLD_raw = (PIPE.EX.DI.RB.N == PIPE.WB.DI.RA.N)  & PIPE.EX.DI.RB.R & PIPE.WB.DI.RA.W & ((PIPE.WB.DI.MEM.R & !PIPE.WB.DI.MAC.W) | (PIPE.WB.DI.MAC.R & !PIPE.WB.DI.MEM.W));
	wire BP_C_WBLD_raw = (5'd0            == PIPE.WB.DI.RA.N)  & PIPE.EX.DI.R0R  & PIPE.WB.DI.RA.W & ((PIPE.WB.DI.MEM.R & !PIPE.WB.DI.MAC.W) | (PIPE.WB.DI.MAC.R & !PIPE.WB.DI.MEM.W));
		
	// P614: split the long INTC vector select -> core ALU path at a fabric edge.
// Only phased CPS3 mode uses the new stage. Every active vector consume
// must see the exact original value; simulation assertion is a promotion gate.

// P635: register final mutually exclusive bypass selection in spare fabric
// cycle; architectural CE, operand sources, and priority remain unchanged.
function automatic logic [6:0] p635_priority(input logic [5:0] flags);
    logic found;
    found = 0;
    for (int i=0; i<6; i++) begin
        p635_priority[i] = flags[i] & !found;
        found = found | flags[i];
    end
    p635_priority[6] = !found;
endfunction
wire [5:0] p635_A_flags = {(BP_A_WBEXB_raw), (BP_A_WBEXA_raw || PIPE.EX.DI.DP.BPWBA), (BP_A_MAEX_raw), (BP_A_WBLD_raw || PIPE.EX.DI.DP.BPLDA), (BP_A_MALD_raw), (BP_A_EXEX_raw)};
wire [6:0] p635_A_raw = p635_priority(p635_A_flags);
(* preserve *) logic [6:0] p635_A_q;
wire [6:0] p635_A_sel = PHASE_LONG_PATHS ? p635_A_q : p635_A_raw;
wire [5:0] p635_B_flags = {(BP_B_WBEXB_raw), (BP_B_WBEXA_raw), (BP_B_MAEX_raw), (BP_B_WBLD_raw), (BP_B_MALD_raw), (BP_B_EXEX_raw || PIPE.EX.DI.DP.BPMAB)};
wire [6:0] p635_B_raw = p635_priority(p635_B_flags);
(* preserve *) logic [6:0] p635_B_q;
wire [6:0] p635_B_sel = PHASE_LONG_PATHS ? p635_B_q : p635_B_raw;
wire [5:0] p635_C_flags = {(BP_C_WBEXB_raw), (BP_C_WBEXA_raw), (BP_C_MAEX_raw), (BP_C_WBLD_raw), (BP_C_MALD_raw), (BP_C_EXEX_raw)};
wire [6:0] p635_C_raw = p635_priority(p635_C_flags);
(* preserve *) logic [6:0] p635_C_q;
wire [6:0] p635_C_sel = PHASE_LONG_PATHS ? p635_C_q : p635_C_raw;
always @(posedge CLK or negedge RST_N) begin
    if (!RST_N) begin
        p635_A_q <= 7'b1000000;
        p635_B_q <= 7'b1000000;
        p635_C_q <= 7'b1000000;
    end else begin
        p635_A_q <= p635_A_raw;
        p635_B_q <= p635_B_raw;
        p635_C_q <= p635_C_raw;
    end
end
`ifdef SIMULATION
always @(posedge CLK) if (PHASE_LONG_PATHS && RST_N && RES_N && EN && CE) begin
    if (p635_A_q !== p635_A_raw || !$onehot(p635_A_q)) $fatal(1,"P635 A priority selection unstaged");
    if (p635_B_q !== p635_B_raw || !$onehot(p635_B_q)) $fatal(1,"P635 B priority selection unstaged");
    if (p635_C_q !== p635_C_raw || !$onehot(p635_C_q)) $fatal(1,"P635 C priority selection unstaged");
end
`endif
// P793 A21: isolate PC writes from the general ALU result mux.  PCW
// encodings in SH_pkg.sv are only ADD (plain sum: BP_A/branch immediate +
// BPC, or BP_A + zero) and NOP (BP_B for RTS).  Resolve the raw
// bypass selection into an offset on the existing spare fabric edge.
// All BP source registers and PIPE.EX decode are CE-updated; do not
// use delayed p635_*_sel to form this offset.  Consumer CE asserts below.
wire p21_pc_b = PIPE.EX.DI.ALU.OP == NOP;
wire p21_pc_imm = !p21_pc_b && PIPE.EX.DI.ALU.SA;
wire p21_pc_a = !p21_pc_b && !p21_pc_imm;
wire [5:0] p21_pc_sel = ({6{p21_pc_a}} & p635_A_raw[5:0]) |
                      ({6{p21_pc_b}} & p635_B_raw[5:0]);
wire [31:0] p21_pc_imm_value = PIPE.EX.DI.IMMT == SIMM12 ?
                 {{19{PIPE.EX.IR[11]}},PIPE.EX.IR[11:0],1'b0} :
                 {{23{PIPE.EX.IR[7]}}, PIPE.EX.IR[7:0], 1'b0};
wire [31:0] p21_pc_offset_raw =
                 ({32{p21_pc_sel[0]}} & PIPE.MA.RES) |
                 ({32{p21_pc_sel[1]}} & RD_SAVE) |
                 ({32{p21_pc_sel[2]}} & PIPE.WB.RD) |
                 ({32{p21_pc_sel[3]}} & PIPE.WB.RES) |
                 ({32{p21_pc_sel[4]}} & PIPE.WB2.RESA) |
                 ({32{p21_pc_sel[5]}} & PIPE.WB2.RESB) |
                 ({32{p21_pc_a && p635_A_raw[6]}} & PIPE.EX.RA) |
                 ({32{p21_pc_b && p635_B_raw[6]}} & PIPE.EX.RB) |
                 ({32{p21_pc_imm}} & p21_pc_imm_value);
(* preserve *) logic [31:0] p21_pc_offset_q;
(* preserve *) logic p21_pc_relative_q;
always @(posedge CLK or negedge RST_N) begin
    if (!RST_N) begin
        p21_pc_offset_q <= '0;
        p21_pc_relative_q <= 1'b0;
    end else begin
        p21_pc_offset_q <= p21_pc_offset_raw;
        p21_pc_relative_q <= !p21_pc_b && !PIPE.EX.DI.ALU.SB;
    end
end
wire [31:0] p21_pc_base = {PC[31:2],PC[1:0] & {2{~PIPE.EX.DI.DP.PCM}}};
wire [31:0] p21_pc_target = p21_pc_offset_q + (p21_pc_relative_q ? p21_pc_base : 32'b0);
`ifdef SIMULATION
always @(posedge CLK) if (PHASE_LONG_PATHS && RST_N && RES_N && EN && CE &&
        PIPE.EX.DI.PCW && !EX_STALL) begin
    if (p21_pc_target !== ALU_RES) $fatal(1,"A21 PC target mismatch");
    if (!((PIPE.EX.DI.ALU.OP == NOP && PIPE.EX.DI.DP.RSB == GRX && !PIPE.EX.DI.ALU.SB) ||
          (PIPE.EX.DI.ALU.OP == ADD && PIPE.EX.DI.ALU.CD == 4'b0000 &&
           ((PIPE.EX.DI.DP.RSB == BPC && !PIPE.EX.DI.ALU.SB &&
             (!PIPE.EX.DI.ALU.SA || (PIPE.EX.DI.DP.RSC && PIPE.EX.DI.BR.BI &&
               (PIPE.EX.DI.IMMT == SIMM8 || PIPE.EX.DI.IMMT == SIMM12)))) ||
            (!PIPE.EX.DI.ALU.SA && PIPE.EX.DI.ALU.SB &&
             PIPE.EX.DI.DP.RSC && PIPE.EX.DI.IMMT == ZERO)))))
        $fatal(1,"A21 unproved PCW encoding");
end
`endif
(* preserve *) logic [7:0] irq_vector_q;
always @(posedge CLK or negedge RST_N) begin
    if (!RST_N) irq_vector_q <= 8'b0;
    else irq_vector_q <= INT_VEC;
end
`ifdef SIMULATION
always @(posedge CLK) begin
    if (PHASE_LONG_PATHS && RST_N && RES_N && EN && CE &&
        INT_REQ_LATCH && PIPE.EX.DI.IMMT == VECT && irq_vector_q !== INT_VEC)
        $fatal(1,"P614 interrupt vector not stable at consumer CE");
end
`endif
	bit [31: 0] REG_A;
    // P1057C: free-running p664_forward_t_q needs real single-edge timing.
    // Stage the selected system register data one spare edge earlier, not
    // merely the selector. EX source fields and SR/GBR/VBR all advance only
    // on CE_R/reset. Earliest next CE_R is +3 fabric edges: SCR at +1,
    // p664 T at +2, original architectural consume at +3.
    bit [31:0] p1057c_scr_raw;
    always_comb begin
		case (PIPE.EX.DI.CTRL.S)
			SR_:  p1057c_scr_raw = SR & 32'h000003F3;
			GBR_: p1057c_scr_raw = GBR;
			VBR_: p1057c_scr_raw = VBR;
			default: p1057c_scr_raw = 32'h00000000;
		endcase
    end

    (* preserve *) logic [31:0] p1057c_scr_q;
    localparam bit [31:0] P1057C_SCR_RESET = (DECI_RESET.CTRL.S==SR_) ? (SR_RESET & 32'h000003F3) : 32'd0;
    always @(posedge CLK or negedge RST_N) begin
        if(!RST_N) p1057c_scr_q <= P1057C_SCR_RESET;
        else if(!RES_N) p1057c_scr_q <= P1057C_SCR_RESET;
        else p1057c_scr_q <= p1057c_scr_raw;
    end
`ifdef SIMULATION
    always @(posedge CLK)
        if(PHASE_LONG_PATHS && RST_N && RES_N && EN && CE && PIPE.EX.DI.DP.RSB==SCR)
            if(p1057c_scr_q !== p1057c_scr_raw) $fatal(1,"P1057C system register data not staged");
`endif
	bit [31: 0] REG_B;
	bit [31: 0] REG_C;
	always_comb begin
		bit [11: 0] ir_imm;
		bit [ 7: 0] vec;
		bit [31: 0] temp, IMM_VAL, SCR_VAL;
		bit [31: 0] BP_A, BP_B, BP_C;
		
		ir_imm = PIPE.EX.IR[11:0];
		vec = INT_REQ_LATCH ? (PHASE_LONG_PATHS ? irq_vector_q : INT_VEC) : PIPE.EX.IR[7:0];
		
		case (PIPE.EX.DI.IMMT)
			ZIMM4:  temp = {{28{1'b0}},      ir_imm[ 3:0]};
			SIMM8:  temp = {{24{ir_imm[ 7]}},ir_imm[ 7:0]};
			ZIMM8:  temp = {{24{1'b0}},      ir_imm[ 7:0]};
			SIMM12: temp = {{20{ir_imm[11]}},ir_imm[11:0]};
			ZERO:   temp = 32'h00000000;
			ONE:    temp = 32'h00000001;
			VECT:   temp = {{24{1'b0}},      vec};
			default: temp = 32'h00000000;
		endcase
		
		if (PIPE.EX.DI.BR.BI) begin
			IMM_VAL = {temp[30:0],1'b0};
		end else begin
			case (PIPE.EX.DI.MEM.SZ)
				2'b00:   IMM_VAL = temp;
				2'b01:   IMM_VAL = {temp[30:0],1'b0};
				default: IMM_VAL = {temp[29:0],2'b00};
			endcase
		end
		
        SCR_VAL = PHASE_LONG_PATHS ? p1057c_scr_q : p1057c_scr_raw;

		BP_A = ({32{p635_A_sel[0]}} & PIPE.MA.RES) |
            ({32{p635_A_sel[1]}} & RD_SAVE) |
            ({32{p635_A_sel[2]}} & PIPE.WB.RD) |
            ({32{p635_A_sel[3]}} & PIPE.WB.RES) |
            ({32{p635_A_sel[4]}} & PIPE.WB2.RESA) |
            ({32{p635_A_sel[5]}} & PIPE.WB2.RESB) |
            ({32{p635_A_sel[6]}} & PIPE.EX.RA);
	
		REG_A = BP_A;
		
		BP_B = ({32{p635_B_sel[0]}} & PIPE.MA.RES) |
            ({32{p635_B_sel[1]}} & RD_SAVE) |
            ({32{p635_B_sel[2]}} & PIPE.WB.RD) |
            ({32{p635_B_sel[3]}} & PIPE.WB.RES) |
            ({32{p635_B_sel[4]}} & PIPE.WB2.RESA) |
            ({32{p635_B_sel[5]}} & PIPE.WB2.RESB) |
            ({32{p635_B_sel[6]}} & PIPE.EX.RB);
		
		case (PIPE.EX.DI.DP.RSB)
			GRX: REG_B = BP_B;
			BPC: REG_B = {PC[31:2],PC[1:0] & {2{~PIPE.EX.DI.DP.PCM}}};
			TPC: REG_B = SAVE_ID.PC;
			IPC: REG_B = PIPE.EX.PC;
			SCR: REG_B = SCR_VAL;
			default: REG_B = 32'h0;
		endcase
		
		BP_C = ({32{p635_C_sel[0]}} & PIPE.MA.RES) |
            ({32{p635_C_sel[1]}} & RD_SAVE) |
            ({32{p635_C_sel[2]}} & PIPE.WB.RD) |
            ({32{p635_C_sel[3]}} & PIPE.WB.RES) |
            ({32{p635_C_sel[4]}} & PIPE.WB2.RESA) |
            ({32{p635_C_sel[5]}} & PIPE.WB2.RESB) |
            ({32{p635_C_sel[6]}} & PIPE.EX.R0);
		
		case (PIPE.EX.DI.DP.RSC)
			1'b0: REG_C = BP_C;
			1'b1: REG_C = IMM_VAL;
		endcase
	end
	
	// P734: separate compare flags from the 32-bit arithmetic carry chain.
function automatic bit [1:0] p734_cmp(input bit [31:0] a,b,input bit signed_cmp);
    bit [3:0] same, greater;
    bit all_equal,ge_unsigned,ge_result;
    for(int k=0;k<4;k++)begin
        same[k]=a[k*8+:8]==b[k*8+:8];
        greater[k]=a[k*8+:8]>b[k*8+:8];
    end
    all_equal=&same;
    ge_unsigned=greater[3]||(same[3]&&greater[2])||
        (same[3]&&same[2]&&greater[1])||
        (same[3]&&same[2]&&same[1]&&greater[0])||all_equal;
    ge_result=(a[31]==b[31]&&ge_unsigned)||
        ((signed_cmp^a[31])&&(!signed_cmp^b[31]));
    return {ge_result,all_equal};
endfunction
    // P1096: one-hot next T-source selectors, based only on CE_R-stable
    // EX decode. The +1 fabric edge registers the independent selectors;
    // data flags resolve via one parallel AND/OR, before existing p664 +2
    // and architectural +3 CE_R. The other SR bits keep original logic.
    function automatic bit [11:0] p1096_t_decode(input DecInstr_t d);
        bit [11:0] sel;
        sel='0;
        case(d.CTRL.SRS)
            LOAD: sel[1]=1;
            ALU: case(d.ALU.OP)
                ADD: case(d.ALU.CD[3:2])
                    2'b01: case(d.ALU.CMP[2:1])
                        2'b00: sel[2]=1;
                        2'b01: sel[3]=1;
                        2'b11: sel[4]=1;
                        default:;
                    endcase
                    2'b10: sel[5]=1;
                    2'b11: sel[6]=1;
                    default:;
                endcase
                LOG: begin sel[7]=!d.ALU.CD[3]; sel[8]=d.ALU.CD[3]; end
                SHIFT: sel[9]=1;
                DIV: sel[10]=1;
                NOP: sel[1]=1;
                default: sel[0]=1;
            endcase
            DIV0S: sel[11]=1;
            DIV0U: ;
            default: sel[0]=1;
        endcase
        return sel;
    endfunction
    wire [11:0] p1096_t_sel_raw=p1096_t_decode(PIPE.EX.DI);
    (* preserve *) logic [11:0] p1096_t_sel_q;
    always @(posedge CLK or negedge RST_N) begin
        if(!RST_N) p1096_t_sel_q<=p1096_t_decode(DECI_RESET);
        else if(!RES_N) p1096_t_sel_q<=p1096_t_decode(DECI_RESET);
        else p1096_t_sel_q<=p1096_t_sel_raw;
    end
    logic p1096_t_fast;
`ifdef SIMULATION
    logic p1096_t_ref;
    always @(posedge CLK)
        if(PHASE_LONG_PATHS && RST_N && RES_N && EN && CE) begin
            if(p1096_t_sel_q !== p1096_t_sel_raw || !$onehot0(p1096_t_sel_q))
                $fatal(1,"P1096 T selector phase mismatch");
            if(p1096_t_fast !== p1096_t_ref)
                $fatal(1,"P1096 exact T flag mismatch");
        end
`endif
	bit [31:0] ALU_A;
	bit [31:0] ALU_B;
	always_comb begin
		
		bit [31:0] ADDER_RES;
		bit        ADDER_C;
		bit        ADDER_V;
		bit [31:0] LOG_RES;
		bit        LOG_Z;
		bit [31:0] EXT_RES;
		bit [31:0] SHIFT_RES;
		bit        SHIFT_C;
		
		bit [31:0] adder_a;
		bit [ 3:0] adder_code;
		bit [ 2:0] adder_cmp;
		bit        ge_hs, eq, str_eq;
		bit [31:0] log_b;
		
		case (PIPE.EX.DI.ALU.SA)
			0: ALU_A = REG_A;
			1: ALU_A = REG_C;
		endcase

		case (PIPE.EX.DI.ALU.SB)
			0: ALU_B = REG_B;
			1: ALU_B = REG_C;
		endcase
		
		adder_a = PIPE.EX.DI.ALU.OP == DIV ? {ALU_A[30:0],SR.T} : ALU_A;
		adder_code = PIPE.EX.DI.ALU.OP == DIV ? {3'b000,(SR.M ~^ SR.Q)} : PIPE.EX.DI.ALU.CD;
		adder_cmp = PIPE.EX.DI.ALU.CMP;
		{ADDER_C,ADDER_RES} = Adder(adder_a,ALU_B,SR.T,adder_code);
		ADDER_V = ~((ALU_A[31] ^ ALU_B[31]) ^ adder_code[0]) & (ALU_A[31] ^ ADDER_RES[31]);
        {ge_hs,eq}=p734_cmp(ALU_A,ALU_B,adder_cmp[0]);

		
		log_b = PIPE.EX.DI.TAS ? 32'h00000080 : ALU_B;
		LOG_RES = Log(ALU_A,log_b,PIPE.EX.DI.ALU.CD);
		LOG_Z = ~|LOG_RES;
		str_eq = ~|LOG_RES[31:24] | ~|LOG_RES[23:16] | ~|LOG_RES[15:8] | ~|LOG_RES[7:0];
		
		EXT_RES = Ext(ALU_A,ALU_B,PIPE.EX.DI.ALU.CD);
		
		{SHIFT_C,SHIFT_RES} = Shifter(ALU_A,SR.T,PIPE.EX.DI.ALU.CD);
		
		case (PIPE.EX.DI.ALU.OP)
			ADD:   ALU_RES = ADDER_RES;
			LOG:   ALU_RES = LOG_RES;
			EXT:   ALU_RES = EXT_RES;
			SHIFT: ALU_RES = SHIFT_RES;
			DIV:   ALU_RES = ADDER_RES;
			default: ALU_RES = ALU_B;
		endcase
								
        // Disjoint late-data terms: collapse the old nested ALU_T/SRS mux.
        p1096_t_fast = |(p1096_t_sel_q & {
            (REG_A[31] ^ REG_B[31]),
            ((REG_A[31] ^ SR.M ^ ADDER_C) ~^ SR.M),
            SHIFT_C, str_eq, LOG_Z, ADDER_V, ADDER_C,
            (ge_hs & ~eq),ge_hs,eq,ALU_RES[0],SR.T});
		ALU_T = 0;
		case (PIPE.EX.DI.ALU.OP)
			ADD: case (PIPE.EX.DI.ALU.CD[3:2])
					2'b01: case (PIPE.EX.DI.ALU.CMP[2:1])
						2'b00: ALU_T = eq;
						2'b01: ALU_T = ge_hs;
						2'b11: ALU_T = ge_hs & ~eq;
						default:;
					endcase
					2'b10: ALU_T = ADDER_C;
					2'b11: ALU_T = ADDER_V;
					default:;
				endcase
			LOG: ALU_T = PIPE.EX.DI.ALU.CD[3] ? str_eq : LOG_Z;
			SHIFT: ALU_T = SHIFT_C;
			DIV: ALU_T = ADDER_C;
			default:;
		endcase
	end
	
`ifdef SIMULATION
 always @(posedge CLK) if (RST_N && RES_N && EN && CE &&
         PIPE.EX.DI.ALU.OP==ADD && PIPE.EX.DI.ALU.CD[3:2]==2'b01)
   if (PIPE.EX.DI.ALU.CD!=4'b0101)
      $fatal(1,"P734 non-subtract compare encoding");
`endif
	bit [31: 0] MA_ADDR;
	always_comb begin
		MA_ADDR = ALU_RES;
		case (PIPE.EX.DI.MEM.ADDS)
			ALUA:    MA_ADDR = REG_A;
			ALUB:    MA_ADDR = REG_B;
			ALURES:  MA_ADDR = ALU_RES;
			default:;
		endcase
	end
	
	bit [31: 0] MA_WD;
	always_comb begin
		MA_WD = ALU_RES;
		case (PIPE.EX.DI.MEM.WDS)
			ALUA: MA_WD = REG_A;
			ALUB: MA_WD = REG_B;
			ALURES: MA_WD = ALU_RES;
			default:;
		endcase
	end
	
	assign EX_STALL = BUS_STALL | INST_SPLIT;
	always @(posedge CLK or negedge RST_N) begin
		if (!RST_N) begin
			PIPE.MA.IR <= '0;
			PIPE.MA.DI <= DECI_RESET;
			PIPE.MA.BC <= 0;
			PIPE.MA.RES <= '0;
			PIPE.MA.ADDR <= '0;
			PIPE.MA.WD <= '0;
		end
		else if (!RES_N) begin
			PIPE.MA.IR <= '0;
			PIPE.MA.DI <= DECI_RESET;
			PIPE.MA.PC <= '0;
			PIPE.MA.BC <= 0;
			PIPE.MA.RES <= '0;
			PIPE.MA.ADDR <= '0;
			PIPE.MA.WD <= '0;
		end
		else if (EN && CE) begin
			if (!EX_STALL) begin
				PIPE.MA.IR <= PIPE.EX.IR;
				PIPE.MA.DI <= PIPE.EX.DI;
				PIPE.MA.PC <= PIPE.EX.PC;
				PIPE.MA.BC <= PIPE.EX.BC;
				PIPE.MA.RES <= PIPE.EX.DI.BR.BI ? REG_B : ALU_RES;
				PIPE.MA.ADDR <= MA_ADDR;
				PIPE.MA.WD <= MA_WD;
			end
		end
	end
	
	always_comb begin
		SR_NEW = SR & 32'h000003F3;
		case (PIPE.EX.DI.CTRL.SRS)
			LOAD: SR_NEW = ALU_RES;
			ALU:case (PIPE.EX.DI.ALU.OP)
					ADD: SR_NEW.T = ALU_T;
					LOG: SR_NEW.T = ALU_T;
					SHIFT: SR_NEW.T = ALU_T;
					DIV: begin
						SR_NEW.Q = REG_A[31] ^ SR.M ^ ALU_T;
						SR_NEW.T = (REG_A[31] ^ SR.M ^ ALU_T) ~^ SR.M;
					end
					NOP: SR_NEW.T = ALU_RES[0];
					default:;
				endcase
			DIV0S: begin
				SR_NEW.Q = REG_A[31];
				SR_NEW.M = REG_B[31];
				SR_NEW.T = REG_A[31] ^ REG_B[31];
			end
			DIV0U: begin
				SR_NEW.Q = 0;
				SR_NEW.M = 0;
				SR_NEW.T = 0;
			end
			IMSK: SR_NEW.I = INT_LVL_LATCH;
			default:;
		endcase
`ifdef SIMULATION
        p1096_t_ref=SR_NEW.T;
`endif
        if(PHASE_LONG_PATHS) SR_NEW.T=p1096_t_fast;
	end
	
	always @(posedge CLK or negedge RST_N) begin
		if (!RST_N) begin
			SR <= SR_RESET;
			GBR <= '0;
			VBR <= '0;
		end
		else if (!RES_N) begin
			SR <= SR_RESET;
			GBR <= '0;
			VBR <= '0;
		end
		else if (EN && CE) begin
			if (!EX_STALL) begin
				if (PIPE.EX.DI.CTRL.W) begin
					case (PIPE.EX.DI.CTRL.S)
						SR_:  SR <= SR_NEW & 32'h000003F3;
						GBR_: GBR <= ALU_RES;
						VBR_: VBR <= ALU_RES;
						default:;
					endcase
				end
			end
		end
	end
	
	
	//**********************************************************
	//MA stage
	//**********************************************************
	// P780X3: flatten load size/address into disjoint lanes; no timing/CE change.
	bit [31: 0] MA_RDATA;
	always_comb begin
		casez ({PIPE.MA.DI.MEM.SZ, PIPE.MA.ADDR[1:0]})
			4'b00_00: MA_RDATA = {{24{BUS_DI[31]}},BUS_DI[31:24]};
			4'b00_01: MA_RDATA = {{24{BUS_DI[23]}},BUS_DI[23:16]};
			4'b00_10: MA_RDATA = {{24{BUS_DI[15]}},BUS_DI[15:8]};
			4'b00_11: MA_RDATA = {{24{BUS_DI[7]}},BUS_DI[7:0]};
			4'b01_0?: MA_RDATA = {{16{BUS_DI[31]}},BUS_DI[31:16]};
			4'b01_1?: MA_RDATA = {{16{BUS_DI[15]}},BUS_DI[15:0]};
			default: MA_RDATA = BUS_DI;
		endcase
	end

	wire MA_STALL = BUS_STALL | MAWB_STALL;
	always @(posedge CLK or negedge RST_N) begin
		if (!RST_N) begin
			PIPE.WB.IR <= '0;
			PIPE.WB.DI <= DECI_RESET;
			PIPE.WB.RES <= '0;
			PIPE.WB.RD <= '0;
		end
		else if (!RES_N) begin
			PIPE.WB.IR <= '0;
			PIPE.WB.DI <= DECI_RESET;
			PIPE.WB.RES <= '0;
			PIPE.WB.RD <= '0;
		end
		else if (EN && CE) begin
			if (!MA_STALL && !INST_SPLIT) begin
				PIPE.WB.IR <= PIPE.MA.IR;
				PIPE.WB.DI <= PIPE.MA.DI;
				PIPE.WB.PC <= PIPE.MA.PC;
				PIPE.WB.RES <= PIPE.MA.RES;
				PIPE.WB.RD <= MA_RDATA;
				RD_SAVE <= MA_RDATA;
			end
			else if (!MA_STALL && INST_SPLIT) begin
				RD_SAVE <= MA_RDATA;
			end
			else if (!(IF_ACTIVE & BUS_WAIT) && MAWB_STALL) begin
				PIPE.WB.IR <= PIPE.MA.IR;
				PIPE.WB.DI <= PIPE.MA.DI;
				PIPE.WB.PC <= PIPE.MA.PC;
				PIPE.WB.RES <= PIPE.MA.RES;
				PIPE.WB.RD <= RD_SAVE;
			end
		end
	end
	
	bit [31: 0] MA_WDATA;
	bit [ 3: 0] MA_BA;
	always_comb begin
		bit [31: 0] temp;

		temp = PIPE.MA.WD;
		
		case (PIPE.MA.DI.MEM.SZ)
			2'b00:   MA_WDATA = {temp[7:0],temp[7:0],temp[7:0],temp[7:0]};
			2'b01:   MA_WDATA = {temp[15:0],temp[15:0]};
			default: MA_WDATA = temp;
		endcase
		
		case (PIPE.MA.DI.MEM.SZ)
			2'b00:   MA_BA = 4'b0001 << ~PIPE.MA.ADDR[1:0];
			2'b01:   MA_BA = 4'b0011 << {~PIPE.MA.ADDR[1],1'b0};
			default: MA_BA = 4'b1111;
		endcase
	end
	
	//**********************************************************
	//WB stage
	//**********************************************************
	wire WB_STALL = BUS_STALL | MAWB_STALL;
	wire [31:0] TRACE_CTRL_WD = PIPE.EX.DI.CTRL.S == SR_ ? (SR_NEW & 32'h0000_03F3) : ALU_RES;

	SH_core_trace u_trace (
		.CLK                 ( CLK                 ),
		.RST_N               ( RST_N               ),
		.RES_N               ( RES_N               ),
		.EN                  ( EN                  ),
		.CE                  ( CE                  ),
		.PC                  ( PC                  ),
		.GBR                 ( GBR                 ),
		.VBR                 ( VBR                 ),
		.SR                  ( SR                  ),
		.PIPE                ( PIPE                ),
		.ID_DECI             ( ID_DECI             ),
		.MA_RDATA            ( MA_RDATA            ),
		.RD_SAVE             ( RD_SAVE             ),
		.BUS_DI              ( BUS_DI              ),
		.MA_BA               ( MA_BA               ),
		.STATE               ( STATE               ),
		.SLP                 ( SLP                 ),
		.IF_STALL            ( IF_STALL            ),
		.ID_STALL            ( ID_STALL            ),
		.EX_STALL            ( EX_STALL            ),
		.MA_STALL            ( MA_STALL            ),
		.WB_STALL            ( WB_STALL            ),
		.BUS_WAIT            ( BUS_WAIT            ),
		.IF_ACTIVE           ( IF_ACTIVE           ),
		.MA_ACTIVE           ( MA_ACTIVE           ),
		.VECT_ACTIVE         ( VECT_ACTIVE         ),
		.INST_SPLIT          ( INST_SPLIT          ),
		.IFID_STALL          ( IFID_STALL          ),
		.MAWB_STALL          ( MAWB_STALL          ),
		.INT_REQ             ( INT_REQ             ),
		.INT_REQ_LATCH       ( INT_REQ_LATCH       ),
		.INT_ACP             ( INT_ACP             ),
		.CTRL_WD             ( TRACE_CTRL_WD       ),
		.REGS_WAN            ( REGS_WAN            ),
		.REGS_WAD            ( REGS_WAD            ),
		.REGS_WAE            ( REGS_WAE            ),
		.REGS_WBN            ( REGS_WBN            ),
		.REGS_WBD            ( REGS_WBD            ),
		.REGS_WBE            ( REGS_WBE            )
`ifdef VERILATOR_KEEP_CPU
		,.R0_RAW              ( R0_RAW              ),
		.R1_RAW              ( R1_RAW              ),
		.R2_RAW              ( R2_RAW              ),
		.R3_RAW              ( R3_RAW              ),
		.R4_RAW              ( R4_RAW              ),
		.R5_RAW              ( R5_RAW              ),
		.R6_RAW              ( R6_RAW              ),
		.R7_RAW              ( R7_RAW              ),
		.R8_RAW              ( R8_RAW              ),
		.R9_RAW              ( R9_RAW              ),
		.R10_RAW             ( R10_RAW             ),
		.R11_RAW             ( R11_RAW             ),
		.R12_RAW             ( R12_RAW             ),
		.R13_RAW             ( R13_RAW             ),
		.R14_RAW             ( R14_RAW             ),
		.R15_RAW             ( R15_RAW             ),
		.PR_RAW              ( PR_RAW              )
`endif
	);
	always @(posedge CLK or negedge RST_N) begin
		if (!RST_N) begin
			PIPE.WB2.IR <= '0;
			PIPE.WB2.DI <= DECI_RESET;
			PIPE.WB2.RESA <= '0;
			PIPE.WB2.RESB <= '0;
		end
		else if (!RES_N) begin
			PIPE.WB2.IR <= '0;
			PIPE.WB2.DI <= DECI_RESET;
			PIPE.WB2.RESA <= '0;
			PIPE.WB2.RESB <= '0;
		end
		else if (EN && CE) begin
			if (!WB_STALL && !INST_SPLIT) begin
				PIPE.WB2.IR <= PIPE.WB.IR;
				PIPE.WB2.DI <= PIPE.WB.DI;
				PIPE.WB2.RESA <= (PIPE.WB.DI.MEM.R && !PIPE.WB.DI.MAC.W) || (PIPE.WB.DI.MAC.R && !PIPE.WB.DI.MEM.W) ? PIPE.WB.RD : PIPE.WB.RES;
				PIPE.WB2.RESB <= PIPE.WB.RES;
			end
			else if (!(IF_ACTIVE & BUS_WAIT) && MAWB_STALL) begin
				PIPE.WB2.IR <= PIPE.WB.IR;
				PIPE.WB2.DI <= PIPE.WB.DI;
				PIPE.WB2.RESA <= (PIPE.WB.DI.MEM.R && !PIPE.WB.DI.MAC.W) || (PIPE.WB.DI.MAC.R && !PIPE.WB.DI.MEM.W) ? PIPE.WB.RD : PIPE.WB.RES;
				PIPE.WB2.RESB <= PIPE.WB.RES;
			end
		end
	end
	
	assign REGS_WAN = PIPE.WB.DI.RA.N;
	assign REGS_WAD = (PIPE.WB.DI.MEM.R && !PIPE.WB.DI.MAC.W) || (PIPE.WB.DI.MAC.R && !PIPE.WB.DI.MEM.W) ? PIPE.WB.RD : PIPE.WB.RES;
	assign REGS_WAE = PIPE.WB.DI.RA.W & !WB_STALL;
	
	assign REGS_WBN = PIPE.WB.DI.RB.N;
	assign REGS_WBD = PIPE.WB.RES;
	assign REGS_WBE = PIPE.WB.DI.RB.W & (!PIPE.WB.DI.RA.W | PIPE.WB.DI.RA.N != PIPE.WB.DI.RB.N) & !WB_STALL;
	
	//Ports
	assign BUS_A = MA_ACTIVE ? PIPE.MA.ADDR : (PC & 32'hFFFFFFFC);
	assign BUS_DO = MA_WDATA;
	assign BUS_WR = PIPE.MA.DI.MEM.W & MA_ACTIVE;
	assign BUS_BA = MA_BA | {4{IF_ACTIVE & ~INST_SPLIT & ~IFID_STALL}};
	assign BUS_REQ = ((PIPE.MA.DI.MEM.R | PIPE.MA.DI.MEM.W) & MA_ACTIVE & ~MAWB_STALL) | (IF_ACTIVE & ~INST_SPLIT & ~IFID_STALL);
	assign BUS_ID = ~MA_ACTIVE;
	assign BUS_TAS = PIPE.MA.DI.TAS & MA_ACTIVE & ~MAWB_STALL;
	
	assign MAC_SEL = PIPE.MA.DI.MAC.S & {2{(MA_ACTIVE & ~MAWB_STALL)}};
	assign MAC_OP = PIPE.MA.DI.MAC.OP & {4{(MA_ACTIVE & ~MAWB_STALL)}};
	assign MAC_S = SR.S;
	assign MAC_WE = |PIPE.MA.DI.MAC.S & PIPE.MA.DI.MAC.W & MA_ACTIVE & ~MA_STALL;
	
	assign INT_MASK = SR.I;
	assign INT_ACP = INT_REQ & ~INT_REQ_LATCH & ~INT_BLOCKED & ~ID_DELAY_SLOT & ~IFID_STALL & ~ID_STALL;
	assign INT_ACK = PIPE.MA.DI.VECR & ~MA_STALL;
	assign VECT_REQ = VECT_ACTIVE;
	
	assign SLEEP = SLP;
	
	//Debug
`ifdef DEBUG
	assign DBG_BUS_A = MA_ACTIVE ? PIPE.MA.ADDR : PC;
	assign ILI = ID_DECI.ILI & ~ID_STALL & ~IFID_STALL;
	assign DBG_REGQ = DBG_REGN <= 5'h10 ? REGS_RAQ :
	                  DBG_REGN == 5'h11 ? SR :
							DBG_REGN == 5'h12 ? GBR :
							DBG_REGN == 5'h13 ? VBR :
							DBG_REGN == 5'h14 ? PIPE.WB.PC : '0;
							
	bit [31: 0] BP_ADDR;
	always @(posedge CLK or negedge RST_N) begin
		if (!RST_N) begin
			DBG_BREAK <= 0;
		end
		else begin
			BP_ADDR <= '0;
			if (BP_ADDR == PIPE.WB.PC && CE) begin
//				DBG_BREAK <= 1;
			end
			else if (!DBG_BREAK && DBG_RUN) begin
				DBG_BREAK <= 0;
			end
		end
	end
`endif

endmodule

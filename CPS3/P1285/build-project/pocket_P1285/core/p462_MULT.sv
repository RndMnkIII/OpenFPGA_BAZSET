module SH7604_MULT
#(parameter bit PHASE_LONG_PATHS=0)
(
	input             CLK,
	input             RST_N,
	input             CE_R,
	input             CE_F,
	input             EN,
	
	input             RES_N,
	
	input      [31:0] CBUS_A,
	input      [31:0] CBUS_DI,
	output     [31:0] CBUS_DO,
	input             CBUS_WR,
	input       [3:0] CBUS_BA,
	input             CBUS_REQ,
	output            CBUS_BUSY,
	
	input       [1:0] MAC_SEL,
	input       [3:0] MAC_OP,
	input             MAC_S,
	input             MAC_WE
);

	import SH7604_PKG::*;
	
	bit [31:0] MACL;
	bit [31:0] MACH;
	bit [31:0] MA;
	bit [31:0] MB;
	bit        MM_DONE;
	bit         SIGNED;
	
    // A20: exploit accepted operand write edge itself. In phased mode the
    // R-edge bypass is exact register next-state; intervening edge captures
    // final sum, F commits on the original edge. Nonphased implementation unchanged.
    wire [64:0] SRES_RAW = $signed({MA[31]&SIGNED,MA}) * $signed({MB[31]&SIGNED,MB});
    wire [64:0] SRES;
    wire [63:0] commit_product;
    wire [63:0] commit_acc;
    generate if (PHASE_LONG_PATHS) begin: product_pipeline
        // P816: no combinational bus/operand bypass into the DSP.
        // MA, MB and SIGNED capture at the original accepted R edge;
        // product captures on the intervening fabric edge. F observes it
        // two cycles after R. The accumulator is now combinational after
        // that product register, preserving the existing architectural edge.
        (* preserve *) reg [63:0] product_q;
        always @(posedge CLK) product_q <= SRES_RAW[63:0];
        assign SRES={1'b0,product_q};
        assign commit_product=product_q;
        assign commit_acc=ACC64;
    end else begin: legacy_product
        assign SRES=SRES_RAW;
        assign commit_product=SRES[63:0];
        assign commit_acc=ACC64;
    end endgenerate
	// Four local 16-bit sums and parallel block carries. The full
    // accumulator is exact modulo 64 bits; saturation uses unchanged bits.
    wire [63:0] acc_a={MACH,MACL};
    wire [16:0] chunk0={1'b0,acc_a[15:0]}+{1'b0,SRES[15:0]};
    wire [16:0] chunk1={1'b0,acc_a[31:16]}+{1'b0,SRES[31:16]};
    wire [16:0] chunk2={1'b0,acc_a[47:32]}+{1'b0,SRES[47:32]};
    wire [16:0] chunk3={1'b0,acc_a[63:48]}+{1'b0,SRES[63:48]};
    wire prop1=&(acc_a[31:16]^SRES[31:16]);
    wire prop2=&(acc_a[47:32]^SRES[47:32]);
    wire carry16=chunk0[16];
    wire carry32=chunk1[16] | (prop1 & chunk0[16]);
    wire carry48=chunk2[16] | (prop2 & chunk1[16]) | (prop2 & prop1 & chunk0[16]);
    wire [15:0] acc1=chunk1[15:0]+{15'd0,carry16};
    wire [15:0] acc2=chunk2[15:0]+{15'd0,carry32};
    wire [15:0] acc3=chunk3[15:0]+{15'd0,carry48};
    wire [63:0] ACC64={acc3,acc2,acc1,chunk0[15:0]};
	wire [32:0] ACC32  = {ACC64[32] ^ MACH[0] ^ MACL[31], ACC64[31:0]};
    // P1245: phased MAC accumulate pipelined over registered stages, committed on
    // the NEXT CE_F. MAC.W/MAC.L hold MM_DONE low for >=2 CE_R, so MACH/MACL are
    // not architecturally observable before this commit.
    reg [63:0] mac_pq;
    reg [32:0] mac_lo;
    reg [63:0] mac_acc;
    reg [1:0]  mac_st;
    always @(posedge CLK) mac_pq <= commit_product;
    wire [63:0] mac_commit = PHASE_LONG_PATHS ? mac_acc : commit_acc;
    wire [32:0] COMMIT32 = {mac_commit[32] ^ MACH[0] ^ MACL[31], mac_commit[31:0]};
	
	always @(posedge CLK or negedge RST_N) begin
		bit [ 2: 0] MM_CYC;
		bit         MUL_EXEC;
		bit         DMUL_EXEC;
		bit         MACW_EXEC;
		bit         MACL_EXEC;
		bit         SAT;
		bit [15: 0] DW;
		
		if (!RST_N) begin
			MACL <= '0;
			MACH <= '0;
			MA <= '0;
			MB <= '0;
			MM_DONE <= 1;
			MM_CYC <= '0;
			MUL_EXEC <= 0;
			DMUL_EXEC <= 0;
			MACW_EXEC <= 0;
			MACL_EXEC <= 0;
			SIGNED <= 0;
			mac_st <= 2'd0;
			// synopsys translate_off
			MACL <= 32'h01234567;
			MACH <= 32'h89ABCDEF;
			// synopsys translate_on
		end
		else begin
			if ((MAC_SEL != 2'b00) && MAC_WE && EN && CE_R) begin
				MM_DONE <= 1;
				case (MAC_OP) 
					4'b0100,			//LDS Rm,MACx
					4'b1000: begin	//LDS @Rm+,MACx
						if (MAC_SEL[0]) MACL <= CBUS_DI;
						if (MAC_SEL[1]) MACH <= CBUS_DI;
					end
					4'b0001,				//MUL.L
					4'b0010,				//DMULU.L
					4'b0011: begin		//DMULS.L
						if (MAC_SEL[0]) MA <= CBUS_DI;
						if (MAC_SEL[1]) begin
							MB <= CBUS_DI;
							MUL_EXEC <= ~MAC_OP[1];
							DMUL_EXEC <= MAC_OP[1];
							SIGNED <= MAC_OP[0] & MAC_OP[1];
							MM_CYC <= 3'd4;
							MM_DONE <= 0;
						end
					end
					4'b0110,				//MULU.W
					4'b0111: begin		//MULS.W
						MA <= {{16{CBUS_DI[15]&MAC_OP[0]}},CBUS_DI[15:0]};
						MB <= {{16{CBUS_DI[31]&MAC_OP[0]}},CBUS_DI[31:16]};
						MUL_EXEC <= MAC_SEL[1];
						SIGNED <= MAC_OP[0];
						MM_CYC <= 3'd1;
						MM_DONE <= 0;
					end
					4'b1001: begin		//MAC.L @Rm+,@Rn+
						if (MAC_SEL[1]) MA <= CBUS_DI;
						if (MAC_SEL[0]) begin
							MB <= CBUS_DI;
							MACL_EXEC <= 1;
							SIGNED <= MAC_OP[0];
							SAT <= MAC_S;
							MM_CYC <= 3'd4;
							MM_DONE <= 0;
						end
					end
					4'b1011: begin		//MAC.W @Rm+,@Rn+
						DW = !CBUS_A[1] ? CBUS_DI[31:16] : CBUS_DI[15:0];
						if (MAC_SEL[1]) MA <= {{16{DW[15]&MAC_OP[0]}},DW};
						if (MAC_SEL[0]) begin
							MB <= {{16{DW[15]&MAC_OP[0]}},DW};
							MACW_EXEC <= 1;
							SIGNED <= MAC_OP[0];
							SAT <= MAC_S;
							MM_CYC <= 3'd2;
							MM_DONE <= 0;
						end
					end
					4'b1111: {MACH,MACL} <= '0;
					default:;
				endcase
			end
			
			if (!MM_DONE && CE_R) begin
				if (MM_CYC != 3'd0) MM_CYC <= MM_CYC - 3'd1;
				if (MM_CYC == 3'd1) MM_DONE <= 1;
			end
			
			if (MUL_EXEC && (!PHASE_LONG_PATHS || CE_F)) begin
				MACL <= commit_product[31:0];
				MUL_EXEC <= 0;
			end
			
			if (DMUL_EXEC && (!PHASE_LONG_PATHS || CE_F)) begin
				{MACH,MACL} <= commit_product;
				DMUL_EXEC <= 0;
			end
			
			if ((MACW_EXEC || MACL_EXEC) && PHASE_LONG_PATHS && mac_st != 2'd3) begin
				case (mac_st)
					2'd0: if (CE_F) mac_st <= 2'd1;
					2'd1: begin mac_lo <= {1'b0,MACL} + {1'b0,mac_pq[31:0]}; mac_st <= 2'd2; end
					2'd2: begin mac_acc <= {MACH + mac_pq[63:32] + {31'd0,mac_lo[32]}, mac_lo[31:0]}; mac_st <= 2'd3; end
					default:;
				endcase
			end
			if (MACW_EXEC && (PHASE_LONG_PATHS ? (CE_F && mac_st == 2'd3) : 1'b1)) begin
				mac_st <= 2'd0;
				if (!SAT) begin
					{MACH,MACL} <= mac_commit;
				end else begin
					if (COMMIT32[32] != COMMIT32[31]) begin
						MACL <= {COMMIT32[32],{31{~COMMIT32[32]}}};
						MACH <= mac_commit[63:32] | 32'h00000001;
					end else begin
						MACL <= COMMIT32[31:0];
//						MACH <= 32'h00000000;//??
					end
				end
				MACW_EXEC <= 0;
			end
			
			if (MACL_EXEC && (PHASE_LONG_PATHS ? (CE_F && mac_st == 2'd3) : 1'b1)) begin
				mac_st <= 2'd0;
				if (!SAT) begin
					{MACH,MACL} <= mac_commit;
				end else begin
					if (mac_commit[63:48] != {16{mac_commit[47]}}) begin
						{MACH,MACL} <= {{17{MA[31]^MB[31]}},{47{~(MA[31]^MB[31])}}};
					end else begin
						{MACH,MACL} <= mac_commit;
					end
				end
				MACL_EXEC <= 0;
			end
		end
	end
	
	assign CBUS_DO = MAC_SEL[1] ? MACH : MACL;
	assign CBUS_BUSY = ~MM_DONE && (!MAC_OP[2] ? MAC_SEL[0] : |MAC_SEL);

endmodule

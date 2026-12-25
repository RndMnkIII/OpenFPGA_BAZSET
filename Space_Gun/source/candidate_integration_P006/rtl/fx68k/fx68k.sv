//
// FX68K
//
// M68000 cycle accurate, fully synchronous
// Copyright (c) 2018,2021 by Jorge Cwik
// 
// TODO:
// - Everything except bus retry already implemented.

`timescale 1 ns / 1 ns

//`define USE_E_CLKEN
/*
	Define USE_E_CLKEN will output two signals that generate a single cycle pulse just before the raising and falling edges of E.
	Use this when you need to generate changes that must be simultaneous with these edges.
	Most systems don't need this. Note that these signals are not registered. 
 */

// Define this to run a self contained compilation test build
// `define FX68K_TEST

localparam CF = 0, VF = 1, ZF = 2, NF = 3, XF = 4, SF = 13;

localparam UADDR_WIDTH = 10;
localparam UROM_WIDTH = 17;
localparam UROM_DEPTH = 1024;

localparam NADDR_WIDTH = 9;
localparam NANO_WIDTH = 68;
localparam NANO_DEPTH = 336;

localparam BSER1_NMA = 'h003;
localparam RSTP0_NMA = 'h002;
localparam HALT1_NMA = 'h001;
localparam TRAC1_NMA = 'h1C0;
localparam ITLX1_NMA = 'h1C4;

localparam TVN_SPURIOUS = 12;
localparam TVN_AUTOVEC = 13;
localparam TVN_INTERRUPT = 15;

localparam NANO_DOB_DBD = 2'b01;
localparam NANO_DOB_ADB = 2'b10;
localparam NANO_DOB_ALU = 2'b11;


// Clocks, phases and resets
typedef struct {
	logic clk;
	logic extReset;			// External sync reset on emulated system
	logic pwrUp;			// Asserted together with reset on emulated system coldstart
	logic enPhi1, enPhi2;	// Clock enables. Next cycle is PHI1 or PHI2
} s_clks;

// IRD decoded signals
typedef struct {
	logic isPcRel;
	logic isTas;
	logic implicitSp;
	logic toCcr;
	logic rxIsDt, ryIsDt;
	logic rxIsUsp, rxIsMovem, movemPreDecr;
	logic isByte;
	logic isMovep;
	logic [2:0] rx, ry;
	logic rxIsAreg, ryIsAreg;
	logic [15:0] ftuConst;
	logic [5:0] macroTvn;
	logic inhibitCcr;
} s_irdecod;

// Nano code decoded signals
typedef struct {
	logic permStart;
	logic waitBusFinish;
	logic isWrite;
	logic busByte;
	logic isRmc;
	logic noLowByte, noHighByte;
	
	logic updTpend, clrTpend;
	logic tvn2Ftu, const2Ftu;
	logic ftu2Dbl, ftu2Abl;
	logic abl2Pren, updPren;
	logic inl2psw, ftu2Sr, sr2Ftu, ftu2Ccr, pswIToFtu;
	logic ird2Ftu, ssw2Ftu;
	logic initST;
	logic Ir2Ird;
	
	logic auClkEn, noSpAlign;
	logic [2:0] auCntrl;
	logic todbin, toIrc;
	logic dbl2Atl, abl2Atl, atl2Abl, atl2Dbl;
	logic abh2Ath, dbh2Ath;
	logic ath2Dbh, ath2Abh;
	
	logic db2Aob, ab2Aob, au2Aob;
	logic aob2Ab, updSsw;
	// logic adb2Dob, dbd2Dob, alu2Dob;
	logic [1:0] dobCtrl;
	
	logic abh2reg, abl2reg;
	logic reg2abl, reg2abh;
	logic dbh2reg, dbl2reg;
	logic reg2dbl, reg2dbh;
	logic ssp, pchdbh, pcldbl, pclabl, pchabh;
	
	logic rxh2dbh, rxh2abh;
	logic dbl2rxl, dbh2rxh;
	logic rxl2db, rxl2ab;
	logic abl2rxl, abh2rxh;
	logic dbh2ryh, abh2ryh;
	logic ryl2db, ryl2ab;
	logic ryh2dbh, ryh2abh;
	logic dbl2ryl, abl2ryl;
	logic rz;
	logic rxlDbl;
	
	logic [2:0] aluColumn;
	logic [1:0] aluDctrl;
	logic aluActrl;
	logic aluInit, aluFinish;
	logic abd2Dcr, dcr2Dbd;
	logic dbd2Alue, alue2Dbd;
	logic dbd2Alub, abd2Alub;
	
	logic alu2Dbd, alu2Abd;
	logic au2Db, au2Ab, au2Pc;
	logic dbin2Abd, dbin2Dbd;
	logic extDbh, extAbh;
	logic ablAbd, ablAbh;
	logic dblDbd, dblDbh;
	logic abdIsByte;
} s_nanod;

module fx68k #(parameter bit EXTERNAL_CONTROL_ROM = 1'b0) (
	input clk,
	input HALTn,					// Used for single step only. Force high if not used
	// input logic HALTn = 1'b1,			// Not all tools support default port values
	
	// These two signals don't need to be registered. They are not async reset.
	input extReset,			// External sync reset on emulated system
	input pwrUp,			// Asserted together with reset on emulated system coldstart	
	input enPhi1, enPhi2,	// Clock enables. Next cycle is PHI1 or PHI2

	output eRWn, output ASn, output LDSn, output UDSn,
	output logic E, output VMAn,
	
`ifdef USE_E_CLKEN
	// Next cycle would be raising/falling edge of E output
	output E_PosClkEn, E_NegClkEn,
`endif	

	output FC0, output FC1, output FC2,
	output BGn,
	output oRESETn, output oHALTEDn,
	input DTACKn, input VPAn,
	input BERRn,
	input BRn, BGACKn,
	input IPL0n, input IPL1n, input IPL2n,
	input [15:0] iEdb, output [15:0] oEdb,
	output [23:1] eab,
    output wire [UADDR_WIDTH-1:0] rom_micro_addr,
    output wire [NADDR_WIDTH-1:0] rom_nano_addr,
    input wire [UROM_WIDTH-1:0] rom_micro_data,
    input wire [NANO_WIDTH-1:0] rom_nano_data
	);
	
	// wire clock = Clks.clk;
	s_clks Clks;
	
	assign Clks.clk = clk;	
	assign Clks.extReset = extReset;
	assign Clks.pwrUp = pwrUp;	
	assign Clks.enPhi1 = enPhi1;
	assign Clks.enPhi2 = enPhi2;
	
	wire wClk;
	
	// Internal sub clocks T1-T4
	enum int unsigned { T0 = 0, T1, T2, T3, T4} tState;
	wire enT1 = Clks.enPhi1 & (tState == T4) & ~wClk;
	wire enT2 = Clks.enPhi2 & (tState == T1);
	wire enT3 = Clks.enPhi1 & (tState == T2);
	wire enT4 = Clks.enPhi2 & ((tState == T0) | (tState == T3));
	
	// T4 continues ticking during reset and group0 exception.
	// We also need it to erase ucode output latched on T4.
	always_ff @( posedge Clks.clk) begin
		if( Clks.pwrUp)
			tState <= T0;
		else begin
		case( tState)
		T0: if( Clks.enPhi2) tState <= T4;
		T1: if( Clks.enPhi2) tState <= T2;
		T2: if( Clks.enPhi1) tState <= T3;
		T3: if( Clks.enPhi2) tState <= T4;
		T4: if( Clks.enPhi1) tState <= wClk ? T0 : T1;
		endcase
		end
	end
	
	// The following signals are synchronized with 3 couplers, phi1-phi2-phi1.
	// Will be valid internally one cycle later if changed at the rasing edge of the clock.
	//
	// DTACK, BERR
		
	// DTACK valid at S6 if changed at the rasing edge of S4 to avoid wait states.
	// SNC (sncClkEn) is deasserted together (unless DTACK asserted too early).
	//	
	// We synchronize some signals half clock earlier. We compensate later
	reg rDtack, rBerr;
	reg [2:0] rIpl, iIpl;	
	reg Vpai, BeI, Halti, BRi, BgackI, BeiDelay;
	// reg rBR, rHALT;
	wire BeDebounced = ~( BeI | BeiDelay);

	always_ff @( posedge Clks.clk) begin
		if( Clks.pwrUp) begin
			rBerr <= 1'b0;
			BeI <= 1'b0;
		end
		else if( Clks.enPhi2) begin
			rDtack <= DTACKn;
			rBerr <= BERRn;
			rIpl <= ~{ IPL2n, IPL1n, IPL0n};
			iIpl <= rIpl;
			
			// Needed for cycle accuracy but only if BR or HALT are asserted on the wrong edge of the clock			
			// rBR <= BRn;
			// rHALT <= HALTn;
		end
		else if( Clks.enPhi1) begin
			Vpai <= VPAn;
			BeI <= rBerr;
			BeiDelay <= BeI;
			BgackI <= BGACKn;
			
			BRi <= BRn;
			Halti <= HALTn;
			// BRi <= rBR;
			// Halti <= rHALT;			
		end	
	end

	// Instantiate micro and nano rom
	logic [NANO_WIDTH-1:0] nanoLatch;
	logic [NANO_WIDTH-1:0] nanoOutput;
	logic [UROM_WIDTH-1:0] microLatch;
	logic [UROM_WIDTH-1:0] microOutput;
	
	logic [UADDR_WIDTH-1:0] microAddr, nma; 
	logic [NADDR_WIDTH-1:0] nanoAddr, orgAddr;
	wire rstUrom;

	// For the time being, address translation is done for nanorom only. 
	microToNanoAddr microToNanoAddr( .uAddr( nma), .orgAddr);
	
	// Output of these modules will be updated at T2 at the latest (depending on clock division)
	
    // Independent read port on the common immutable array; exact original edge.
    assign rom_micro_addr = microAddr;
    assign rom_nano_addr = nanoAddr;
    generate if (EXTERNAL_CONTROL_ROM) begin : g_shared_rom
        assign microOutput = rom_micro_data;
        assign nanoOutput = rom_nano_data;
    end else begin : g_private_rom
        nanoRom nanoRom( .clk( Clks.clk), .nanoAddr, .nanoOutput);
        uRom uRom( .clk( Clks.clk), .microAddr, .microOutput);
    end endgenerate
	
	always_ff @( posedge Clks.clk) begin
		// uaddr originally latched on T1, except bits 6 & 7, the conditional bits, on T2
		// Seems we can latch whole address at either T1 or T2

		// Originally it's invalid on hardware reset, and forced later when coming out of reset
		if( Clks.pwrUp) begin
			microAddr <= RSTP0_NMA;
			nanoAddr <= RSTP0_NMA;
		end
		else if( enT1) begin
			microAddr <= nma;
			nanoAddr <= orgAddr;				// Register translated uaddr to naddr
		end
			
		if( Clks.extReset) begin
			microLatch <= '0;
			nanoLatch <= '0;
		end
		else if( rstUrom) begin
			// Originally reset these bits only. Not strictly needed like this.
			// Can reset the whole register if it is important.
			{ microLatch[16], microLatch[15], microLatch[0]} <= '0;
			nanoLatch <= '0;
		end
		else if( enT3) begin
			microLatch <= microOutput;
			nanoLatch <= nanoOutput;
		end
					
	end
	

	// Decoded nanocode signals
	s_nanod Nanod;
	// IRD decoded control signals
	s_irdecod Irdecod;

	//	
	reg Tpend;
	reg intPend;											// Interrupt pending
	reg pswT, pswS;
	reg [ 2:0] pswI;
	wire [7:0] ccr;
	
	wire [15:0] psw = { pswT, 1'b0, pswS, 2'b00, pswI, ccr};

	reg [15:0] ftu;
	reg [15:0] Irc, Ir, Ird;
	
	wire [15:0] alue;
	wire [15:0] Abl;
	wire prenEmpty, au05z, dcr4, ze;
	
	wire [UADDR_WIDTH-1:0] a1, a2, a3;
	wire isPriv, isIllegal, isLineA, isLineF;
	

	// IR & IRD forwarding
	always_ff @( posedge Clks.clk) begin
		if( enT1) begin
			if( Nanod.Ir2Ird)
				Ird <= Ir;
			else if(microLatch[0])		// prevented by IR => IRD !
				Ir <= Irc;
		end
	end
	
	wire [3:0] tvn;
	wire waitBusCycle, busStarting;
	wire BusRetry = 1'b0;
	wire busAddrErr;
	wire bciWrite;						// Last bus cycle was write
	wire bgBlock, busAvail;
	wire addrOe;

	wire busIsByte = Nanod.busByte & (Irdecod.isByte | Irdecod.isMovep);
	wire aob0;
	
	reg iStop;								// Internal signal for ending bus cycle
	reg A0Err;								// Force bus/address error ucode
	reg excRst;								// Signal reset exception to sequencer
	reg BerrA;
	reg Spuria, Avia;
	wire Iac;
	
	reg rAddrErr, iBusErr, Err6591;
	wire iAddrErr = rAddrErr & addrOe;		// To simulate async reset
	wire enErrClk;

	// Reset micro/nano latch after T4 of the current ublock.
	assign rstUrom = Clks.enPhi1 & enErrClk;

	uaddrDecode uaddrDecode( .opcode( Ir), .a1, .a2, .a3, .isPriv, .isIllegal, .isLineA, .isLineF, .lineBmap());

	sequencer sequencer( .Clks, .enT3, .microLatch, .Ird,
		.A0Err, .excRst, .BerrA, .busAddrErr, .Spuria, .Avia,
		.Tpend, .intPend, .isIllegal, .isPriv, .isLineA, .isLineF,
		.nma, .a1, .a2, .a3, .tvn,
		.psw, .prenEmpty, .au05z, .dcr4, .ze, .alue01( alue[1:0]), .i11( Irc[ 11]) );

	excUnit excUnit( .Clks, .Nanod, .Irdecod, .enT1, .enT2, .enT3, .enT4,
		.Ird, .ftu, .iEdb, .pswS,
		.prenEmpty, .au05z, .dcr4, .ze, .AblOut( Abl), .eab, .aob0, .Irc, .oEdb,
		.alue, .ccr);

	nDecoder3 nDecoder( .Clks, .Nanod, .Irdecod, .enT2, .enT4, .microLatch, .nanoLatch);
	
	irdDecode irdDecode( .ird( Ird), .Irdecod);
	
	busControl busControl( .Clks, .enT1, .enT4, .permStart( Nanod.permStart), .permStop( Nanod.waitBusFinish), .iStop,
		.aob0, .isWrite( Nanod.isWrite), .isRmc( Nanod.isRmc), .isByte( busIsByte), .busAvail,
		.bciWrite, .addrOe, .bgBlock, .waitBusCycle, .busStarting, .busAddrErr,
		.rDtack, .BeDebounced, .Vpai,
		.ASn, .LDSn, .UDSn, .eRWn);
		
	busArbiter busArbiter( .Clks, .BRi, .BgackI, .Halti, .bgBlock, .busAvail, .BGn);
		
		
	// Output reset & halt control
	wire [1:0] uFc = microLatch[ 16:15];
	logic oReset, oHalted;
	assign oRESETn = !oReset;
	assign oHALTEDn = !oHalted;
	
	// FC without permStart is special, either reset or halt
	always_ff @( posedge Clks.clk) begin
		if( Clks.pwrUp) begin
			oReset <= 1'b0;
			oHalted <= 1'b0;
		end
		else if( enT1) begin
			oReset <= (uFc == 2'b01) & !Nanod.permStart;
			oHalted <= (uFc == 2'b10) & !Nanod.permStart;
		end
	end
		
	logic [2:0] rFC;
	assign { FC2, FC1, FC0} = rFC;					// ~rFC;
	assign Iac = {rFC == 3'b111};					// & Control output enable !!

	always_ff @( posedge Clks.clk) begin
		if( Clks.extReset)
			rFC <= '0;
		else if( enT1 & Nanod.permStart) begin		// S0 phase of bus cycle
			rFC[2] <= pswS;
			// If FC is type 'n' (0) at ucode, access type depends on PC relative mode		
			// We don't care about RZ in this case. Those uinstructions with RZ don't start a bus cycle.
			rFC[1] <= microLatch[ 16] | ( ~microLatch[ 15] & Irdecod.isPcRel);
			rFC[0] <= microLatch[ 15] | ( ~microLatch[ 16] & ~Irdecod.isPcRel);
		end
	end
	
		
	// IPL interface
	reg [2:0] inl;							// Int level latch
	reg updIll;
	reg prevNmi;
	
	wire nmi = (iIpl == 3'b111);
	wire iplStable = (iIpl == rIpl);
	wire iplComp = iIpl > pswI;

	always_ff @( posedge Clks.clk) begin
		if( Clks.extReset) begin
			intPend <= 1'b0;
			prevNmi <= 1'b0;
		end
		else begin
			if( Clks.enPhi2)
				prevNmi <= nmi;
				
			// Originally async RS-Latch on PHI2, followed by a transparent latch on T2
			// Tricky because they might change simultaneously
			// Syncronous on PHI2 is equivalent as long as the output is read on T3!
			
			// Set on stable & NMI edge or compare
			// Clear on: NMI Iack or (stable & !NMI & !Compare)

			if( Clks.enPhi2) begin
				if( iplStable & ((nmi & ~prevNmi) | iplComp) )
					intPend <= 1'b1;
				else if( ((inl == 3'b111) & Iac) | (iplStable & !nmi & !iplComp) )
					intPend <= 1'b0;
			end			
		end
		
		if( Clks.extReset) begin
			inl <= '1;
			updIll <= 1'b0;
		end
		else if( enT4)
			updIll <= microLatch[0];		// Update on any IRC->IR
		else if( enT1 & updIll)
			inl <= iIpl;					// Timing is correct.
			
		// Spurious interrupt, BERR on Interrupt Ack.
		// Autovector interrupt. VPA on IACK.
		// Timing is tight. Spuria is deasserted just after exception exception is recorded.
		if( enT4) begin
			Spuria <= ~BeiDelay & Iac;
			Avia <= ~Vpai & Iac;
		end
			
	end
		
	assign enErrClk = iAddrErr | iBusErr;
	assign wClk = waitBusCycle | ~BeI | iAddrErr | Err6591;
	
	// E clock and counter, VMA
	reg [3:0] eCntr;
	reg rVma;
	
	assign VMAn = rVma;
	
	// Internal stop just one cycle before E falling edge
	wire xVma = ~rVma & (eCntr == 8);
	
`ifdef USE_E_CLKEN
	assign E_PosClkEn = (Clks.enPhi2 & (eCntr == 5));
	assign E_NegClkEn = (Clks.enPhi2 & (eCntr == 9));
`endif
	
	always_ff @( posedge Clks.clk) begin
		if( Clks.pwrUp) begin
			E <= 1'b0;
			eCntr <='0;
			rVma <= 1'b1;
		end
		if( Clks.enPhi2) begin
			if( eCntr == 9)
				E <= 1'b0;
			else if( eCntr == 5)
				E <= 1'b1;

			if( eCntr == 9)
				eCntr <= '0;
			else
				eCntr <= eCntr + 1'b1;
		end
		
		if( Clks.enPhi2 & addrOe & ~Vpai & (eCntr == 3))
			rVma <= 1'b0;
		else if( Clks.enPhi1 & eCntr == '0)
			rVma <= 1'b1;
	end
		
	always_ff @( posedge Clks.clk) begin
	
		// This timing is critical to stop the clock phases at the exact point on bus/addr error.
		// Timing should be such that current ublock completes (up to T3 or T4).
		// But T1 for the next ublock shouldn't happen. Next T1 only after resetting ucode and ncode latches.
		
		if( Clks.extReset)
			rAddrErr <= 1'b0;
		else if( Clks.enPhi1) begin
			if( busAddrErr & addrOe)		// Not on T1 ?!
				rAddrErr <= 1'b1;
			else if( ~addrOe)				// Actually async reset!
				rAddrErr <= 1'b0;
		end
		
		if( Clks.extReset)
			iBusErr <= 1'b0;
		else if( Clks.enPhi1) begin
			iBusErr <= ( BerrA & ~BeI & ~Iac & !BusRetry);
		end

		if( Clks.extReset)
			BerrA <= 1'b0;
		else if( Clks.enPhi2) begin
			if( ~BeI & ~Iac & addrOe)
				BerrA <= 1'b1;
			// else if( BeI & addrOe)			// Bad, async reset since addrOe raising edge
			else if( BeI & busStarting)			// So replaced with this that raises one cycle earlier
				BerrA <= 1'b0;
		end

		// Signal reset exception to sequencer.
		// Originally cleared on 1st T2 after permstart. Must keep it until TVN latched.
		if( Clks.extReset)
			excRst <= 1'b1;
		else if( enT2 & Nanod.permStart)
			excRst <= 1'b0;
		
		if( Clks.extReset)
			A0Err <= 1'b1;								// A0 Reset
		else if( enT3)									// Keep set until new urom words are being latched
			A0Err <= 1'b0;
		else if( Clks.enPhi1 & enErrClk & (busAddrErr | BerrA))		// Check bus error timing
			A0Err <= 1'b1;
		
		if( Clks.extReset) begin
			iStop <= 1'b0;
			Err6591 <= 1'b0;
		end
		else if( Clks.enPhi1)
			Err6591 <= enErrClk;
		else if( Clks.enPhi2)
			iStop <= xVma | (Vpai & (iAddrErr | ~rBerr));
	end
	
	// PSW
	logic irdToCcr_t4;
	always_ff @( posedge Clks.clk) begin				
		if( Clks.pwrUp) begin
			Tpend <= 1'b0;
			{pswT, pswS, pswI } <= '0;
			irdToCcr_t4 <= '0;
		end
		
		else if( enT4) begin
			irdToCcr_t4 <= Irdecod.toCcr;
		end
		
		else if( enT3) begin
		
			// UNIQUE IF !!	
			if( Nanod.updTpend)
				Tpend <= pswT;
			else if( Nanod.clrTpend)
				Tpend <= 1'b0;
			
			// UNIQUE IF !!	
			if( Nanod.ftu2Sr & !irdToCcr_t4)
				{pswT, pswS, pswI } <= { ftu[ 15], ftu[13], ftu[10:8]};
			else begin
				if( Nanod.initST) begin
					pswS <= 1'b1;
					pswT <= 1'b0;
				end
				if( Nanod.inl2psw)
					pswI <= inl;
			end
				
		end
	end
		
	// FTU
	reg [4:0] ssw;
	reg [3:0] tvnLatch;
	logic [15:0] tvnMux;
	reg inExcept01;
	
	// Seems CPU has a buglet here.
	// Flagging group 0 exceptions from TVN might not work because some bus cycles happen before TVN is updated.
	// But doesn't matter because a group 0 exception inside another one will halt the CPU anyway and won't save the SSW.
		
	always_ff @( posedge Clks.clk) begin
	
		// Updated at the start of the exception ucode
		if( Nanod.updSsw & enT3) begin
			ssw <= { ~bciWrite, inExcept01, rFC};
		end
	
		// Update TVN on T1 & IR=>IRD
		if( enT1 & Nanod.Ir2Ird) begin
			tvnLatch <= tvn;
			inExcept01 <= (tvn != 1);
		end
			
		if( Clks.pwrUp)
			ftu <= '0;
		else if( enT3) begin
			unique case( 1'b1)
			Nanod.tvn2Ftu:				ftu <= tvnMux;
			
			// 0 on unused bits seem to come from ftuConst PLA previously clearing FBUS
			Nanod.sr2Ftu:				ftu <= {pswT, 1'b0, pswS, 2'b00, pswI, 3'b000, ccr[4:0] };
			
			Nanod.ird2Ftu:				ftu <= Ird;
			Nanod.ssw2Ftu:				ftu[4:0] <= ssw;						// Undoc. Other bits must be preserved from IRD saved above!
			Nanod.pswIToFtu:			ftu <= { 12'hFFF, pswI, 1'b0};			// Interrupt level shifted
			Nanod.const2Ftu:			ftu <= Irdecod.ftuConst;
			Nanod.abl2Pren:				ftu <= Abl;								// From ALU or datareg. Used for SR modify
			default:					ftu <= ftu;
			endcase
		end
	end
	
	always_comb begin
		if( inExcept01) begin
			// Unique IF !!!
			if( tvnLatch == TVN_SPURIOUS)
				tvnMux = {9'b0, 5'd24, 2'b00};
			else if( tvnLatch == TVN_AUTOVEC)
				tvnMux = {9'b0, 2'b11, pswI, 2'b00};				// Set TVN PLA decoder
			else if( tvnLatch == TVN_INTERRUPT)
				tvnMux = {6'b0, Ird[7:0], 2'b00};					// Interrupt vector was read and transferred to IRD
			else
				tvnMux = {10'b0, tvnLatch, 2'b00};
		end
		else
			tvnMux = { 8'h0, Irdecod.macroTvn, 2'b00};
	end
				
endmodule

// Nanorom (plus) decoder for die nanocode
module nDecoder3( input s_clks Clks, input s_irdecod Irdecod, output s_nanod Nanod,
	input enT2, enT4,
	input [UROM_WIDTH-1:0] microLatch,
	input [NANO_WIDTH-1:0] nanoLatch);

	// Individual field nets avoid mixed process drivers on aggregate port.
	logic  nano_field_permStart;
	logic  nano_field_waitBusFinish;
	logic  nano_field_isWrite;
	logic  nano_field_busByte;
	logic  nano_field_isRmc;
	logic  nano_field_noLowByte;
	logic  nano_field_noHighByte;
	logic  nano_field_updTpend;
	logic  nano_field_clrTpend;
	logic  nano_field_tvn2Ftu;
	logic  nano_field_const2Ftu;
	logic  nano_field_ftu2Dbl;
	logic  nano_field_ftu2Abl;
	logic  nano_field_abl2Pren;
	logic  nano_field_updPren;
	logic  nano_field_inl2psw;
	logic  nano_field_ftu2Sr;
	logic  nano_field_sr2Ftu;
	logic  nano_field_ftu2Ccr;
	logic  nano_field_pswIToFtu;
	logic  nano_field_ird2Ftu;
	logic  nano_field_ssw2Ftu;
	logic  nano_field_initST;
	logic  nano_field_Ir2Ird;
	logic  nano_field_auClkEn;
	logic  nano_field_noSpAlign;
	logic [2:0] nano_field_auCntrl;
	logic  nano_field_todbin;
	logic  nano_field_toIrc;
	logic  nano_field_dbl2Atl;
	logic  nano_field_abl2Atl;
	logic  nano_field_atl2Abl;
	logic  nano_field_atl2Dbl;
	logic  nano_field_abh2Ath;
	logic  nano_field_dbh2Ath;
	logic  nano_field_ath2Dbh;
	logic  nano_field_ath2Abh;
	logic  nano_field_db2Aob;
	logic  nano_field_ab2Aob;
	logic  nano_field_au2Aob;
	logic  nano_field_aob2Ab;
	logic  nano_field_updSsw;
	logic [1:0] nano_field_dobCtrl;
	logic  nano_field_abh2reg;
	logic  nano_field_abl2reg;
	logic  nano_field_reg2abl;
	logic  nano_field_reg2abh;
	logic  nano_field_dbh2reg;
	logic  nano_field_dbl2reg;
	logic  nano_field_reg2dbl;
	logic  nano_field_reg2dbh;
	logic  nano_field_ssp;
	logic  nano_field_pchdbh;
	logic  nano_field_pcldbl;
	logic  nano_field_pclabl;
	logic  nano_field_pchabh;
	logic  nano_field_rxh2dbh;
	logic  nano_field_rxh2abh;
	logic  nano_field_dbl2rxl;
	logic  nano_field_dbh2rxh;
	logic  nano_field_rxl2db;
	logic  nano_field_rxl2ab;
	logic  nano_field_abl2rxl;
	logic  nano_field_abh2rxh;
	logic  nano_field_dbh2ryh;
	logic  nano_field_abh2ryh;
	logic  nano_field_ryl2db;
	logic  nano_field_ryl2ab;
	logic  nano_field_ryh2dbh;
	logic  nano_field_ryh2abh;
	logic  nano_field_dbl2ryl;
	logic  nano_field_abl2ryl;
	logic  nano_field_rz;
	logic  nano_field_rxlDbl;
	logic [2:0] nano_field_aluColumn;
	logic [1:0] nano_field_aluDctrl;
	logic  nano_field_aluActrl;
	logic  nano_field_aluInit;
	logic  nano_field_aluFinish;
	logic  nano_field_abd2Dcr;
	logic  nano_field_dcr2Dbd;
	logic  nano_field_dbd2Alue;
	logic  nano_field_alue2Dbd;
	logic  nano_field_dbd2Alub;
	logic  nano_field_abd2Alub;
	logic  nano_field_alu2Dbd;
	logic  nano_field_alu2Abd;
	logic  nano_field_au2Db;
	logic  nano_field_au2Ab;
	logic  nano_field_au2Pc;
	logic  nano_field_dbin2Abd;
	logic  nano_field_dbin2Dbd;
	logic  nano_field_extDbh;
	logic  nano_field_extAbh;
	logic  nano_field_ablAbd;
	logic  nano_field_ablAbh;
	logic  nano_field_dblDbd;
	logic  nano_field_dblDbh;
	logic  nano_field_abdIsByte;

localparam NANO_IR2IRD = 67;
localparam NANO_TOIRC = 66;
localparam NANO_ALU_COL = 63;		// ALU operator column order is 63-64-65 !
localparam NANO_ALU_FI = 61;	// ALU finish-init 62-61
localparam NANO_TODBIN = 60;
localparam NANO_ALUE = 57;			// 57-59 shared with DCR control
localparam NANO_DCR = 57;			// 57-59 shared with ALUE control
localparam NANO_DOBCTRL_1 = 56;		// Input to control and permwrite
localparam NANO_LOWBYTE = 55;		// Used by MOVEP
localparam NANO_HIGHBYTE = 54;
localparam NANO_DOBCTRL_0 = 53;		// Input to control and permwrite
localparam NANO_ALU_DCTRL = 51;	// 52-51 databus input mux control
localparam NANO_ALU_ACTRL = 50;	// addrbus input mux control
localparam NANO_DBD2ALUB = 49;
localparam NANO_ABD2ALUB = 48;
localparam NANO_DBIN2DBD = 47;
localparam NANO_DBIN2ABD = 46;
localparam NANO_ALU2ABD = 45;
localparam NANO_ALU2DBD = 44;
localparam NANO_RZ = 43;
localparam NANO_BUSBYTE = 42;		// If *both* this set and instruction is byte sized, then bus cycle is byte sized.
localparam NANO_PCLABL = 41;
localparam NANO_RXL_DBL = 40;		// Switches RXL/RYL on DBL/ABL buses
localparam NANO_PCLDBL = 39;
localparam NANO_ABDHRECHARGE = 38;
localparam NANO_REG2ABL = 37;		// register to ABL
localparam NANO_ABL2REG = 36;		// ABL to register
localparam NANO_ABLABD = 35;
localparam NANO_DBLDBD = 34;
localparam NANO_DBL2REG = 33;		// DBL to register
localparam NANO_REG2DBL = 32;		// register to DBL
localparam NANO_ATLCTRL = 29;		// 31-29
localparam NANO_FTUCONTROL = 25;
localparam NANO_SSP = 24;
localparam NANO_RXH_DBH = 22;		// Switches RXH/RYH on DBH/ABH buses
localparam NANO_AUOUT = 20;			// 21-20
localparam NANO_AUCLKEN = 19;
localparam NANO_AUCTRL = 16;		// 18-16
localparam NANO_DBLDBH = 15;
localparam NANO_ABLABH = 14;
localparam NANO_EXT_ABH = 13;
localparam NANO_EXT_DBH = 12;
localparam NANO_ATHCTRL = 9;		// 11-9
localparam NANO_REG2ABH = 8;		// register to ABH
localparam NANO_ABH2REG = 7;		// ABH to register
localparam NANO_REG2DBH = 6;		// register to DBH
localparam NANO_DBH2REG = 5;		// DBH to register
localparam NANO_AOBCTRL = 3;		// 4-3
localparam NANO_PCH = 0;			// 1-0 PchDbh PchAbh
localparam NANO_NO_SP_ALGN = 0;		// Same bits as above when both set

localparam NANO_FTU_UPDTPEND = 1;		// Also loads FTU constant according to IRD !
localparam NANO_FTU_INIT_ST = 15;		// Set S, clear T (but not TPEND)
localparam NANO_FTU_CLRTPEND = 14;
localparam NANO_FTU_TVN = 13;
localparam NANO_FTU_ABL2PREN = 12;		// ABL => FTU & ABL => PREN. Both transfers enabled, but only one will be used depending on uroutine.
localparam NANO_FTU_SSW = 11;
localparam NANO_FTU_RSTPREN = 10;
localparam NANO_FTU_IRD = 9;
localparam NANO_FTU_2ABL = 8;
localparam NANO_FTU_RDSR = 7;
localparam NANO_FTU_INL = 6;
localparam NANO_FTU_PSWI = 5;		// Read Int Mask into FTU
localparam NANO_FTU_DBL = 4;
localparam NANO_FTU_2SR = 2;
localparam NANO_FTU_CONST = 1;

	reg [3:0] ftuCtrl;
	logic [2:0] atl_q, ath_q, dcra_q;
	logic [7:0] rf_en_q;
	logic sel_l_q, sel_h_q;
	
	
	logic [2:0] athCtrl, atlCtrl;
	assign athCtrl = nanoLatch[ NANO_ATHCTRL+2: NANO_ATHCTRL];
	assign atlCtrl = nanoLatch[ NANO_ATLCTRL+2: NANO_ATLCTRL];
	wire [1:0] aobCtrl = nanoLatch[ NANO_AOBCTRL+1:NANO_AOBCTRL];
	wire [1:0] dobCtrl = {nanoLatch[ NANO_DOBCTRL_1], nanoLatch[NANO_DOBCTRL_0]};
	
	always_ff @( posedge Clks.clk) begin
		if( enT4) begin
			// Reverse order!
			ftuCtrl <= { nanoLatch[ NANO_FTUCONTROL+0], nanoLatch[ NANO_FTUCONTROL+1], nanoLatch[ NANO_FTUCONTROL+2], nanoLatch[ NANO_FTUCONTROL+3]} ;
				
			nano_field_auClkEn <= !nanoLatch[ NANO_AUCLKEN];
			nano_field_auCntrl <= nanoLatch[ NANO_AUCTRL+2 : NANO_AUCTRL+0];
			nano_field_noSpAlign <= (nanoLatch[ NANO_NO_SP_ALGN + 1:NANO_NO_SP_ALGN] == 2'b11);			
			nano_field_extDbh <= nanoLatch[ NANO_EXT_DBH];
			nano_field_extAbh <= nanoLatch[ NANO_EXT_ABH];
			nano_field_todbin <= nanoLatch[ NANO_TODBIN];
			nano_field_toIrc <=  nanoLatch[ NANO_TOIRC];
			
			// ablAbd is disabled on byte transfers (adbhCharge plus irdIsByte). Not sure the combination makes much sense.
			// It happens in a few cases but I don't see anything enabled on abL (or abH) section anyway.
			
			nano_field_ablAbd <= nanoLatch[ NANO_ABLABD];
			nano_field_ablAbh <= nanoLatch[ NANO_ABLABH];
			nano_field_dblDbd <= nanoLatch[ NANO_DBLDBD];
			nano_field_dblDbh <= nanoLatch[ NANO_DBLDBH];



			nano_field_alu2Dbd <= nanoLatch[ NANO_ALU2DBD];
			nano_field_alu2Abd <= nanoLatch[ NANO_ALU2ABD];
			nano_field_dbin2Abd <= nanoLatch[ NANO_DBIN2ABD];
			nano_field_au2Ab <= (nanoLatch[ NANO_AUOUT + 1: NANO_AUOUT] == 2'b10);



			nano_field_dbd2Alub <= nanoLatch[ NANO_DBD2ALUB];
			nano_field_abd2Alub <= nanoLatch[ NANO_ABD2ALUB];			
			
			// Originally not latched. We better should because we transfer one cycle later, T3 instead of T1.
			nano_field_dobCtrl <= dobCtrl;
			// nano_field_adb2Dob <= (dobCtrl == 2'b10);			nano_field_dbd2Dob <= (dobCtrl == 2'b01);			nano_field_alu2Dob <= (dobCtrl == 2'b11);
							
		end
	end
	

	// Exact T4 compact state; decode after capture. Timing must be requalified.
	always_ff @(posedge Clks.clk) begin
		if (enT4) begin
			atl_q <= atlCtrl; ath_q <= athCtrl;
			dcra_q <= nanoLatch[NANO_DCR+2:NANO_DCR];
			sel_l_q <= nanoLatch[NANO_RXL_DBL]; sel_h_q <= nanoLatch[NANO_RXH_DBH];
			rf_en_q[0] <= nano_field_reg2dbl & !dblSpecial;
			rf_en_q[1] <= nano_field_reg2abl & !ablSpecial;
			rf_en_q[2] <= nano_field_dbl2reg & !dblSpecial;
			rf_en_q[3] <= nano_field_abl2reg & !ablSpecial;
			rf_en_q[4] <= nano_field_reg2dbh & !dbhSpecial;
			rf_en_q[5] <= nano_field_reg2abh & !abhSpecial;
			rf_en_q[6] <= nano_field_dbh2reg & !dbhSpecial;
			rf_en_q[7] <= nano_field_abh2reg & !abhSpecial;
		end
	end
	assign nano_field_dbl2Atl = (atl_q == 3'b010);
	assign nano_field_atl2Dbl = (atl_q == 3'b011);
	assign nano_field_abl2Atl = (atl_q == 3'b100);
	assign nano_field_atl2Abl = (atl_q == 3'b101);
	assign nano_field_aob2Ab = (ath_q == 3'b101);		// Used on BSER1 only
	assign nano_field_abh2Ath = (ath_q == 3'b001) | (ath_q == 3'b101);
	assign nano_field_dbh2Ath = (ath_q == 3'b100);
	assign nano_field_ath2Dbh = (ath_q == 3'b110);
	assign nano_field_ath2Abh = (ath_q == 3'b011);			
	assign nano_field_abd2Dcr = (dcra_q[1:0] == 2'b11);
	assign nano_field_dcr2Dbd = (dcra_q[2:1] == 2'b11);
	assign nano_field_dbd2Alue = (dcra_q[2:1] == 2'b10);
	assign nano_field_alue2Dbd = (dcra_q[1:0] == 2'b01);
	assign nano_field_rxl2db = rf_en_q[0] & sel_l_q;
	assign nano_field_rxl2ab = rf_en_q[1] & !sel_l_q;
	assign nano_field_dbl2rxl = rf_en_q[2] & sel_l_q;
	assign nano_field_abl2rxl = rf_en_q[3] & !sel_l_q;
	assign nano_field_rxh2dbh = rf_en_q[4] & sel_h_q;
	assign nano_field_rxh2abh = rf_en_q[5] & !sel_h_q;
	assign nano_field_dbh2rxh = rf_en_q[6] & sel_h_q;
	assign nano_field_abh2rxh = rf_en_q[7] & !sel_h_q;
	assign nano_field_dbh2ryh = rf_en_q[6] & !sel_h_q;
	assign nano_field_abh2ryh = rf_en_q[7] & sel_h_q;
	assign nano_field_dbl2ryl = rf_en_q[2] & !sel_l_q;
	assign nano_field_abl2ryl = rf_en_q[3] & sel_l_q;
	assign nano_field_ryl2db = rf_en_q[0] & !sel_l_q;
	assign nano_field_ryl2ab = rf_en_q[1] & sel_l_q;
	assign nano_field_ryh2dbh = rf_en_q[4] & !sel_h_q;
	assign nano_field_ryh2abh = rf_en_q[5] & sel_h_q;

	// Update SSW at the start of Bus/Addr error ucode
	assign nano_field_updSsw = nano_field_aob2Ab;

	assign nano_field_updTpend = (ftuCtrl == NANO_FTU_UPDTPEND);
	assign nano_field_clrTpend = (ftuCtrl == NANO_FTU_CLRTPEND);
	assign nano_field_tvn2Ftu = (ftuCtrl == NANO_FTU_TVN);
	assign nano_field_const2Ftu = (ftuCtrl == NANO_FTU_CONST);
	assign nano_field_ftu2Dbl = (ftuCtrl == NANO_FTU_DBL) | ( ftuCtrl == NANO_FTU_INL);	
	assign nano_field_ftu2Abl = (ftuCtrl == NANO_FTU_2ABL);	
	assign nano_field_inl2psw = (ftuCtrl == NANO_FTU_INL);
	assign nano_field_pswIToFtu = (ftuCtrl == NANO_FTU_PSWI);
	assign nano_field_ftu2Sr = (ftuCtrl == NANO_FTU_2SR);
	assign nano_field_sr2Ftu = (ftuCtrl == NANO_FTU_RDSR);
	assign nano_field_ird2Ftu = (ftuCtrl == NANO_FTU_IRD);		// Used on bus/addr error
	assign nano_field_ssw2Ftu = (ftuCtrl == NANO_FTU_SSW);
	assign nano_field_initST = (ftuCtrl == NANO_FTU_INL) | (ftuCtrl == NANO_FTU_CLRTPEND) | (ftuCtrl == NANO_FTU_INIT_ST);
	assign nano_field_abl2Pren = (ftuCtrl == NANO_FTU_ABL2PREN);
	assign nano_field_updPren = (ftuCtrl == NANO_FTU_RSTPREN);
	
	assign nano_field_Ir2Ird = nanoLatch[ NANO_IR2IRD];

	// ALU control better latched later after combining with IRD decoding
		
	assign nano_field_aluDctrl = nanoLatch[ NANO_ALU_DCTRL+1 : NANO_ALU_DCTRL];
	assign nano_field_aluActrl = nanoLatch[ NANO_ALU_ACTRL];
	assign nano_field_aluColumn = { nanoLatch[ NANO_ALU_COL], nanoLatch[ NANO_ALU_COL+1], nanoLatch[ NANO_ALU_COL+2]};
	wire [1:0] aluFinInit = nanoLatch[ NANO_ALU_FI+1:NANO_ALU_FI];
	assign nano_field_aluFinish = (aluFinInit == 2'b10);
	assign nano_field_aluInit = (aluFinInit == 2'b01);

	// FTU 2 CCR encoded as both ALU Init and ALU Finish set.
	// In theory this encoding allows writes to CCR without writing to SR
	// But FTU 2 CCR and to SR are both set together at nanorom.
	assign nano_field_ftu2Ccr = ( aluFinInit == 2'b11);

	assign nano_field_abdIsByte = nanoLatch[ NANO_ABDHRECHARGE];
	
	// Not being latched on T4 creates non unique case warning!
	assign nano_field_au2Db = (nanoLatch[ NANO_AUOUT + 1: NANO_AUOUT] == 2'b01);
	// isolated experiment: local AU-to-AB source sampled at T4
	assign nano_field_au2Pc = (nanoLatch[ NANO_AUOUT + 1: NANO_AUOUT] == 2'b11);
	
	assign nano_field_db2Aob = (aobCtrl == 2'b10);
	assign nano_field_ab2Aob = (aobCtrl == 2'b01);
	assign nano_field_au2Aob = (aobCtrl == 2'b11);
	
	// isolated experiment: ABD DBIN selector captured at T4 alongside ALU
	assign nano_field_dbin2Dbd = nanoLatch[ NANO_DBIN2DBD];
	
	assign nano_field_permStart = (| aobCtrl);
	assign nano_field_isWrite  = ( | dobCtrl);
	assign nano_field_waitBusFinish = nanoLatch[ NANO_TOIRC] | nanoLatch[ NANO_TODBIN] | nano_field_isWrite;
	assign nano_field_busByte = nanoLatch[ NANO_BUSBYTE];
	
	assign nano_field_noLowByte = nanoLatch[ NANO_LOWBYTE];
	assign nano_field_noHighByte = nanoLatch[ NANO_HIGHBYTE];	
			
	// Not registered. Register at T4 after combining
	// Might be better to remove all those and combine here instead of at execution unit !!
	assign nano_field_abl2reg = nanoLatch[ NANO_ABL2REG];
	assign nano_field_abh2reg = nanoLatch[ NANO_ABH2REG];
	assign nano_field_dbl2reg = nanoLatch[ NANO_DBL2REG];
	assign nano_field_dbh2reg = nanoLatch[ NANO_DBH2REG];
	assign nano_field_reg2dbl = nanoLatch[ NANO_REG2DBL];
	assign nano_field_reg2dbh = nanoLatch[ NANO_REG2DBH];
	assign nano_field_reg2abl = nanoLatch[ NANO_REG2ABL];
	assign nano_field_reg2abh = nanoLatch[ NANO_REG2ABH];
	
	assign nano_field_ssp = nanoLatch[ NANO_SSP];
	
	assign nano_field_rz = nanoLatch[ NANO_RZ];
	
	// Actually DTL can't happen on PC relative mode. See IR decoder.
	
	wire dtldbd = 1'b0;
	wire dthdbh = 1'b0;
	wire dtlabd = 1'b0;
	wire dthabh = 1'b0;
	
	wire dblSpecial = nano_field_pcldbl | dtldbd;
	wire dbhSpecial = nano_field_pchdbh | dthdbh;
	wire ablSpecial = nano_field_pclabl | dtlabd;
	wire abhSpecial = nano_field_pchabh | dthabh;
			
	//
	// Combine with IRD decoding
	// Careful that IRD is updated only on T1! All output depending on IRD must be latched on T4!
	//
	
	// PC used instead of RY on PC relative instuctions
	
	assign nano_field_rxlDbl = nanoLatch[ NANO_RXL_DBL];
	wire isPcRel = Irdecod.isPcRel & !nano_field_rz;
	wire pcRelDbl = isPcRel & !nanoLatch[ NANO_RXL_DBL];
	wire pcRelDbh = isPcRel & !nanoLatch[ NANO_RXH_DBH];
	wire pcRelAbl = isPcRel & nanoLatch[ NANO_RXL_DBL];
	wire pcRelAbh = isPcRel & nanoLatch[ NANO_RXH_DBH];
	
	assign nano_field_pcldbl = nanoLatch[ NANO_PCLDBL] | pcRelDbl;
	assign nano_field_pchdbh = (nanoLatch[ NANO_PCH+1:NANO_PCH] == 2'b01) | pcRelDbh;
	
	assign nano_field_pclabl = nanoLatch[ NANO_PCLABL] | pcRelAbl;
	assign nano_field_pchabh = (nanoLatch[ NANO_PCH+1:NANO_PCH] == 2'b10) | pcRelAbh;

	// Might be better not to register these signals to allow latching RX/RY mux earlier!
	// But then must latch Irdecod.isPcRel on T3!

	always_ff @( posedge Clks.clk) begin
		if( enT4) begin


		end
		
		// Originally isTas only delayed on T2 (and seems only a late mask rev fix)
		// Better latch the combination on T4
		if( enT4)
			nano_field_isRmc <= Irdecod.isTas & nanoLatch[ NANO_BUSBYTE];
	end
			
	

	// One owner for every Nanod member; no additional state or latency.
	always_comb begin
		Nanod.permStart = nano_field_permStart;
		Nanod.waitBusFinish = nano_field_waitBusFinish;
		Nanod.isWrite = nano_field_isWrite;
		Nanod.busByte = nano_field_busByte;
		Nanod.isRmc = nano_field_isRmc;
		Nanod.noLowByte = nano_field_noLowByte;
		Nanod.noHighByte = nano_field_noHighByte;
		Nanod.updTpend = nano_field_updTpend;
		Nanod.clrTpend = nano_field_clrTpend;
		Nanod.tvn2Ftu = nano_field_tvn2Ftu;
		Nanod.const2Ftu = nano_field_const2Ftu;
		Nanod.ftu2Dbl = nano_field_ftu2Dbl;
		Nanod.ftu2Abl = nano_field_ftu2Abl;
		Nanod.abl2Pren = nano_field_abl2Pren;
		Nanod.updPren = nano_field_updPren;
		Nanod.inl2psw = nano_field_inl2psw;
		Nanod.ftu2Sr = nano_field_ftu2Sr;
		Nanod.sr2Ftu = nano_field_sr2Ftu;
		Nanod.ftu2Ccr = nano_field_ftu2Ccr;
		Nanod.pswIToFtu = nano_field_pswIToFtu;
		Nanod.ird2Ftu = nano_field_ird2Ftu;
		Nanod.ssw2Ftu = nano_field_ssw2Ftu;
		Nanod.initST = nano_field_initST;
		Nanod.Ir2Ird = nano_field_Ir2Ird;
		Nanod.auClkEn = nano_field_auClkEn;
		Nanod.noSpAlign = nano_field_noSpAlign;
		Nanod.auCntrl = nano_field_auCntrl;
		Nanod.todbin = nano_field_todbin;
		Nanod.toIrc = nano_field_toIrc;
		Nanod.dbl2Atl = nano_field_dbl2Atl;
		Nanod.abl2Atl = nano_field_abl2Atl;
		Nanod.atl2Abl = nano_field_atl2Abl;
		Nanod.atl2Dbl = nano_field_atl2Dbl;
		Nanod.abh2Ath = nano_field_abh2Ath;
		Nanod.dbh2Ath = nano_field_dbh2Ath;
		Nanod.ath2Dbh = nano_field_ath2Dbh;
		Nanod.ath2Abh = nano_field_ath2Abh;
		Nanod.db2Aob = nano_field_db2Aob;
		Nanod.ab2Aob = nano_field_ab2Aob;
		Nanod.au2Aob = nano_field_au2Aob;
		Nanod.aob2Ab = nano_field_aob2Ab;
		Nanod.updSsw = nano_field_updSsw;
		Nanod.dobCtrl = nano_field_dobCtrl;
		Nanod.abh2reg = nano_field_abh2reg;
		Nanod.abl2reg = nano_field_abl2reg;
		Nanod.reg2abl = nano_field_reg2abl;
		Nanod.reg2abh = nano_field_reg2abh;
		Nanod.dbh2reg = nano_field_dbh2reg;
		Nanod.dbl2reg = nano_field_dbl2reg;
		Nanod.reg2dbl = nano_field_reg2dbl;
		Nanod.reg2dbh = nano_field_reg2dbh;
		Nanod.ssp = nano_field_ssp;
		Nanod.pchdbh = nano_field_pchdbh;
		Nanod.pcldbl = nano_field_pcldbl;
		Nanod.pclabl = nano_field_pclabl;
		Nanod.pchabh = nano_field_pchabh;
		Nanod.rxh2dbh = nano_field_rxh2dbh;
		Nanod.rxh2abh = nano_field_rxh2abh;
		Nanod.dbl2rxl = nano_field_dbl2rxl;
		Nanod.dbh2rxh = nano_field_dbh2rxh;
		Nanod.rxl2db = nano_field_rxl2db;
		Nanod.rxl2ab = nano_field_rxl2ab;
		Nanod.abl2rxl = nano_field_abl2rxl;
		Nanod.abh2rxh = nano_field_abh2rxh;
		Nanod.dbh2ryh = nano_field_dbh2ryh;
		Nanod.abh2ryh = nano_field_abh2ryh;
		Nanod.ryl2db = nano_field_ryl2db;
		Nanod.ryl2ab = nano_field_ryl2ab;
		Nanod.ryh2dbh = nano_field_ryh2dbh;
		Nanod.ryh2abh = nano_field_ryh2abh;
		Nanod.dbl2ryl = nano_field_dbl2ryl;
		Nanod.abl2ryl = nano_field_abl2ryl;
		Nanod.rz = nano_field_rz;
		Nanod.rxlDbl = nano_field_rxlDbl;
		Nanod.aluColumn = nano_field_aluColumn;
		Nanod.aluDctrl = nano_field_aluDctrl;
		Nanod.aluActrl = nano_field_aluActrl;
		Nanod.aluInit = nano_field_aluInit;
		Nanod.aluFinish = nano_field_aluFinish;
		Nanod.abd2Dcr = nano_field_abd2Dcr;
		Nanod.dcr2Dbd = nano_field_dcr2Dbd;
		Nanod.dbd2Alue = nano_field_dbd2Alue;
		Nanod.alue2Dbd = nano_field_alue2Dbd;
		Nanod.dbd2Alub = nano_field_dbd2Alub;
		Nanod.abd2Alub = nano_field_abd2Alub;
		Nanod.alu2Dbd = nano_field_alu2Dbd;
		Nanod.alu2Abd = nano_field_alu2Abd;
		Nanod.au2Db = nano_field_au2Db;
		Nanod.au2Ab = nano_field_au2Ab;
		Nanod.au2Pc = nano_field_au2Pc;
		Nanod.dbin2Abd = nano_field_dbin2Abd;
		Nanod.dbin2Dbd = nano_field_dbin2Dbd;
		Nanod.extDbh = nano_field_extDbh;
		Nanod.extAbh = nano_field_extAbh;
		Nanod.ablAbd = nano_field_ablAbd;
		Nanod.ablAbh = nano_field_ablAbh;
		Nanod.dblDbd = nano_field_dblDbd;
		Nanod.dblDbh = nano_field_dblDbh;
		Nanod.abdIsByte = nano_field_abdIsByte;
	end

endmodule

//
// IRD execution decoder. Complements nano code decoder
//
// IRD updated on T1, while ncode still executing. To avoid using the next IRD,
// decoded signals must be registered on T3, or T4 before using them.
//
module irdDecode( input [15:0] ird,
			output s_irdecod Irdecod);

	wire [3:0] line = ird[15:12];
	logic [15:0] lineOnehot;

	// This can be registered and pipelined from the IR decoder !
	onehotEncoder4 irdLines( line, lineOnehot);
	
	wire isRegShift = (lineOnehot['he]) & (ird[7:6] != 2'b11);
	wire isDynShift = isRegShift & ird[5];
					
	assign Irdecod.isPcRel = (& ird[ 5:3]) & ~isDynShift & !ird[2] & ird[1];		
	assign Irdecod.isTas = lineOnehot[4] & (ird[11:6] == 6'b101011);
	
	assign Irdecod.rx = ird[11:9];
	assign Irdecod.ry = ird[ 2:0];

	wire isPreDecr = (ird[ 5:3] == 3'b100);
	wire eaAreg = (ird[5:3] == 3'b001);
		
	// rx is A or D
	// movem
	always_comb begin
		unique case( 1'b1)
		lineOnehot[1],
		lineOnehot[2],
		lineOnehot[3]:
					// MOVE: RX always Areg except if dest mode is Dn 000
					Irdecod.rxIsAreg = (| ird[8:6]);

		lineOnehot[4]:		Irdecod.rxIsAreg = (& ird[8:6]);		// not CHK (LEA)

		lineOnehot['h8]:	Irdecod.rxIsAreg = eaAreg & ird[8] & ~ird[7];	// SBCD
		lineOnehot['hc]:	Irdecod.rxIsAreg = eaAreg & ird[8] & ~ird[7];	// ABCD/EXG An,An				
		
		lineOnehot['h9],
		lineOnehot['hb],
		lineOnehot['hd]:	Irdecod.rxIsAreg =
							(ird[7] & ird[6]) |								// SUBA/CMPA/ADDA
							(eaAreg & ird[8] & (ird[7:6] != 2'b11));		// SUBX/CMPM/ADDX		
		default:
				Irdecod.rxIsAreg = Irdecod.implicitSp;
		endcase
	end	

	// RX is movem
	always_comb begin
		Irdecod.rxIsMovem = lineOnehot[4] & ~ird[8] & ~Irdecod.implicitSp;
	end
	assign Irdecod.movemPreDecr = Irdecod.rxIsMovem & isPreDecr;
	
	// RX is DT.
	// but SSP explicit or pc explicit has higher priority!
	// addq/subq (scc & dbcc also, but don't use rx)
	// Immediate including static bit
	assign Irdecod.rxIsDt = lineOnehot[5] | (lineOnehot[0] & ~ird[8]);
	
	// RX is USP
	assign Irdecod.rxIsUsp = lineOnehot[4] & (ird[ 11:4] == 8'he6);
	
	// RY is DT
	// rz or PC explicit has higher priority
	
	wire eaImmOrAbs = (ird[5:3] == 3'b111) & ~ird[1];
	assign Irdecod.ryIsDt = eaImmOrAbs & ~isRegShift;
		
	// RY is Address register
	always_comb begin
		logic eaIsAreg;
		
		// On most cases RY is Areg expect if mode is 000 (DATA REG) or 111 (IMM, ABS,PC REL)
		eaIsAreg = (ird[5:3] != 3'b000) & (ird[5:3] != 3'b111);
		
		unique case( 1'b1)
				// MOVE: RY always Areg expect if mode is 000 (DATA REG) or 111 (IMM, ABS,PC REL)
				// Most lines, including misc line 4, also.
		default:		Irdecod.ryIsAreg = eaIsAreg;

		lineOnehot[5]:	// DBcc is an exception
						Irdecod.ryIsAreg = eaIsAreg & (ird[7:3] != 5'b11001);

		lineOnehot[6],
		lineOnehot[7]:	Irdecod.ryIsAreg = 1'b0;

		lineOnehot['he]:
						Irdecod.ryIsAreg = ~isRegShift;
		endcase
	end	

	// Byte sized instruction
		
	// Original implementation sets this for some instructions that aren't really byte size
	// but doesn't matter because they don't have a byte transfer enabled at nanocode, such as MOVEQ
		
	wire xIsScc = (ird[7:6] == 2'b11) & (ird[5:3] != 3'b001); 
	wire xStaticMem = (ird[11:8] == 4'b1000) & (ird[5:4] == 2'b00);		// Static bit to mem
	always_comb begin
		unique case( 1'b1)
		lineOnehot[0]:
				Irdecod.isByte = 
				( ird[8] & (ird[5:4] != 2'b00)					) |	// Dynamic bit to mem
				( (ird[11:8] == 4'b1000) & (ird[5:4] != 2'b00)	) |	// Static bit to mem
				( (ird[8:7] == 2'b10) & (ird[5:3] == 3'b001)	) |	// Movep from mem only! For byte mux
				( (ird[8:6] == 3'b000) & !xStaticMem );				// Immediate byte
								
		lineOnehot[1]:			Irdecod.isByte = 1'b1;		// MOVE.B
	
		
		lineOnehot[4]:			Irdecod.isByte = (ird[7:6] == 2'b00) | Irdecod.isTas;		
		lineOnehot[5]:			Irdecod.isByte = (ird[7:6] == 2'b00) | xIsScc;
		
		lineOnehot[8],
		lineOnehot[9],
		lineOnehot['hb],
		lineOnehot['hc],
		lineOnehot['hd],
		lineOnehot['he]:		Irdecod.isByte = (ird[7:6] == 2'b00);
		
		default:				Irdecod.isByte = 1'b0;
		endcase
	end	
	
	// Need it for special byte size. Bus is byte, but whole register word is modified.
	assign Irdecod.isMovep = lineOnehot[0] & ird[8] & eaAreg;
	
	
	// rxIsSP implicit use of RX for actual SP transfer
	//
	// This logic is simple and will include some instructions that don't actually reference SP.
	// But doesn't matter as long as they don't perform any RX transfer.
	
	always_comb begin
		unique case( 1'b1)
		lineOnehot[6]:		Irdecod.implicitSp = (ird[11:8] == 4'b0001);		// BSR
		lineOnehot[4]:
			// Misc like RTS, JSR, etc
			Irdecod.implicitSp = (ird[11:8] == 4'b1110) | (ird[11:6] == 6'b1000_01);
		default:			Irdecod.implicitSp = 1'b0;
		endcase
	end
	
	// Modify CCR (and not SR)
	// Probably overkill !! Only needs to distinguish SR vs CCR
	// RTR, MOVE to CCR, xxxI to CCR
	assign Irdecod.toCcr =	( lineOnehot[4] & ((ird[11:0] == 12'he77) | (ird[11:6] == 6'b010011)) ) |
							( lineOnehot[0] & (ird[8:6] == 3'b000));
	
	// FTU constants
	// This should not be latched on T3/T4. Latch on T2 or not at all. FTU needs it on next T3.
	// Note: Reset instruction gets constant from ALU not from FTU!
	logic [15:0] ftuConst;
	wire [3:0] zero28 = (ird[11:9] == 0) ? 4'h8 : { 1'b0, ird[11:9]};		// xltate 0,1-7 into 8,1-7

	always_comb begin
		unique case( 1'b1)
		lineOnehot[6],														// Bcc short
		lineOnehot[7]:		ftuConst = { { 8{ ird[ 7]}}, ird[ 7:0] };		// MOVEQ
		
		lineOnehot['h5],													// addq/subq/static shift double check this
		lineOnehot['he]:	ftuConst = { 12'b0, zero28};
		
		// MULU/MULS DIVU/DIVS
		lineOnehot['h8],
		lineOnehot['hc]:	ftuConst = 16'h0f;

		lineOnehot[4]:		ftuConst = 16'h80;								// TAS

		default:			ftuConst = '0;
		endcase	
	end	
	assign Irdecod.ftuConst = ftuConst;
	
	//
	// TRAP Vector # for group 2 exceptions
	//
	
	always_comb begin
		if( lineOnehot[4]) begin
			case ( ird[6:5])
			2'b00,2'b01:	Irdecod.macroTvn = 6;					// CHK
			2'b11:			Irdecod.macroTvn = 7;					// TRAPV
			2'b10:			Irdecod.macroTvn = {2'b10, ird[3:0]};	// TRAP
			endcase
		end
		else
							Irdecod.macroTvn = 5;					// Division by zero
	end
	
	
	wire eaAdir = (ird[ 5:3] == 3'b001);
	wire size11 = ird[7] & ird[6];
	
	// Opcodes variants that don't affect flags
	// ADDA/SUBA ADDQ/SUBQ MOVEA

	assign Irdecod.inhibitCcr =
		( (lineOnehot[9] | lineOnehot['hd]) & size11) |				// ADDA/SUBA
		( lineOnehot[5] & eaAdir) |									// ADDQ/SUBQ to An (originally checks for line[4] as well !?)
		( (lineOnehot[2] | lineOnehot[3]) & ird[8:6] == 3'b001);	// MOVEA
		
endmodule

/*
 Execution unit

 Executes register transfers set by the microcode. Originally through a set of bidirectional buses.
 Most sources are available at T3, but DBIN only at T4! CCR also might be updated at T4, but it is not connected to these buses.
 We mux at T1 and T2, then transfer to the destination at T3. The exception is AOB that need to be updated earlier.

*/

module excUnit( input s_clks Clks,
	input enT1, enT2, enT3, enT4,
	input s_nanod Nanod, input s_irdecod Irdecod,
	input [15:0] Ird,			// ALU row (and others) decoder needs it	
	input pswS,
	input [15:0] ftu,
	input [15:0] iEdb,
	
	output logic [7:0] ccr,
	output [15:0] alue,
	
	output prenEmpty, au05z,
	output logic dcr4, ze,
	output logic aob0,
	output [15:0] AblOut,
	output logic [15:0] Irc,
	output logic [15:0] oEdb,
	output logic [23:1] eab);

localparam REG_USP = 15;
localparam REG_SSP = 16;
localparam REG_DT = 17;

	// Register-file simulation aliases only: P059 source+wave observability.
 // synthesis translate_off
 wire [15:0] regs68L[18], regs68H[18];
 genvar gv_rf_alias;
 generate
 for(gv_rf_alias=0;gv_rf_alias<18;gv_rf_alias=gv_rf_alias+1) begin : rf_alias
    assign regs68L[gv_rf_alias]=p059_rf[0].u.mem[gv_rf_alias];
    assign regs68H[gv_rf_alias]=p059_rf[1].u.mem[gv_rf_alias];
 end
 endgenerate
 wire [31:0] SSP={regs68H[REG_SSP],regs68L[REG_SSP]};
 // synthesis translate_on

	wire [15:0] aluOut;
	wire [15:0] dbin;
	logic [15:0] dcrOutput;

	reg [15:0] PcL, PcH;

	reg [31:0] auReg, aob;

	reg [15:0] Ath, Atl;

	// Bus execution
	reg [15:0] Dbl, Dbh;
	reg [15:0] Abh, Abl;
	reg [15:0] Abd, Dbd;
	
	assign AblOut = Abl;
	assign au05z = (~| auReg[5:0]);
	
	logic [15:0] dblMux, dbhMux;
	logic [15:0] abhMux, ablMux;
	logic [15:0] abdMux, dbdMux;
	
	logic abdIsByte;
		
	logic Pcl2Dbl, Pch2Dbh;
	logic Pcl2Abl, Pch2Abh;
	
	
	// RX RY muxes	
	// RX and RY actual registers
	logic [4:0] actualRx, actualRy;
	logic [3:0] movemRx;
	logic byteNotSpAlign;			// Byte instruction and no sp word align
	
	// IRD decoded signals must be latched. See comments on decoder
	// But nanostore decoding can't be latched before T4.
	//
	// If we need this earlier we can register IRD decode on T3 and use nano async

	logic [4:0] rxMux, ryMux;
	logic [3:0] rxReg, ryReg;
	logic rxIsSp, ryIsSp;
	logic rxIsAreg, ryIsAreg;
	
	always_comb begin
	
		// Unique IF !!
		if( Nanod.ssp) begin
			rxMux = REG_SSP;
			rxIsSp = 1'b1;
			rxReg = 1'bX;
		end
		else if( Irdecod.rxIsUsp) begin
			rxMux = REG_USP;
			rxIsSp = 1'b1;
			rxReg = 1'bX;
		end
		else if( Irdecod.rxIsDt & !Irdecod.implicitSp) begin
			rxMux = REG_DT;
			rxIsSp = 1'b0;
			rxReg = 1'bX;
		end
		else begin
			if( Irdecod.implicitSp)
				rxReg = 15;
			else if( Irdecod.rxIsMovem)
				rxReg = movemRx;
			else
				rxReg = { Irdecod.rxIsAreg, Irdecod.rx};
				
			if( (& rxReg)) begin
				rxMux = pswS ? REG_SSP : 15;
				rxIsSp = 1'b1;
			end
			else begin
				rxMux = { 1'b0, rxReg};
				rxIsSp = 1'b0;
			end
		end

		// RZ has higher priority!		
		if( Irdecod.ryIsDt & !Nanod.rz) begin
			ryMux = REG_DT;
			ryIsSp = 1'b0;
			ryReg = 'X;
		end
		else begin
			ryReg = Nanod.rz ? Irc[15:12] : {Irdecod.ryIsAreg, Irdecod.ry};
			ryIsSp = (& ryReg);
			if( ryIsSp & pswS)			// No implicit SP on RY
				ryMux = REG_SSP;
			else
				ryMux = { 1'b0, ryReg};
		end
					
	end	
	
	always_ff @( posedge Clks.clk) begin
		if( enT4) begin
			byteNotSpAlign <= Irdecod.isByte & ~(Nanod.rxlDbl ? rxIsSp : ryIsSp);
				
			actualRx <= rxMux;
			actualRy <= ryMux;
			
			rxIsAreg <= rxIsSp | rxMux[3];
			ryIsAreg <= ryIsSp | ryMux[3];			
		end
		
		if( enT4)
			abdIsByte <= Nanod.abdIsByte & Irdecod.isByte;
	end
			
	// Set RX/RY low word to which bus segment is connected.
		
	wire ryl2Abl = Nanod.ryl2ab & (ryIsAreg | Nanod.ablAbd);
	wire ryl2Abd = Nanod.ryl2ab & (~ryIsAreg | Nanod.ablAbd);
	wire ryl2Dbl = Nanod.ryl2db & (ryIsAreg | Nanod.dblDbd);
	wire ryl2Dbd = Nanod.ryl2db & (~ryIsAreg | Nanod.dblDbd);

	wire rxl2Abl = Nanod.rxl2ab & (rxIsAreg | Nanod.ablAbd);
	wire rxl2Abd = Nanod.rxl2ab & (~rxIsAreg | Nanod.ablAbd);
	wire rxl2Dbl = Nanod.rxl2db & (rxIsAreg | Nanod.dblDbd);
	wire rxl2Dbd = Nanod.rxl2db & (~rxIsAreg | Nanod.dblDbd);
	
	// Sync RAM reads at T4 plus selected-address write forwarding at T3.
 wire [31:0] rxReadWord, ryReadWord;

	// Buses. Main mux
// Experiment: align just AU-to-DB mux enable generation with T4 controls.
// Keep raw control for AOB and all other consumers. Raw AND preserves
// exception/reset clears that can happen after T4, before a sample.
logic au2DbMux_q;
always_ff @(posedge Clks.clk) begin
    if (Clks.extReset) au2DbMux_q <= 1'b0;
    else if (enT4) au2DbMux_q <= Nanod.au2Db;
end
wire au2DbMux = au2DbMux_q & Nanod.au2Db;

	
	logic abhIdle, ablIdle, abdIdle;
	logic dbhIdle, dblIdle, dbdIdle;
	
	always_comb begin
		{abhIdle, ablIdle, abdIdle} = '0;
		{dbhIdle, dblIdle, dbdIdle} = '0;

		unique case( 1'b1)
		ryl2Dbd:				dbdMux = ryReadWord[15:0];
		rxl2Dbd:				dbdMux = rxReadWord[15:0];
		Nanod.alue2Dbd:			dbdMux = alue;
		Nanod.dbin2Dbd:			dbdMux = dbin;
		Nanod.alu2Dbd:			dbdMux = aluOut;
		Nanod.dcr2Dbd:			dbdMux = dcrOutput;
		default: begin			dbdMux = 'X;	dbdIdle = 1'b1;				end
		endcase
	
		unique case( 1'b1)
		rxl2Dbl:				dblMux = rxReadWord[15:0];
		ryl2Dbl:				dblMux = ryReadWord[15:0];
		Nanod.ftu2Dbl:			dblMux = ftu;
		au2DbMux:			dblMux = auReg[15:0];
		Nanod.atl2Dbl:			dblMux = Atl;
		Pcl2Dbl:				dblMux = PcL;
		default: begin			dblMux = 'X;	dblIdle = 1'b1;				end
		endcase
			
		unique case( 1'b1)
		Nanod.rxh2dbh:			dbhMux = rxReadWord[31:16];
		Nanod.ryh2dbh:			dbhMux = ryReadWord[31:16];
		au2DbMux:			dbhMux = auReg[31:16];
		Nanod.ath2Dbh:			dbhMux = Ath;
		Pch2Dbh:				dbhMux = PcH;
		default: begin			dbhMux = 'X;	dbhIdle = 1'b1;				end
		endcase

		unique case( 1'b1)
		ryl2Abd:				abdMux = ryReadWord[15:0];
		rxl2Abd:				abdMux = rxReadWord[15:0];
		Nanod.dbin2Abd:			abdMux = dbin;
		Nanod.alu2Abd:			abdMux = aluOut;
		default: begin			abdMux = 'X;	abdIdle = 1'b1;				end
		endcase

		unique case( 1'b1)
		Pcl2Abl:				ablMux = PcL;
		rxl2Abl:				ablMux = rxReadWord[15:0];
		ryl2Abl:				ablMux = ryReadWord[15:0];
		Nanod.ftu2Abl:			ablMux = ftu;
		Nanod.au2Ab:			ablMux = auReg[15:0];
		Nanod.aob2Ab:			ablMux = aob[15:0];
		Nanod.atl2Abl:			ablMux = Atl;
		default: begin			ablMux = 'X;	ablIdle = 1'b1;				end
		endcase
			
		unique case( 1'b1)		
		Pch2Abh:				abhMux = PcH;
		Nanod.rxh2abh:			abhMux = rxReadWord[31:16];
		Nanod.ryh2abh:			abhMux = ryReadWord[31:16];
		Nanod.au2Ab:			abhMux = auReg[31:16];
		Nanod.aob2Ab:			abhMux = aob[31:16];
		Nanod.ath2Abh:			abhMux = Ath;
		default: begin			abhMux = 'X;	abhIdle = 1'b1;				end
		endcase
			
	end
	
	// Source starts driving the bus on T1. Bus holds data until end of T3. Destination latches at T3.

	// These registers store the first level mux, without bus interconnections.
	// Even when this uses almost to 100 registers, it saves a lot of comb muxing and it is much faster.
	reg [15:0] preAbh, preAbl, preAbd;
	reg [15:0] preDbh, preDbl, preDbd;
	
	always_ff @( posedge Clks.clk) begin
		logic [15:0] abTail, dbTail;
		abTail = ablIdle ? preAbd : preAbl;
		dbTail = dblIdle ? preDbd : preDbl;


		// Register first level mux at T1		
		if( enT1) begin
			{preAbh, preAbl, preAbd} <= { abhMux, ablMux, abdMux};
			{preDbh, preDbl, preDbd} <= { dbhMux, dblMux, dbdMux};			
		end
		
		// Process bus interconnection at T2. Many combinations only used on DIV
		// We use a simple method. If a specific bus segment is not driven we know that it should get data from a neighbour segment.
		// In some cases this is not true and the segment is really idle without any destination. But then it doesn't matter.
		
		if( enT2) begin
			if( Nanod.extAbh)
				Abh <= { 16{ abTail[15] }};
			else if( abhIdle)
				Abh <= abTail;
			else
				Abh <= preAbh;

			if( ~ablIdle)
				Abl <= preAbl;
			else
				Abl <= Nanod.ablAbh ? preAbh : preAbd;

			Abd <= ~abdIdle ? preAbd : ablIdle ? preAbh : preAbl;

			if( Nanod.extDbh)
				Dbh <= { 16{ dbTail[15] }};
			else if( dbhIdle)
				Dbh <= dbTail;
			else
				Dbh <= preDbh;

			if( ~dblIdle)
				Dbl <= preDbl;
			else
				Dbl <= Nanod.dblDbh ? preDbh : preDbd;

			Dbd <= ~dbdIdle ? preDbd: dblIdle ? preDbh : preDbl;
			
			/*
			Dbl <= dblMux;			Dbh <= dbhMux;
			Abd <= abdMux;			Dbd <= dbdMux;
			Abh <= abhMux;			Abl <= ablMux; */
		end
	end

	// AOB
	//
	// Originally change on T1. We do on T2, only then the output is enabled anyway.
	//
	// AOB[0] is used for address error. But even when raises on T1, seems not actually used until T2 or possibly T3.
	// It is used on T1 when deasserted at the BSER exception ucode. Probably deassertion timing is not critical. 
	// But in that case (at BSER), AOB is loaded from AU, so we can safely transfer on T1.

	// We need to take directly from first level muxes that are updated and T1
			
	wire au2Aob = Nanod.au2Aob | (Nanod.au2Db & Nanod.db2Aob);
	
	always_ff @( posedge Clks.clk) begin
		// UNIQUE IF !
		
		if( enT1 & au2Aob)		// From AU we do can on T1
			aob <= auReg;
		else if( enT2) begin
			if( Nanod.db2Aob)
				aob <= { preDbh, dblIdle ? preDbd : preDbl};
			else if( Nanod.ab2Aob)
				aob <= { preAbh, ablIdle ? preAbd : preAbl};
		end
	end

	assign eab = aob[23:1];
	assign aob0 = aob[0];
				
	// AU
	logic [31:0] auInpMux;

	// `ifdef ALW_COMB_BUG
	// Old Modelsim bug. Doesn't update ouput always. Need excplicit sensitivity list !?
	// always @( Nanod.auCntrl) begin
	
	always_comb begin
		unique case( Nanod.auCntrl)
		3'b000:		auInpMux = 0;
		3'b001:		auInpMux = byteNotSpAlign | Nanod.noSpAlign ? 1 : 2;		// +1/+2
		3'b010:		auInpMux = -4;
		3'b011:		auInpMux = { Abh, Abl};
		3'b100:		auInpMux = 2;
		3'b101:		auInpMux = 4;
		3'b110:		auInpMux = -2;
		3'b111:		auInpMux = byteNotSpAlign | Nanod.noSpAlign ? -1 : -2;	// -1/-2
		default:	auInpMux = 'X;
		endcase
	end

	// Simulation problem
	// Sometimes (like in MULM1) DBH is not set. AU is used in these cases just as a 6 bits counter testing if bits 5-0 are zero.
	// But when adding something like 32'hXXXX0000, the simulator (incorrectly) will set *all the 32 bits* of the result as X.

// synthesis translate_off 
	`define SIMULBUGX32 1
	wire [16:0] aulow = Dbl + auInpMux[15:0];
	wire [31:0] auResult = {Dbh + auInpMux[31:16] + aulow[16], aulow[15:0]};
// synthesis translate_on

	always_ff @( posedge Clks.clk) begin
		if( Clks.pwrUp)
			auReg <= '0;
		else if( enT3 & Nanod.auClkEn)
			`ifdef SIMULBUGX32
				auReg <= auResult;
			`else
				auReg <= { Dbh, Dbl } + auInpMux;
			`endif
	end
	
	
	// Main A/D registers: P059 bus-relative routing and precedence.
 wire [4:0] lowDbDest = Nanod.dbl2rxl ? actualRx : actualRy;
 wire [4:0] lowAbDest = Nanod.abl2rxl ? actualRx : actualRy;
 wire lowDbIsAreg = Nanod.dbl2rxl ? rxIsAreg : ryIsAreg;
 wire lowAbIsAreg = Nanod.abl2rxl ? rxIsAreg : ryIsAreg;
 wire [4:0] highDbDest = Nanod.dbh2rxh ? actualRx : actualRy;
 wire [4:0] highAbDest = Nanod.abh2rxh ? actualRx : actualRy;
 logic [3:0] dbWrite, abWrite;
 logic [31:0] dbWord, abWord;
 always_comb begin
    dbWrite=4'b0; abWrite=4'b0;
    dbWord='x; abWord='x;
    if(enT3) begin
      if(Nanod.dbl2rxl | Nanod.dbl2ryl) begin
        dbWrite[1:0]=2'b11;
        if(~lowDbIsAreg) dbWord[15:0]=Dbd;
        else dbWord[15:0]=Dbl;
      end
      if(Nanod.abl2rxl | Nanod.abl2ryl) begin
        if(Nanod.dbl2ryl & (lowDbDest == lowAbDest)) begin end
        else if(~lowAbIsAreg) begin
          if(abdIsByte) begin abWrite[0]=1'b1; abWord[7:0]=Abd[7:0]; end
          else begin abWrite[1:0]=2'b11; abWord[15:0]=Abd; end
        end else begin abWrite[1:0]=2'b11; abWord[15:0]=Abl; end
      end
      if(Nanod.dbh2rxh | Nanod.dbh2ryh) begin
        dbWrite[3:2]=2'b11; dbWord[31:16]=Dbh;
      end
      if(Nanod.abh2rxh | Nanod.abh2ryh) begin
        if(Nanod.dbh2ryh & (highDbDest == highAbDest)) begin end
        else begin abWrite[3:2]=2'b11; abWord[31:16]=Abh; end
      end
    end
 end
 genvar gv_p059_rf;
 generate
 for(gv_p059_rf=0;gv_p059_rf<2;gv_p059_rf=gv_p059_rf+1) begin : p059_rf
   localparam integer BANK_INDEX = gv_p059_rf;
   localparam integer BIT_BASE = 16*BANK_INDEX;
   localparam integer LANE_BASE = 2*BANK_INDEX;
   wire [15:0] local_rx_q, local_ry_q;
   assign rxReadWord[BIT_BASE+15:BIT_BASE] = local_rx_q;
   assign ryReadWord[BIT_BASE+15:BIT_BASE] = local_ry_q;
   spacegun_p062_rf_word_pair u(
    .clk(Clks.clk),.read_t4(enT4),.next_rx(rxMux),.next_ry(ryMux),
    .actual_rx(actualRx),.actual_ry(actualRy),
    .db_addr(BANK_INDEX<1 ? lowDbDest : highDbDest),
    .ab_addr(BANK_INDEX<1 ? lowAbDest : highAbDest),
    .db_write(dbWrite[LANE_BASE+1:LANE_BASE]),.ab_write(abWrite[LANE_BASE+1:LANE_BASE]),
    .db_data(dbWord[BIT_BASE+15:BIT_BASE]),.ab_data(abWord[BIT_BASE+15:BIT_BASE]),
    .rx_q(local_rx_q),.ry_q(local_ry_q)
   );
 end
 endgenerate

	// PC & AT
	reg dbl2Pcl, dbh2Pch, abh2Pch, abl2Pcl;
		
	always_ff @( posedge Clks.clk) begin
		if( Clks.extReset) begin
			{ dbl2Pcl, dbh2Pch, abh2Pch, abl2Pcl } <= '0;
			
			Pcl2Dbl <= 1'b0;
			Pch2Dbh <= 1'b0;
			Pcl2Abl <= 1'b0;
			Pch2Abh <= 1'b0;
		end
		else if( enT4) begin				// Must latch on T4 !
			dbl2Pcl <= Nanod.dbl2reg & Nanod.pcldbl;
			dbh2Pch <= Nanod.dbh2reg & Nanod.pchdbh;
			abh2Pch <= Nanod.abh2reg & Nanod.pchabh;
			abl2Pcl <= Nanod.abl2reg & Nanod.pclabl;
			
			Pcl2Dbl <= Nanod.reg2dbl & Nanod.pcldbl;
			Pch2Dbh <= Nanod.reg2dbh & Nanod.pchdbh;
			Pcl2Abl <= Nanod.reg2abl & Nanod.pclabl;
			Pch2Abh <= Nanod.reg2abh & Nanod.pchabh;
		end
		
		// Unique IF !!!
		if( enT1 & Nanod.au2Pc)
			PcL <= auReg[15:0];
		else if( enT3) begin
			if( dbl2Pcl)
				PcL <= Dbl;
			else if( abl2Pcl)
				PcL <= Abl;
		end
			
		// Unique IF !!!
		if( enT1 & Nanod.au2Pc)
			PcH <= auReg[31:16];
		else if( enT3) begin
			if( dbh2Pch)
				PcH <= Dbh;
			else if( abh2Pch)
				PcH <= Abh;
		end

		// Unique IF !!!
		if( enT3) begin
			if( Nanod.dbl2Atl)
				Atl <= Dbl;
			else if( Nanod.abl2Atl)
				Atl <= Abl;
		end

		// Unique IF !!!
		if( enT3) begin
			if( Nanod.abh2Ath)
				Ath <= Abh;
			else if( Nanod.dbh2Ath)
				Ath <= Dbh;
		end

	end

	// Movem reg mask priority encoder
	
	wire rmIdle;
	logic [3:0] prHbit;
	logic [15:0] prenLatch;
	
	// Invert reg order for predecrement mode
	assign prenEmpty = (~| prenLatch);	
	pren rmPren( .mask( prenLatch), .hbit (prHbit));

	always_ff @( posedge Clks.clk) begin
		// Cheating: PREN always loaded from DBIN
		// Must be on T1 to branch earlier if reg mask is empty!
		if( enT1 & Nanod.abl2Pren)
			prenLatch <= dbin;
		else if( enT3 & Nanod.updPren) begin
			prenLatch [prHbit] <= 1'b0;
			movemRx <= Irdecod.movemPreDecr ? ~prHbit : prHbit;
		end
	end
	
	// DCR
	logic [3:0] dcrIndex, dcrIndexQ;

	wire [3:0] dcrInput = abdIsByte ? { 1'b0, Abd[ 2:0]} : Abd[ 3:0];
	// Store only the legal one-hot code index. Exact case retains
	// last index on X/Z just like the original incomplete encoder.
	always_comb begin
		case (^dcrInput)
			1'b0, 1'b1: dcrIndex = dcrInput;
		endcase
	end
	// Uninitialized index decodes to all X, matching old state.
	assign dcrOutput = 16'b1 << dcrIndexQ;
	
	always_ff @( posedge Clks.clk) begin
		if( Clks.pwrUp)
			dcr4 <= '0;
		else if( enT3 & Nanod.abd2Dcr) begin
			dcrIndexQ <= dcrIndex;
			dcr4 <= Abd[4];
		end
	end
	
	// ALUB
	reg [15:0] alub;
	
	always_ff @( posedge Clks.clk) begin
		if( enT3) begin
			// UNIQUE IF !!
			if( Nanod.dbd2Alub)
				alub <= Dbd;
			else if( Nanod.abd2Alub)
				alub <= Abd;				// abdIsByte affects this !!??
		end
	end
	
	wire alueClkEn = enT3 & Nanod.dbd2Alue;

	// DOB/DBIN/IRC
	
	logic [15:0] dobInput;
	wire dobIdle = (~| Nanod.dobCtrl);
	
	always_comb begin
		unique case (Nanod.dobCtrl)
		NANO_DOB_ADB:		dobInput = Abd;
		NANO_DOB_DBD:		dobInput = Dbd;
		NANO_DOB_ALU:		dobInput = aluOut;
		default:			dobInput = 'X;
		endcase
	end

	dataIo dataIo( .Clks, .enT1, .enT2, .enT3, .enT4, .Nanod, .Irdecod,
			.iEdb, .dobIdle, .dobInput, .aob0,
			.Irc, .dbin, .oEdb);

	fx68kAlu alu(
		.clk( Clks.clk), .pwrUp( Clks.pwrUp), .enT1, .enT3, .enT4,
		.ird( Ird),
		.aluColumn( Nanod.aluColumn), .aluAddrCtrl( Nanod.aluActrl),
		.init( Nanod.aluInit), .finish( Nanod.aluFinish), .aluIsByte( Irdecod.isByte),
		.ftu2Ccr( Nanod.ftu2Ccr),
		.alub, .ftu, .alueClkEn, .alue,
		.aluDataCtrl( Nanod.aluDctrl), .iDataBus( Dbd), .iAddrBus(Abd),
		.ze, .aluOut, .ccr);

endmodule

//
// Data bus I/O
// At a separate module because it is a bit complicated and the timing is special.
// Here we do the low/high byte mux and the special case of MOVEP.
//
// Original implementation is rather complex because both the internal and external buses are bidirectional.
// Input is latched async at the EDB register.
// We capture directly from the external data bus to the internal registers (IRC & DBIN) on PHI2, starting the external S7 phase, at a T4 internal period.

module dataIo( input s_clks Clks,
	input enT1, enT2, enT3, enT4,
	input s_nanod Nanod, input s_irdecod Irdecod,
	input [15:0] iEdb,
	input aob0,

	input dobIdle,
	input [15:0] dobInput,
	
	output logic [15:0] Irc,	
	output logic [15:0] dbin,
	output logic [15:0] oEdb
	);

	reg [15:0] dob;
	
	// DBIN/IRC
	
	// Timing is different than any other register. We can latch only on the next T4 (bus phase S7).
	// We need to register all control signals correctly because the next ublock will already be started.
	// Can't latch control on T4 because if there are wait states there might be multiple T4 before we latch.
	
	reg xToDbin, xToIrc;
	reg dbinNoLow, dbinNoHigh;
	reg byteMux, isByte_T4;
	
	always_ff @( posedge Clks.clk) begin
	
		// Byte mux control. Can't latch at T1. AOB might be not ready yet.
		// Must latch IRD decode at T1 (or T4). Then combine and latch only at T3.

		// Can't latch at T3, a new IRD might be loaded already at T1.	
		// Ok to latch at T4 if combination latched then at T3
		if( enT4)
			isByte_T4 <= Irdecod.isByte;	// Includes MOVEP from mem, we could OR it here

		if( enT3) begin
			dbinNoHigh <= Nanod.noHighByte;
			dbinNoLow <= Nanod.noLowByte;
			byteMux <= Nanod.busByte & isByte_T4 & ~aob0;
		end
		
		if( enT1) begin
			// If on wait states, we continue latching until next T1
			xToDbin <= 1'b0;
			xToIrc <= 1'b0;			
		end
		else if( enT3) begin
			xToDbin <= Nanod.todbin;
			xToIrc <= Nanod.toIrc;
		end

		// Capture on T4 of the next ucycle
		// If there are wait states, we keep capturing every PHI2 until the next T1
		
		if( xToIrc & Clks.enPhi2)
			Irc <= iEdb;
		if( xToDbin & Clks.enPhi2) begin
			// Original connects both halves of EDB.
			if( ~dbinNoLow)
				dbin[ 7:0] <= byteMux ? iEdb[ 15:8] : iEdb[7:0];
			if( ~dbinNoHigh)
				dbin[ 15:8] <= ~byteMux & dbinNoLow ? iEdb[ 7:0] : iEdb[ 15:8];
		end
	end
	
	// DOB
	logic byteCycle;	
	
	always_ff @( posedge Clks.clk) begin
		// Originaly on T1. Transfer to internal EDB also on T1 (stays enabled upto the next T1). But only on T4 (S3) output enables.
		// It is safe to do on T3, then, but control signals if derived from IRD must be registered.
		// Originally control signals are not registered.
		
		// Wait states don't affect DOB operation that is done at the start of the bus cycle. 

		if( enT4)
			byteCycle <= Nanod.busByte & Irdecod.isByte;		// busIsByte but not MOVEP
		
		// Originally byte low/high interconnect is done at EDB, not at DOB.
		if( enT3 & ~dobIdle) begin
			dob[7:0] <= Nanod.noLowByte ? dobInput[15:8] : dobInput[ 7:0];
			dob[15:8] <= (byteCycle | Nanod.noHighByte) ? dobInput[ 7:0] : dobInput[15:8];
		end
	end
	assign oEdb = dob;

endmodule


// Provides ucode routine entries (A1/A3) for each opcode
// Also checks for illegal opcode and priv violation

// This is one of the slowest part of the processor.
// But no need to optimize or pipeline because the result for a1-a3 is not needed until at least 4 cycles.
// IR updated at the least one microinstruction earlier.
// Just need to configure the timing analizer correctly.
// isPriv, isIllegal might be needed as soon as two cycles later


module uaddrDecode( 
	input [15:0] opcode,
	output [UADDR_WIDTH-1:0] a1, a2, a3,
	output logic isPriv, isIllegal, isLineA, isLineF,
	output [15:0] lineBmap);
	
	wire [3:0] line = opcode[15:12];
	logic [3:0] eaCol, movEa;

	onehotEncoder4 irLineDecod( line, lineBmap);
	
	assign isLineA = lineBmap[ 'hA];
	assign isLineF = lineBmap[ 'hF];
	
	pla_lined pla_lined( .movEa( movEa), .col( eaCol),
		.opcode( opcode), .lineBmap( lineBmap),
		.palIll( isIllegal), .plaA1( a1), .plaA2( a2), .plaA3( a3) );
	
	// ea decoding   
	assign eaCol = eaDecode( opcode[ 5:0]);
	assign movEa = eaDecode( {opcode[ 8:6], opcode[ 11:9]} );

	// EA decode
	function [3:0] eaDecode;
	input [5:0] eaBits;
	begin
	unique case( eaBits[ 5:3])
	3'b111:
		case( eaBits[ 2:0])
		3'b000:   eaDecode = 7;            // Absolute short
		3'b001:   eaDecode = 8;            // Absolute long
		3'b010:   eaDecode = 9;            // PC displacement
		3'b011:   eaDecode = 10;           // PC offset
		3'b100:   eaDecode = 11;           // Immediate
		default:  eaDecode = 12;           // Invalid
		endcase
         
	default:   eaDecode = eaBits[5:3];      // Register based EAs
	endcase
	end
	endfunction
	
	
	/*
	Privileged instructions:

	ANDI/EORI/ORI SR
	MOVE to SR
	MOVE to/from USP
	RESET
	RTE
	STOP
	*/
	
	always_comb begin
		unique case( lineBmap)
           
		// ori/andi/eori SR      
		'h01:   isPriv = ((opcode & 16'hf5ff) == 16'h007c);
      
		'h10:
			begin
			// No priority !!!
				if( (opcode & 16'hffc0) == 16'h46c0)        // move to sr
					isPriv = 1'b1;
				
				else if( (opcode & 16'hfff0) == 16'h4e60)   // move usp
					isPriv = 1'b1;
		
				else if(	opcode == 16'h4e70 ||			// reset
							opcode == 16'h4e73 ||			// rte
							opcode == 16'h4e72)				// stop
					isPriv = 1'b1;
				else
					isPriv = 1'b0;
			end
         
		default:   isPriv = 1'b0;
		endcase
	end

	
endmodule

// bin to one-hot, 4 bits to 16-bit bitmap
module onehotEncoder4( input [3:0] bin, output reg [15:0] bitMap);
	always_comb begin
	case( bin)
		'b0000:   bitMap = 16'h0001;
		'b0001:   bitMap = 16'h0002;
		'b0010:   bitMap = 16'h0004;
		'b0011:   bitMap = 16'h0008;
		'b0100:   bitMap = 16'h0010;
		'b0101:   bitMap = 16'h0020;
		'b0110:   bitMap = 16'h0040;
		'b0111:   bitMap = 16'h0080;
		'b1000:   bitMap = 16'h0100;
		'b1001:   bitMap = 16'h0200;
		'b1010:   bitMap = 16'h0400;
		'b1011:   bitMap = 16'h0800;
		'b1100:   bitMap = 16'h1000;
		'b1101:   bitMap = 16'h2000;
		'b1110:   bitMap = 16'h4000;
		'b1111:   bitMap = 16'h8000;
	endcase
	end
endmodule

// priority encoder
// used by MOVEM regmask
// this might benefit from device specific features
// MOVEM doesn't need speed, will read the result 2 CPU cycles after each update.
module pren( mask, hbit);
   parameter size = 16;
   parameter outbits = 4;

   input [size-1:0] mask;
   output reg [outbits-1:0] hbit;
   // output reg idle;
   
   always @( mask) begin
      integer i;
      hbit = 0;
      // idle = 1;
      for( i = size-1; i >= 0; i = i - 1) begin
          if( mask[ i]) begin
             hbit = i;
             // idle = 0;
         end
      end
   end

endmodule

// Microcode sequencer

module sequencer( input s_clks Clks, input enT3,
	input [UROM_WIDTH-1:0] microLatch,
	input A0Err, BerrA, busAddrErr, Spuria, Avia,
	input Tpend, intPend, isIllegal, isPriv, excRst, isLineA, isLineF,
	input [15:0] psw,
	input prenEmpty, au05z, dcr4, ze, i11,
	input [1:0] alue01,
	input [15:0] Ird,
	input [UADDR_WIDTH-1:0] a1, a2, a3,
	output logic [3:0] tvn,
	output logic [UADDR_WIDTH-1:0] nma);
	
	logic [UADDR_WIDTH-1:0] uNma;
	logic [UADDR_WIDTH-1:0] grp1Nma;	
	logic [1:0] c0c1;
	reg a0Rst;
	wire A0Sel;
	wire inGrp0Exc;
	
	// assign nma = Clks.extReset ? RSTP0_NMA : (A0Err ? BSER1_NMA : uNma);
	// assign nma = A0Err ? (a0Rst ? RSTP0_NMA : BSER1_NMA) : uNma;
	
    // word type I: 16 15 14 13 12 11 10 09 08 07 06 05 04 03 02 01 00
    // NMA :        .. .. 09 08 01 00 05 04 03 02 07 06 .. .. .. .. ..
	
	wire [UADDR_WIDTH-1:0] dbNma = { microLatch[ 14:13], microLatch[ 6:5], microLatch[ 10:7], microLatch[ 12:11]};

	// Group 0 exception.
	// Separated block from regular NMA. Otherwise simulation might depend on order of assigments.
	always_comb begin
		if( A0Err) begin
			if( a0Rst)					// Reset
				nma = RSTP0_NMA;
			else if( inGrp0Exc)			// Double fault
				nma = HALT1_NMA;
			else						// Bus or address error
				nma = BSER1_NMA;
		end
		else
			nma = uNma;
	end

	always_comb begin
		// Direct and conditional microcode branching use the same
		// eight fixed address bits. Only two bits differ by format.
		if (microLatch[1] | (microLatch[3:2] == 2'd0)) begin
			uNma = dbNma;
			if (microLatch[1])
				uNma[7:6] = c0c1;
		end else begin
			case (microLatch[3:2])
				1: uNma = A0Sel ? grp1Nma : a1;
				2: uNma = a2;
				3: uNma = a3;
`ifdef SYNTHESIS
				default: uNma = dbNma; // 00 already covered; complete combinational decode
`endif
			endcase
		end
	end

	// Format II, conditional, NMA decoding
	wire [1:0] enl = { Ird[6], prenEmpty};		// Updated on T3
	
	wire [1:0] ms0 = { Ird[8], alue01[0]};
	wire [3:0] m01 = { au05z, Ird[8], alue01};
	wire [1:0] nz1 = { psw[ NF], psw[ ZF]};
	wire [1:0] nv  = { psw[ NF], psw[ VF]};
	
	logic ccTest;
	wire [4:0] cbc = microLatch[ 6:2];			// CBC bits
	
	always_comb begin
		unique case( cbc)
		'h0:    c0c1 = {i11, i11};						// W/L offset EA, from IRC

		'h1:    c0c1 = (au05z) ? 2'b01 : 2'b11;			// Updated on T3
		'h11:   c0c1 = (au05z) ? 2'b00 : 2'b11;

		'h02:   c0c1 = { 1'b0, ~psw[ CF]};				// C used in DIV
		'h12:   c0c1 = { 1'b1, ~psw[ CF]};

		'h03:   c0c1 = {psw[ ZF], psw[ ZF]};			// Z used in DIVU
		
		'h04:											// nz1, used in DIVS
			case( nz1)
               'b00:         c0c1 = 2'b10;
               'b10:         c0c1 = 2'b01;
               'b01,'b11:    c0c1 = 2'b11;
            endcase		

		'h05:   c0c1 = {psw[ NF], 1'b1};				// N used in CHK and DIV
		'h15:   c0c1 = {1'b1, psw[ NF]};
		
		// nz2, used in DIVS (same combination as nz1)
		'h06:   c0c1 = { ~nz1[1] & ~nz1[0], 1'b1};
		
		'h07:											// ms0 used in MUL
		case( ms0)
		 'b10, 'b00: c0c1 = 2'b11;
		 'b01: c0c1 = 2'b01;
		 'b11: c0c1 = 2'b10;
		endcase		
		
		'h08:											// m01 used in MUL
		case( m01)
		'b0000,'b0001,'b0100,'b0111:  c0c1 = 2'b11;
		'b0010,'b0011,'b0101:         c0c1 = 2'b01;
		'b0110:                       c0c1 = 2'b10;
		default:                      c0c1 = 2'b00;
		endcase

		// Conditional		
		'h09:   c0c1 = (ccTest) ? 2'b11 : 2'b01;
		'h19:   c0c1 = (ccTest) ? 2'b11 : 2'b10;
		
		// DCR bit 4 (high or low word)
		'h0c:   c0c1 = dcr4 ? 2'b01: 2'b11;
		'h1c:   c0c1 = dcr4 ? 2'b10: 2'b11;		
		
		// DBcc done
		'h0a:   c0c1 = ze ? 2'b11 : 2'b00;
		
		// nv, used in CHK
		'h0b:   c0c1 = (nv == 2'b00) ? 2'b00 : 2'b11;
		
		// V, used in trapv
		'h0d:   c0c1 = { ~psw[ VF], ~psw[VF]};		
		
		// enl, combination of pren idle and word/long on IRD
		'h0e,'h1e:
			case( enl)
			2'b00:	c0c1 = 'b10;
			2'b10:	c0c1 = 'b11;
			// 'hx1 result 00/01 depending on condition 0e/1e
			2'b01,2'b11:
					c0c1 = { 1'b0, microLatch[ 6]};
			endcase
			
		default: 				c0c1 = 'X;
		endcase
	end
	
	// CCR complementary pairs share one raw odd-condition mux.
	// Preserve no-match hold when any selector bit is X/Z. A direct
	// flag may itself be Z in simulation; do not XOR it with selector.
	logic ccRaw;
	always_comb begin
		ccRaw = 1'bX;
		case (Ird[11:9])
			3'h0: ccRaw = 1'b0;
			3'h1: ccRaw = psw[CF] | psw[ZF];
			3'h2: ccRaw = psw[CF];
			3'h3: ccRaw = psw[ZF];
			3'h4: ccRaw = psw[VF];
			3'h5: ccRaw = psw[NF];
			3'h6: ccRaw = psw[NF] ^ psw[VF];
			3'h7: ccRaw = psw[ZF] | (psw[NF] ^ psw[VF]);
		endcase
		case (^Ird[11:8])
			1'b0, 1'b1: begin
				if (Ird[8]) ccTest = ccRaw;
				else ccTest = ~ccRaw;
			end
`ifdef SYNTHESIS
			default: ccTest = 1'bx; // all binary reductions represented
`endif
		endcase
	end

	// Exception logic
	logic rTrace, rInterrupt;
	logic rIllegal, rPriv, rLineA, rLineF;
	logic rExcRst, rExcAdrErr, rExcBusErr;
	logic rSpurious, rAutovec;
	wire grp1LatchEn, grp0LatchEn;
			
	// Originally control signals latched on T4. Then exception latches updated on T3
	assign grp1LatchEn = microLatch[0] & (microLatch[1] | !microLatch[4]);
	assign grp0LatchEn = microLatch[4] & !microLatch[1];
	
	assign inGrp0Exc = rExcRst | rExcBusErr | rExcAdrErr;
	
	always_ff @( posedge Clks.clk) begin
		if( grp0LatchEn & enT3) begin
			rExcRst <= excRst;
			rExcBusErr <= BerrA;
			rExcAdrErr <= busAddrErr;
			rSpurious <= Spuria;
			rAutovec <= Avia;
		end
		
		// Update group 1 exception latches
		// Inputs from IR decoder updated on T1 as soon as IR loaded
		// Trace pending updated on T3 at the start of the instruction
		// Interrupt pending on T2
		if( grp1LatchEn & enT3) begin
			rTrace <= Tpend;
			rInterrupt <= intPend;
			rIllegal <= isIllegal & ~isLineA & ~isLineF;
			rLineA <= isLineA;
			rLineF <= isLineF;
			rPriv <= isPriv & !psw[ SF];
		end
	end

	// exception priority
	always_comb begin
		grp1Nma = TRAC1_NMA;
		if( rExcRst)
			tvn = '0;							// Might need to change that to signal in exception
		else if( rExcBusErr | rExcAdrErr)
			tvn = { 1'b1, rExcAdrErr};
			
		// Seudo group 0 exceptions. Just for updating TVN
		else if( rSpurious | rAutovec)
			tvn = rSpurious ? TVN_SPURIOUS : TVN_AUTOVEC;
		
		else if( rTrace)
			tvn = 9;
		else if( rInterrupt) begin
			tvn = TVN_INTERRUPT;
			grp1Nma = ITLX1_NMA;
		end
		else begin
			unique case( 1'b1)					// Can't happen more than one of these
			rIllegal:			tvn = 4;
			rPriv:				tvn = 8;
			rLineA:				tvn = 10;
			rLineF:				tvn = 11;
			default:			tvn = 1;		// Signal no group 0/1 exception
			endcase
		end
	end
	
	assign A0Sel = rIllegal | rLineF | rLineA | rPriv | rTrace | rInterrupt;
	
	always_ff @( posedge Clks.clk) begin
		if( Clks.extReset)
			a0Rst <= 1'b1;
		else if( enT3)
			a0Rst <= 1'b0;
	end
	
endmodule


//
// DMA/BUS Arbitration
//

module busArbiter( input s_clks Clks,
		input BRi, BgackI, Halti, bgBlock,
		output busAvail,
		output logic BGn);
		
	enum int unsigned { DRESET = 0, DIDLE, D1, D_BR, D_BA, D_BRA, D3, D2} dmaPhase, next;

	always_comb begin
		case(dmaPhase)
		DRESET:	next = DIDLE;
		DIDLE:	begin
				if( bgBlock)
					next = DIDLE;
				else if( ~BgackI)
					next = D_BA;
				else if( ~BRi)
					next = D1;
				else
					next = DIDLE;
				end

		D_BA:	begin							// Loop while only BGACK asserted, BG negated here
				if( ~BRi & !bgBlock)
					next = D3;
				else if( ~BgackI & !bgBlock)
					next = D_BA;
				else
					next = DIDLE;
				end
				
		D1:		next = D_BR;							// Loop while only BR asserted
		D_BR:	next = ~BRi & BgackI ? D_BR : D_BA;		// No direct path to IDLE !
		
		D3:		next = D_BRA;
		D_BRA:	begin						// Loop while both BR and BGACK asserted
				case( {BgackI, BRi} )
				2'b11:	next = DIDLE;		// Both deasserted
				2'b10:	next = D_BR;		// BR asserted only
				2'b01:	next = D2;			// BGACK asserted only
				2'b00:	next = D_BRA;		// Stay here while both asserted
				endcase
				end
				
		// Might loop here if both deasserted, should normally don't arrive here anyway?
		// D2:		next = (BgackI & BRi) | bgBlock ? D2: D_BA;

		D2:		next = D_BA;
		
		default:	next = DIDLE;			// Should not reach here normally		
		endcase
	end
		
	logic granting;
	always_comb begin
		unique case( next)
		D1, D3, D_BR, D_BRA:	granting = 1'b1;
		default:				granting = 1'b0;
		endcase
	end
	
	reg rGranted;
	assign busAvail = Halti & BRi & BgackI & ~rGranted;
		
	always_ff @( posedge Clks.clk) begin
		if( Clks.extReset) begin
			dmaPhase <= DRESET;
			rGranted <= 1'b0;
		end
		else if( Clks.enPhi2) begin
			dmaPhase <= next;
			// Internal signal changed on PHI2
			rGranted <= granting;
		end

		// External Output changed on PHI1
		if( Clks.extReset)
			BGn <= 1'b1;
		else if( Clks.enPhi1)
			BGn <= ~rGranted;
		
	end
			
endmodule

module busControl( input s_clks Clks, input enT1, input enT4,
		input permStart, permStop, iStop,
		input aob0,
		input isWrite, isByte, isRmc,
		input busAvail,
		output bgBlock,
		output busAddrErr,
		output waitBusCycle,
		output busStarting,			// Asserted during S0
		output logic addrOe,		// Asserted from S1 to the end, whole bus cycle except S0
		output bciWrite,			// Used for SSW on bus/addr error
		
		input rDtack, BeDebounced, Vpai,
		output ASn, output LDSn, output UDSn, eRWn);

	reg rAS, rLDS, rUDS, rRWn;
	assign ASn = rAS;
	assign LDSn = rLDS;
	assign UDSn = rUDS;
	assign eRWn = rRWn;

	reg dataOe;
		
	reg bcPend;
	reg isWriteReg, bciByte, isRmcReg, wendReg;
	assign bciWrite = isWriteReg;
	reg addrOeDelay;
	reg isByteT4;

	wire canStart, busEnd;
	wire bcComplete, bcReset;
	
	wire isRcmReset = bcComplete & bcReset & isRmcReg;
	
	assign busAddrErr = aob0 & ~bciByte;
	
	// Bus retry not really supported.
	// It's BERR and HALT and not address error, and not read-modify cycle.
	wire busRetry = ~busAddrErr & 1'b0;
	
	enum int unsigned { SRESET = 0, SIDLE, S0, S2, S4, S6, SRMC_RES} busPhase, next;

	always_ff @( posedge Clks.clk) begin
		if( Clks.extReset)
			busPhase <= SRESET;
		else if( Clks.enPhi1)
			busPhase <= next;
	end
	
	always_comb begin
		case( busPhase)
		SRESET:		next = SIDLE;
		SRMC_RES:	next = SIDLE;			// Single cycle special state when read phase of RMC reset
		S0:			next = S2;
		S2:			next = S4;
		S4:			next = busEnd ? S6 : S4;
		S6:			next = isRcmReset ? SRMC_RES : (canStart ? S0 : SIDLE);
		SIDLE:		next = canStart ? S0 : SIDLE;
		default:	next = SIDLE;
		endcase
	end	
	
	// Idle phase of RMC bus cycle. Might be better to just add a new state
	wire rmcIdle = (busPhase == SIDLE) & ~ASn & isRmcReg;
		
	assign canStart = (busAvail | rmcIdle) & (bcPend | permStart) & !busRetry & !bcReset;
		
	wire busEnding = (next == SIDLE) | (next == S0);
	
	assign busStarting = (busPhase == S0);
		
	// term signal (DTACK, BERR, VPA, adress error)
	assign busEnd = ~rDtack | iStop;
				
	// bcComplete asserted on raising edge of S6 (together with SNC).
	assign bcComplete = (busPhase == S6);
	
	// Clear bus info latch on completion (regular or aborted) and no bus retry (and not PHI1).
	// bciClear asserted half clock later on PHI2, and bci latches cleared async concurrently
	wire bciClear = bcComplete & ~busRetry;
	
	// Reset on reset or (berr & berrDelay & (not halt or rmc) & not 6800 & in bus cycle) (and not PHI1)
	assign bcReset = Clks.extReset | (addrOeDelay & BeDebounced & Vpai);
		
	// Enable uclock only on S6 (S8 on Bus Error) or not bciPermStop
	assign waitBusCycle = wendReg & !bcComplete;
	
	// Block Bus Grant when starting new bus cycle. But No need if AS already asserted (read phase of RMC)
	// Except that when that RMC phase aborted on bus error, it's asserted one cycle later!
	assign bgBlock = ((busPhase == S0) & ASn) | (busPhase == SRMC_RES);
	
	always_ff @( posedge Clks.clk) begin
		if( Clks.extReset) begin
			addrOe <= 1'b0;
		end
		else if( Clks.enPhi2 & ( busPhase == S0))			// From S1, whole bus cycle except S0
				addrOe <= 1'b1;
		else if( Clks.enPhi1 & (busPhase == SRMC_RES))
			addrOe <= 1'b0;
		else if( Clks.enPhi1 & ~isRmcReg & busEnding)
			addrOe <= 1'b0;
			
		if( Clks.enPhi1)
			addrOeDelay <= addrOe;
		
		if( Clks.extReset) begin
			rAS <= 1'b1;
			rUDS <= 1'b1;
			rLDS <= 1'b1;
			rRWn <= 1'b1;
			dataOe <= '0;
		end
		else begin

			if( Clks.enPhi2 & isWriteReg & (busPhase == S2))
				dataOe <= 1'b1;
			else if( Clks.enPhi1 & (busEnding | (busPhase == SIDLE)) )
				dataOe <= 1'b0;
						
			if( Clks.enPhi1 & busEnding)
				rRWn <= 1'b1;
			else if( Clks.enPhi1 & isWriteReg) begin
				// Unlike LDS/UDS Asserted even in address error
				if( (busPhase == S0) & isWriteReg)
					rRWn <= 1'b0;
			end

			// AS. Actually follows addrOe half cycle later!
			if( Clks.enPhi1 & (busPhase == S0))
				rAS <= 1'b0;
			else if( Clks.enPhi2 & (busPhase == SRMC_RES))		// Bus error on read phase of RMC. Deasserted one cycle later
				rAS <= 1'b1;			
			else if( Clks.enPhi2 & bcComplete & ~SRMC_RES)
				if( ~isRmcReg)									// Keep AS asserted on the IDLE phase of RMC
					rAS <= 1'b1;
			
			if( Clks.enPhi1 & (busPhase == S0)) begin
				if( ~isWriteReg & !busAddrErr) begin
					rUDS <= ~(~bciByte | ~aob0);
					rLDS <= ~(~bciByte | aob0);
				end
			end
			else if( Clks.enPhi1 & isWriteReg & (busPhase == S2) & !busAddrErr) begin
					rUDS <= ~(~bciByte | ~aob0);
					rLDS <= ~(~bciByte | aob0);
			end		
			else if( Clks.enPhi2 & bcComplete) begin
				rUDS <= 1'b1;
				rLDS <= 1'b1;
			end
			
		end
		
	end
	
	// Bus cycle info latch. Needed because uinstr might change if the bus is busy and we must wait.
	// Note that urom advances even on wait states. It waits *after* updating urom and nanorom latches.
	// Even without wait states, ublocks of type ir (init reading) will not wait for bus completion.
	// Originally latched on (permStart AND T1).
	
	// Bus cycle info latch: isRead, isByte, read-modify-cycle, and permStart (bus cycle pending). Some previously latched on T4?
	// permStop also latched, but unconditionally on T1
	
	// Might make more sense to register this outside this module
	always_ff @( posedge Clks.clk) begin
		if( enT4) begin
			isByteT4 <= isByte;
		end
	end
	
	// Bus Cycle Info Latch
	always_ff @( posedge Clks.clk) begin
		if( Clks.pwrUp) begin
			bcPend <= 1'b0;
			wendReg <= 1'b0;	
			isWriteReg <= 1'b0;
			bciByte <= 1'b0;
			isRmcReg <= 1'b0;		
		end
		
		else if( Clks.enPhi2 & (bciClear | bcReset)) begin
			bcPend <= 1'b0;
			wendReg <= 1'b0;
		end
		else begin
			if( enT1 & permStart) begin
				isWriteReg <= isWrite;
				bciByte <= isByteT4;
				isRmcReg <= isRmc & ~isWrite;	// We need special case the end of the read phase only.
				bcPend <= 1'b1;
			end
			if( enT1)
				wendReg <= permStop;
		end
	end
			
endmodule

//
// microrom and nanorom instantiation
//
// There is bit of wasting of resources here. An extra registering pipeline happens that is not needed.
// This is just for the purpose of helping inferring block RAM using pure generic code. Inferring RAM is important for performance.
// Might be more efficient to use vendor specific features such as clock enable.
//

module uRom( input clk, input [UADDR_WIDTH-1:0] microAddr, output logic [UROM_WIDTH-1:0] microOutput);
	reg [UROM_WIDTH-1:0] uRam[ UROM_DEPTH];		
	initial begin
		$readmemb("microrom.mem", uRam);
	end
	
	always_ff @( posedge clk) 
		microOutput <= uRam[ microAddr];
endmodule


module nanoRom( input clk, input [NADDR_WIDTH-1:0] nanoAddr, output logic [NANO_WIDTH-1:0] nanoOutput);
	reg [NANO_WIDTH-1:0] nRam[ NANO_DEPTH];		
	initial begin
		$readmemb("nanorom.mem", nRam);
	end
	
	always_ff @( posedge clk) 
		nanoOutput <= nRam[ nanoAddr];
endmodule



// The same two immutable ROM contents feed both independent execution units.
// A and B address/read register semantics are identical to uRom/nanoRom.
module fx68kSharedControlRom (
    input wire clk,
    input wire [UADDR_WIDTH-1:0] microAddrA,microAddrB,
    input wire [NADDR_WIDTH-1:0] nanoAddrA,nanoAddrB,
    output logic [UROM_WIDTH-1:0] microOutputA,microOutputB,
    output logic [NANO_WIDTH-1:0] nanoOutputA,nanoOutputB
);
    (* ramstyle = "M10K" *) reg [UROM_WIDTH-1:0] uRam[UROM_DEPTH];
    (* ramstyle = "M10K" *) reg [NANO_WIDTH-1:0] nRam[NANO_DEPTH];
    initial begin
        $readmemb("microrom.mem", uRam);
        $readmemb("nanorom.mem", nRam);
    end
    always_ff @(posedge clk) begin
        microOutputA <= uRam[microAddrA];
        microOutputB <= uRam[microAddrB];
        nanoOutputA <= nRam[nanoAddrA];
        nanoOutputB <= nRam[nanoAddrB];
    end
endmodule

// Translate uaddr to nanoaddr
module microToNanoAddr(
	input [UADDR_WIDTH-1:0] uAddr,
	output [NADDR_WIDTH-1:0] orgAddr);

	wire [UADDR_WIDTH-1:2] baseAddr = uAddr[UADDR_WIDTH-1:2];
	logic [NADDR_WIDTH-1:2] orgBase;
	assign orgAddr = { orgBase, uAddr[1:0]};

	// Exact constrained Boolean decode; undefined addresses retain X.
	// Shared cubes use only known table rows as output constraints.
	wire cube_0 = baseAddr[4];
	wire cube_1 = ~baseAddr[6] & baseAddr[5] & baseAddr[4];
	wire cube_2 = baseAddr[6] & baseAddr[5] & baseAddr[4];
	wire cube_3 = ~baseAddr[7] & baseAddr[4] & baseAddr[2];
	wire cube_4 = ~baseAddr[7] & baseAddr[6] & ~baseAddr[4];
	wire cube_5 = ~baseAddr[7] & ~baseAddr[6] & baseAddr[4] & baseAddr[3];
	wire cube_6 = ~baseAddr[7] & baseAddr[6] & ~baseAddr[4] & baseAddr[3];
	wire cube_7 = baseAddr[7] & ~baseAddr[6] & ~baseAddr[5];
	wire cube_8 = ~baseAddr[7] & ~baseAddr[6] & ~baseAddr[5] & ~baseAddr[3];
	wire cube_9 = ~baseAddr[7] & baseAddr[6] & ~baseAddr[5] & ~baseAddr[3];
	wire cube_10 = baseAddr[7] & ~baseAddr[6] & ~baseAddr[5] & baseAddr[3] & baseAddr[2];
	wire cube_11 = ~baseAddr[7] & baseAddr[6] & baseAddr[5] & ~baseAddr[4];
	wire cube_12 = baseAddr[7] & ~baseAddr[6] & ~baseAddr[5] & ~baseAddr[4];
	wire cube_13 = ~baseAddr[7] & baseAddr[6] & ~baseAddr[5] & baseAddr[4] & ~baseAddr[3];
	wire cube_14 = ~baseAddr[8] & baseAddr[4];
	wire cube_15 = ~baseAddr[8] & baseAddr[5] & ~baseAddr[4] & ~baseAddr[2];
	wire cube_16 = ~baseAddr[8] & ~baseAddr[5] & ~baseAddr[4] & ~baseAddr[3] & baseAddr[2];
	wire cube_17 = baseAddr[8] & ~baseAddr[6] & baseAddr[4];
	wire cube_18 = ~baseAddr[8] & baseAddr[6] & ~baseAddr[5] & ~baseAddr[3];
	wire cube_19 = baseAddr[8] & ~baseAddr[6] & ~baseAddr[5] & ~baseAddr[3];
	wire cube_20 = baseAddr[8] & baseAddr[6] & ~baseAddr[5] & baseAddr[4];
	wire cube_21 = baseAddr[8] & baseAddr[6] & baseAddr[5] & baseAddr[4];
	wire cube_22 = ~baseAddr[8] & baseAddr[6] & baseAddr[5] & ~baseAddr[4] & baseAddr[2];
	wire cube_23 = ~baseAddr[8] & baseAddr[6] & baseAddr[5] & ~baseAddr[4] & baseAddr[3];
	wire cube_24 = ~baseAddr[8] & ~baseAddr[6] & ~baseAddr[5] & ~baseAddr[4] & baseAddr[3] & ~baseAddr[2];
	wire cube_25 = ~baseAddr[8] & baseAddr[7] & baseAddr[4] & baseAddr[3];
	wire cube_26 = ~baseAddr[8] & ~baseAddr[7] & ~baseAddr[5] & ~baseAddr[3];
	wire cube_27 = ~baseAddr[8] & ~baseAddr[7] & baseAddr[5] & baseAddr[3] & baseAddr[2];
	wire cube_28 = baseAddr[8] & ~baseAddr[7] & ~baseAddr[5] & baseAddr[4];
	wire cube_29 = ~baseAddr[8] & ~baseAddr[7] & ~baseAddr[6];
	wire cube_30 = baseAddr[8] & baseAddr[7] & ~baseAddr[6] & baseAddr[3];
	wire cube_31 = ~baseAddr[8] & baseAddr[7] & baseAddr[6] & baseAddr[4];
	wire cube_32 = baseAddr[8] & baseAddr[7] & baseAddr[6] & ~baseAddr[4];
	wire cube_33 = baseAddr[8] & ~baseAddr[7] & baseAddr[6] & baseAddr[4] & baseAddr[3];
	wire cube_34 = ~baseAddr[8] & baseAddr[7] & baseAddr[6] & baseAddr[5];
	wire cube_35 = baseAddr[8] & baseAddr[7] & baseAddr[6] & baseAddr[5];
	wire cube_36 = ~baseAddr[8] & ~baseAddr[7] & ~baseAddr[6] & baseAddr[5] & baseAddr[3];
	wire cube_37 = ~baseAddr[8] & ~baseAddr[7] & ~baseAddr[6] & baseAddr[5] & ~baseAddr[4] & baseAddr[2];
	wire cube_38 = ~baseAddr[8] & ~baseAddr[7] & ~baseAddr[6] & ~baseAddr[5] & ~baseAddr[4] & baseAddr[3];
	wire cube_39 = ~baseAddr[9];
	wire cube_40 = baseAddr[9] & ~baseAddr[6] & ~baseAddr[5] & ~baseAddr[3];
	wire cube_41 = ~baseAddr[9] & ~baseAddr[6] & baseAddr[5] & ~baseAddr[3] & ~baseAddr[2];
	wire cube_42 = baseAddr[9] & ~baseAddr[7] & baseAddr[2];
	wire cube_43 = baseAddr[9] & ~baseAddr[7] & ~baseAddr[3];
	wire cube_44 = baseAddr[9] & ~baseAddr[7] & ~baseAddr[4] & baseAddr[3];
	wire cube_45 = baseAddr[9] & baseAddr[7] & ~baseAddr[5];
	wire cube_46 = ~baseAddr[9] & baseAddr[7] & ~baseAddr[5] & baseAddr[3];
	wire cube_47 = baseAddr[9] & ~baseAddr[7] & baseAddr[5] & baseAddr[3];
	wire cube_48 = baseAddr[9] & ~baseAddr[7] & baseAddr[5] & ~baseAddr[4];
	wire cube_49 = ~baseAddr[9] & baseAddr[7] & ~baseAddr[6] & ~baseAddr[3] & ~baseAddr[2];
	wire cube_50 = baseAddr[9] & baseAddr[7] & baseAddr[6] & ~baseAddr[4];
	wire cube_51 = baseAddr[9] & ~baseAddr[7] & ~baseAddr[6] & ~baseAddr[5] & ~baseAddr[3];
	wire cube_52 = ~baseAddr[9] & ~baseAddr[8] & ~baseAddr[4];
	wire cube_53 = baseAddr[9] & ~baseAddr[8] & baseAddr[4];
	wire cube_54 = baseAddr[9] & baseAddr[8] & ~baseAddr[4];
	wire cube_55 = ~baseAddr[9] & baseAddr[8] & ~baseAddr[6];
	wire cube_56 = ~baseAddr[9] & baseAddr[8] & baseAddr[6] & baseAddr[4];
	wire cube_57 = ~baseAddr[9] & baseAddr[8] & ~baseAddr[6] & baseAddr[5];
	wire cube_58 = ~baseAddr[9] & baseAddr[8] & baseAddr[7];
	wire cube_59 = ~baseAddr[9] & baseAddr[8] & ~baseAddr[7] & ~baseAddr[6];

	wire validBase = cube_32 | cube_52 | cube_53 | cube_54 | cube_56 | cube_59;
	wire [6:0] packedBase;
	assign packedBase[0] = cube_3 | cube_10 | cube_15 | cube_16 | cube_17 | cube_23 | cube_25 | cube_27 | cube_30 | cube_35 | cube_42;
	assign packedBase[1] = cube_18 | cube_22 | cube_23 | cube_24 | cube_33 | cube_38 | cube_41 | cube_43 | cube_45 | cube_50 | cube_57;
	assign packedBase[2] = cube_7 | cube_9 | cube_20 | cube_34 | cube_36 | cube_37 | cube_40 | cube_46 | cube_47 | cube_49 | cube_58;
	assign packedBase[3] = cube_1 | cube_5 | cube_6 | cube_11 | cube_12 | cube_13 | cube_19 | cube_28 | cube_31 | cube_49 | cube_55;
	assign packedBase[4] = ~(cube_4 | cube_12 | cube_21 | cube_26 | cube_29 | cube_44 | cube_48 | cube_49 | cube_58);
	assign packedBase[5] = cube_2 | cube_14 | cube_51 | cube_58;
	assign packedBase[6] = ~(cube_0 | cube_8 | cube_39);

	always_comb begin
		orgBase = 'X;
		// Reduction is X for any X/Z bit; both binary cases coincide.
		case (^baseAddr)
			1'b0, 1'b1: if (validBase) orgBase = packedBase;
			default: orgBase = 'X;
		endcase
	end

endmodule

//
// For compilation test only
//

`ifdef FX68K_TEST
module fx68kTop( input clk32, 
	input extReset,
	// input pwrUp,

	input DTACKn, input VPAn,
	input BERRn,
	input BRn, BGACKn,
	input IPL0n, input IPL1n, input IPL2n,
	input [15:0] iEdb,
	
	output [15:0] oEdb,
	output eRWn, output ASn, output LDSn, output UDSn,
	output logic E, output VMAn,	
	output FC0, output FC1, output FC2,
	output BGn,
	output oRESETn, output oHALTEDn,
	output [23:1] eab
	);

	// Clock must be at least twice the desired frequency. A 32 MHz clock means a maximum 16 MHz effective frequency.
	// In this example we divide the clock by 4. Resulting on an effective processor running at 8 MHz.
	
	reg [1:0] clkDivisor = '0;
	always @( posedge clk32) begin
		clkDivisor <= clkDivisor + 1'b1;
	end
		
	/*
	These two signals must be a single cycle pulse. They don't need to be registered.
	Same signal can't be asserted twice in a row. Other than that there are no restrictions.
	There can be any number of cycles, or none, even variable non constant cycles, between each pulse.
	*/
	
	wire enPhi1 = (clkDivisor == 2'b11);
	wire enPhi2 = (clkDivisor == 2'b01);
		
		
	fx68k fx68k( .clk( clk32),
		.extReset, .pwrUp( extReset), .enPhi1, .enPhi2,
	
		.DTACKn, .VPAn, .BERRn, .BRn, .BGACKn,
		.IPL0n, .IPL1n, .IPL2n,
		.iEdb,
		
		.oEdb,
		.eRWn, .ASn, .LDSn, .UDSn,
		.E, .VMAn,	
		.FC0, .FC1, .FC2,
		.BGn,
		.oRESETn, .oHALTEDn, .eab);

endmodule
`endif


// Isolated experiment: T4 sync read; T3 independent DB/AB byte writes.
// DB collision suppression only when AB actually overwrites that byte.
// No mixed-port simultaneous write at the same address. No reset/zero fill
// in synthesis, as in P059. Simulation aliases expose each physical byte.
module spacegun_p059_rf_byte(
 input wire clk, read_t4,
 input wire [4:0] next_rx,next_ry,actual_rx,actual_ry,db_addr,ab_addr,
 input wire db_write,ab_write,
 input wire [7:0] db_data,ab_data,
 output wire [7:0] rx_q,ry_q
);
 (* ramstyle="M10K" *) reg [7:0] mem[0:17];
 reg [7:0] rx_ram,ry_ram,rx_forward,ry_forward;
 reg rx_fw,ry_fw;
 reg [4:0] ax,ay;
 reg wx,wy;
 always @* begin
    ax=db_addr; ay=ab_addr; wx=1'b0; wy=1'b0;
    if(read_t4) begin ax=next_rx; ay=next_ry; end
    else begin
      // Unknown/out-of-range array-index writes are ignored in RTL.
      if(db_write && (db_addr<5'd18)) wx=1'b1;
      if(ab_write && (ab_addr<5'd18)) wy=1'b1;
      if(wx && wy && (db_addr==ab_addr)) wx=1'b0;
    end
 end
 // synthesis translate_off
 initial for(integer k=0;k<18;k=k+1) mem[k]=8'b0;
 // synthesis translate_on
 // Two independent ports, no same-address write conflict.
 always @(posedge clk) begin
    if(wx) mem[ax]<=db_data;
    else if(read_t4) rx_ram<=mem[ax];
 end
 always @(posedge clk) begin
    if(wy) mem[ay]<=ab_data;
    else if(read_t4) ry_ram<=mem[ay];
 end
 // The reference's asynchronous selected read updates on T3, too.
 // Forward selected bytes after committing a write; T4 invalidates forward.
 always @(posedge clk) begin
   if(read_t4) begin rx_fw<=1'b0; ry_fw<=1'b0; end
   else begin
     if(wx && (actual_rx==db_addr)) begin rx_forward<=db_data; rx_fw<=1'b1; end
     if(wy && (actual_rx==ab_addr)) begin rx_forward<=ab_data; rx_fw<=1'b1; end
     if(wx && (actual_ry==db_addr)) begin ry_forward<=db_data; ry_fw<=1'b1; end
     if(wy && (actual_ry==ab_addr)) begin ry_forward<=ab_data; ry_fw<=1'b1; end
   end
 end
 assign rx_q=rx_fw?rx_forward:rx_ram;
 assign ry_q=ry_fw?ry_forward:ry_ram;
endmodule

// P062 isolated word-pair RF proof experiment. Not integrated.
module spacegun_p062_rf_word_pair(
 input wire clk, read_t4,
 input wire [4:0] next_rx,next_ry,actual_rx,actual_ry,db_addr,ab_addr,
 input wire [1:0] db_write,ab_write,
 input wire [15:0] db_data,ab_data,
 output wire [15:0] rx_q,ry_q
);
 (* ramstyle="M10K" *) reg [15:0] mem[0:17];
 reg [15:0] rx_forward,ry_forward;
`ifdef SYNTHESIS
 wire [15:0] rx_ram,ry_ram;
`else
 reg [15:0] rx_ram,ry_ram;
`endif
 reg [1:0] rx_fw,ry_fw,wx,wy,port_a_we,port_b_we;
 reg [15:0] port_b_data;
 reg [4:0] ax,ay;
 integer j;
 always @* begin
   ax=db_addr; ay=ab_addr; wx=2'b0; wy=2'b0;
   if(read_t4) begin ax=next_rx; ay=next_ry; end
   else begin
     for(j=0;j<2;j=j+1) begin
       if(db_write[j] && db_addr<5'd18) wx[j]=1'b1;
       if(ab_write[j] && ab_addr<5'd18) wy[j]=1'b1;
       if(wx[j] && wy[j] && db_addr==ab_addr) wx[j]=1'b0;
     end
   end
   port_a_we=wx; port_b_we=wy; port_b_data=ab_data;
   // Coalesce ALL equal-address writes (including disjoint byte masks),
   // avoiding same-address writes on both physical ports.
   if((|wx) && (|wy) && db_addr==ab_addr) begin
     port_a_we=2'b0;port_b_we=wx|wy;
     for(j=0;j<2;j=j+1)
       if(wx[j]) port_b_data[8*j+:8]=db_data[8*j+:8];
   end
 end
 // synthesis translate_off
 initial for(integer k=0;k<18;k=k+1) mem[k]=16'b0;
 // synthesis translate_on
`ifdef SYNTHESIS
 // Explicit Cyclone V true-dual-port M10K mapping; read occurs only at T4.
 // Byte collision coalescing and selected-register forwarding remain above/below.
 altsyncram #(
  .operation_mode("BIDIR_DUAL_PORT"), .intended_device_family("Cyclone V"),
  .ram_block_type("M10K"), .width_a(16), .width_b(16),
  .widthad_a(5), .widthad_b(5), .numwords_a(32), .numwords_b(32),
  .width_byteena_a(2), .width_byteena_b(2), .byte_size(8),
  .address_reg_b("CLOCK0"), .indata_reg_b("CLOCK0"),
  .wrcontrol_wraddress_reg_b("CLOCK0"), .byteena_reg_b("CLOCK0"),
  .rdcontrol_reg_b("CLOCK0"), .outdata_reg_a("UNREGISTERED"), .outdata_reg_b("UNREGISTERED"),
  .clock_enable_input_a("BYPASS"), .clock_enable_input_b("BYPASS"),
  .clock_enable_output_a("BYPASS"), .clock_enable_output_b("BYPASS"),
  .read_during_write_mode_mixed_ports("DONT_CARE"),
  .read_during_write_mode_port_a("DONT_CARE"), .read_during_write_mode_port_b("DONT_CARE"),
  .power_up_uninitialized("FALSE"), .lpm_type("altsyncram")
 ) rf_m10k (
  .clock0(clk), .address_a(ax), .address_b(ay),
  .data_a(db_data), .data_b(port_b_data), .byteena_a(port_a_we), .byteena_b(port_b_we),
  .wren_a(|port_a_we), .wren_b(|port_b_we), .rden_a(read_t4), .rden_b(read_t4),
  .q_a(rx_ram), .q_b(ry_ram)
 );
`else
 always @(posedge clk) begin
   if(|port_a_we) begin
     if(port_a_we[0]) mem[ax][7:0]<=db_data[7:0];
     if(port_a_we[1]) mem[ax][15:8]<=db_data[15:8];
   end else if(read_t4) rx_ram<=mem[ax];
 end
 always @(posedge clk) begin
   if(|port_b_we) begin
     if(port_b_we[0]) mem[ay][7:0]<=port_b_data[7:0];
     if(port_b_we[1]) mem[ay][15:8]<=port_b_data[15:8];
   end else if(read_t4) ry_ram<=mem[ay];
 end
`endif
 always @(posedge clk) begin
   if(read_t4) begin rx_fw<=2'b0;ry_fw<=2'b0; end
   else for(integer k=0;k<2;k=k+1) begin
     if(wx[k] && actual_rx==db_addr) begin rx_forward[8*k+:8]<=db_data[8*k+:8];rx_fw[k]<=1'b1; end
     if(wy[k] && actual_rx==ab_addr) begin rx_forward[8*k+:8]<=ab_data[8*k+:8];rx_fw[k]<=1'b1; end
     if(wx[k] && actual_ry==db_addr) begin ry_forward[8*k+:8]<=db_data[8*k+:8];ry_fw[k]<=1'b1; end
     if(wy[k] && actual_ry==ab_addr) begin ry_forward[8*k+:8]<=ab_data[8*k+:8];ry_fw[k]<=1'b1; end
   end
 end
 genvar gv_g_q;
 generate
 for(gv_g_q=0;gv_g_q<2;gv_g_q=gv_g_q+1) begin:g_q
   assign rx_q[8*gv_g_q+:8]=rx_fw[gv_g_q]?rx_forward[8*gv_g_q+:8]:rx_ram[8*gv_g_q+:8];
   assign ry_q[8*gv_g_q+:8]=ry_fw[gv_g_q]?ry_forward[8*gv_g_q+:8]:ry_ram[8*gv_g_q+:8];
 end
 endgenerate
endmodule

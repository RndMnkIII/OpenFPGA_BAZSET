reg jsr_en;
reg [11:0] jsr_ua, jsr_ret, uaddr;

// wire [3:0] alu_sel;
// wire [1:0] brt_sel;
// wire [1:0] carry_sel;
// wire [3:0] cc_sel;
// wire [1:0] ea_sel;
// wire [4:0] jsr_sel;
// wire [2:0] ld_sel;
// wire [3:0] rmux_sel;
// wire [1:0] opnd_sel;

// wire       brlatch;
// wire       branch;
// wire       halt;
// wire       fetch;
// wire       ni;
// wire       wr;
// wire       op0inv;
// wire       swi;
// wire       stop;
// wire       inc_pc;
// wire       md_shift;

// Index is prefetched with the same next address sampled by the controller.
// Bypass only the first fabric edge after an asynchronous microaddress reset.
reg [11:0] next_uaddr;
(* ramstyle = "M10K" *) reg [7:0] ucode_index_rom [0:4095];
(* ramstyle = "M10K" *) reg [38:0] ucode_dict_rom [0:255];
reg [7:0] index_q;
reg [38:0] dict_q;
reg reset_pending, reset_bypass_q;
wire [38:0] ucode_data = reset_bypass_q ? 39'b000101000000000000000000000000000000000 : dict_q;
initial begin
    $readmemb("ucode_index.mem", ucode_index_rom);
    $readmemb("ucode_dict.mem", ucode_dict_rom);
end
always @(posedge clk, posedge rst)
    if (rst) reset_pending <= 1'b1;
    else reset_pending <= 1'b0;
always @(posedge clk) begin
    index_q <= ucode_index_rom[rst ? IVRD_SEQA : next_uaddr];
    dict_q <= ucode_dict_rom[index_q];
    reset_bypass_q <= rst | reset_pending;
end

assign brlatch    = ucode_data[ 0+:1];
assign branch     = ucode_data[ 5+:1];
assign halt       = ucode_data[16+:1];
assign fetch      = ucode_data[17+:1];
assign ni         = ucode_data[26+:1];
assign wr         = ucode_data[27+:1];
assign op0inv     = ucode_data[28+:1];
assign swi        = ucode_data[29+:1];
assign stop       = ucode_data[30+:1];
assign inc_pc     = ucode_data[37+:1];
assign md_shift   = ucode_data[38+:1];
assign alu_sel    = ucode_data[ 1+:4];
assign brt_sel    = ucode_data[ 6+:2];
assign carry_sel  = ucode_data[ 8+:2];
assign cc_sel     = ucode_data[10+:4];
assign ea_sel     = ucode_data[14+:2];
assign jsr_sel    = ucode_data[18+:5];
assign ld_sel     = ucode_data[23+:3];
assign rmux_sel   = ucode_data[31+:4];
assign opnd_sel   = ucode_data[35+:2];


always @* begin
    case( jsr_sel )
        IVRD_JSR:    begin jsr_en=1; jsr_ua = 12'h82*12'd16; end 
        IMM_JSR:     begin jsr_en=1; jsr_ua = 12'h90*12'd16; end 
        DIR_JSR:     begin jsr_en=1; jsr_ua = 12'h91*12'd16; end 
        DIRA_JSR:    begin jsr_en=1; jsr_ua = 12'h87*12'd16; end 
        EXT_JSR:     begin jsr_en=1; jsr_ua = 12'h92*12'd16; end 
        EXTA_JSR:    begin jsr_en=1; jsr_ua = 12'h84*12'd16; end 
        IDX_JSR:     begin jsr_en=1; jsr_ua = 12'h93*12'd16; end 
        IDX8_JSR:    begin jsr_en=1; jsr_ua = 12'h94*12'd16; end 
        IDX8A_JSR:   begin jsr_en=1; jsr_ua = 12'h85*12'd16; end 
        IDX16_JSR:   begin jsr_en=1; jsr_ua = 12'h95*12'd16; end 
        IDX16A_JSR:  begin jsr_en=1; jsr_ua = 12'h96*12'd16; end 
        PSH8_JSR:    begin jsr_en=1; jsr_ua = 12'h3B*12'd16; end 
        PSH16_JSR:   begin jsr_en=1; jsr_ua = 12'h4B*12'd16; end 
        IDLE6_JSR:   begin jsr_en=1; jsr_ua = 12'hAF*12'd16; end 
        RTI8_JSR:    begin jsr_en=1; jsr_ua = 12'h7B*12'd16; end 
        RET_JSR:     begin jsr_en=1; jsr_ua = jsr_ret; end
        default:     begin jsr_en=0; jsr_ua = 'h00; end
    endcase
end

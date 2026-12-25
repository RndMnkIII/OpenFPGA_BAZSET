// Independent source-only candidate for pinned generic jtframe_cache_data.
// Same address/byte order, same registered two-port read/write cycle; no extra storage.
// Candidate grouped 16-bit array geometry, not vendor mapping or silicon proof.
module jtframe_cache_data #(
    parameter DW=8, ENDIAN=0, AW0=0, ADDRW=8, READ_ONLY_DATA=0
)(
    input clk,
    input [ADDRW-1:0] req_addr,
    input [15:0] req_we,
    input [127:0] req_wdata,
    output [127:0] req_q,
    input [ADDRW-1:0] stream_addr,
    input [15:0] stream_we,
    input [127:0] stream_wdata,
    output [127:0] stream_q
);
localparam integer USED_BYTES=DW>=32 ? DW/8 : 2;
localparam integer DROP=DW>=32 ? AW0 : 1;
localparam integer ROW_AW=ADDRW-DROP;
wire [ROW_AW-1:0] a=req_addr[ADDRW-1:DROP], b=stream_addr[ADDRW-1:DROP];
wire req_write=|req_we[USED_BYTES-1:0], stream_write=|stream_we[USED_BYTES-1:0];
genvar g,h;
generate
 if(READ_ONLY_DATA) begin: ro_data
assign stream_q=128'd0; // Writeback unreachable in a read-only cache.

for(g=0;g<4;g=g+1) begin: ro_bank
    wire [3:0] we=stream_we[g*4+:4];
    wire [31:0] wd=stream_wdata[g*32+:32];
    `ifdef ALTERA_RESERVED_QIS
    altsyncram #(
      .operation_mode("DUAL_PORT"), .intended_device_family("Cyclone V"),
      .lpm_type("altsyncram"), .ram_block_type("M10K"),
      .width_a(32), .width_b(32), .widthad_a(ROW_AW), .widthad_b(ROW_AW),
      .numwords_a(1<<ROW_AW), .numwords_b(1<<ROW_AW),
      .width_byteena_a(4), .width_byteena_b(1), .byte_size(8),
      .address_reg_b("CLOCK0"), .rdcontrol_reg_b("CLOCK0"), .outdata_reg_b("UNREGISTERED"),
      .clock_enable_input_a("BYPASS"), .clock_enable_input_b("BYPASS"),
      .clock_enable_output_b("BYPASS"), .power_up_uninitialized("FALSE"),
      .read_during_write_mode_mixed_ports("OLD_DATA")
    ) storage (
      .clock0(clk), .address_a(b), .address_b(a),
      .data_a(wd), .data_b(32'd0), .wren_a(|we), .wren_b(1'b0),
      .byteena_a(we), .byteena_b(1'b1), .rden_a(1'b0), .rden_b(1'b1),
      .q_b(req_q[g*32+:32]), .aclr0(1'b0), .aclr1(1'b0),
      .addressstall_a(1'b0), .addressstall_b(1'b0),
      .clocken0(1'b1), .clocken1(1'b1), .clocken2(1'b1), .clocken3(1'b1)
    );
    `else
    reg [31:0] mem[0:(1<<ROW_AW)-1];
    reg [31:0] q;
    assign req_q[g*32+:32]=q;
    always @(posedge clk) begin
        q<=mem[a];
        for(integer j=0;j<4;j=j+1)
            if(we[j]) mem[b][j*8+:8]<=wd[j*8+:8];
    end
    `ifdef SIMULATION
    initial for(integer k=0;k<(1<<ROW_AW);k=k+1) mem[k]=0;
    `endif
    `endif
end

 `ifdef SIMULATION
 initial if(DW!=128 || AW0!=4 || ADDRW<5) $fatal(1,"RO cache geometry invalid");
 always @(posedge clk) if(req_we!=16'd0) $fatal(1,"RO cache request write illegal");
 `endif
 end
 for(g=0;g<(READ_ONLY_DATA ? 0 : USED_BYTES/2);g=g+1) begin: pair
    // Quartus 17 did not infer the behavioral packed array: explicit physical M10K.
    // Physical memory captures address once per clock, no output register.
    // Request and stream writes are mutually exclusive in the cache controller.
    `ifdef ALTERA_RESERVED_QIS
    wire [1:0] wea=req_we[g*2+:2], web=stream_we[g*2+:2];
    altsyncram #(
      .operation_mode("BIDIR_DUAL_PORT"), .intended_device_family("Cyclone V"),
      .lpm_type("altsyncram"), .ram_block_type("M10K"),
      .width_a(16), .width_b(16), .widthad_a(ROW_AW), .widthad_b(ROW_AW),
      .numwords_a(1<<ROW_AW), .numwords_b(1<<ROW_AW),
      .width_byteena_a(2), .width_byteena_b(2), .byte_size(8),
      .address_reg_b("CLOCK0"), .indata_reg_b("CLOCK0"),
      .wrcontrol_wraddress_reg_b("CLOCK0"), .byteena_reg_b("CLOCK0"),
      .outdata_reg_a("UNREGISTERED"), .outdata_reg_b("UNREGISTERED"),
      .clock_enable_input_a("BYPASS"), .clock_enable_input_b("BYPASS"),
      .clock_enable_output_a("BYPASS"), .clock_enable_output_b("BYPASS"),
      .power_up_uninitialized("FALSE"),
      .read_during_write_mode_port_a("NEW_DATA_NO_NBE_READ"),
      .read_during_write_mode_port_b("NEW_DATA_NO_NBE_READ"),
      .read_during_write_mode_mixed_ports("OLD_DATA")
    ) storage (
      .clock0(clk), .address_a(a), .address_b(b),
      .data_a(req_wdata[g*16+:16]), .data_b(stream_wdata[g*16+:16]),
      .wren_a(|wea), .wren_b(|web), .byteena_a(wea), .byteena_b(web),
      .rden_a(!(|wea)), .rden_b(!(|web)),
      .q_a(req_q[g*16+:16]), .q_b(stream_q[g*16+:16]),
      .aclr0(1'b0), .aclr1(1'b0), .addressstall_a(1'b0), .addressstall_b(1'b0),
      .clocken0(1'b1), .clocken1(1'b1), .clocken2(1'b1), .clocken3(1'b1), .eccstatus()
    );
    `else
    // Byte enables can map to physical packed RAM if target inference supports it.
    // Preserve generic old-data read behavior in simulation. No ramstyle claim.
    reg [15:0] mem[0:(1<<ROW_AW)-1];
    reg [15:0] qa,qb;
    assign req_q[g*16+:16]=qa;
    assign stream_q[g*16+:16]=qb;
    always @(posedge clk) begin
        qa<=mem[a];
        qb<=mem[b];
        for(integer j=0;j<2;j=j+1) begin
            if(req_we[g*2+j]) mem[a][j*8+:8]<=req_wdata[(g*2+j)*8+:8];
            if(stream_we[g*2+j]) mem[b][j*8+:8]<=stream_wdata[(g*2+j)*8+:8];
        end
        // Test-only pessimistic model: any written row's complete returned word
        // may be undefined on either port, even in banks not enabled by mask.
        `ifdef P009_PACK_POISON
        if(req_write || (stream_write && a==b)) qa<=~mem[a];
        if(stream_write || (req_write && a==b)) qb<=~mem[b];
        `endif
    end
    `ifdef SIMULATION
        initial for(integer k=0;k<(1<<ROW_AW);k=k+1) mem[k]=0;
    `endif
    `endif
 end
 for(h=USED_BYTES;h<16;h=h+1) begin: unused_byte
    assign req_q[h*8+:8]=0;
    assign stream_q[h*8+:8]=0;
 end
endgenerate
// Same-row dual-write is not a qualified physical RAM behavior, even disjoint
// byte masks. The actual cache state machine is stricter (one writer total).
`ifdef P009_PACK_GUARD
longint unsigned guard_cycles=0, req_writes=0, stream_writes=0, same_row_write=0, different_row_dual=0;
always @(posedge clk) begin
    guard_cycles<=guard_cycles+1;
    if(req_write && stream_write && a==b) $fatal(1,"P009 packed RAM forbidden same-row dual write");
    `ifdef P009_PACK_NATIVE
    if(req_write && stream_write) $fatal(1,"P009 native cache simultaneous writes");
    `endif
    if(req_write) req_writes<=req_writes+1;
    if(stream_write)stream_writes<=stream_writes+1;
    if(a==b && (req_write||stream_write))same_row_write<=same_row_write+1;
    if(a!=b && req_write&&stream_write)different_row_dual<=different_row_dual+1;
end
final $display("P009_PACK_GUARD %m width=%0d rows=%0d cycles=%0d writes=%0d/%0d same_row_write=%0d diffrow_dual=%0d",DW,1<<ROW_AW,guard_cycles,req_writes,stream_writes,same_row_write,different_row_dual);
`endif
endmodule

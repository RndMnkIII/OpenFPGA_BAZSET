/* SPDX-FileCopyrightText: 2026 Jose Tejada Gomez
 * SPDX-License-Identifier: GPL-3.0-or-later
 * Date: 30-4-2022 */

module jtkick_main(
    input              clk,
    input              rst,
    input              cpu_cen,

    // BUS sharing
    output      [17:0] main_addr,
    output             main_rnw,
    output             [7:0] cpu_dout,

    // Video configuration
    output  reg        flip,
    input              LVBL,
    input              dip_pause,
    // Sound
    output  reg        latch_wr,
    // scroll
    output  reg [ 8:0] scr1pos,
    output  reg [10:0] scr2pos,
    output  reg [ 2:0] scr2col,
    output  reg        scr2enb,
    // Object
    output  reg        scr_cs,
    output  reg        obj_cs,
    output  reg        pal_cs,
    input   [7:0]      pal_dout,
    input   [7:0]      scr_dout,
    input   [7:0]      obj_ram_dout,
    // cabinet I/O
    input   [5:0]      joystick1,
    input   [5:0]      joystick2,
    input   [1:0]      cab_1p,
    input   [2:0]      coin,
    input              service,
    input wire english_title_on,
    input [12:0] hs_ioctl_addr,
    input [7:0]  hs_ioctl_dout,
    input        hs_ioctl_wr,
    input        hs_ioctl_ram,
    input        hs_save_button,
    output [7:0] hs_ioctl_din,

    // DIP switches
    input    [7:0]     dipsw_a,
    input    [7:0]     dipsw_b,
    // ROM access
    output  reg        rom_cs,
    input       [ 7:0] rom_data,
    // input       [ 7:0] debug_bus,
    input              rom_ok
);
`ifndef NOMAIN

wire [7:0] english_rom;
assign english_rom=rom_data; // Native board: no ROM patch
wire [15:0] A;
wire [ 7:0] ram_dout;
reg  [ 7:0] cpu_din;
reg  [ 2:0] bank;
reg         rst_n, ram_cs, dip1_cs, dip2_cs,
            in0_cs, in1_cs, in2_cs, obj_rd_cs,
            out2_cs, bank_cs,
            scr1pos_cs, scr2pos_cs, scr2col_cs;
reg         flipr;
wire        rd_n, wr_n, mreq_n, rfsh_n, iorq_n;
wire        int_n;
wire [3:0] move1, move2;
wire coin3_game_n;

// M77 used physical four-way sticks; MiSTer pads also report diagonals.
// Each player retains their last unambiguous axis instead of passing an
// impossible two-axis direction combination to the original game code.
jtkick_4way u_4way_p1(.rst(rst), .clk(clk), .raw(joystick1[3:0]), .clean(move1));
jtkick_4way u_4way_p2(.rst(rst), .clk(clk), .raw(joystick2[3:0]), .clean(move2));
// MAME kikcubic IN1 bit6 Coin3 is an impulse lasting 19 game frames.
jtkick_coin3 u_coin3(.clk(clk), .rst(rst), .LVBL(LVBL),
    .coin3_n(coin[2]), .coin3_game_n(coin3_game_n));

assign main_rnw = wr_n;
assign int_n    = LVBL | ~dip_pause;
assign main_addr = A[15] ? { 1'b0, bank, A[13:0] } + 18'h8000 : { 3'd0, A[14:0] };

always @(posedge clk) rst_n <= ~rst;

always @* begin
    // Memory mapped
    rom_cs  = !mreq_n && rfsh_n && ( !A[15] || A[15:14]==2'b10 ); // 16kB Banks x 8 = 128
    ram_cs  = !mreq_n && rfsh_n && A[15:13]==3'b111;
    scr_cs  = !mreq_n && rfsh_n && A[15:12]==4'hd;
    pal_cs  = !mreq_n && rfsh_n && (A[15:8]==8'hc8 || A[15:8]==8'hc9 || A[15:8]==8'hca); // C8
    obj_cs  = !mreq_n && rfsh_n && A[15:8]==8'hc0 && !wr_n; // C000-C0FF write
    obj_rd_cs = !mreq_n && rfsh_n && A[15:8]==8'hc0 && !rd_n; // MAME RAM readback
    // M77 (Kickle Cubicle) exact I/O map, MAME vigilant.cpp.
    dip1_cs = !iorq_n && !rd_n && A[7:0]==8'h00;
    dip2_cs = !iorq_n && !rd_n && A[7:0]==8'h01;
    in0_cs  = !iorq_n && !rd_n && A[7:0]==8'h02;
    in1_cs  = !iorq_n && !rd_n && A[7:0]==8'h03;
    in2_cs  = !iorq_n && !rd_n && A[7:0]==8'h04;
    latch_wr   = !iorq_n && !wr_n && A[7:0]==8'h06;
    out2_cs    = !iorq_n && !wr_n && A[7:0]==8'h00;
    bank_cs    = !iorq_n && !wr_n && A[7:0]==8'h04;
    scr1pos_cs = 1'b0; // No M77 scrolling control.
    scr2pos_cs = 1'b0;
    scr2col_cs = 1'b0;
end

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        bank    <= 0;
        scr1pos <= 0;
        scr2pos <= 0;
        scr2col <= 0;
        flip    <= 0;
        flipr   <= 0;
        scr2enb <= 0;
    end else begin
        flip <= flipr ^ dipsw_b[0]; // donor inverted raster: flip=1 internally is normal M77 orientation
        if( bank_cs    ) bank <= cpu_dout[2:0];
        if( out2_cs ) begin
            // COA1 COB1 ?
            flipr <= cpu_dout[0];
        end
        if( scr1pos_cs ) begin
            if( A[0] )
                scr1pos[8]    <= cpu_dout[0];
            else
                scr1pos[ 7:0] <= cpu_dout;
        end
        if( scr2pos_cs ) begin
            if( A[0] )
                scr2pos[10:8] <= cpu_dout[2:0];
            else
                scr2pos[ 7:0] <= cpu_dout;
        end
        if( scr2col_cs ) begin
            // bit 6 ROME ? ROMF ?
            scr2enb <= cpu_dout[6];
            scr2col <= {cpu_dout[3:2], cpu_dout[0]};
        end
    end
end

// always @(posedge clk) begin
always @* begin
    cpu_din =
        rom_cs  ? english_rom :
        ram_cs  ? ram_dout :
        obj_rd_cs ? obj_ram_dout :
        pal_cs  ? pal_dout :
        scr_cs  ? scr_dout : // I think the scroll cannot be read, but sch. are blurry
        in0_cs  ? { joystick1[4], 1'b1, joystick1[5], 1'b1, move1 } :
        in1_cs  ? { 1'b1, coin3_game_n, coin[1:0], 2'b11, cab_1p[1:0] } :
        in2_cs  ? { joystick2[4], 1'b1, joystick2[5], 1'b1, move2 } :
        dip1_cs ? dipsw_a  :
        dip2_cs ? { dipsw_b[7] & service, dipsw_b[6:0] } : 8'hff;
end

wire [12:0] hs_prog_addr;
wire [7:0] hs_prog_data, hs_prog_q;
wire hs_prog_we;
assign hs_prog_addr=13'd0; assign hs_prog_data=8'd0; assign hs_prog_we=1'b0; assign hs_ioctl_din=8'd0; // No injected defaults or restore
jtframe_sysz80_nvram #(
    .RAM_AW     ( 13        ),
    .CLR_INT    ( 1         )
    // .RECOVERY   ( 0         )
) u_cpu(
    .rst_n      ( rst_n     ),
    .clk        ( clk       ),
    .cen        ( cpu_cen   ),
    .cpu_cen    (           ),
    .int_n      ( int_n     ),
    .nmi_n      ( 1'b1      ),
    .busrq_n    ( 1'b1      ),
    .m1_n       (           ),
    .mreq_n     ( mreq_n    ),
    .iorq_n     ( iorq_n    ),
    .rd_n       ( rd_n      ),
    .wr_n       ( wr_n      ),
    .rfsh_n     ( rfsh_n    ),
    .halt_n     (           ),
    .busak_n    (           ),
    .A          ( A         ),
    .cpu_din    ( cpu_din   ),
    .cpu_dout   ( cpu_dout  ),
    .ram_dout   ( ram_dout  ),
    .prog_addr  ( hs_prog_addr ),
    .prog_data  ( hs_prog_data ),
    .prog_din   ( hs_prog_q ),
    .prog_we    ( hs_prog_we ),

    // ROM access
    .ram_cs     ( ram_cs    ),
    .rom_cs     ( rom_cs    ),
    .rom_ok     ( rom_ok    )
);

`else
    integer f, fcnt;
    reg [7:0] dump[0:3];
    initial begin
        pal_cs    = 0;
        scr_cs    = 0;
        scr1pos   = 0;
        scr2pos   = { 8'h94, 3'd0 }; //{ debug_bus, 3'd0 };
        scr2enb   = 0;
        latch_wr  = 0;
        rom_cs    = 0;
        obj_cs    = 0;
        flip      = 1;
        scr2col   = 0;
        // Scene read
        f = $fopen("rest.bin","r");
        if( f!=0 ) begin
            fcnt = $fread(dump,f);
            $display("-%-12s (%4d bytes) %m","rest.bin",fcnt);
            scr1pos = { dump[2][0],dump[0] };
            scr2pos = { dump[2][3:1],dump[1] };
            { flip, scr2enb, scr2col } = dump[3][4:0];
            $fclose(f);
        end
    end
    assign  main_addr = 0;
    assign  main_rnw  = 1;
    assign  cpu_dout  = 0;
`endif

endmodule

// FPGA ROM-read overlay for own English Kickle title. No external IPS.
module kickle_english_title_rom(
    input wire [17:0] addr,
    input wire [7:0] rom_in,
    input wire enable,
    output reg [7:0] rom_out
);
always @* begin
    rom_out=rom_in;
    if(enable) begin
        case(addr)
        18'h16e56: rom_out = 8'hc3;
        18'h16e57: rom_out = 8'hb0;
        18'h16e58: rom_out = 8'hbc;
        18'h17cb0: rom_out = 8'hdd;
        18'h17cb1: rom_out = 8'h77;
        18'h17cb2: rom_out = 8'h0f;
        18'h17cb3: rom_out = 8'hf5;
        18'h17cb4: rom_out = 8'hc5;
        18'h17cb5: rom_out = 8'hd5;
        18'h17cb6: rom_out = 8'he5;
        18'h17cb7: rom_out = 8'h21;
        18'h17cb8: rom_out = 8'hed;
        18'h17cb9: rom_out = 8'hbc;
        18'h17cba: rom_out = 8'h11;
        18'h17cbb: rom_out = 8'hcd;
        18'h17cbc: rom_out = 8'hd4;
        18'h17cbd: rom_out = 8'h01;
        18'h17cbe: rom_out = 8'h1e;
        18'h17cc0: rom_out = 8'hed;
        18'h17cc1: rom_out = 8'hb8;
        18'h17cc2: rom_out = 8'he1;
        18'h17cc3: rom_out = 8'hd1;
        18'h17cc4: rom_out = 8'hc1;
        18'h17cc5: rom_out = 8'hf1;
        18'h17cc6: rom_out = 8'hc3;
        18'h17cc7: rom_out = 8'h59;
        18'h17cc8: rom_out = 8'hae;
        18'h17cd0: rom_out = 8'h20;
        18'h17cd1: rom_out = 8'ha0;
        18'h17cd2: rom_out = 8'h4b;
        18'h17cd3: rom_out = 8'ha0;
        18'h17cd4: rom_out = 8'h49;
        18'h17cd5: rom_out = 8'ha0;
        18'h17cd6: rom_out = 8'h43;
        18'h17cd7: rom_out = 8'ha0;
        18'h17cd8: rom_out = 8'h4b;
        18'h17cd9: rom_out = 8'ha0;
        18'h17cda: rom_out = 8'h4c;
        18'h17cdb: rom_out = 8'ha0;
        18'h17cdc: rom_out = 8'h45;
        18'h17cdd: rom_out = 8'ha0;
        18'h17cde: rom_out = 8'h20;
        18'h17cdf: rom_out = 8'ha0;
        18'h17ce0: rom_out = 8'h43;
        18'h17ce1: rom_out = 8'ha0;
        18'h17ce2: rom_out = 8'h55;
        18'h17ce3: rom_out = 8'ha0;
        18'h17ce4: rom_out = 8'h42;
        18'h17ce5: rom_out = 8'ha0;
        18'h17ce6: rom_out = 8'h49;
        18'h17ce7: rom_out = 8'ha0;
        18'h17ce8: rom_out = 8'h43;
        18'h17ce9: rom_out = 8'ha0;
        18'h17cea: rom_out = 8'h4c;
        18'h17ceb: rom_out = 8'ha0;
        18'h17cec: rom_out = 8'h45;
        18'h17ced: rom_out = 8'ha0;
            default: rom_out=rom_in;
        endcase
    end
end
endmodule

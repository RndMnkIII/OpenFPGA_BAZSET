`timescale 1ns/1ps
module tb_asset_loader_fixture;
    logic clk=0;
    always #5 clk=~clk;
    logic reset_n=0, board_ready=0;
    logic host_begin=0, host_commit=0, host_run=0, host_stop=0;
    logic write_en=0;
    logic [31:0] write_addr=0, write_data=0, inspect_addr=0;
    logic [3:0] write_strb=0;
    logic loaded, game_reset, fault;
    logic [31:0] bytes_received;
    logic [7:0] inspect_data;

    asset_loader_fixture #(.ASSET_BYTES(10)) dut(.*);

    task automatic cmd(input integer c);
        @(negedge clk);
        host_begin=(c==1); host_commit=(c==2);
        host_run=(c==3); host_stop=(c==4);
        @(negedge clk);
        host_begin=0; host_commit=0; host_run=0; host_stop=0;
        #1;
    endtask
    task automatic beat(input logic [31:0] addr, data, input logic [3:0] mask);
        @(negedge clk);
        write_en=1; write_addr=addr; write_data=data; write_strb=mask;
        @(negedge clk); write_en=0; #1;
    endtask
    task automatic check(input logic valid, input string message);
        if (valid !== 1'b1) $fatal(1,"%s",message);
    endtask

    initial begin
        repeat (2) @(negedge clk);
        reset_n=1;
        check(game_reset,"must not run before board is ready");
        cmd(1); check(game_reset && !loaded,"begin rejected while board unready");
        board_ready=1;
        cmd(3); check(game_reset,"run rejected before asset receipt");
        cmd(1);
        beat(0,32'h44332211,4'hf);
        check(bytes_received==4 && game_reset && !fault,"first word accepted");
        cmd(2); check(fault && game_reset && !loaded,"short commit rejected");
        cmd(1); check(!fault && bytes_received==0,"restart clears fault");
        beat(4,32'h44332211,4'hf);
        check(fault && game_reset,"out-of-order write rejected");
        cmd(1);
        beat(0,32'h44332211,4'hf);
        beat(4,32'h88776655,4'hf);
        beat(8,32'h0000aa99,4'h3);
        check(bytes_received==10 && game_reset && !loaded,"exact payload remains held");
        for (integer i=0; i<10; i=i+1) begin
            inspect_addr=i; #1;
            check(inspect_data==8'((i+1)*17),"byte order mismatch");
        end
        cmd(3); check(game_reset,"run before commit must not latch");
        cmd(2); check(loaded && game_reset && !fault,"commit alone does not release reset");
        cmd(3); check(!game_reset,"run releases reset");
        cmd(4); check(game_reset && loaded,"stop freezes loaded device");
        cmd(3); check(!game_reset,"restart after stop");
        beat(0,32'hfedcba98,4'hf);
        check(fault && game_reset && !loaded,"post-release write rejected");
        cmd(1);
        beat(0,32'h44332211,4'h7);
        check(fault && game_reset,"incomplete word rejected");
        cmd(1);
        beat(0,32'h44332211,4'hf);
        beat(4,32'h88776655,4'hf);
        beat(8,32'h0000aa99,4'hf);
        check(fault && game_reset,"overlong final word rejected");
        cmd(1);
        beat(0,32'h44332211,4'hf);
        beat(4,32'h88776655,4'hf);
        beat(8,32'h0000aa99,4'h3);
        cmd(2); cmd(3);
        check(!game_reset,"second valid load starts");
        @(negedge clk); board_ready=0; #1;
        check(game_reset,"ready loss asserts reset immediately");
        @(negedge clk); board_ready=1; #1;
        check(game_reset && !loaded,"ready loss invalidates transfer and run state");
        $display("PASS: generic synthetic asset-load/reset qualification");
        $finish;
    end
endmodule

`timescale 1ns/1ps
// Behavioral model for the unused vendor data table only.
module mf_datatable(input [9:0] address_a,address_b,input clock_a,clock_b,input [31:0] data_a,data_b,input wren_a,wren_b,output reg [31:0] q_a,q_b);
reg [31:0] mem[0:1023];
always @(posedge clock_a)begin if(wren_a)mem[address_a]<=data_a;q_a<=mem[address_a];end
always @(posedge clock_b)begin if(wren_b)mem[address_b]<=data_b;q_b<=mem[address_b];end
endmodule
module tb_p009_apf_reload;
reg host_clk=0,board_clk=0,reset_n=0,bridge_wr=0;
always #5 host_clk=~host_clk;
always #7 board_clk=~board_clk;
reg [31:0] bridge_addr=0,bridge_data=0;
wire [31:0] bridge_rd_data;
wire host_reset_n,slot_req,slot_ack,slot_ok,allcomplete,setup_done,game_reset,load_error,write_req;
wire [15:0] slot_id;
wire [31:0] slot_size,write_data;
wire [21:0] write_addr;
wire [2:0] game_mode;
wire write_ready=1'b1;
core_bridge_cmd cmd(.clk(host_clk),.reset_n(host_reset_n),.bridge_endian_little(1'b0),
.bridge_addr(bridge_addr),.bridge_rd(1'b1),.bridge_rd_data(bridge_rd_data),.bridge_wr(bridge_wr),.bridge_wr_data(bridge_data),
.status_boot_done(reset_n),.status_setup_done(setup_done),.status_running(!game_reset),
.dataslot_requestread_ack(1'b0),.dataslot_requestread_ok(1'b0),
.dataslot_requestwrite(slot_req),.dataslot_requestwrite_id(slot_id),.dataslot_requestwrite_size(slot_size),.dataslot_requestwrite_ack(slot_ack),.dataslot_requestwrite_ok(slot_ok),
.dataslot_allcomplete(allcomplete),.savestate_supported(1'b0),.savestate_addr(32'b0),.savestate_size(32'b0),.savestate_maxloadsize(32'b0),
.savestate_start_ack(1'b0),.savestate_start_busy(1'b0),.savestate_start_ok(1'b0),.savestate_start_err(1'b0),
.savestate_load_ack(1'b0),.savestate_load_busy(1'b0),.savestate_load_ok(1'b0),.savestate_load_err(1'b0),
.target_dataslot_read(1'b0),.target_dataslot_write(1'b0),.target_dataslot_getfile(1'b0),.target_dataslot_openfile(1'b0),
.target_dataslot_id(16'b0),.target_dataslot_slotoffset(32'b0),.target_dataslot_bridgeaddr(32'b0),.target_dataslot_length(32'b0),
.target_buffer_param_struct(32'b0),.target_buffer_resp_struct(32'b0),.datatable_addr(10'b0),.datatable_wren(1'b0),.datatable_data(32'b0));
licensed_upl_pocket_rom_ingress #(.WORDS(15),.FIFO_AB(3)) dut(.*);
integer writes=0,epoch=0,notifications=0;
function [31:0] payload(input integer e,input integer n);payload=32'hba000000|(e<<16)|n;endfunction
function [31:0] swap(input [31:0] d);swap={d[7:0],d[15:8],d[23:16],d[31:24]};endfunction
always @(posedge board_clk)if(reset_n&&write_req&&write_ready)begin
if(write_addr!==4*writes||write_data!==swap(payload(epoch,writes)))$fatal(1,"wrong epoch payload %d %d",epoch,writes);writes++;
end
task buswrite(input [31:0] addr, input [31:0] val);begin
@(negedge host_clk);bridge_addr=addr;bridge_data=val;bridge_wr=1;
@(negedge host_clk);bridge_wr=0;
end endtask
task command(input [15:0] op,input [15:0] expect_code);begin
buswrite(32'hf8000000,{16'h434d,op});
wait(bridge_rd_data[31:16]===16'h4f4b);
if(bridge_rd_data[15:0]!==expect_code)$fatal(1,"command %h response %h expected %h",op,bridge_rd_data,expect_code);
repeat(3)@(negedge host_clk);
end endtask
task slot(input [31:0] size,input [15:0] code);begin
buswrite(32'hf8000020,32'd16);buswrite(32'hf8000024,size);command(16'h82,code);
end endtask
task load(input integer e,input integer m);begin
epoch=e;writes=0;
command(16'h10,0);wait(game_reset);
slot(64,0);
if(setup_done||!game_reset||allcomplete)$fatal(1,"stale setup at new slot");
for(int j=0;j<15;j++)begin buswrite(32'h10000000+j*4,payload(e,j));repeat(4)@(negedge host_clk);end
buswrite(32'h10000000+60,32'h55504c00|m);
command(16'h8f,0);wait(setup_done);
if(writes!=15||load_error||game_mode!=m||!game_reset)$fatal(1,"commit mode/count");
@(negedge host_clk);bridge_addr=32'hf8001000;
wait(bridge_rd_data===32'h636d0140);
notifications++;
buswrite(32'hf8001000,32'h6f6b0000);
command(16'h11,0);wait(!game_reset);
$display("PASS APF epoch %0d mode=%0d writes=%0d setup notifications=%0d",e,m,writes,notifications);
end endtask
initial begin
repeat(8)@(negedge host_clk);reset_n=1;
load(1,2);
slot(64,1);if(game_reset||!setup_done)$fatal(1,"running image disturbed");
command(16'h10,0);wait(game_reset);slot(56,1);if(!setup_done)$fatal(1,"invalid size disturbed old ROM");
command(16'h11,0);wait(!game_reset);
load(2,0);load(3,3);load(4,1);load(5,5);
if(notifications!=5)$fatal(1,"ready notification missing");
$display("PASS APF command handler cold + 4 hot reloads, allcomplete, 5 ready notifications, live and invalid slot rejection");$finish;
end
initial begin #150000;$fatal(1,"APF timeout epoch %0d command %h response %h",epoch,cmd.host_cmd,cmd.host_0);end
endmodule


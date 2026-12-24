// Generic Z80 sound-bus target; no sample contents or sound synthesis.
// Main CPU command is latched atomically; simultaneous read/new command keeps new pending.
module arcade_sound_target(
 input wire clk,reset,
 input wire req_valid,input wire [15:0] req_addr,input wire req_write,input wire [7:0] req_wdata,
 output wire req_ready,output reg reply_valid,output reg [7:0] reply_data,
 input wire command_valid,input wire [7:0] command_data,output wire irq_n,
 output reg [1:0] sample_bank,output reg chip_write,output reg [7:0] chip_wdata,input wire [7:0] chip_status,
 output wire ext_valid,input wire ext_ready,output reg [21:0] ext_addr,output wire ext_write,output wire [7:0] ext_wdata,
 input wire ext_reply,input wire [7:0] ext_rdata
);
 wire rom,ram,bank,chip,latch;
 arcade_bus_decode map(.main_addr(24'd0),.main_write(1'b0),.main_lower_byte(1'b0),.snd_addr(req_addr),.snd_write(req_write),
 .main_rom(),.work_ram(),.sprite_ram(),.palette_ram(),.sound_latch(),.controls(),.dips(),.coins(),.ignored_write(),
 .snd_rom(rom),.snd_ram(ram),.snd_bank(bank),.snd_chip(chip),.snd_latch(latch));
 reg busy,pending;reg [7:0] command;
 assign irq_n=!pending;
 wire external_access=rom||ram;
 assign req_ready=!busy&&(!external_access||ext_ready);
 assign ext_valid=req_valid&&!busy&&external_access;
 assign ext_write=req_write;assign ext_wdata=req_wdata;
 always @* begin
  ext_addr=0;
  if(rom)ext_addr=22'h040000+{7'b0,req_addr[14:0]};
  else if(ram)ext_addr=22'h27c800+{11'b0,req_addr[10:0]};
 end
 always @(posedge clk)begin
  if(reset)begin busy<=0;pending<=0;command<=0;sample_bank<=0;chip_write<=0;chip_wdata<=0;reply_valid<=0;reply_data<=0;end
  else begin
   reply_valid<=0;chip_write<=0;
   if(busy)begin
    if(ext_reply)begin busy<=0;reply_data<=ext_rdata;reply_valid<=1;end
   end else if(req_valid&&req_ready)begin
    if(external_access)begin
     if(ext_reply)begin reply_data<=ext_rdata;reply_valid<=1;end
     else busy<=1;
    end else begin
     if(bank)sample_bank<=req_wdata[1:0];
     if(chip&&req_write)begin chip_write<=1;chip_wdata<=req_wdata;end
     if(latch)pending<=0;
     reply_data<=latch?command:(chip&&!req_write)?chip_status:8'hff;
     reply_valid<=1;
    end
   end
   if(command_valid)begin command<=command_data;pending<=1;end
  end
 end
endmodule

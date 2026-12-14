module bazset_p005_cpu #(
 parameter integer OPCODE_SEPARATE=1, EXTERNAL_MAIN=0
, parameter integer EXTERNAL_BOARD_RAM=0, EXTERNAL_MAIN_Z80=0, EXTERNAL_OBJECT_RAM=0)(
 input wire clk,reset,cpu_ce,
 input wire start,abort_load,finish,byte_valid,input wire [7:0] byte_data,
 output wire byte_ready,loaded,failed,execution_hold,
 output wire [2:0] profile,output wire [7:0] controls,
 input wire [7:0] in0,in1,in2,protection_read,psg_read,
 input wire nmi_n,
 input wire [9:0] tile_probe,input wire [7:0] object_probe,input wire [4:0] attr_col,
 output wire [7:0] tile_data,object_data,output wire [15:0] attr_data,
 output reg irq_enable,stars_enable,flip_x,flip_y,
 output wire [4:0] gfx_bank,output reg [3:0] lfo,output reg [7:0] sound,pitch,
 output wire region_we,output wire [2:0] region_id,output wire [15:0] region_addr,output wire [7:0] region_data,
 output wire [7:0] ppi1_pa_out,ppi1_pb_out,ppi1_pc_out,
 output wire [23:0] bus_write_select,output wire halted,input wire watchdog_reset,output wire watchdog_access,output wire finish_ready,output wire [16:0] gfx_bytes,output wire [10:0] prom_bytes,output wire [7:0] prot_result,output reg [3:0] background,output wire [7:0] bus_data,output reg [7:0] harem_colbank,output wire [7:0] row_attr,input wire [7:0] psg2_read,input wire game_switch,output wire ppi0_pc_bit4,output wire [2:0] v8_rombank,input wire [15:0] alt_rom_addr,output wire [7:0] alt_rom_data,output wire [16:0] external_main_addr,output wire external_main_ce,input wire [7:0] external_main_data,input wire external_hold
,
 output wire [33:0] board_work_req, output wire [39:0] board_video_req, input wire [23:0] board_mem_resp,
 output wire [11:0] main_z80_req, input wire [243:0] main_z80_resp
,
 output wire [39:0] object_req,output wire [27:0] attr_req,input wire [31:0] object_rsp
);

 // Lean Galaxian/Moon-Cresta 0/1 board implementation. All allowed controls
 // use the same conventional Z80, Galaxian memory map, and discrete sound.
 // Retain the integration ports for a drop-in endpoint replacement; the
 // external/shared Z80 interface is intentionally inactive in this build.
 wire [2:0] flags;
 wire [31:0] received;
 wire loader_hold;
 assign execution_hold=loader_hold||(EXTERNAL_MAIN!=0&&external_hold);
 bazset_p005_loader load(clk,reset,start,abort_load,finish,byte_valid,byte_data,byte_ready,failed,loaded,loader_hold,profile,controls,flags,
   region_we,region_id,region_addr,region_data,received,finish_ready,gfx_bytes,prom_bytes);

 wire cpu_reset;
 bazset_reset_release reset_sync(clk,reset||execution_hold||watchdog_reset,cpu_reset);
 wire [15:0] addr;
 wire [7:0] di,dout,raw_di;
 wire mreq,iorq,rd,wr,m1,halt;
 t80sv_T80s cpu(.RESET_n(!cpu_reset),.CLK(clk),.CEN(cpu_ce),.WAIT_n(1'b1),.INT_n(1'b1),.NMI_n(nmi_n),.BUSRQ_n(1'b1),
   .M1_n(m1),.MREQ_n(mreq),.IORQ_n(iorq),.RD_n(rd),.WR_n(wr),.RFSH_n(),.HALT_n(halt),.BUSAK_n(),.OUT0(1'b0),.A(addr),.DI(di),.DO(dout));
 assign main_z80_req=12'd0;
 assign halted=!halt;
 assign bus_data=dout;

 // Moon Quasar opcode wiring is the sole run-time data transform.
 wire [7:0] x=raw_di^{(raw_di[1]?8'h40:8'h00)}^{(raw_di[5]?8'h04:8'h00)};
 wire [7:0] moon_opcode=addr[0]?x:{x[7],x[2],x[5:3],x[6],x[1:0]};
 assign di=(controls==23&&!m1&&!mreq&&!rd&&addr<16'h4000)?moon_opcode:raw_di;

 wire [11:0] rs;
 wire [23:0] ws;
 wire [2:0] off;
 wire [1:0] ppi_idx;
 wire accepted;
 assign bus_write_select=ws;
 assign watchdog_access=rs[7];
 // No PPI, separate protection PAL or non-Galaxian banking hardware is
 // populated on the admitted boards. Keep their reset-state port values.
 assign ppi0_pc_bit4=1'b1;
 assign ppi1_pa_out=8'hff;
 assign ppi1_pb_out=8'hff;
 assign ppi1_pc_out=8'h00;
 assign prot_result=8'h00;
 assign v8_rombank=3'd0;
 assign harem_colbank=8'd0;
 bazset_profile_memory_bus #(.OPCODE_SEPARATE(OPCODE_SEPARATE),.SCRUB_ON_HOLD(1),.EXTERNAL_MAIN(EXTERNAL_MAIN),.EXTERNAL_BOARD_RAM(EXTERNAL_BOARD_RAM),.EXTERNAL_OBJECT_RAM(EXTERNAL_OBJECT_RAM)) mem(clk,execution_hold,profile,controls,flags[0],addr,mreq,iorq,rd,wr,m1,cpu_ce,dout,
   in0,in1,in2,8'hff,8'hff,protection_read,psg_read,
   region_we&&(region_id==0||region_id==4),region_id==4,region_addr,region_data,raw_di,accepted,rs,ws,off,ppi_idx,
   tile_probe,object_probe,attr_col,tile_data,object_data,attr_data,2'd0,1'b0,row_attr,2'd0,3'd0,1'b0,alt_rom_addr,alt_rom_data,external_main_addr,external_main_ce,external_main_data,board_work_req,board_video_req,board_mem_resp,object_req,attr_req,object_rsp);

 reg [4:0] legacy_gfx_bank;
 assign gfx_bank=legacy_gfx_bank;
 always @(posedge clk) begin
   if(cpu_reset) begin
     irq_enable<=0;stars_enable<=0;flip_x<=0;flip_y<=0;legacy_gfx_bank<=0;lfo<=0;sound<=0;pitch<=0;background<=0;
   end else if(cpu_ce) begin
     if(ws[19])background[3]<=dout[0];
     if(ws[16])background[2]<=dout[0];
     if(ws[17])background[1]<=dout[0];
     if(ws[18])background[0]<=dout[0];
     if(ws[6])lfo[off[1:0]]<=dout[0];
     if(ws[7])sound[off]<=dout[0];
     if(ws[8])irq_enable<=dout[0];
     if(ws[9])stars_enable<=dout[0];
     if(ws[10])flip_x<=dout[0];
     if(ws[11])flip_y<=dout[0];
     if(ws[12])pitch<=dout;
     if(ws[13]&&off<5&&controls!=30)legacy_gfx_bank[off]<=dout[0];
     if(controls==30&&ws[13]&&off==2)legacy_gfx_bank[1:0]<=dout[1:0];
     if((controls==24||controls==25)&&ws[4])legacy_gfx_bank[0]<=dout[0];
   end
 end
endmodule

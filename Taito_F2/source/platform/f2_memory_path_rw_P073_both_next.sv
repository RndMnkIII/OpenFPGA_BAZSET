// P002: one-shot loader-to-SDR integration. A new session requires global reset.
// Both clocks must be stable at the original 1:2 ratio before reset release.
// APF admission/byte CDC is external. Runtime masters must hold reset until run_ready.
module f2_memory_path_rw(
 input wire clk,memclk,reset,
 input wire load_begin,load_end,byte_valid,input wire [7:0] byte_data,
 output wire begin_ready,byte_ready,run_ready,load_error,ddr_fault,
 output wire [7:0] game_mode,
 output wire bram_wr,output wire [24:0] bram_addr,output wire [7:0] bram_data,input wire bram_ready,
 input wire [26:0] ch1_addr,ch2_addr,cpu_addr,ch4_addr,
 input wire ch1_req,ch2_req,cpu_req,ch4_req,
 input wire cpu_rnw,input wire [15:0] cpu_data,input wire [1:0] cpu_be,
 output wire ch1_ack,ch2_ack,cpu_ack,ch4_ack,
 output wire [31:0] ch1_q,output wire [15:0] ch2_q,
 output wire [63:0] cpu_q,ch4_q,
 input wire [31:0] ddr_addr,input wire ddr_read,ddr_write,
 input wire [7:0] ddr_burstcnt,ddr_byteenable,input wire [63:0] ddr_wdata,
 output wire ddr_busy,ddr_rdata_ready,output wire [63:0] ddr_rdata,
 input wire doRefresh,
 inout wire [15:0] SDRAM_DQ,output wire [12:0] SDRAM_A,
 output wire SDRAM_DQML,SDRAM_DQMH,output wire [1:0] SDRAM_BA,
 output wire SDRAM_nCS,SDRAM_nWE,SDRAM_nRAS,SDRAM_nCAS,SDRAM_CKE,SDRAM_CLK
);
 reg [13:0] startup;
 reg begun,protocol_fault;
 reg [14:0] clear_idx;reg clear_done;
 wire clear_valid=startup[13]&&!clear_done;
 wire mux_load_ack;
 wire begin_ok=load_begin&&begin_ready;
 wire loader_ready,loader_error,lv,la_ack,idle;
 wire [24:0] la;
 wire [15:0] ld;
 assign begin_ready=!reset&&!begun&&startup[13]&&clear_done&&!protocol_fault;
 assign la_ack=clear_done&&mux_load_ack;
 assign run_ready=begun&&loader_ready&&!protocol_fault;
 assign load_error=loader_error||protocol_fault;
 always @(posedge clk) begin
  if(reset)begin startup<=0;begun<=0;protocol_fault<=0;clear_idx<=0;clear_done<=0;end
  else begin
   if(!startup[13])startup<=startup+1'b1;
   if(clear_valid&&mux_load_ack)begin
     if(&clear_idx)clear_done<=1;
     else clear_idx<=clear_idx+1'b1;
   end
   if(begin_ok)begun<=1;
   if(load_begin&&!begin_ready)protocol_fault<=1;
  end
 end
 f2_load_path loader(clk,reset,begin_ok,load_end&&begun,byte_valid&&begun,byte_data,
 byte_ready,game_mode,loader_ready,loader_error,bram_wr,bram_addr,bram_data,bram_ready,lv,la,ld,la_ack);
 wire sr,sa,srnw,cr,ca_ack,crnw;
 wire [26:0] saddr,caddr;
 wire [63:0] sd,cd;
 wire [7:0] sbe,cbe;
 wire [63:0] sq,cq;
 // Loader completion remains asserted until global reset. A duplicate start is a fault.
 wire runtime_enable=run_ready;
 wire ddr_adapter_busy; assign ddr_busy=!runtime_enable||ddr_adapter_busy;
 f2_ddr64_adapter adapter(clk,reset,ddr_addr,ddr_read&&runtime_enable,ddr_write&&runtime_enable,
 ddr_burstcnt,ddr_byteenable,ddr_wdata,ddr_adapter_busy,ddr_rdata_ready,ddr_rdata,ddr_fault,
 sr,sa,saddr,sd,sbe,srnw,sq);
 f2_ch3_mux_rw mux(clk,reset,!runtime_enable,cpu_addr,cpu_req&&runtime_enable,cpu_rnw,cpu_data,cpu_be,cpu_ack,cpu_q,
 saddr,sr,srnw,sd,sbe,sa,sq,clear_valid||lv,clear_valid?(25'h1e00000+{9'd0,clear_idx,1'b0}):la,clear_valid?16'd0:ld,mux_load_ack,
 cr,ca_ack,caddr,crnw,cd,cbe,cq,idle);
 wire mem_reset;
 f2_local_reset mem_domain_reset(memclk,reset,mem_reset);
 f2_pocket_sdram mem(.init(mem_reset),.clk(memclk),.doRefresh(doRefresh),
 .finalb_sprite_late(runtime_enable && game_mode==8'd0),
 .finalb_fb_phase(2'd2),.finalb_rom_phase(2'd2),
 .SDRAM_DQ(SDRAM_DQ),.SDRAM_A(SDRAM_A),.SDRAM_DQML(SDRAM_DQML),.SDRAM_DQMH(SDRAM_DQMH),
 .SDRAM_BA(SDRAM_BA),.SDRAM_nCS(SDRAM_nCS),.SDRAM_nWE(SDRAM_nWE),
 .SDRAM_nRAS(SDRAM_nRAS),.SDRAM_nCAS(SDRAM_nCAS),.SDRAM_CKE(SDRAM_CKE),.SDRAM_CLK(SDRAM_CLK),
 .ch1_addr(ch1_addr),.ch1_req(ch1_req&&runtime_enable),.ch1_ack(ch1_ack),.ch1_dout(ch1_q),
 .ch2_addr(ch2_addr),.ch2_req(ch2_req&&runtime_enable),.ch2_ack(ch2_ack),.ch2_dout(ch2_q),
 .ch3_addr(caddr),.ch3_req(cr),.ch3_ack(ca_ack),.ch3_dout(cq),.ch3_din(cd),.ch3_be(cbe),.ch3_rnw(crnw),
 .ch4_addr(ch4_addr),.ch4_req(ch4_req&&runtime_enable),.ch4_ack(ch4_ack),.ch4_dout(ch4_q));
endmodule

// Generic two-window synchronous local RAM overlay on a held-request bus.
// Two aligned 128-word regions map into 256 x 16 logical local words.
// Two 256 x 8 byte planes reliably infer Cyclone V M10K memory. Caller
// supplies local eligibility and is responsible for upstream legality.
// Non-eligible/outside addresses fall through to the original downstream.
// Local write commits on its accepted edge; a dropped accepted operation
// is not undone. Bypass ownership drains stale ACK before another admission.
// Flush inhibits admissions, never erases mutable storage. Reset only
// resets transport and must coordinate downstream. Optional cold zero fill
// occurs once from FPGA configuration, even if transport reset is asserted.
// Wait init_done before releasing clients; no warm reset triggers clearing.
module b51_local_ram_overlay #(
 parameter integer ADDR_W=23,
 parameter logic [ADDR_W-1:0] BASE0='0,
 parameter logic [ADDR_W-1:0] BASE1=ADDR_W'(128),
 parameter bit CLEAR_ON_POWERUP=1
)(
 input logic clk,rst,flush,u_req,u_local_eligible,u_write,
 input logic [ADDR_W-1:0] u_addr,
 input logic [1:0] u_we,
 input logic [15:0] u_wdata,
 output logic u_ack,
 output logic [15:0] u_rdata,
 output logic idle,init_done,
 output logic d_req,d_write,
 output logic [ADDR_W-1:0] d_addr,
 output logic [1:0] d_we,
 output logic [15:0] d_wdata,
 input logic d_ack,
 input logic [15:0] d_rdata
);
 typedef enum logic [2:0] {IDLE,LOCAL_RESP,BYPASS,BYPASS_RESP,DRAIN} state_t;
 state_t state;
 // Independent byte planes avoid silent register-based masked RAM mapping.
 (* ramstyle="M10K" *) logic [7:0] ram_lo[0:255],ram_hi[0:255];
 logic [7:0] clear_addr;
 logic [15:0] ram_q,response;
 logic local_was_write;
 logic [ADDR_W-1:0] held_addr;
 logic [1:0] held_we;
 logic [15:0] held_wdata;
 logic held_write,abandoned;
 wire window0=u_addr[ADDR_W-1:7]==BASE0[ADDR_W-1:7];
 wire window1=u_addr[ADDR_W-1:7]==BASE1[ADDR_W-1:7];
 wire eligible=u_local_eligible&&(window0||window1);
 wire [7:0] ram_addr={window1,u_addr[6:0]};
 wire ready=state==IDLE&&!d_ack&&!rst&&init_done;
 wire admit=ready&&u_req&&!flush;
 wire local_accept=admit&&eligible;
 wire bypass_accept=admit&&!eligible;
 wire bypass_owned=state==BYPASS;
 wire direct_bypass=bypass_owned&&d_ack&&!abandoned;
 assign idle=ready&&!admit;
 assign u_ack=(state==LOCAL_RESP||state==BYPASS_RESP||direct_bypass)&&!rst;
 assign u_rdata=state==LOCAL_RESP?(local_was_write?16'h0000:ram_q):
                direct_bypass?d_rdata:response;
 assign d_req=!rst&&(bypass_owned||bypass_accept);
 assign d_write=bypass_owned?held_write:bypass_accept&&u_write;
 assign d_addr=bypass_owned?held_addr:u_addr;
 assign d_we=bypass_owned?held_we:u_we;
 assign d_wdata=bypass_owned?held_wdata:u_wdata;
 // One synchronous memory port shared by cold clear and normal traffic.
 // No reset on RAM or its output; use byte write enables.
 wire ram_write=!init_done||(local_accept&&u_write);
 wire ram_read=init_done&&local_accept&&!u_write;
 wire [7:0] port_addr=init_done?ram_addr:clear_addr;
 wire [1:0] port_we=init_done?u_we:2'b11;
 wire [15:0] port_wdata=init_done?u_wdata:16'h0000;
 always @(posedge clk)begin
  if(ram_write&&port_we[0])ram_lo[port_addr]<=port_wdata[7:0];
  if(ram_write&&port_we[1])ram_hi[port_addr]<=port_wdata[15:8];
  if(ram_read)begin ram_q[7:0]<=ram_lo[port_addr];ram_q[15:8]<=ram_hi[port_addr];end
 end
 initial begin
  init_done=!CLEAR_ON_POWERUP;clear_addr=0;
  if(ADDR_W<8||BASE0[6:0]!=0||BASE1[6:0]!=0||BASE0==BASE1)
   $fatal(1,"invalid local-window geometry");
 end
 always @(posedge clk)begin
  if(!init_done)begin
   if(clear_addr==8'hff)init_done<=1;
   else clear_addr<=clear_addr+8'd1;
  end
 end
 always_ff @(posedge clk)begin
  if(rst)begin
   state<=IDLE;local_was_write<=0;held_addr<=0;held_we<=0;
   held_wdata<=0;held_write<=0;response<=0;abandoned<=0;
  end else case(state)
   IDLE:if(admit)begin
    if(eligible)begin local_was_write<=u_write;state<=LOCAL_RESP;end
    else begin
     held_addr<=u_addr;held_we<=u_we;held_wdata<=u_wdata;
     held_write<=u_write;abandoned<=0;state<=BYPASS;
    end
   end
   LOCAL_RESP:if(!u_req)state<=DRAIN;
   BYPASS:begin
    if(!u_req)abandoned<=1;
    if(d_ack)begin
     response<=d_rdata;
     if(!abandoned&&u_req)state<=BYPASS_RESP;
     else state<=DRAIN;
    end
   end
   BYPASS_RESP:if(!u_req)state<=DRAIN;
   DRAIN:if(!d_ack)state<=IDLE;
   default:state<=IDLE;
  endcase
 end
endmodule

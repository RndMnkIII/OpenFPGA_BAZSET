// Pocket P008 68000 work RAM transaction bridge. Maps 64 KiB at 0x1E00000;
// byte enables and read lane match native BL4 SDRAM ch3. One request per AS.
// No speculative writes. DTACK is withheld until the exact request returns.
module f2_workram_bridge(
 input wire clk,reset,selected,as_n,rw,
 input wire [1:0] ds_n,input wire [14:0] cpu_addr,input wire [15:0] cpu_data,
 output reg [15:0] q,output wire dtack_n,
 output reg [26:0] addr,output reg req,output reg rnw,output reg [15:0] data,
 output reg [1:0] be,input wire ack,input wire [63:0] result
);
 localparam IDLE=2'd0,WAIT_ACK=2'd1,DONE=2'd2;
 reg [1:0] state;
 reg [1:0] lane;
 // Four direct-mapped 64-bit work RAM lines. No speculative traffic.
 // Keep 68000 byte stores write-through; never allocate a partial line.
 reg [63:0] line_data[0:3];
 reg [10:0] line_tag[0:3];
 reg [3:0] line_valid;
 reg [1:0] pending_index;
 reg [10:0] pending_tag;
 wire [1:0] index=cpu_addr[3:2];
 wire [10:0] tag=cpu_addr[14:4];
 wire hit=line_valid[index]&&line_tag[index]==tag;
 wire active=selected&&!as_n;
 assign dtack_n=active&&(state!=DONE);
 always @(posedge clk)begin
  if(reset)begin state<=IDLE;req<=0;rnw<=1;addr<=0;data<=0;be<=0;q<=0;lane<=0;line_valid<=0;pending_index<=0;pending_tag<=0;end
  else case(state)
   IDLE:if(active&&ds_n!=2'b11&&req==ack)begin
    if(rw&&hit)begin
     q<=line_data[index][cpu_addr[1:0]*16+:16];state<=DONE;
    end else begin
     rnw<=rw;data<=cpu_data;be<=~ds_n;lane<=cpu_addr[1:0];
     pending_index<=index;pending_tag<=tag;
     addr<=rw?(27'h1e00000+{11'd0,cpu_addr[14:2],3'b000}):
               (27'h1e00000+{11'd0,cpu_addr,1'b0});
     req<=~req;state<=WAIT_ACK;
    end
   end
   WAIT_ACK:if(req==ack)begin
    if(rnw)begin
     q<=result[lane*16+:16];
     line_data[pending_index]<=result;line_tag[pending_index]<=pending_tag;line_valid[pending_index]<=1;
    end else if(line_valid[pending_index]&&line_tag[pending_index]==pending_tag)begin
     if(be[0])line_data[pending_index][lane*16+:8]<=data[7:0];
     if(be[1])line_data[pending_index][lane*16+8+:8]<=data[15:8];
    end
    state<=DONE;
   end
   DONE:if(!active)state<=IDLE;
   default:state<=IDLE;
  endcase
 end
endmodule

// Toggle-token mux for mutually exclusive CPU ROM and work requests.
// High-level arbiter still gives sprite traffic fair access to SDR ch3.
module f2_cpu_busmux(
 input wire clk,reset,
 input wire [26:0] rom_addr,input wire rom_req,output reg rom_ack,output reg [63:0] rom_q,
 input wire [26:0] work_addr,input wire work_req,work_rnw,input wire [15:0] work_data,
 input wire [1:0] work_be,output reg work_ack,output reg [63:0] work_q,
 output reg [26:0] addr,output reg req,rnw,output reg [15:0] data,output reg [1:0] be,
 input wire ack,input wire [63:0] q
);
 localparam IDLE=2'd0,ROM=2'd1,WORK=2'd2;
 reg [1:0] owner;
 reg token;
 always @(posedge clk)begin
  if(reset)begin owner<=IDLE;token<=0;rom_ack<=rom_req;work_ack<=work_req;rom_q<=0;work_q<=0;addr<=0;req<=ack;rnw<=1;data<=0;be<=0;end
  else if(owner!=IDLE)begin
   if(req==ack)begin
    if(owner==ROM)begin rom_ack<=token;rom_q<=q;end
    else begin work_ack<=token;work_q<=q;end
    owner<=IDLE;
   end
  end else if(req==ack)begin
   if(work_req!=work_ack)begin owner<=WORK;token<=work_req;addr<=work_addr;rnw<=work_rnw;data<=work_data;be<=work_be;req<=~req;end
   else if(rom_req!=rom_ack)begin owner<=ROM;token<=rom_req;addr<=rom_addr;rnw<=1;data<=0;be<=3;req<=~req;end
  end
 end
endmodule

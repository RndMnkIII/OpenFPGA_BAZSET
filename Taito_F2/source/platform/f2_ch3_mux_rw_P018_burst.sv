// Arbitration experiment for upstream SDR channel 3. Source requests are
// stable until their corresponding ack, and loading is exclusive.
module f2_ch3_mux_rw(
 input wire clk,reset,loading,
 input wire [26:0] cpu_addr,input wire cpu_req,cpu_rnw,input wire [15:0] cpu_data,input wire [1:0] cpu_be,
 output reg cpu_ack,output reg [63:0] cpu_q,
 input wire [26:0] sprite_addr,input wire sprite_req,sprite_rnw,
 input wire [63:0] sprite_data,input wire [7:0] sprite_be,
 output reg sprite_ack,output reg [63:0] sprite_q,
 input wire load_valid,input wire [24:0] load_addr,input wire [15:0] load_data,
 output reg load_ack,
 output reg ch_req,input wire ch_ack,
 output reg [26:0] ch_addr,output reg ch_rnw,
 output reg [63:0] ch_data,output reg [7:0] ch_be,
 input wire [63:0] ch_q,
 output wire idle
);
 localparam IDLE=0,CPU=1,SPRITE=2,LOAD=3;
 reg [1:0] owner;
 reg token,prefer_sprite;
 assign idle=owner==IDLE;
 wire cpu_pending=cpu_req!=cpu_ack;
 wire sprite_pending=sprite_req!=sprite_ack;
 always @(posedge clk)begin
  if(reset)begin
   owner<=IDLE;cpu_ack<=0;sprite_ack<=0;load_ack<=0;ch_req<=0;
   cpu_q<=0;sprite_q<=0;ch_addr<=0;ch_rnw<=1;ch_data<=0;ch_be<=0;
   token<=0;prefer_sprite<=0;
  end else begin
   load_ack<=0;
   if(owner!=IDLE)begin
    if(ch_req==ch_ack)begin
     case(owner)
      CPU:begin cpu_ack<=token;cpu_q<=ch_q;prefer_sprite<=1;end
      SPRITE:begin sprite_ack<=token;sprite_q<=ch_q;prefer_sprite<=0;end
      LOAD:load_ack<=1;
     endcase
     owner<=IDLE;
    end
   end else if(ch_req==ch_ack)begin
    if(loading)begin
     if(load_valid&&!load_ack)begin
      owner<=LOAD;ch_addr<={2'b0,load_addr};ch_rnw<=0;
      ch_data<={48'd0,load_data};ch_be<=8'h03;ch_req<=~ch_req;
     end
    end else if(sprite_pending&&(!cpu_pending||prefer_sprite))begin
     owner<=SPRITE;token<=sprite_req;ch_addr<=sprite_addr;
     ch_rnw<=sprite_rnw;ch_data<=sprite_data;ch_be<=sprite_be;ch_req<=~ch_req;
    end else if(cpu_pending)begin
     owner<=CPU;token<=cpu_req;ch_addr<=cpu_addr;
     ch_rnw<=cpu_rnw;ch_be<={6'd0,cpu_be};ch_data<={48'd0,cpu_data};ch_req<=~ch_req;
    end
   end
  end
 end
endmodule

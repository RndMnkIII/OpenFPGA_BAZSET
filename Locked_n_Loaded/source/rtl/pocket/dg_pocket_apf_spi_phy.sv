// APF dual-bit SPI transport, compatible with the local fitted JTFRAME donor:
// sixteen dual-bit address clocks, bit0 selects write; writes add sixteen data
// clocks. Read reply takes bus ownership, emits 2'b11 then sixteen data pairs.
// Cold-reset and held-payload handshake replace unacknowledged cross strobes.
// No SPI write backpressure; an unacknowledged new transaction is a hard fault.
module dg_pocket_apf_spi_phy(
 input wire clk_74a,bus_clk,hard_reset,bus_reset,
 input wire spi_ss,inout wire spi_clk,inout wire [1:0] spi_dio,
 output reg [31:0] bridge_addr,bridge_wr_data,
 output reg bridge_rd,bridge_wr,input wire [31:0] bridge_rd_data,
 output reg transport_fault
);
 reg [5:0] count=0;
 wire rx_reset=spi_ss||hard_reset;
 always @(posedge spi_clk or posedge rx_reset)
  if(rx_reset)count<=0;else if(count<32)count<=count+1'b1;
 reg [31:0] addr_shift,data_shift;
 reg [64:0] request_hold;
 reg req_toggle,ack_toggle,spi_fault;
 (* ASYNC_REG="TRUE", altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS; -name DONT_MERGE_REGISTER ON; -name PRESERVE_REGISTER ON" *) reg [1:0] ack_sync,req_sync,fault_sync;
 wire [31:0] addr_next={addr_shift[29:0],spi_dio};
 wire [31:0] data_next={data_shift[29:0],spi_dio};
 always @(posedge spi_clk or posedge hard_reset)begin
  if(hard_reset)begin addr_shift<=0;data_shift<=0;request_hold<=0;
   req_toggle<=0;ack_sync<=0;spi_fault<=0;end
  else begin
   ack_sync<={ack_sync[0],ack_toggle};
   if(!spi_ss)begin
    if(count<16)addr_shift<=addr_next;
    else if(count<32)data_shift<=data_next;
    if((count==15&&!spi_dio[0])||(count==31&&addr_shift[0]))begin
     if(req_toggle!=ack_sync[1])spi_fault<=1;
     else begin
      request_hold<=count==15?{1'b0,addr_next[31:2],2'b00,32'd0}:
                                         {1'b1,addr_shift[31:2],2'b00,data_next};
      req_toggle<=~req_toggle;
     end
    end
   end
  end
 end
 reg [2:0] state;
 reg [31:0] response_hold;
 reg tx_req,tx_ack;
 (* ASYNC_REG="TRUE", altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS; -name DONT_MERGE_REGISTER ON; -name PRESERVE_REGISTER ON" *) reg [1:0] tx_ack_sync,tx_req_sync;
 wire req_is_write=request_hold[64];
 always @(posedge bus_clk)begin
  if(bus_reset)begin
   req_sync<=0;fault_sync<=0;tx_ack_sync<=0;ack_toggle<=0;tx_req<=0;response_hold<=0;
   state<=0;bridge_addr<=0;bridge_wr_data<=0;bridge_wr<=0;bridge_rd<=0;transport_fault<=0;
  end else begin
   req_sync<={req_sync[0],req_toggle};fault_sync<={fault_sync[0],spi_fault};
   tx_ack_sync<={tx_ack_sync[0],tx_ack};bridge_wr<=0;bridge_rd<=0;
   if(fault_sync[1])transport_fault<=1;
   case(state)
    0:if(req_sync[1]!=ack_toggle)state<=1;
    1:begin
     bridge_addr<=request_hold[63:32];bridge_wr_data<=request_hold[31:0];
     bridge_wr<=req_is_write;bridge_rd<=!req_is_write;
     state<=req_is_write?3'd2:3'd3;
    end
    2:begin ack_toggle<=req_sync[1];state<=0;end
    3:state<=4; // synchronous APF register read occurs here
    4:begin
     if(tx_ack_sync[1]!=tx_req)transport_fault<=1;
     else begin response_hold<=bridge_rd_data;tx_req<=~tx_req;end
     ack_toggle<=req_sync[1];state<=0;
    end
    default:state<=0;
   endcase
  end
 end
 // Q032: APF-style separately registered pins, 37.125 MHz reply.
 // Load the held payload and pre-arm high/11 one reference cycle before OE.
 // Pin pair registers are not shift-register taps; keep short direct I/O paths.
 reg [31:0] tx_payload;
 reg [4:0] tx_count;
 reg tx_busy,tx_settle,tx_data_owned,tx_first_preloaded;
 (* preserve *) reg tx_clk;
 (* preserve *) reg [1:0] tx_pair;
 reg [1:0] tx_finish;
 assign spi_clk=(!spi_ss&&tx_busy)?tx_clk:1'bz;
 assign spi_dio=(!spi_ss&&tx_data_owned)?tx_pair:2'bzz;
 always @(posedge clk_74a or posedge hard_reset)begin
  if(hard_reset)begin
   tx_req_sync<=0;tx_ack<=0;tx_payload<=0;tx_count<=0;tx_busy<=0;
   tx_clk<=1;tx_pair<=2'b11;tx_settle<=0;tx_finish<=0;tx_data_owned<=0;tx_first_preloaded<=0;
  end else begin
   tx_req_sync<={tx_req_sync[0],tx_req};
   if(spi_ss)begin
    tx_busy<=0;tx_clk<=1;tx_pair<=2'b11;tx_settle<=0;tx_finish<=0;tx_data_owned<=0;tx_first_preloaded<=0;
    if(tx_req_sync[1]!=tx_ack)tx_ack<=tx_req_sync[1];
   end else if(!tx_busy)begin
    if(tx_req_sync[1]!=tx_ack)begin
     if(!tx_settle)begin
      tx_payload<=response_hold;tx_clk<=1;tx_pair<=2'b11;tx_settle<=1;tx_data_owned<=1;
     end else begin
      tx_count<=0;tx_busy<=1;tx_ack<=tx_req_sync[1];tx_settle<=0;tx_finish<=0;tx_first_preloaded<=0;
     end
    end
   end else if(tx_finish!=0)begin
    tx_clk<=1;
    if(tx_finish==1)begin tx_pair<=2'b11;tx_finish<=2;end
    else if(tx_finish==2)tx_finish<=3;
    else begin tx_busy<=0;tx_data_owned<=0;tx_finish<=0;end
   end else if(tx_clk)begin
    // Keep high/11 for the initial marker, then pre-drive the first payload pair
    // one full reference cycle before the first falling clock. Other pairs unchanged.
    if(tx_count==0&&!tx_first_preloaded)begin
     tx_pair<=tx_payload[31:30];tx_payload<={tx_payload[29:0],2'b00};tx_first_preloaded<=1;
    end else begin
     tx_clk<=0;
     if(tx_count!=0)begin tx_pair<=tx_payload[31:30];tx_payload<={tx_payload[29:0],2'b00};end
    end
   end else begin
    tx_clk<=1;
    if(tx_count==15)tx_finish<=1;
    else tx_count<=tx_count+1'b1;
   end
  end
 end
endmodule

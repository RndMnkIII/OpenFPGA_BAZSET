// DGP005 candidate: Pocket four-chip physical address dispatch.
// No PHY or per-chip arbitration in this module. Word addresses (16-bit).
// Legacy 24-bit backend addresses zero extend. New PB decoded view uses bit24.
// bank_req one-hot: 0=SDRAM, 1=PSRAM0, 2=PSRAM1, 3=SRAM.
// Single held request until done; bank responders must hold data stable on done.
module dg_pocket_mem_router(
 input wire clk, reset,
 input wire req, write,
 input wire [24:0] addr,
 input wire [2:0] words,
 input wire [63:0] wdata,
 input wire [7:0] mask,
 output wire ready,
 output reg done, fault,
 output reg [63:0] rdata,
 output wire [3:0] bank_req,
 output reg bank_write,
 output reg [24:0] bank_addr,
 output reg [2:0] bank_words,
 output reg [63:0] bank_wdata,
 output reg [7:0] bank_mask,
 input wire [3:0] bank_done, bank_fault,
 input wire [255:0] bank_rdata
);
 localparam IDLE=2'd0, BUSY=2'd1, WAIT_DROP=2'd2;
 localparam INVALID=3'd4;
 reg [1:0] state, owner;
 reg [2:0] region, end_region;
 reg [24:0] physical;
 // Unique region ID distinguishes contiguous ranges and physical bank owner.
 // Regions 0=ARM ROM, 1=ARM RAM, 2=audio, 3=gfx, 4=DVI RAM,
 // 5=DVI raw ROM, 6=DVI decoded ROM, 7=unmapped.
 function automatic [2:0] decode_region(input [24:0] a);
  begin
   if(a<=25'h00fffff) decode_region=0;
   else if(a<=25'h010ffff) decode_region=1;
   else if(a<=25'h01d7fff) decode_region=2;
   else if(a>=25'h0200000 && a<=25'h089ffff) decode_region=3;
   else if(a>=25'h0900000 && a<=25'h097ffff) decode_region=4;
   else if(a>=25'h0980000 && a<=25'h0f7ffff) decode_region=5;
   else if(a>=25'h1000000 && a<=25'h15fffff) decode_region=6;
   else decode_region=7;
  end
 endfunction
 function automatic [2:0] bank_for(input [2:0] r);
  begin
   case(r)
    0,2: bank_for=2;
    1: bank_for=3;
    3,5: bank_for=0;
    4,6: bank_for=1;
    default: bank_for=INVALID;
   endcase
  end
 endfunction
 wire [25:0] last_addr={1'b0,addr}+{23'b0,words}-26'd1;
 wire size_ok=(words==1)||(words==2)||(words==4);
 wire [2:0] bank=bank_for(region);
 wire selected_done=bank_done[owner];
 wire selected_fault=bank_fault[owner];
 reg [63:0] selected_data;
 always @* begin
  region=decode_region(addr);
  end_region=decode_region(last_addr[24:0]);
  case(region)
   1: physical=addr-25'h0100000;
   4: physical=addr-25'h0900000;
   6: physical=addr-25'h0f80000;
   default: physical=addr;
  endcase
  case(owner)
   0: selected_data=bank_rdata[63:0];
   1: selected_data=bank_rdata[127:64];
   2: selected_data=bank_rdata[191:128];
   3: selected_data=bank_rdata[255:192];
   default: selected_data=0;
  endcase
 end
 assign ready=(state==IDLE)&&!reset;
 assign bank_req=(state==BUSY&&!reset)?(4'b0001<<owner):4'b0;
 always @(posedge clk) begin
  if(reset) begin
   state<=IDLE; owner<=0; done<=0; fault<=0; rdata<=0;
   bank_write<=0; bank_addr<=0; bank_words<=0;
   bank_wdata<=0; bank_mask<=0;
  end else begin
   done<=0; fault<=0;
   case(state)
    IDLE: if(req) begin
     if(!size_ok || last_addr[25] || bank==INVALID || region!=end_region) begin
      done<=1; fault<=1; rdata<=0; state<=WAIT_DROP;
     end else begin
      owner<=bank[1:0]; bank_write<=write; bank_addr<=physical;
      bank_words<=words; bank_wdata<=wdata; bank_mask<=mask;
      state<=BUSY;
     end
    end
    BUSY: if(selected_done) begin
     done<=1; fault<=selected_fault; rdata<=selected_fault?64'b0:selected_data;
     state<=WAIT_DROP;
    end
    WAIT_DROP: if(!req) state<=IDLE;
    default: state<=IDLE;
   endcase
  end
 end
endmodule

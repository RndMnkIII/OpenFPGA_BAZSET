// GENERATED CANDIDATE; not selected by production QSF.
// DGP005 candidate: Pocket four-chip physical address dispatch.
// No PHY or per-chip arbitration in this module. Word addresses (16-bit).
// Legacy 24-bit backend addresses zero extend. New PB decoded view uses bit24.
// bank_req one-hot: 0=SDRAM, 1=PSRAM0, 2=PSRAM1, 3=SRAM.
// Single held request until done; bank responders must hold data stable on done.
module dg_pocket_mem_router_rowtail_p005 #(parameter [3:0] BANK_MASK=4'b1111, parameter integer FAST_GFX=0)(
 input wire clk, reset,
 input wire req, write,
 input wire [24:0] addr,
 input wire [2:0] words,
 input wire [63:0] wdata,
 input wire [7:0] mask,
 output wire ready,
 output wire done, fault,
 output wire [63:0] rdata,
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
 reg done_q,fault_q;
 reg [63:0] rdata_q;
 reg [3:0] region;
 reg final_block;
 reg [24:0] physical;
 // Q012: compile-time client reachability mask. Unreachable banks reject
 // requests instead of silently aliasing. All supported-bank validation remains.
 // Unique region ID distinguishes contiguous ranges and physical bank owner.
 // Regions 0=ARM ROM, 1=ARM RAM, 2=audio, 3=gfx, 4=DVI RAM,
 // 5=DVI raw ROM, 6=DVI decoded ROM, 7=CPU-only video upper16 SRAM, 8=unmapped.
 function automatic [3:0] decode_region(input [24:0] a);
  begin
   if(BANK_MASK[0] && (a[24:20]==0)) decode_region=0;
   else if(BANK_MASK[3] && (a[24:16]==9'h010)) decode_region=1;
   else if(BANK_MASK[2] && (a[24:16]>=9'h011 && a[24:15]<=10'h03a)) decode_region=2;
   else if(BANK_MASK[0] && (a[24:16]>=9'h020 && a[24:16]<=9'h089)) decode_region=3;
   else if(BANK_MASK[1] && (a[24:19]==6'h12)) decode_region=4;
   else if(BANK_MASK[0] && (a[24:19]>=6'h13 && a[24:19]<=6'h1e)) decode_region=5;
   else if(BANK_MASK[1] && (a[24:20]>=5'h10 && a[24:20]<=5'h15)) decode_region=6;
   else if(BANK_MASK[3] && (a[24:16]==9'h160 && a[15:8]<=8'h8a)) decode_region=7;
   else decode_region=8;
  end
 endfunction
 function automatic [2:0] bank_for(input [3:0] r);
  begin
   case(r)
    2: bank_for=2;
    0: bank_for=0;
    1,7: bank_for=3;
    3,5: bank_for=0;
    4,6: bank_for=1;
    default: bank_for=INVALID;
   endcase
  end
 endfunction
 wire cross_quad=({2'b0,addr[1:0]}+{1'b0,words})>4'd4;
 wire size_ok=(words==1)||(words==2)||(words==4);
 wire [2:0] bank=bank_for(region);
 // Q157: the single-bank fast port has precisely regions 0, 3 and 5.
 // Parallel predicate preserves all address, length and end-crossing errors.
 localparam FAST_BANK0=FAST_GFX&&(BANK_MASK==4'b0001);
 wire gfx_arm=addr[24:20]==0;
 wire gfx_region=gfx_arm||(addr[24:16]>=9'h020&&addr[24:16]<=9'h089)||
                         (addr[24:19]>=6'h13&&addr[24:19]<=6'h1e);
 wire gfx_cross=(words==2&&(&addr[1:0]))||(words==4&&(|addr[1:0]));
 wire gfx_final=(addr[24:2]==23'h03ffff)||(addr[24:2]==23'h227fff)||(addr[24:2]==23'h3dffff);
 wire legal_request=FAST_BANK0?(size_ok&&gfx_region&&!(gfx_cross&&gfx_final)):
                     (size_ok&&bank!=INVALID&&!(cross_quad&&final_block));
 wire [3:0] visible_done=bank_done&BANK_MASK, visible_fault=bank_fault&BANK_MASK;
 wire selected_done=visible_done[owner];
 wire selected_fault=visible_fault[owner];
 reg [63:0] selected_data;
 always @* begin
  region=decode_region(addr);
  case(region)
   0: final_block=&addr[19:2];
   1: final_block=&addr[15:2];
   2: final_block=(addr[24:2]==23'h075fff);
   3: final_block=(addr[24:2]==23'h227fff);
   4: final_block=&addr[18:2];
   5: final_block=(addr[24:2]==23'h3dffff);
   6: final_block=(addr[24:2]==23'h57ffff);
   7: final_block=(addr[15:2]==14'h22bf);
   default: final_block=0;
  endcase
  case(region)
   0: physical={5'h10,addr[19:0]}; // isolated ARM ROM in unused SDRAM 32-34MiB
   1: physical={9'b0,addr[15:0]};
   4: physical={6'b0,addr[18:0]};
   6: physical={2'b0,(addr[22:19]+4'd1),addr[18:0]};
   7: physical={9'h001,addr[15:0]};
   default: physical=addr;
  endcase
  case(owner)
   0: selected_data=BANK_MASK[0]?bank_rdata[63:0]:64'b0;
   1: selected_data=BANK_MASK[1]?bank_rdata[127:64]:64'b0;
   2: selected_data=BANK_MASK[2]?bank_rdata[191:128]:64'b0;
   3: selected_data=BANK_MASK[3]?bank_rdata[255:192]:64'b0;
   default: selected_data=0;
  endcase
 end
 assign ready=(state==IDLE)&&!reset;
  // Q154: only the dedicated immutable GFX client (bank mask 0001).
 // A legal request can enter arbitration on the same edge its router
 // captures the payload. The owner and registered payload are stable
 // before physical b_req goes high. Preserve all error and write paths.
 wire fast_admit=FAST_BANK0&&state==IDLE&&req&&!write&&legal_request;
 assign bank_req=reset?4'b0:state==BUSY?((4'b0001<<owner)&BANK_MASK):fast_admit?4'b0001:4'b0;
 // Physical response data is held by the existing bank CDC and has
 // already received its original settle edge. Consume the same valid
 // response directly for GFX reads; all other ports keep the old register.
 wire fast_finish=FAST_GFX&&(BANK_MASK==4'b0001)&&state==BUSY&&!bank_write&&selected_done&&!reset;
 assign done=done_q||fast_finish;
 assign fault=fast_finish?selected_fault:fault_q;
 assign rdata=fast_finish?(selected_fault?64'b0:selected_data):rdata_q;
 always @(posedge clk) begin
  if(reset) begin
   state<=IDLE; owner<=0; done_q<=0; fault_q<=0; rdata_q<=0;
   bank_write<=0; bank_addr<=0; bank_words<=0;
   bank_wdata<=0; bank_mask<=0;
  end else begin
   done_q<=0; fault_q<=0;
   case(state)
    IDLE: if(req) begin
     if(!legal_request) begin
      done_q<=1; fault_q<=1; rdata_q<=0; state<=WAIT_DROP;
     end else begin
      owner<=FAST_BANK0?2'd0:bank[1:0]; bank_write<=write;
      bank_addr<=FAST_BANK0?(gfx_arm?{5'h10,addr[19:0]}:addr):physical;
      bank_words<=words; bank_wdata<=wdata; bank_mask<=mask;
      state<=BUSY;
     end
    end
    BUSY: if(selected_done) begin
     if(!fast_finish)begin
      done_q<=1; fault_q<=selected_fault; rdata_q<=selected_fault?64'b0:selected_data;
     end
     state<=WAIT_DROP;
    end
    WAIT_DROP: if(!req) state<=IDLE;
    default: state<=IDLE;
   endcase
  end
 end
endmodule

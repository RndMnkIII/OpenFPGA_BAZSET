// SPDX-License-Identifier: GPL-3.0-or-later
// Classic Wishbone to single-outstanding device transaction.
// Device must assert done once per request; abort drains before accepting another.
module deco32_bus_guarded #(parameter L0_AW=5,parameter L0_ENABLE=1,parameter RAM_LOOK=0,parameter RAM_L0_AW=5,parameter RAM_L0_ENABLE=0)(
 input wire clk,reset,quiesce,output wire bus_idle,output wire cpu_system_rdy,
 input wire [1:0] profile,
 input wire cyc,stb,we,
 input wire [31:0] addr,wdata,
 input wire [3:0] sel,
 output wire ack,
 output wire [31:0] rdata,
 output reg req,
 output reg [5:0] dev,
 output reg [23:0] offset,
 output reg write_req,
 output reg [31:0] data_req,
 output reg [3:0] mask_req,
 input wire done,input wire rom_fault,output wire rom_l0_hit,ram_l0_hit,output wire lookahead_ram,
 input wire [31:0] data_rsp,
 output reg unmapped,output wire rom_lookahead,output wire [20:0] rom_lookahead_addr,output wire [3:0] rom_lookahead_mask
);
 wire [5:0] decode_dev;
 wire [23:0] decode_offset;
 deco32_main_decode dec(.addr(addr),.profile(profile),.wr(we),.dev(decode_dev),.offset(decode_offset));
 reg [31:0] rdata_q;
 reg [1:0] state;
 reg aborted;
 localparam IDLE=0,ACTIVE=1,REPLY=2;
 reg [3:0] lane_mask;
 always @* begin
   case(decode_dev)
     3,8,9,10,11,12,13:lane_mask=4'b0011;
     4,26,33,34:lane_mask=4'b0001;
     default:lane_mask=4'b1111;
   endcase
 end
 // ROM and work RAM only: the device already registers done/data.
 // Consume that stable completion directly, without a redundant reply edge.
 wire early_ack=state==ACTIVE&&done&&!aborted&&cyc&&stb&&(dev==1||dev==2);
 wire [31:0] masked_data=data_rsp|{{8{!mask_req[3]}},{8{!mask_req[2]}},{8{!mask_req[1]}},{8{!mask_req[0]}}};
 wire l0_candidate=!reset&&!quiesce&&state==IDLE&&cyc&&stb&&!we&&decode_dev==1&&(|(sel&lane_mask))&&decode_offset[1:0]==0;
 wire [L0_AW-1:0] l0_index=decode_offset[L0_AW+1:2];
 wire [L0_AW-1:0] l0_fill_index=offset[L0_AW+1:2];
 wire l0_valid;
 wire l0_fill_valid=L0_ENABLE&&early_ack&&dev==1&&!write_req&&!rom_fault&&mask_req==4'hf;
 dg_q009_bus_valid #(.AW(L0_AW)) rom_valid(.clk(clk),.clear(reset||quiesce),
   .ra(l0_index),.valid(l0_valid),.we(l0_fill_valid),.wa(l0_fill_index),.value(1'b1));
 (* ramstyle="MLAB, no_rw_check" *) reg [18-L0_AW:0] l0_tag[0:(1<<L0_AW)-1];
 (* ramstyle="MLAB, no_rw_check" *) reg [31:0] l0_words[0:(1<<L0_AW)-1];
 wire l0_hit=L0_ENABLE&&l0_candidate&&l0_valid&&l0_tag[l0_index]==decode_offset[20:L0_AW+2];
 wire [31:0] l0_masked=l0_words[l0_index]|{{8{!(sel[3]&lane_mask[3])}},{8{!(sel[2]&lane_mask[2])}},{8{!(sel[1]&lane_mask[1])}},{8{!(sel[0]&lane_mask[0])}}};
 always @(posedge clk)begin
  if(!(reset||quiesce)&&l0_fill_valid)begin
   l0_tag[l0_fill_index]<=offset[20:L0_AW+2];l0_words[l0_fill_index]<=data_rsp;
  end
 end
 // Work RAM has a single writer. Invalidate before ANY write launch, even aborted/faulted writes.
 wire score_window=profile==0&&decode_dev==2&&decode_offset>=24'h01f384&&decode_offset<=24'h01f4c0;
 wire score_fill=profile==0&&offset>=24'h01f384&&offset<=24'h01f4c0;
 wire ram_l0_candidate=!score_window&&!reset&&!quiesce&&state==IDLE&&cyc&&stb&&!we&&decode_dev==2&&(|sel)&&decode_offset[1:0]==0&&decode_offset<24'h020000;
 wire [RAM_L0_AW-1:0] ram_l0_index=decode_offset[RAM_L0_AW+1:2];
 wire [RAM_L0_AW-1:0] ram_l0_fill=offset[RAM_L0_AW+1:2];
 wire ram_l0_valid;
 wire ram_invalidate=RAM_L0_ENABLE&&state==IDLE&&cyc&&stb&&we&&decode_dev==2;
 wire ram_fill_valid=RAM_L0_ENABLE&&early_ack&&dev==2&&!score_fill&&!rom_fault&&mask_req==4'hf&&offset<24'h020000;
 dg_q009_bus_valid #(.AW(RAM_L0_AW)) work_valid(.clk(clk),.clear(reset||quiesce),
   .ra(ram_l0_index),.valid(ram_l0_valid),.we(ram_invalidate||ram_fill_valid),
   .wa(ram_invalidate?ram_l0_index:ram_l0_fill),.value(!ram_invalidate));
 (* ramstyle="MLAB, no_rw_check" *) reg [14-RAM_L0_AW:0] ram_l0_tag[0:(1<<RAM_L0_AW)-1];
 (* ramstyle="MLAB, no_rw_check" *) reg [31:0] ram_l0_words[0:(1<<RAM_L0_AW)-1];
 assign ram_l0_hit=RAM_L0_ENABLE&&ram_l0_candidate&&ram_l0_valid&&ram_l0_tag[ram_l0_index]==decode_offset[16:RAM_L0_AW+2];
 wire [31:0] ram_l0_masked=ram_l0_words[ram_l0_index]|{{8{!sel[3]}},{8{!sel[2]}},{8{!sel[1]}},{8{!sel[0]}}};
 always @(posedge clk)begin
  if(!(reset||quiesce)&&!ram_invalidate&&ram_fill_valid)begin
   ram_l0_tag[ram_l0_fill]<=offset[16:RAM_L0_AW+2];ram_l0_words[ram_l0_fill]<=write_req?data_req:data_rsp;
  end
 end
 assign rom_l0_hit=l0_hit;
 assign ack=ram_l0_hit||l0_hit||early_ack||(state==REPLY&&cyc&&stb);
 assign rdata=ram_l0_hit?ram_l0_masked:l0_hit?l0_masked:early_ack?masked_data:rdata_q;
 assign bus_idle=quiesce&&state==IDLE&&!req;
 assign rom_lookahead=!score_window&&!ram_l0_hit&&!l0_hit&&!reset&&!quiesce&&state==IDLE&&cyc&&stb&&((!we&&decode_dev==1)||(RAM_LOOK&&decode_dev==2))&&(|(sel&lane_mask));
 assign lookahead_ram=rom_lookahead&&decode_dev==2;
 assign rom_lookahead_addr=decode_offset[20:0];
 assign rom_lookahead_mask=sel&lane_mask;
 assign cpu_system_rdy=!bus_idle;
 always @(posedge clk) begin
   if(reset) begin
     state<=IDLE; req<=0; dev<=0; offset<=0; write_req<=0;
     data_req<=0; mask_req<=0; rdata_q<=32'hffffffff;
     unmapped<=0; aborted<=0;
   end else begin
     unmapped<=0;
     case(state)
       IDLE: if(!quiesce && cyc && stb) begin
         dev<=decode_dev; offset<=decode_offset; write_req<=we;
         data_req<=wdata; mask_req<=sel & lane_mask; aborted<=0;
         if(ram_l0_hit||l0_hit)begin req<=0;state<=IDLE;rdata_q<=ram_l0_hit?ram_l0_masked:l0_masked;end
         else if(decode_dev==0 || !(|(sel & lane_mask))) begin
           rdata_q<=32'hffffffff; unmapped<=decode_dev==0; state<=REPLY;
         end else begin req<=1;state<=ACTIVE;end
       end
       ACTIVE: begin
         if(!cyc || !stb) aborted<=1;
         if(done) begin
           req<=0;
           // IRQ peripheral upper lanes read zero in all 688 native MAME full-word reads. Other devices retain prior policy.
           if(dev==4 && !write_req) rdata_q<={24'h000000,data_rsp[7:0]}; else rdata_q<=data_rsp | {{8{!mask_req[3]}},{8{!mask_req[2]}},{8{!mask_req[1]}},{8{!mask_req[0]}}};
           state<=(!cyc || !stb || aborted || early_ack)?IDLE:REPLY;
         end
       end
       REPLY:state<=IDLE;
       default:begin state<=IDLE;req<=0;end
     endcase
   end
 end
endmodule





// Q009: async validity lookup, independently addressed synchronous RMW.
// No extra lookup or reply latency. Clearing one flag per 16 lines makes
// quiesce/reset instantly invalidate all stale MLAB contents.
module dg_q009_bus_valid #(parameter integer AW=7)(
 input wire clk,clear,input wire [AW-1:0] ra,output wire valid,
 input wire we,input wire [AW-1:0] wa,input wire value);
 generate if(AW<=4||AW>9)begin:small_cache
  reg [(1<<AW)-1:0] bits=0;
  always @(posedge clk)if(clear)bits<=0;else if(we)bits[wa]<=value;
  assign valid=bits[ra];
 end else begin:grouped
  localparam GW=AW-4;
  reg [(1<<GW)-1:0] group_valid=0;
  wire [GW-1:0] rg=ra[AW-1:4],wg=wa[AW-1:4];
  wire [15:0] rrow,wrow;
  wire [15:0] old_row=group_valid[wg]?wrow:16'b0;
  wire [15:0] onehot=16'b1<<wa[3:0];
  wire [15:0] next_row=(old_row&~onehot)|({16{value}}&onehot);
  wire wr=we&&!clear;
  dg_q009_bus_valid_mlab rr(.clk(clk),.we(wr),.wa(5'(wg)),.ra(5'(rg)),.wd(next_row),.q(rrow));
  dg_q009_bus_valid_mlab ww(.clk(clk),.we(wr),.wa(5'(wg)),.ra(5'(wg)),.wd(next_row),.q(wrow));
  assign valid=group_valid[rg]&&rrow[ra[3:0]];
  always @(posedge clk)if(clear)group_valid<=0;else if(wr)group_valid[wg]<=1;
 end endgenerate
endmodule

module dg_q009_bus_valid_mlab(input wire clk,we,input wire [4:0] wa,ra,input wire [15:0] wd,output wire [15:0] q);
`ifdef SIMULATION
 reg [15:0] mem[0:31];
 always @(posedge clk)if(we)mem[wa]<=wd;
 assign q=mem[ra];
`else
 altdpram #(.width(16),.widthad(5),.numwords(32),
   .intended_device_family("Cyclone V"),.ram_block_type("MLAB"),
   .lpm_type("altdpram"),.use_eab("ON"),
   .indata_reg("INCLOCK"),.wraddress_reg("INCLOCK"),.wrcontrol_reg("INCLOCK"),
   .rdaddress_reg("UNREGISTERED"),.rdcontrol_reg("UNREGISTERED"),
   .outdata_reg("UNREGISTERED"),.read_during_write_mode_mixed_ports("DONT_CARE"),
   .width_byteena(1)) ram(
   .wren(we),.data(wd),.wraddress(wa),.inclock(clk),.inclocken(1'b1),
   .rden(1'b1),.rdaddress(ra),.wraddressstall(1'b0),.rdaddressstall(1'b0),
   .byteena(1'b1),.outclock(clk),.outclocken(1'b1),.aclr(1'b0),.sclr(1'b0),.q(q));
`endif
endmodule

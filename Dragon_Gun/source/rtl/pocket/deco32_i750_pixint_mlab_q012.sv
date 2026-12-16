// Intel 82750PB PIXINT functional interpolation/FIFO, pinned MAME source
// (BSD-3-Clause R. Belmont). Intermediate rounding not independently documented.
// Single command per clock; caller executes source read before destination write.
module deco32_i750_pixint_lean(
 input wire clk,reset,ctl_we,pixel_we,pixel_rd,read_effects,
 input wire [15:0] wdata,
 output wire [15:0] rdata,
 output reg [5:0] count,
 output reg previous
);
 reg [15:0] ctl,top,prev_top,prev_bottom;
 reg first_pending;
 reg [4:0] head;
 // Adjacent FIFO entries always occupy opposite parity banks, even at
 // the ring wrap. Decode one write address and one read address per bank.
 // Priming is a virtual zero prefix, so the two FIFO banks have one write each.
 reg [2:0] prime_left;

 wire [4:0] tail=head+count[4:0];
 wire [4:0] next_head=head+1'b1;
 wire [4:0] next_tail=tail+1'b1;
 wire two=ctl[11];
 wire [7:0] even_q,odd_q;
 wire [7:0] low=previous&&count!=0&&prime_left==0?(head[0]?odd_q:even_q):0;
 wire [7:0] high=previous&&two&&count>1&&prime_left<=1?(head[0]?even_q:odd_q):0;
 assign rdata={high,low};
 wire [1:0] pop_count=!previous||count==0?0:two&&count>1?2:1;
 wire cross_pair=|ctl[9:8]&&previous;
 wire [1:0] pushes=cross_pair?2:1;
 wire [6:0] count_next={1'b0,count}+pushes;
 wire full_count=count==6'd32;wire near_full=count==6'd31;
 wire [1:0] overflow={full_count&&cross_pair,(full_count&&!cross_pair)||(near_full&&cross_pair)};
 // Original weights are even, 2*h and 2*v. Factor exactly by four:
 // numerator/256 = [(a*(8-h)+b*h)*(8-v)+(c*(8-h)+d*h)*v]/64.
 // No intermediate rounding. Signed ranges: difference +/-255,
 // row 0..2040, vertical difference +/-2040, sum 0..16320.
 wire [2:0] h=ctl[3:1],v=ctl[7:5];
 function automatic [7:0] interp(input [7:0] a,b,c,d,input [2:0] hf,vf);
 reg signed [8:0] da,dc;
 reg signed [11:0] p0,p1,row0,row1,dr;
 reg signed [14:0] p2,sum;
 begin
  da=$signed({1'b0,b})-$signed({1'b0,a});
  dc=$signed({1'b0,d})-$signed({1'b0,c});
  p0=da*$signed({1'b0,hf});p1=dc*$signed({1'b0,hf});
  row0=$signed({1'b0,a,3'b0})+p0;
  row1=$signed({1'b0,c,3'b0})+p1;
  dr=row1-row0;p2=dr*$signed({1'b0,vf});
  sum=$signed({row0,3'b0})+p2;
  interp=sum[13:6];
 end endfunction
 wire [7:0] pix=interp(top[7:0],top[15:8],wdata[7:0],wdata[15:8],h,v);
 wire [7:0] bridge=interp(prev_top[15:8],top[7:0],prev_bottom[15:8],wdata[7:0],h,v);
 wire [3:0] primed=(wdata[14]?4'd2:4'd6)+wdata[13];
 wire push=!reset&&!ctl_we&&!(pixel_rd&&read_effects)&&pixel_we&&first_pending;
 wire even_we=push&&(!tail[0]||cross_pair);
 wire odd_we=push&&(tail[0]||cross_pair);
 wire [3:0] even_wa=tail[0]?next_tail[4:1]:tail[4:1];
 wire [3:0] even_ra=head[0]?next_head[4:1]:head[4:1];
 dg_q012_pixint_fifo_mlab even_bank(.clk(clk),.we(even_we),.wa(even_wa),.ra(even_ra),.wd(cross_pair&&!tail[0]?bridge:pix),.q(even_q));
 dg_q012_pixint_fifo_mlab odd_bank(.clk(clk),.we(odd_we),.wa(tail[4:1]),.ra(head[4:1]),.wd(cross_pair&&tail[0]?bridge:pix),.q(odd_q));
 always @(posedge clk)begin
 if(reset)begin prime_left<=0;ctl<=0;top<=0;prev_top<=0;prev_bottom<=0;first_pending<=0;head<=0;count<=0;previous<=0;end
 else if(ctl_we)begin
  ctl<=wdata;
  if(wdata[10]||ctl[10])begin
   head<=0;count<=0;first_pending<=0;previous<=0;
   prime_left<=0;
   if(|wdata[9:8])begin count<=primed;prime_left<=primed[2:0];end
  end
 end else if(pixel_rd&&read_effects)begin head<=head+pop_count;count<=count-pop_count;prime_left<=prime_left>pop_count?prime_left-pop_count:0;end
 else if(pixel_we)begin
  if(!first_pending)begin top<=wdata;first_pending<=1;end
  else begin
   prime_left<=prime_left>overflow?prime_left-overflow:0;
   count<=|overflow?6'd32:count_next[5:0];head<=head+overflow;
   prev_top<=top;prev_bottom<=wdata;previous<=1;first_pending<=0;
  end
 end
 end
endmodule


module dg_q012_pixint_fifo_mlab(input wire clk,we,input wire [3:0] wa,ra,input wire [7:0] wd,output wire [7:0] q);
 reg last_we;
 reg [3:0] last_wa;
 reg [7:0] last_wd;
 wire [7:0] ram_q;
 always @(posedge clk)begin
   last_we<=we;
   if(we)begin last_wa<=wa;last_wd<=wd;end
 end
 assign q=last_we&&last_wa==ra?last_wd:ram_q;
`ifdef SIMULATION
 reg [7:0] mem[0:15];
 always @(posedge clk)if(we)mem[wa]<=wd;
 assign ram_q=mem[ra];
`else
 altdpram #(.width(8),.widthad(5),.numwords(32),
   .intended_device_family("Cyclone V"),.ram_block_type("MLAB"),
   .lpm_type("altdpram"),.use_eab("ON"),
   .indata_reg("INCLOCK"),.wraddress_reg("INCLOCK"),.wrcontrol_reg("INCLOCK"),
   .rdaddress_reg("UNREGISTERED"),.rdcontrol_reg("UNREGISTERED"),
   .outdata_reg("UNREGISTERED"),.read_during_write_mode_mixed_ports("DONT_CARE"),
   .width_byteena(1)) ram(
   .wren(we),.data(wd),.wraddress({1'b0,wa}),.inclock(clk),.inclocken(1'b1),
   .rden(1'b1),.rdaddress({1'b0,ra}),.wraddressstall(1'b0),.rdaddressstall(1'b0),
   .byteena(1'b1),.outclock(clk),.outclocken(1'b1),.aclr(1'b0),.sclr(1'b0),.q(ram_q));
`endif
endmodule

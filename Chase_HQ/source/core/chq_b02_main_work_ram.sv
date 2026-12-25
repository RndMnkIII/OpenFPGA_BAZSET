module chq_b02_main_work_ram (
 input wire clk,
 input wire [14:0] addr,
 input wire we_hi,we_lo,
 input wire [7:0] d_hi,d_lo,
 output wire [15:0] dout
);
 (* ramstyle="no_rw_check" *) reg [7:0] a_hi[0:16383],a_lo[0:16383];
 (* ramstyle="no_rw_check" *) reg [7:0] b_hi[0:8191],b_lo[0:8191];
`ifdef CHQ_SIM_MEM_INIT
 initial begin
   for(integer i=0;i<16384;i++)begin a_hi[i]=0;a_lo[i]=0;end
   for(integer i=0;i<8192;i++)begin b_hi[i]=0;b_lo[i]=0;end
 end
`endif
 reg [15:0] a_q,b_q;
 reg sel_b,valid_q;
 wire a_sel=!addr[14];
 wire b_sel=addr[14]&&!addr[13];
 always @(posedge clk) begin
   sel_b<=addr[14]; valid_q<=a_sel||b_sel;
   if(a_sel&&we_hi) a_hi[addr[13:0]]<=d_hi;
   if(a_sel&&we_lo) a_lo[addr[13:0]]<=d_lo;
   if(b_sel&&we_hi) b_hi[addr[12:0]]<=d_hi;
   if(b_sel&&we_lo) b_lo[addr[12:0]]<=d_lo;
   a_q<={a_hi[addr[13:0]],a_lo[addr[13:0]]};
   b_q<={b_hi[addr[12:0]],b_lo[addr[12:0]]};
 end
 // Valid CPU/score access only. Unmapped original backing-array data is
 // deliberately unspecified, not a legal CPU/score address.
 assign dout=valid_q?(sel_b?b_q:a_q):16'hxxxx;
endmodule


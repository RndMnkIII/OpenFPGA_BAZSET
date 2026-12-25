// Isolated P006 compact local HuC hot program store.
// Same HOT page set as P005; 16 of 19 pages are encoded by rank.
// All original game ROM words are loaded externally and no game contents
// are initialized in RTL. Work RAM is unchanged at its seven-block minimum.
module dg_pocket_sound_huc_hot_p006 #(parameter HELD_FILL_FORWARD=0)(
 input wire clk,reset,flush, input wire host_clk,host_write,
 input wire [14:0] host_addr,input wire [15:0] host_word,
 input wire [15:0] cpu_addr,input wire cpu_rom_read,
 output wire cpu_wait_n,output wire[7:0] cpu_data,
 output wire bus_fault,idle,output wire mem_req,output wire[14:0] mem_addr,
 input wire mem_done,mem_fault,input wire[15:0] mem_data
);
 function automatic [4:0] rank(input [5:0] page);
   case(page)
   0:rank=0;1:rank=1;2:rank=2;3:rank=3;4:rank=4;
   5:rank=5;6:rank=6;7:rank=7;8:rank=8;9:rank=9;
   41:rank=10;42:rank=11;44:rank=12;45:rank=13;
   48:rank=14;49:rank=15;
   50:rank=16;52:rank=17;62:rank=18;
   default:rank=31;
   endcase
 endfunction
 wire [4:0] cpu_rank=rank(cpu_addr[15:10]),host_rank=rank(host_addr[14:9]);
 wire hot=cpu_rank<19;
 wire host_compact=host_write&&!host_rank[4];
 wire [12:0] caddr={cpu_rank[3:0],cpu_addr[9:1]},haddr={host_rank[3:0],host_addr[8:0]};
 wire [15:0] packed_q;
 dg_pocket_huc_hot_partition_p006 #(.DW(10),.BA(10)) b10(.clk(clk),.host_clk(host_clk),
  .host_write(host_compact),.ha(haddr),.hd(host_word[9:0]),.ca(caddr),.ce(!cpu_rank[4]),.q(packed_q[9:0]));
 dg_pocket_huc_hot_partition_p006 #(.DW(5),.BA(11)) b5(.clk(clk),.host_clk(host_clk),
  .host_write(host_compact),.ha(haddr),.hd(host_word[14:10]),.ca(caddr),.ce(!cpu_rank[4]),.q(packed_q[14:10]));
 dg_pocket_huc_hot_partition_p006 #(.DW(1),.BA(13)) b1(.clk(clk),.host_clk(host_clk),
  .host_write(host_compact),.ha(haddr),.hd(host_word[15]),.ca(caddr),.ce(!cpu_rank[4]),.q(packed_q[15]));
 wire [15:0] page_q[0:2];
 genvar p;
 generate for(p=0;p<3;p=p+1)begin:tail
  localparam [4:0] R=16+p;
  (* ramstyle="M10K" *) reg [15:0] words[0:511];
  reg [15:0] data_q;
  always @(posedge host_clk)if(host_write&&host_rank==R)words[host_addr[8:0]]<=host_word;
  always @(posedge clk)if(cpu_rank==R)data_q<=words[cpu_addr[9:1]];
  assign page_q[p]=data_q;
 end endgenerate
 reg [4:0] rank_q;
 reg lane_q;
 always @(posedge clk)begin rank_q<=cpu_rank;lane_q<=cpu_addr[0];end
 wire [15:0] local_word=!rank_q[4]?packed_q:rank_q==16?page_q[0]:rank_q==17?page_q[1]:rank_q==18?page_q[2]:16'd0;
 wire remote_wait;
 wire [7:0] remote_data;
 assign cpu_wait_n=hot||remote_wait;
 assign cpu_data=hot?(lane_q?local_word[15:8]:local_word[7:0]):remote_data;
 dg_pocket_sound_huc_fast_p005 #(.AW(10),.HELD_FILL_FORWARD(HELD_FILL_FORWARD)) remote_cache(
  .clk(clk),.reset(reset),.flush(flush),.cpu_addr(cpu_addr),.cpu_rom_read(cpu_rom_read&&!hot),
  .cpu_wait_n(remote_wait),.cpu_data(remote_data),.bus_fault(bus_fault),.idle(idle),
  .mem_req(mem_req),.mem_addr(mem_addr),.mem_done(mem_done),.mem_fault(mem_fault),.mem_data(mem_data));
endmodule

module dg_pocket_huc_hot_partition_p006 #(parameter integer DW=10,BA=10)(
 input wire clk,host_clk,host_write,input wire [12:0] ha,input wire [DW-1:0] hd,
 input wire [12:0] ca,input wire ce,output wire [DW-1:0] q);
 localparam integer NB=1<<(13-BA),BW=NB==1?1:$clog2(NB);
 wire [BW-1:0] hb=ha>>BA,cb=ca>>BA;
 reg [BW-1:0] bank_q;
 wire [DW-1:0] dq[0:NB-1];
 always @(posedge clk)if(ce)bank_q<=cb;
 genvar b;
 generate for(b=0;b<NB;b=b+1)begin:bank
  (* ramstyle="M10K" *) reg [DW-1:0] words[0:(1<<BA)-1];
  reg [DW-1:0] data_q;
  always @(posedge host_clk)if(host_write&&hb==b)words[ha[BA-1:0]]<=hd;
  always @(posedge clk)if(ce&&cb==b)data_q<=words[ca[BA-1:0]];
  assign dq[b]=data_q;
 end endgenerate
 assign q=dq[bank_q];
endmodule

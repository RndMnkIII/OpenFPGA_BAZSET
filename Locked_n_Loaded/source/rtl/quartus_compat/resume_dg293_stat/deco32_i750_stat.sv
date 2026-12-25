// Intel 82750PB statistical decoder, functional behavior from pinned

// BSD-3-Clause MAME i750.cpp (R. Belmont). Byte stream LSB-first, tail MSB-first.

// One outstanding byte request, cache one byte. No concurrent source writes

// while a symbol is being decoded. Global reset initializes diagnostic state.

module deco32_i750_stat #(parameter bit ROM_BYTE_REUSE=0)(

 input wire clk,reset,ctl_we,table_we,hi_we,lo_we,request,stop_read,

 input wire [15:0] wdata,

 output wire busy,

 output reg done,fault,

 output reg [15:0] value,

 output wire mem_req,

 output wire [31:0] mem_addr,

 input wire mem_valid,mem_fault,input wire [7:0] mem_data,

 output reg [34:0] bit_position,

 output reg [2:0] table_index,

 output reg buffer_valid

);

 localparam IDLE=0,UNARY=1,TAIL=2;

 reg [1:0] state;

 reg [15:0] ctl,stat_hi,buffer;

 reg [7:0] tablemem[0:7];

 reg [15:0] count;

 reg [15:0] base;

 
 reg [2:0] tail_left;

 reg prefetch,need_prefetch;

 reg cache_valid;

 reg [7:0] cached_byte;

 wire cached=cache_valid;
 wire immutable_byte=(mem_addr[31:24]==8'b0)&&(|mem_addr[23:22]);

 assign busy=state!=IDLE;

 assign mem_req=busy&&!cached;

 assign mem_addr=bit_position[34:3];

 wire b=cached_byte[bit_position[2:0]];

 wire [2:0] table_ra=state==IDLE?table_index:(count<7?count[2:0]:3'd7);
 wire [7:0] entry=tablemem[table_ra];

 wire [6:0] n=ctl[7]?{2'b0,ctl[12:8]}:entry[6:0];

 wire [6:0] step=n?n:7'd1;

 wire same=b==!ctl[15];

 wire terminal_bit=!same||(ctl[6]&&entry[7]);

 wire [6:0] delta=state==UNARY?(same?step:7'd0):{count[5:0],b};
 wire [15:0] base_sum=base+{9'b0,delta};

 function automatic [2:0] log2floor(input [6:0] x);

  begin if(x[6])log2floor=6;else if(x[5])log2floor=5;else if(x[4])log2floor=4;else if(x[3])log2floor=3;else if(x[2])log2floor=2;else if(x[1])log2floor=1;else log2floor=0;end

 endfunction

 task automatic finish_symbol(input [15:0] symbol);

 begin

  if(prefetch)begin buffer<=symbol;buffer_valid<=1;done<=1;state<=IDLE;end

  else begin

   value<=symbol;

   if(need_prefetch)begin prefetch<=1;count<=0;base<=0;tail_left<=0;state<=UNARY;end

   else begin buffer_valid<=0;done<=1;state<=IDLE;end

  end

 end endtask

 always @(posedge clk)begin

  done<=0;fault<=0;

  if(reset)begin state<=IDLE;ctl<=0;stat_hi<=0;buffer<=0;bit_position<=0;table_index<=0;buffer_valid<=0;value<=0;count<=0;base<=0;tail_left<=0;prefetch<=0;need_prefetch<=0;cache_valid<=0;cached_byte<=0;for(integer i=0;i<8;i=i+1)tablemem[i]<=0;end

  else if(state==IDLE)begin

   if(ctl_we)begin ctl<=wdata;if(wdata[5:4]!=0)table_index<=wdata[2:0];end

   if(table_we)begin tablemem[table_index]<=wdata[7:0];table_index<=table_index+1'b1;end

   if(hi_we)stat_hi<=wdata;

   if(lo_we)begin bit_position<={stat_hi,wdata[15:2],5'b0};buffer_valid<=0;cache_valid<=0;end

   if(request)begin

    if(!ROM_BYTE_REUSE||!immutable_byte)cache_valid<=0;

    if(ctl[5])begin value<={8'b0,entry};table_index<=table_index+1'b1;done<=1;end

    else if(ctl[4])begin value<=16'hffff;done<=1;end

    else if(buffer_valid&&stop_read)begin value<=buffer;buffer_valid<=0;done<=1;end

    else begin

     prefetch<=buffer_valid;need_prefetch<=!stop_read;count<=0;base<=0;tail_left<=0;state<=UNARY;

     if(buffer_valid)value<=buffer;

     buffer_valid<=0;

    end

   end

  end else if(!cached)begin

   if(mem_valid)begin

    if(mem_fault)begin state<=IDLE;done<=1;fault<=1;buffer_valid<=0;cache_valid<=0;end

    else begin cache_valid<=1;cached_byte<=mem_data;end

   end

  end else begin

   bit_position<=bit_position+1'b1;

   if(bit_position[2:0]==3'd7)cache_valid<=0;

   if(state==UNARY)begin

    if(terminal_bit)begin

     base<=base_sum;count<=0;tail_left<=log2floor(n);

     if(log2floor(n)==0)finish_symbol(base_sum);else state<=TAIL;

    end else if(count==16'hffff)finish_symbol(16'hffff);

    else begin count<=count+1'b1;base<=base_sum;end

   end else begin

    count<={9'b0,count[5:0],b};tail_left<=tail_left-1'b1;

    if(tail_left==1)finish_symbol(base_sum);

   end

  end

 end

endmodule




// ARM ROM/work RAM read cache. 1024 x 32-bit data, separate ROM/RAM tags.

// Writes are write-through and invalidate a matching entry before issuing.

// No peripheral accesses enter this cache. Only ARM may write work RAM;

// any debugger/loader DMA must quiesce and flush first. No dirty data.

// Requests held to done. Flush drains an accepted request, then invalidates.

module deco32_arm_cache(

 input wire clk,reset,req,ram,write,input wire [20:0] addr,

 input wire [31:0] wdata,input wire [3:0] mask,

 output wire done,output reg fault,output wire [31:0] data,

 output wire mem_req,mem_ram,mem_write,output wire [20:0] mem_addr,

 output wire [31:0] mem_wdata,output wire [3:0] mem_mask,

 input wire mem_done,mem_fault,input wire [31:0] mem_data,

 input wire flush_req,output reg flush_done,output wire idle,

 output reg hit_event,miss_event

);

 localparam IDLE=0,LOOK=1,WAIT=2,RESP=3,FLUSH=4;
 reg done_q;reg [31:0] data_out_q;

 reg [2:0] state;

 // Group-valid reset clears the entire cache in one edge. A group

 // is initialized on its first fill; stale RAM masks are never exposed.

 reg [31:0] group_valid;

 (* ramstyle="MLAB" *) reg [31:0] valid_masks[0:31];

 reg [31:0] mask_read;

 reg group_read_valid;

 wire [31:0] effective_mask=group_read_valid?mask_read:32'b0;

 wire [31:0] bit_mask=32'b1<<index_q[4:0];

 wire valid_q=effective_mask[index_q[4:0]];

 reg [9:0] tags[0:1023],tag_q;

 reg [31:0] words[0:1023],data_q;

 reg [9:0] index_q;reg ram_q,write_q;

 reg [20:0] addr_q;reg [31:0] wdata_q;reg [3:0] mask_q;

 reg flush_pending;

 wire [9:0] hash_input={addr[20:12],ram};
 wire [9:0] index=addr[11:2]^{hash_input[0],hash_input[4],hash_input[5],hash_input[9],hash_input[2],hash_input[6],hash_input[8],hash_input[7],hash_input[3],hash_input[1]};

 wire [9:0] tag={ram,addr[20:12]};

 wire match=valid_q&&tag_q=={ram_q,addr_q[20:12]};

 wire fast_hit=!reset&&state==LOOK&&!write_q&&match;
 assign done=done_q||fast_hit;
 assign data=fast_hit?data_q:data_out_q;
 wire invalid=|addr[1:0]||(ram&&addr>=21'h20000)||(!ram&&write);

 assign mem_req=state==WAIT;assign mem_ram=ram_q;assign mem_write=write_q;

 assign mem_addr=addr_q;assign mem_wdata=wdata_q;assign mem_mask=mask_q;

 assign idle=state==IDLE&&!flush_req&&!flush_pending;

 // Explicit simple dual-port memory inference, separate from reset/FSM.

 wire cache_rd=!reset&&state==IDLE&&req&&!invalid&&!flush_req&&!flush_pending;

 // Work RAM has one runtime writer. Always write through. Retain an
 // acknowledged full-word write, or merge enabled lanes of a matching
 // cached word. Never allocate a partial-write miss or a failed write.
 wire cache_wr=!reset&&state==WAIT&&mem_done&&!mem_fault&&(!write_q||mask_q==4'hf||match);
 wire [31:0] byte_mask={{8{mask_q[3]}},{8{mask_q[2]}},{8{mask_q[1]}},{8{mask_q[0]}}};
 wire [31:0] cache_data=write_q?((data_q&~byte_mask)|(wdata_q&byte_mask)):mem_data;

 always @(posedge clk)begin

 if(cache_wr)begin tags[index_q]<={ram_q,addr_q[20:12]};words[index_q]<=cache_data;end

 if(cache_rd)begin tag_q<=tags[index];data_q<=words[index];mask_read<=valid_masks[index[9:5]];end

 if(cache_wr)valid_masks[index_q[9:5]]<=effective_mask|bit_mask;

 else if(!reset&&state==WAIT&&mem_done&&mem_fault&&write_q&&match)valid_masks[index_q[9:5]]<=effective_mask&~bit_mask;

 end

 always @(posedge clk)begin

  done_q<=0;fault<=0;flush_done<=0;hit_event<=0;miss_event<=0;

  if(reset)begin state<=IDLE;group_valid<=0;flush_pending<=0;data_out_q<=0;ram_q<=0;write_q<=0;addr_q<=0;wdata_q<=0;mask_q<=0;index_q<=0;group_read_valid<=0;end

  else begin

   if(flush_req&&state!=FLUSH)flush_pending<=1;

   case(state)

   IDLE:if(flush_req||flush_pending)begin group_valid<=0;flush_pending<=0;flush_done<=1;state<=FLUSH;end

    else if(req)begin

     if(invalid)begin done_q<=1;fault<=1;data_out_q<=0;state<=RESP;end

     else begin

      ram_q<=ram;write_q<=write;addr_q<=addr;wdata_q<=wdata;mask_q<=mask;index_q<=index;

      group_read_valid<=group_valid[index[9:5]];state<=LOOK;

     end

    end

   LOOK:if(!write_q&&match)begin data_out_q<=data_q;hit_event<=1;state<=RESP;end

    else begin miss_event<=1;state<=WAIT;end

   WAIT:if(mem_done)begin

    if(cache_wr)begin group_valid[index_q[9:5]]<=1;end

    data_out_q<=mem_fault?32'b0:mem_data;fault<=mem_fault;done_q<=1;state<=RESP;

   end

   RESP:state<=IDLE;

   FLUSH:if(!flush_req)state<=IDLE;

   default:state<=IDLE;

   endcase

  end

 end

endmodule


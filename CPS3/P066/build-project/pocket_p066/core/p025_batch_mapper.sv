// P025 multi-title durable writer prototype. Header must qualify before payload.
module p025_batch_mapper(
 input logic clk,rst,req,
 input logic [31:0] addr,
 input logic [127:0] line_data,
 input logic [2:0] count,
 input logic [31:0] session_expected_bytes,
 output logic header_ready,
 output logic [2:0] title_id,
 output logic [1:0] profile,
 output logic [31:0] profile_size,profile_crc,
 output logic retire,header_bad,header_we,
 output logic [23:0] header_addr,
 output logic [7:0] header_data,
 output logic asset_wr,
 output logic [1:0] asset_bank,
 output logic [25:0] asset_addr,
 output logic [127:0] asset_data,
 input logic asset_done,
 output logic stream_retire,
 output logic [31:0] stream_addr,stream_data
);
 typedef enum logic [2:0] {IDLE,HDR,WR,RETIRE_WORDS,WAIT_DROP,FAULT} state_t;
 state_t state;
 logic [31:0] addr_l;
 logic [127:0] data_l;
 logic [1:0] index,spacer;
 logic local_bad,profile_fault,profile_accept;
 logic valid;
 logic [1:0] bank;
 logic [25:0] phys;
 function automatic logic [31:0] rev(input logic [31:0] d);
   return {d[7:0],d[15:8],d[23:16],d[31:24]};
 endfunction
 always_comb begin
   asset_wr=state==WR&&valid&&header_ready&&!header_bad;
   asset_bank=bank;asset_addr=phys;
   for(int i=0;i<4;i++)asset_data[i*32+:32]=rev(data_l[i*32+:32]);
   header_we=state==HDR;
   header_addr=24'(addr_l)+{22'b0,index};
   header_data=data_l[(3-int'(index))*8+:8];
 end
 assign header_bad=local_bad||profile_fault;
 p025_rom_profile select_profile(.clk,.rst,
  .begin_valid(state==IDLE&&req&&addr==0&&count==1),
  .begin_size({16'b0,session_expected_bytes}),
  .word_valid(state==HDR&&index==0),.word_index(addr_l[4:2]),.word_data(data_l[31:0]),
  .accept_size(profile_accept),.header_ready,.fault(profile_fault),.title_id,.profile,
  .expected_size(profile_size),.expected_crc(profile_crc));
 p025_stream_map map(.profile,.offset(addr_l-32),.valid,.bank,.paddr(phys));
 always_ff @(posedge clk or posedge rst)begin
   if(rst)begin state<=IDLE;retire<=0;local_bad<=0;addr_l<=0;data_l<=0;
      index<=0;spacer<=0;stream_retire<=0;stream_addr<=0;stream_data<=0;end
   else begin
     retire<=0;stream_retire<=0;
     // A launched write must be allowed to complete even if a later stream
     // error occurs. Parent holds request through retire, then qualified idle.
     if((asset_done&&state!=WR)||(profile_fault&&state!=WR))begin state<=FAULT;local_bad<=1;end
     else case(state)
       IDLE:if(req)begin
         addr_l<=addr;data_l<=line_data;index<=0;spacer<=0;
         if(addr[1:0]!=0||addr>=session_expected_bytes||
            (addr<32&&count!=1)||(addr>=32&&(count!=4||addr[3:0]!=0))) begin state<=FAULT;local_bad<=1;end
         else if(addr<32)begin
           state<=HDR;
         end else if(header_ready&&profile_size==session_expected_bytes)state<=WR;
         else begin state<=FAULT;local_bad<=1;end
       end
       HDR:if(index==3)begin
         stream_addr<=addr_l;stream_data<=data_l[31:0];stream_retire<=1;retire<=1;
         state<=WAIT_DROP;
       end else index<=index+1'b1;
       WR:if(!valid||phys[3:0]!=0||!header_ready)begin local_bad<=1;state<=FAULT;end
          else if(asset_done)begin state<=RETIRE_WORDS;index<=0;spacer<=0;end
       RETIRE_WORDS:if(spacer==0)begin
         // P006 byte-serial CRC accepts one retired word per four clocks.
         stream_addr<=addr_l+{28'b0,index,2'b0};stream_data<=data_l[index*32+:32];
         stream_retire<=1;spacer<=3;
         if(index==3)begin retire<=1;state<=WAIT_DROP;end
         else index<=index+1'b1;
       end else spacer<=spacer-1'b1;
       WAIT_DROP:if(!req)state<=IDLE;
       FAULT:state<=FAULT;
       default:state<=FAULT;
     endcase
   end
 end
endmodule

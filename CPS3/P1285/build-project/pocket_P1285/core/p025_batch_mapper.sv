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
 output logic [31:0] stream_addr,stream_data,
 // Separate accounting, no claim that deferred tail bytes physically retired.
 output logic [31:0] resident_payload_bytes,sd_payload_bytes,
 output wire sd_boot_begin,sd_boot_word_valid,
 output wire [31:0] sd_boot_word_addr,sd_boot_word_le
);
 typedef enum logic [2:0] {IDLE,HDR,WR,RETIRE_WORDS,WAIT_DROP,FAULT,MAP_OFFSET,MAP_EVAL} state_t;
 state_t state;
 logic [31:0] addr_l;
 logic [127:0] data_l;
 logic [1:0] index,spacer;
 logic local_bad,profile_fault,profile_accept;
 logic valid,on_sd;
 logic [1:0] bank;
 logic [25:0] phys;
 (* preserve *) logic [31:0] map_offset;
 (* preserve *) logic mapped_valid,mapped_sd;
 (* preserve *) logic [1:0] mapped_bank;
 (* preserve *) logic [25:0] mapped_phys;
 function automatic logic [31:0] rev(input logic [31:0] d);
   return {d[7:0],d[15:8],d[23:16],d[31:24]};
 endfunction
 always_comb begin
   asset_wr=state==WR&&mapped_valid&&!mapped_sd&&header_ready&&!header_bad;
   asset_bank=mapped_bank;asset_addr=mapped_phys;
   for(int i=0;i<4;i++)asset_data[i*32+:32]=rev(data_l[i*32+:32]);
   header_we=state==HDR;
   header_addr=24'(addr_l)+{22'b0,index};
   header_data=data_l[(3-int'(index))*8+:8];
 end
 assign header_bad=local_bad||profile_fault;
 assign sd_boot_begin=stream_retire&&stream_addr==0;
 assign sd_boot_word_valid=stream_retire&&mapped_sd;
 assign sd_boot_word_addr=stream_addr;
 assign sd_boot_word_le=rev(stream_data);
 p025_rom_profile select_profile(.clk,.rst,
  .begin_valid(state==IDLE&&req&&addr==0&&count==1),
  .begin_size({16'b0,session_expected_bytes}),
  .word_valid(state==HDR&&index==0),.word_index(addr_l[4:2]),.word_data(data_l[31:0]),
  .accept_size(profile_accept),.header_ready,.fault(profile_fault),.title_id,.profile,
  .expected_size(profile_size),.expected_crc(profile_crc));
 p517_stream_map map(.profile,.p2_si(title_id==3||title_id==1),.hot_layout(profile_size==32'd50855968 || profile_size==32'd48758816 || profile_size==32'd57147424 || profile_size==32'd69730336 || profile_size==32'd73924640 || profile_size==32'd85458976),.offset(map_offset),.valid,.on_sd,.bank,.paddr(phys),.sd_file_offset());
 always_ff @(posedge clk or posedge rst)begin
   if(rst)begin state<=IDLE;retire<=0;local_bad<=0;addr_l<=0;data_l<=0;
      index<=0;spacer<=0;stream_retire<=0;stream_addr<=0;stream_data<=0;resident_payload_bytes<=0;sd_payload_bytes<=0;map_offset<=0;mapped_valid<=0;mapped_sd<=0;mapped_bank<=0;mapped_phys<=0;end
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
           if(addr==0)begin resident_payload_bytes<=0;sd_payload_bytes<=0;map_offset<=0;mapped_valid<=0;mapped_sd<=0;mapped_bank<=0;mapped_phys<=0;end
           state<=HDR;
         end else if(header_ready&&profile_size==session_expected_bytes&&
             (profile!=3||profile_size==32'd84410400))state<=MAP_OFFSET;
         else begin state<=FAULT;local_bad<=1;end
       end
       HDR:if(index==3)begin
         stream_addr<=addr_l;stream_data<=data_l[31:0];stream_retire<=1;retire<=1;
         state<=WAIT_DROP;
       end else index<=index+1'b1;
       MAP_OFFSET:begin map_offset<=addr_l-32;state<=MAP_EVAL;end
       MAP_EVAL:begin mapped_valid<=valid;mapped_sd<=on_sd;mapped_bank<=bank;mapped_phys<=phys;state<=WR;end
       WR:if(!mapped_valid||mapped_phys[3:0]!=0||!header_ready||(mapped_sd&&asset_done))begin local_bad<=1;state<=FAULT;end
          else if(mapped_sd||asset_done)begin state<=RETIRE_WORDS;index<=0;spacer<=0;end
       RETIRE_WORDS:if(spacer==0)begin
         // P006 byte-serial CRC accepts one retired word per four clocks.
         stream_addr<=addr_l+{28'b0,index,2'b0};stream_data<=data_l[index*32+:32];
         stream_retire<=1;spacer<=3;
         if(mapped_sd)sd_payload_bytes<=sd_payload_bytes+32'd4;
         else resident_payload_bytes<=resident_payload_bytes+32'd4;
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

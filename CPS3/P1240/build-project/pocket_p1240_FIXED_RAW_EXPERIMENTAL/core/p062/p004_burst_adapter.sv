// Isolated native 8/32-halfword cache burst to normalized 16-byte backend.
// Length sideband must be supplied by an explicit qualified native mux adapter.
// Backend done means retired; reset requires backend quiescence/abort.
module p004_burst_adapter #(parameter bit ENABLE_SHORT_STREAM=0) (
 input logic clk,rst,
 input logic rd,wr,long_line,pair_line,
 input logic pair_physical,
 // Default-off experimental stream admission. Only asserted for an admitted
 // owner0 32B read on physical SDR bank0; all legacy paths remain unchanged.
 input logic stream_admit,
 input logic stream_valid,stream_retired,stream_fault,
 input logic [15:0] stream_data,
 output logic stream_mode,stream_take,
 input logic [26:0] addr,
 input logic [15:0] din,
 output logic [15:0] dout,
 output logic ack,dok,rdy,error,
 output logic req,req_wr,
 output logic [26:0] req_addr,
 output logic [127:0] req_din,
 input logic done,
 input logic [127:0] req_dout, req_dout_hi,
 output wire legacy_ack,legacy_dok,legacy_rdy
);
 typedef enum logic[3:0]{IDLE,R_REQ,R_DROP,R_ACK,R_GAP,R_STREAM,W_ACK,W_CAPTURE,W_REQ,W_DROP,W_DONE,FAULT,
 R_S_WAIT,R_S_ACK,R_S_GAP,R_S_STREAM} st_t;
 st_t st;
 logic [127:0] write_data;
 logic [3:0] read_valid;
 wire [15:0] read_words[0:7];
 // P1212: legal accepted requests are 16-byte aligned. Preserve the 23-bit block register, not its known-zero byte nibble.
 logic [22:0] base_block,req_block;
 assign req_addr={req_block,4'd0};
 logic [1:0] chunk,last_chunk;
 // Both last fields are always set from the same admitted length, and last_beat is only observed in active states.
 logic [4:0] beat;
 wire [4:0] last_beat={last_chunk,3'b111};
 logic [1:0] gap;
 logic stream_done_seen,stream_failed;
 // P793 A25: legacy handshakes depend only on registered bridge state/beat.
 assign legacy_ack=(st==R_ACK || st==W_ACK);
 assign legacy_dok=(st==R_STREAM);
 assign legacy_rdy=(st==W_DONE || (st==R_STREAM && beat==last_beat));
 wire stream_active=(st==R_S_WAIT||st==R_S_ACK||st==R_S_GAP||st==R_S_STREAM);
 wire stream_bad=stream_failed||stream_fault;
 wire physical_retired=stream_done_seen||done;
 always_comb begin
   req=(st==R_REQ || st==W_REQ || (stream_active&&!stream_done_seen));
   stream_mode=(st==R_REQ&&stream_admit)||stream_active;
   stream_take=(st==R_S_STREAM&&!stream_bad&&stream_valid&&
                (beat!=last_beat||(physical_retired&&stream_retired)));
   req_wr=(st==W_REQ);
   req_din=write_data; // Only sampled with req_wr.
   ack=legacy_ack || (st==R_S_ACK&&!stream_bad);
   dok=legacy_dok||stream_take;
   rdy=legacy_rdy || (stream_take&&beat==last_beat);
   dout=stream_active?stream_data:(read_valid[beat[4:3]] ? read_words[beat[3:1]] : 16'd0);
 end
 // Separate write assembly from the read stream. Each of eight M10Ks
 // accepts two 32-bit rows and returns one 16-bit word synchronously.
 // The original two-cycle R_GAP fully covers first-word prefetch.
 wire rx_line=!rst && st==R_REQ && done && !stream_admit;
 // Only two bits of the lookahead increment drive the asymmetric RAM.
 wire ram_advance=(st==R_STREAM && beat!=last_beat);
 wire [1:0] ram_rd_addr={beat[4]^(ram_advance && (&beat[3:0])),beat[0]^ram_advance};
 wire [127:0] odd_line=pair_physical?req_dout_hi:req_dout;
 always_ff @(posedge clk)begin
   if(rst)read_valid<=0;
   else if(rx_line)begin
     read_valid[chunk]<=1;
     if(pair_physical)read_valid[{chunk[1],1'b1}]<=1;
   end
 end
 // Optionally reduce eight 64-bit M10Ks to six 80-bit plus a 32-bit tail.
 // Wide banks regroup output by parity; the shared tail has independent byte
 // write enables (one 8-bit byte per physical bank).
 genvar b;
 genvar g;
 generate if (1) begin:pack7
   wire [15:0] tail_w,tail_q;
   wire [1:0] tail_we;
   logic tail_parity;
   always_ff @(posedge clk)tail_parity<=ram_rd_addr[0];
   for(b=0;b<2;b=b+1)begin:bank
      wire [127:0] wline=b==0?req_dout:odd_line;
      wire [63:0] ev,od,selected;
      wire we=rx_line && (b==0 ? !chunk[0]:(chunk[0]||pair_physical));
      assign tail_we[b]=we;
      for(g=0;g<4;g=g+1)begin:reorder
         assign ev[g*16+:16]=wline[g*32+:16];
         assign od[g*16+:16]=wline[g*32+16+:16];
         assign read_words[b*4+g]=selected[g*16+:16];
      end
      for(g=0;g<3;g=g+1)begin:wide
         wire [39:0] data_w={od[g*20+:20],ev[g*20+:20]};
         wire [39:0] row_q;
         // Symmetric RAM addresses the same row on the same edge.
         // Existing registered tail_parity supplies the matching half select.
         assign selected[g*20+:20]=tail_parity ? row_q[39:20] : row_q[19:0];
         `ifdef ALTERA_RESERVED_QIS
         altsyncram #(
           .operation_mode("DUAL_PORT"),.intended_device_family("Cyclone V"),
           .lpm_type("altsyncram"),.ram_block_type("M10K"),
           .width_a(40),.widthad_a(1),.numwords_a(2),
           .width_b(40),.widthad_b(1),.numwords_b(2),
           .width_byteena_a(1),.width_byteena_b(1),
           .address_reg_b("CLOCK0"),.outdata_reg_b("UNREGISTERED"),
           .clock_enable_input_a("BYPASS"),.clock_enable_input_b("BYPASS"),
           .clock_enable_output_b("BYPASS"),.power_up_uninitialized("FALSE"),
           .read_during_write_mode_mixed_ports("DONT_CARE")
         ) storage(
           .clock0(clk),.address_a(chunk[1]),.address_b(ram_rd_addr[1]),
           .data_a(data_w),.data_b(40'd0),.rden_a(1'b0),.wren_a(we),
           .wren_b(1'b0),.rden_b(1'b1),.byteena_a(1'b1),.byteena_b(1'b1),
           .q_b(row_q),.aclr0(1'b0),.aclr1(1'b0),
           .addressstall_a(1'b0),.addressstall_b(1'b0),
           .clocken0(1'b1),.clocken1(1'b1),.clocken2(1'b1),.clocken3(1'b1)
         );
         `else
         logic [39:0] mem[0:1];
         logic [39:0] q;
         always_ff @(posedge clk) begin
           if(we)mem[chunk[1]]<=data_w;
           q<=mem[ram_rd_addr[1]];
         end
         assign row_q=q;
         `endif
      end
      assign tail_w[b*8+:8]={od[63:60],ev[63:60]};
      assign selected[63:60]=tail_parity? tail_q[b*8+4+:4]:tail_q[b*8+:4];
   end
   `ifdef ALTERA_RESERVED_QIS
   altsyncram #(
      .operation_mode("DUAL_PORT"),.intended_device_family("Cyclone V"),
      .lpm_type("altsyncram"),.ram_block_type("M10K"),
      .width_a(16),.widthad_a(1),.numwords_a(2),
      .width_b(16),.widthad_b(1),.numwords_b(2),
      .width_byteena_a(2),.width_byteena_b(1),.byte_size(8),
      .address_reg_b("CLOCK0"),.outdata_reg_b("UNREGISTERED"),
      .clock_enable_input_a("BYPASS"),.clock_enable_input_b("BYPASS"),
      .clock_enable_output_b("BYPASS"),.power_up_uninitialized("FALSE"),
      .read_during_write_mode_mixed_ports("DONT_CARE")
   ) tail_storage(
      .clock0(clk),.address_a(chunk[1]),.address_b(ram_rd_addr[1]),
      .data_a(tail_w),.data_b(16'd0),.rden_a(1'b0),.wren_a(|tail_we),
      .wren_b(1'b0),.rden_b(1'b1),.byteena_a(tail_we),.byteena_b(1'b1),
      .q_b(tail_q),.aclr0(1'b0),.aclr1(1'b0),
      .addressstall_a(1'b0),.addressstall_b(1'b0),
      .clocken0(1'b1),.clocken1(1'b1),.clocken2(1'b1),.clocken3(1'b1)
   );
   `else
   logic [15:0] tail_mem[0:1],tail_q_reg;
   always_ff @(posedge clk)begin
      if(tail_we[0])tail_mem[chunk[1]][7:0]<=tail_w[7:0];
      if(tail_we[1])tail_mem[chunk[1]][15:8]<=tail_w[15:8];
      tail_q_reg<=tail_mem[ram_rd_addr[1]];
   end
   assign tail_q=tail_q_reg;
   `endif
 end endgenerate
 genvar lane;
 generate for(lane=0;lane<8;lane=lane+1)begin:tx_lane
   localparam logic[2:0] WORD=lane;
   always_ff @(posedge clk)begin
     if(rst)write_data[16*lane+:16]<=0;
     else if((st==W_ACK && WORD==0)||(st==W_CAPTURE && beat[2:0]==WORD))
       write_data[16*lane+:16]<=din;
   end
 end endgenerate
 always_ff @(posedge clk) begin
   if(rst)begin
     st<=IDLE;base_block<=0;req_block<=0;chunk<=0;last_chunk<=0;beat<=0;gap<=0;error<=0;stream_done_seen<=0;stream_failed<=0;
   end else begin
     if(stream_active&&done)stream_done_seen<=1;
      if(stream_active&&stream_fault)begin stream_failed<=1;error<=1;end
      case(st)
        IDLE: if(rd||wr)begin
         if((rd&&wr)||addr[3:0]!=0||(long_line&&(wr||addr[5:0]!=0))||(pair_line&&(wr||addr[4:0]!=0)))begin error<=1;st<=FAULT;end
         else begin base_block<=addr[26:4];req_block<=addr[26:4];chunk<=0;last_chunk<=long_line?3:pair_line?1:0;beat<=0;st<=rd?R_REQ:W_ACK;end
       end
       R_REQ:
          if(stream_admit)begin
            // Request is already issued by R_REQ. Keep its immutable fields
            // while raw beat FIFO feeds the cache, through qualified done.
            stream_done_seen<=done;stream_failed<=stream_fault;
            if(stream_fault)error<=1;
            if(!((last_beat==5'd15&&pair_physical)||(ENABLE_SHORT_STREAM&&last_beat==5'd7&&!pair_physical))||chunk!=0||done)begin
              stream_failed<=1;error<=1;
            end
            st<=R_S_WAIT;
          end else if(done)begin if(pair_physical)begin chunk<=chunk+1'b1;req_block<=base_block+{21'b0,(chunk+2'd1)};end st<=R_DROP;end
        R_S_WAIT:
          if(stream_bad)begin if(physical_retired)st<=FAULT;end
          else if(stream_valid)st<=R_S_ACK;
        R_S_ACK:
          if(stream_bad)begin if(physical_retired)st<=FAULT;end
          else begin gap<=2;beat<=0;st<=R_S_GAP;end
        R_S_GAP:
          if(stream_bad)begin if(physical_retired)st<=FAULT;end
          else if(gap==1)st<=R_S_STREAM;else gap<=gap-1'b1;
        R_S_STREAM:
          if(stream_bad)begin if(physical_retired)st<=FAULT;end
          else if(stream_take)begin
            if(beat==last_beat)st<=IDLE;else beat<=beat+1'b1;
          end
       R_DROP: if(!done)begin
         if(chunk==last_chunk)st<=R_ACK;
         else begin chunk<=chunk+1'b1;req_block<=base_block+{21'b0,(chunk+2'd1)};st<=R_REQ;end
       end
       R_ACK: begin gap<=2;st<=R_GAP;beat<=0;end
       R_GAP: if(gap==1)st<=R_STREAM;else gap<=gap-1'b1;
       R_STREAM: if(beat==last_beat)st<=IDLE;else beat<=beat+1'b1;
       W_ACK: begin beat<=1;st<=W_CAPTURE;end
       W_CAPTURE: begin
         if(beat==last_beat)begin chunk<=0;req_block<=base_block;st<=W_REQ;end
         else beat<=beat+1'b1;
       end
       W_REQ: if(done)st<=W_DROP;
       W_DROP: if(!done)begin
         st<=W_DONE; // Long writes are rejected in IDLE.
       end
       W_DONE: st<=IDLE;
       FAULT: st<=FAULT;
       default: begin st<=FAULT;error<=1;end
     endcase
   end
 end
endmodule

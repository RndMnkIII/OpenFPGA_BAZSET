// Generic passive FPGA telemetry. All inputs in clk domain. No outputs feed hardware control.
module bazset_hw_diag(
 input wire clk,rst,host_download,host_wr,host_wait,
 input wire [15:0] host_index,input wire [26:0] host_addr,
 input wire started,boot_fault,backend_ready,loader_ready,loader_busy,loader_fault,game_reset,load_ack,load_req,
 input wire [2:0] load_region,
 input wire mem_req,mem_ack,mem_write,input wire [23:0] mem_addr,
 input wire [11:0] events,input wire [23:0] cpu_addr,
 input wire cpu_write,cpu_rom,input wire [15:0] cpu_rdata,cpu_wdata,
 input wire cpu_commit,input wire [15:0] cpu_consumer,
 input wire video_valid,video_active,input wire [23:0] video_rgb,input wire [31:0] underflow_count,input wire video_protocol_error,
 input wire audio_sample_ce,input wire [15:0] audio_l,audio_r,input wire sample_late,input wire [5:0] memory_invalid,input wire invalid_index,
 output wire [4079:0] pages);
 reg [31:0] uptime=0,host_bytes=0,regions[0:5],committed[0:4],host_wait_cycles=0,load_count=0;
 reg [15:0] last_idx=0;reg [26:0] last_host=0;
 reg [31:0] ec[0:11],requests=0,replies=0,writes=0,wait_cycles=0,max_wait=0,streak=0;
 reg [23:0] last_mem=0;wire [23:0] last_cpu;
 wire [31:0] cpu_reads,cpu_writes,cpu_rom_reads,cpu_addr_changes,consumer_checks;
 wire [15:0] cpu_last_data;wire [2:0] cpu_last_flags,first_count;wire cpu_seen;
 wire [95:0] first_addr;wire [63:0] first_data,first_consumer;
 wire [3:0] first_consumer_valid;wire [7:0] observer_faults;
 bazset_cpu_bus_observer observer(.clk,.rst,.epoch_reset(events[0]),.req(events[1]),.ack(events[2]),.consumer_commit(cpu_commit),
 .addr(cpu_addr),.write_req(cpu_write),.rom_req(cpu_rom),.raw_rdata(cpu_rdata),.wdata(cpu_wdata),.consumer_data(cpu_consumer),
 .faults(observer_faults),.accepted(),.reads(cpu_reads),.writes(cpu_writes),.rom_reads(cpu_rom_reads),.addr_changes(cpu_addr_changes),.consumer_checks,
 .last_addr(last_cpu),.last_data(cpu_last_data),.last_consumer(),.last_flags(cpu_last_flags),.first_count,.last_valid(cpu_seen),.last_consumer_valid(),
 .first_addrs(first_addr),.first_raw(first_data),.first_consumer,.first_consumer_valid,.first_fault_addr(),.first_fault_expected(),.first_fault_observed());
 reg [31:0] active_px=0,nonzero_px=0,audio_count=0,audio_nonzero=0;
 reg [31:0] pcm=0;
 reg [11:0] prev=0;reg old_req=0,old_ack=0,old_load=0;
 reg [6:0] sticky=0;reg old_v_error=0,old_late=0;
 wire [31:0] flags={21'd0,host_download,host_wait,loader_busy,loader_ready,loader_fault,backend_ready,game_reset,started,boot_fault,events[0],rst};
 wire [31:0] invalid={25'd0,sticky};
 integer i;
 function automatic [31:0] inc(input [31:0] n); inc=&n?n:n+1'b1;endfunction
 always @(posedge clk) begin
  if(rst)begin
   uptime<=0;host_bytes<=0;host_wait_cycles<=0;load_count<=0;last_idx<=0;last_host<=0;
   requests<=0;replies<=0;writes<=0;wait_cycles<=0;max_wait<=0;streak<=0;last_mem<=0;
   active_px<=0;nonzero_px<=0;audio_count<=0;audio_nonzero<=0;pcm<=0;prev<=0;old_req<=0;old_ack<=0;old_load<=0;sticky<=0;old_v_error<=0;old_late<=0;
   for(i=0;i<6;i=i+1) regions[i]<=0;
   for(i=0;i<5;i=i+1) committed[i]<=0;
   for(i=0;i<12;i=i+1) ec[i]<=0;
  end else begin
   uptime<=inc(uptime); prev<=events;old_req<=mem_req;old_ack<=mem_ack;old_load<=load_ack;
   sticky<=sticky|{invalid_index,memory_invalid};old_v_error<=old_v_error|video_protocol_error;old_late<=old_late|sample_late;
   if(host_wr)begin
    host_bytes<=inc(host_bytes);last_idx<=host_index;last_host<=host_addr;
    case(host_index)
    0:regions[0]<=inc(regions[0]);2:regions[1]<=inc(regions[1]);3:regions[2]<=inc(regions[2]);4:regions[3]<=inc(regions[3]);5:regions[4]<=inc(regions[4]);default:regions[5]<=inc(regions[5]);
    endcase
   end
   if(host_wait)host_wait_cycles<=inc(host_wait_cycles);
   if(load_req&&load_ack&&!old_load)begin
    load_count<=inc(load_count);
    case(load_region)
      0:committed[0]<=inc(committed[0]);2:committed[1]<=inc(committed[1]);3:committed[2]<=inc(committed[2]);4:committed[3]<=inc(committed[3]);5:committed[4]<=inc(committed[4]);default:;
    endcase
   end
   for(i=1;i<12;i=i+1)if(events[i]&&!prev[i])ec[i]<=inc(ec[i]);
   if(mem_req&&!old_req)begin requests<=inc(requests);last_mem<=mem_addr;if(mem_write)writes<=inc(writes);end
   if(mem_ack&&!old_ack)replies<=inc(replies);
   if(mem_req&&!mem_ack)begin wait_cycles<=inc(wait_cycles);streak<=inc(streak);if(inc(streak)>max_wait)max_wait<=inc(streak);end else streak<=0;
   if(video_valid&&video_active)begin active_px<=inc(active_px);if(|video_rgb)nonzero_px<=inc(nonzero_px);end
   if(audio_sample_ce)begin audio_count<=inc(audio_count);pcm<={audio_l,audio_r};if(|{audio_l,audio_r})audio_nonzero<=inc(audio_nonzero);end
  end
 end
 function automatic [33:0] f(input [31:0] v,input bad);f={bad,1'b1,v};endfunction
 function automatic [33:0] fv(input [31:0] v,input valid);fv={1'b0,valid,v};endfunction
 function automatic [33:0] compare_words(input [15:0] a,b,input valid);compare_words={valid&&(a!=b),valid,a,b};endfunction
 assign pages[0*816+:816]={f(cpu_addr_changes,0),f(cpu_rom_reads,0),fv({16'd0,cpu_last_data},cpu_seen),fv({8'd0,last_cpu},cpu_seen),f(committed[4],0),f(committed[3],0),f(committed[2],0),f(committed[1],0),f(committed[0],0),f(ec[1],0),f(ec[2],0),f(host_wait_cycles,0),f(load_count,0),f({5'd0,last_host},0),f({16'd0,last_idx},0),f(regions[5],|regions[5]),f(regions[4],0),f(regions[3],0),f(regions[2],0),f(regions[1],0),f(regions[0],0),f(host_bytes,0),f(flags,boot_fault||loader_fault),f(uptime,0)};
 assign pages[1*816+:816]={{13{34'b0}},f(consumer_checks,0),f({24'd0,observer_faults},|observer_faults),f(invalid,|invalid),f(ec[9],0),f(ec[10],0),f(ec[8],0),f(ec[3],0),f({31'd0,old_v_error},old_v_error),f(underflow_count,|underflow_count),f(nonzero_px,0),f(active_px,0)};
 assign pages[2*816+:816]={{18{34'b0}},f(invalid,|invalid),f(nonzero_px,0),f({31'd0,old_v_error},old_v_error),f(underflow_count,|underflow_count),f(ec[11],0),f(ec[4],0)};
 assign pages[3*816+:816]={{16{34'b0}},f(invalid,|invalid),f({31'd0,old_late},old_late),f(pcm,0),f(ec[6],0),f(ec[5],0),f(ec[7],0),f(audio_nonzero,0),f(audio_count,0)};
 assign pages[4*816+:816]={compare_words(first_data[3*16+:16],first_consumer[3*16+:16],first_consumer_valid[3]),fv({8'd0,first_addr[3*24+:24]},first_count>3),compare_words(first_data[2*16+:16],first_consumer[2*16+:16],first_consumer_valid[2]),fv({8'd0,first_addr[2*24+:24]},first_count>2),compare_words(first_data[1*16+:16],first_consumer[1*16+:16],first_consumer_valid[1]),fv({8'd0,first_addr[1*24+:24]},first_count>1),compare_words(first_data[0*16+:16],first_consumer[0*16+:16],first_consumer_valid[0]),fv({8'd0,first_addr[0*24+:24]},first_count>0),f(cpu_rom_reads,0),f(cpu_writes,0),f(cpu_reads,0),fv({29'd0,cpu_last_flags},cpu_seen),fv({16'd0,cpu_last_data},cpu_seen),f(invalid,|invalid),f(flags,boot_fault||loader_fault),f(ec[2],0),fv({8'd0,last_cpu},cpu_seen),f(load_count,0),f({8'd0,last_mem},0),f(max_wait,0),f(wait_cycles,0),f(writes,0),f(replies,0),f(requests,0)};
endmodule


// SPDX-License-Identifier: GPL-3.0-or-later
// Four original 8KiB Chack'n Pop bitmap planes. Independent clocked CPU
// read/write and video-read ports per plane, synthesized as M10K dual ports.
// CPU read is registered; caller must prefetch before T80 CEN sampling.
// No initial values or 32KiB flip-flop bank; real game CPU clears VRAM.
module chack_vram_four_plane(
  input logic clk_sys,
  input logic cpu_ce,
  input logic cpu_wr,
  input logic cpu_bank,
  input logic [13:0] cpu_addr,
  input logic [7:0] cpu_din,
  output logic [7:0] cpu_dout,
  input logic video_fetch,
  input logic [12:0] video_byte_addr,
  output logic [7:0] video_plane0,
  output logic [7:0] video_plane1,
  output logic [7:0] video_plane2,
  output logic [7:0] video_plane3
);
  (* ramstyle = "M10K" *) logic [7:0] p0 [0:8191];
  (* ramstyle = "M10K" *) logic [7:0] p1 [0:8191];
  (* ramstyle = "M10K" *) logic [7:0] p2 [0:8191];
  (* ramstyle = "M10K" *) logic [7:0] p3 [0:8191];
  wire [1:0] plane={cpu_bank,cpu_addr[13]};
  wire [12:0] offs=cpu_addr[12:0];
  logic [7:0] cpu_q0,cpu_q1,cpu_q2,cpu_q3;
  assign cpu_dout=(plane==2'd0) ? cpu_q0 :
                  (plane==2'd1) ? cpu_q1 :
                  (plane==2'd2) ? cpu_q2 : cpu_q3;
  always_ff @(posedge clk_sys) begin
    if(cpu_ce && plane==2'd0)begin
      cpu_q0<=p0[offs];
      if(cpu_wr)p0[offs]<=cpu_din;
    end
    if(video_fetch)video_plane0<=p0[video_byte_addr];
  end
  always_ff @(posedge clk_sys) begin
    if(cpu_ce && plane==2'd1)begin
      cpu_q1<=p1[offs];
      if(cpu_wr)p1[offs]<=cpu_din;
    end
    if(video_fetch)video_plane1<=p1[video_byte_addr];
  end
  always_ff @(posedge clk_sys) begin
    if(cpu_ce && plane==2'd2)begin
      cpu_q2<=p2[offs];
      if(cpu_wr)p2[offs]<=cpu_din;
    end
    if(video_fetch)video_plane2<=p2[video_byte_addr];
  end
  always_ff @(posedge clk_sys) begin
    if(cpu_ce && plane==2'd3)begin
      cpu_q3<=p3[offs];
      if(cpu_wr)p3[offs]<=cpu_din;
    end
    if(video_fetch)video_plane3<=p3[video_byte_addr];
  end
endmodule


// SPDX-License-Identifier: GPL-3.0-or-later
// Pocket native game-board only. One single physical synchronous R/W port per 8 KiB plane.
// Contract: native ce_pixel every eight sys clocks; live video_fetch=1.
// CPU read request stable during /16 CPU interval; immediate single-edge writes.
// Four final sys edges per pixel reserved for video except mandatory CPU write.
// Output values only warranted at original CPU and palette/pixel sample edges.
module chack_vram_pocket_sp_lane(
 input logic clk_sys,cpu_readslot,cpu_write,video_fetch,
 input logic [12:0] cpu_addr,video_addr,
 input logic [7:0] cpu_din,
 output wire [7:0] cpu_out,video_out
);
 (* ramstyle = "M10K" *) logic [7:0] mem[0:8191];
 wire selected_cpu = cpu_readslot || cpu_write;
 wire op_en = selected_cpu || video_fetch;
 wire [12:0] op_addr=selected_cpu ? cpu_addr : video_addr;
 logic [7:0] mem_q;
 logic [7:0] cpu_hold,video_hold;
 logic valid_q=0,cpu_owner_q=0;
 // Single inferred RAM port, read-first on writes.
 always_ff @(posedge clk_sys) if(op_en) begin
     mem_q<=mem[op_addr];
     if(cpu_write) mem[op_addr]<=cpu_din;
 end
 // Keep client outputs out of the RAM inference block.
 always_ff @(posedge clk_sys) begin
    if(valid_q) begin
       if(cpu_owner_q) cpu_hold<=mem_q;
       else video_hold<=mem_q;
    end
    valid_q<=op_en;
    cpu_owner_q<=selected_cpu;
 end
 assign cpu_out=(valid_q && cpu_owner_q) ? mem_q : cpu_hold;
 assign video_out=(valid_q && !cpu_owner_q) ? mem_q : video_hold;
endmodule

module chack_vram_four_plane_pocket_tdm(
 input logic clk_sys,pixel_ce,
 input logic cpu_ce,cpu_wr,cpu_bank,
 input logic [13:0] cpu_addr,
 input logic [7:0] cpu_din,
 output wire [7:0] cpu_dout,
 input logic video_fetch,
 input logic [12:0] video_byte_addr,
 output wire [7:0] video_plane0,video_plane1,video_plane2,video_plane3
);
 logic [2:0] video_phase=0;
 always_ff @(posedge clk_sys)
   if(pixel_ce) video_phase<=0;
   else video_phase<=video_phase+3'd1;
 // phase=0..3 : CPU prefetch slots. phase=4..7 : video read reservation.
 // If write overlaps reservation, it is immediate; prior video pixel byte
 // is held. The next reserved video edge observes the new memory contents.
 wire cpu_read_window=!video_phase[2];
 wire [1:0] plane={cpu_bank,cpu_addr[13]};
 wire [7:0] cpu_q[0:3],video_q[0:3];
 genvar lane;
 generate
 for(lane=0;lane<4;lane=lane+1) begin: p
    localparam [1:0] LANE_INDEX=lane;
    chack_vram_pocket_sp_lane sp(
      .clk_sys(clk_sys),
      .cpu_readslot(cpu_ce && !cpu_wr && plane==LANE_INDEX && cpu_read_window),
      .cpu_write(cpu_ce && cpu_wr && plane==LANE_INDEX),
      .video_fetch(video_fetch),.cpu_addr(cpu_addr[12:0]),.video_addr(video_byte_addr),
      .cpu_din(cpu_din),.cpu_out(cpu_q[lane]),.video_out(video_q[lane]));
 end
 endgenerate
`ifdef VERILATOR
 // Debug-only aliases preserve historical full-RAM scene/locality checks.
 // Excluded from FPGA synthesis; the physical RAMs live in the four lanes.
 wire [7:0] p0[0:8191],p1[0:8191],p2[0:8191],p3[0:8191];
 assign p0=p[0].sp.mem;
 assign p1=p[1].sp.mem;
 assign p2=p[2].sp.mem;
 assign p3=p[3].sp.mem;
`endif
 assign cpu_dout=cpu_q[plane];
 assign video_plane0=video_q[0];
 assign video_plane1=video_q[1];
 assign video_plane2=video_q[2];
 assign video_plane3=video_q[3];
endmodule

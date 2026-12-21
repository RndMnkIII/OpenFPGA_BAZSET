// B7 isolated Fantasia adapter around the hardware-proven Galmedes/MiSTer SDRAM engine.
// B7 focused physical-model gates passed; this adapter is now the production SDRAM path.
module sdram_cntl_proven_external #(
    parameter integer CLK_HZ = 48_000_000,
    parameter integer BURST_WORDS = 256
)(
    input  logic        clk,
`ifdef SDRAM_PHASE_CAPTURE
    input  logic        clk_mem,
    input  logic        clk_cap,
`endif
    input  logic        reset,
    input  logic [22:0] a_addr,
    input  logic        a_we,
    input  logic [1:0]  a_be,
    input  logic [15:0] a_din,
    input  logic        a_req,
    input  logic        a_new,
    output logic        a_ack,
    output logic [15:0] a_dout,
    output logic        dbg_idle,
    input  logic [22:0] b_addr,
    input  logic        b_req,
    output logic        b_busy,
    output logic        b_valid,
    output logic [15:0] b_dout,
    output logic        b_done,
    input  logic [22:0] s_addr,
    input  logic        s_req,
    output logic        s_busy,
    output logic        s_valid,
    output logic [15:0] s_dout,
    output logic        s_done,
    output logic        DRAM_CLK,
    output logic [12:0] DRAM_ADDR,
    output logic [1:0]  DRAM_BA,
    output logic        DRAM_CKE,
    output logic        DRAM_CS_N,
    output logic        DRAM_RAS_N,
    output logic        DRAM_CAS_N,
    output logic        DRAM_WE_N,
    inout  wire [15:0]  DRAM_DQ,
    output logic [1:0]  DRAM_DQM
);

  // Match the proven Galmedes power-up contract: let SDRAM_CLK run before
  // dropping init. Production will feed this module power_reset, not user reset.
  logic [13:0] init_count = 14'd0; // 10000 clocks (~208 us) before SDRAM init
  logic [8:0] init_settle = 9'd0;
  logic       init_r = 1'b1;
  logic       init_ready = 1'b0;
  always_ff @(posedge clk) begin
    if (reset) begin
      init_count <= 14'd0;
      init_settle <= 9'd0;
      init_r <= 1'b1;
      init_ready <= 1'b0;
    end else if (init_count != 14'd9999) begin
      init_count <= init_count + 14'd1;
      init_settle <= 9'd0;
      init_r <= 1'b1;
      init_ready <= 1'b0;
    end else begin
      init_r <= 1'b0;
      if (!init_ready) begin
        if (init_settle == 9'd511) init_ready <= 1'b1;
        else init_settle <= init_settle + 9'd1;
      end
    end
  end

  // ---------------- Port A: held request -> canonical toggle request --------
  logic [22:0] p0_addr;
  logic        p0_we;
  logic [1:0]  p0_be;
  logic [15:0] p0_din;
  logic        req0 = 1'b0;
  wire         ack0;
  wire [15:0]  dout0;
  logic        a_inflight = 1'b0;
  logic        a_blocked = 1'b0;
  logic        a_new_pending = 1'b0;
  logic        s_active = 1'b0;

  always_ff @(posedge clk) begin
    a_ack <= 1'b0;
    if (reset) begin
      req0 <= 1'b0;
      a_inflight <= 1'b0;
      a_blocked <= 1'b0;
      a_new_pending <= 1'b0;
      a_dout <= 16'h0000;
    end else begin
      if (!a_req) begin
        a_blocked <= 1'b0;
        a_new_pending <= 1'b0;
      end else if (a_new) begin
        a_new_pending <= 1'b1;
      end

      if (a_inflight) begin
        if (ack0 == req0) begin
          a_dout <= dout0;
          a_ack <= 1'b1;
          a_inflight <= 1'b0;
          a_blocked <= 1'b1;
        end
      end else if (init_ready && a_req && !s_active && !s_req && (!a_blocked || a_new || a_new_pending)) begin
        p0_addr <= a_addr;
        p0_we   <= a_we;
        p0_be   <= a_be;
        p0_din  <= a_din;
        req0 <= ~req0;
        a_inflight <= 1'b1;
        a_blocked <= 1'b0;
        a_new_pending <= 1'b0;
      end
    end
  end

  // ---------------- Port B + sprite row scheduler ---------------------------
  localparam integer CHUNK_WORDS = 8;
  localparam integer CHUNKS = BURST_WORDS / CHUNK_WORDS;
  logic [22:0] b_base, p3_addr;
  logic [5:0] b_chunk = 6'd0;
  logic [8:0] b_words = 9'd0;
  logic req3 = 1'b0; wire ack3;
  logic b_active=1'b0, b_wait_ack=1'b0, b_blocked=1'b0;
  logic [22:0] s_base, p2_addr;
  logic req2=1'b0; wire ack2; wire [15:0] dout2;
  logic s_wait_ack=1'b0, s_blocked=1'b0;
  logic [1:0] s_idx=2'd0;
  logic [2:0] s_words=3'd0;
  wire [15:0] burst_dout; wire burst_dout_valid;
  assign b_busy=b_active; assign s_busy=s_active;
  assign dbg_idle=init_ready && !a_inflight && !b_active && !s_active &&
                  (ack0==req0) && (ack2==req2) && (ack3==req3);
  always_ff @(posedge clk) begin
    b_valid<=1'b0; b_done<=1'b0; s_valid<=1'b0; s_done<=1'b0;
    if(reset) begin
      req3<=0; b_chunk<=0; b_words<=0; b_active<=0; b_wait_ack<=0; b_blocked<=0; b_dout<=0;
      req2<=0; s_active<=0; s_wait_ack<=0; s_blocked<=0; s_idx<=0; s_words<=0; s_dout<=0;
    end else begin
      if(!b_req) b_blocked<=1'b0;
      if(!s_req) s_blocked<=1'b0;
      if(init_ready && !s_active && s_req && !s_blocked) begin
        s_base<=s_addr; s_active<=1'b1; s_idx<=2'd0; s_words<=0;
        if(!b_wait_ack) begin p2_addr<=s_addr; req2<=~req2; s_wait_ack<=1; end
      end
      if(init_ready && !b_active && b_req && !b_blocked) begin
        b_base<=b_addr; b_chunk<=0; b_words<=0; b_active<=1'b1;
        if(!s_wait_ack && !s_active && !(s_req && !s_blocked)) begin
          p3_addr<=b_addr; req3<=~req3; b_wait_ack<=1'b1;
        end
      end
      if(burst_dout_valid && b_wait_ack) begin
        b_dout<=burst_dout; b_valid<=1'b1; b_words<=b_words+9'd1;
      end
      if(b_wait_ack && (ack3==req3)) begin
        b_wait_ack<=1'b0;
        if(b_chunk==CHUNKS-1) begin
          b_done<=1'b1; b_active<=1'b0; b_blocked<=1'b1;
          if(s_active) begin p2_addr<=s_base; req2<=~req2; s_wait_ack<=1; end
        end else begin
          b_chunk<=b_chunk+6'd1;
          if(s_active) begin p2_addr<=s_base; req2<=~req2; s_wait_ack<=1; end
          else begin
            p3_addr<=b_base+((b_chunk+6'd1)<<3); req3<=~req3; b_wait_ack<=1'b1;
          end
        end
      end
      // A video request may be admitted on the same edge that the other
      // client's final acknowledgement retires. Both handlers see the old
      // *_active values, so the newly active client can have no outstanding
      // toggle. Dispatch any admitted request whenever the shared bus is idle.
      if (!s_wait_ack && !b_wait_ack) begin
        if (s_active) begin
          p2_addr<=s_base; req2<=~req2; s_wait_ack<=1;
        end else if (b_active && !(s_req && !s_blocked)) begin
          p3_addr<=b_base+(b_chunk<<3); req3<=~req3; b_wait_ack<=1;
        end
      end
      if(s_wait_ack && (ack2==req2)) begin
        // Four independent acknowledged BL1 reads. No consecutive page READ
        // commands or burst replay in the sprite path. Same address layout
        // as MAME's packed TL/TR cells. Keep reservation through all 4 words.
        s_dout<=dout2; s_valid<=1'b1; s_words<=s_words+3'd1;
        if(s_idx!=2'd3) begin
          case(s_idx)
            2'd0: p2_addr<=s_base+23'd1;
            2'd1: p2_addr<=s_base+23'd16;
            default: p2_addr<=s_base+23'd17;
          endcase
          s_idx<=s_idx+2'd1; req2<=~req2;
        end else begin
          s_done<=1'b1; s_active<=1'b0; s_wait_ack<=1'b0; s_blocked<=1'b1;
          if(b_active && !b_wait_ack) begin
            p3_addr<=b_base+(b_chunk<<3); req3<=~req3; b_wait_ack<=1'b1;
          end
        end
      end
    end
  end

  // ---------------- Hardware-proven SDRAM engine ---------------------------
  wire dqml, dqmh;
  sdram_proven #(
    .LINEAR_MAP(1'b1),
    .RT_PRIORITY(1'b1),
    .STARVE_LIMIT(3'd2),
    .SPRITE_RESERVE(1'b1),
    .BURST_TAIL_CYCLES(4'd2)
  ) u_sdram (
    .SDRAM_DQ(DRAM_DQ),
    .SDRAM_A(DRAM_ADDR),
    .SDRAM_DQML(dqml), .SDRAM_DQMH(dqmh),
    .SDRAM_BA(DRAM_BA), .SDRAM_nCS(DRAM_CS_N),
    .SDRAM_nWE(DRAM_WE_N), .SDRAM_nRAS(DRAM_RAS_N),
    .SDRAM_nCAS(DRAM_CAS_N), .SDRAM_CLK(DRAM_CLK),
    .SDRAM_CKE(DRAM_CKE),
    .init(init_r), .clk(clk),
`ifdef SDRAM_PHASE_CAPTURE
    .clk_mem(clk_mem), .clk_cap(clk_cap),
`endif
    .addr0({1'b0,p0_addr}),
    .wrl0(p0_we && p0_be[0]), .wrh0(p0_we && p0_be[1]),
    .din0(p0_din), .dout0(dout0), .req0(req0), .ack0(ack0),
    .addr1(24'd0), .wrl1(1'b0), .wrh1(1'b0),
    .din1(16'd0), .dout1(), .req1(1'b0), .ack1(),
    .addr2({1'b0,p2_addr}), .wrl2(1'b0), .wrh2(1'b0),
    .din2(16'd0), .dout2(dout2), .req2(req2), .ack2(ack2),
    .len2(4'd1), .lock2(s_wait_ack),
    .addr3({1'b0,p3_addr}), .len3(4'd8),
    .req3(req3), .ack3(ack3),
    .burst_dout(burst_dout), .burst_dout_valid(burst_dout_valid)
  );

  assign DRAM_DQM = {dqmh,dqml};

// synthesis translate_off
  initial begin
    if ((BURST_WORDS % CHUNK_WORDS) != 0)
      $fatal(1, "sdram_cntl_proven: BURST_WORDS must be divisible by 8");
  end
  always_ff @(posedge clk) begin
    if (!reset && b_active && burst_dout_valid && (b_words >= BURST_WORDS))
      $fatal(1, "sdram_cntl_proven: received more than BURST_WORDS beats");
    if (!reset && s_done && s_words!=3'd4)
      $fatal(1, "sprite row did not deliver exactly four acknowledged words");
    if (!reset && b_done && (b_words != BURST_WORDS))
      $fatal(1, "sdram_cntl_proven: b_done at %0d beats, expected %0d", b_words, BURST_WORDS);
  end
// synthesis translate_on

endmodule

// Independent EXPRO-02 local bitmap RAM experiment. No third-party HDL imported.
// Authoritative 16-bit CPU read/write, independent registered video read port.
// Byte banks make mixed-port collision handling independent of FPGA RDW mode.
// Explicit four-byte-lane Cyclone V M10K implementation. CPU read data
// is valid on read acknowledges. Data on write ACK is architecturally unused.
// The separate byte memories ensure the other pixel byte stays valid on
// partial writes; explicit forwarding masks any mixed-port RDW ambiguity.
`ifdef SYNTHESIS
`define BAZ_BITMAP_EXPLICIT_RAM
`elsif BAZ_BITMAP_VENDOR_SIM
`define BAZ_BITMAP_EXPLICIT_RAM
`endif
module baz_bitmap_pixels(
 input logic clk,reset,
 input logic [16:0] a_addr,input logic a_we,input logic [1:0] a_be,input logic [15:0] a_din,
 input logic a_req,a_new,output logic a_ack, output logic [15:0] a_dout,
  output wire owner_idle,
 input logic [15:0] pix_addr,output logic [31:0] pix_data
);
`ifndef BAZ_BITMAP_EXPLICIT_RAM
 (* ramstyle="M10K, no_rw_check" *) logic [7:0] fg_hi[0:65535],fg_lo[0:65535];
 (* ramstyle="M10K, no_rw_check" *) logic [7:0] bg_hi[0:65535],bg_lo[0:65535];
`endif
 logic blocked,pending_new,inflight;
  assign owner_idle = !inflight && !a_ack;
 wire accept=!reset && !inflight && a_req && (!blocked||a_new||pending_new);
 wire [15:0] ai=a_addr[15:0];wire bg=a_addr[16];
 logic [15:0] cpu_fg_q,cpu_bg_q,fg_q,bg_q;
 logic cpu_bank;
 logic [3:0] fwd;logic [15:0] fwd_data;
 wire collision=accept&&a_we&&ai==pix_addr;

`ifdef BAZ_BITMAP_EXPLICIT_RAM
 baz_bitmap_byte_m10k fg_hi_ram(clk,accept&&!bg&&a_we&&a_be[1],ai,a_din[15:8],pix_addr,cpu_fg_q[15:8],fg_q[15:8]);
 baz_bitmap_byte_m10k fg_lo_ram(clk,accept&&!bg&&a_we&&a_be[0],ai,a_din[7:0],pix_addr,cpu_fg_q[7:0],fg_q[7:0]);
 baz_bitmap_byte_m10k bg_hi_ram(clk,accept&&bg&&a_we&&a_be[1],ai,a_din[15:8],pix_addr,cpu_bg_q[15:8],bg_q[15:8]);
 baz_bitmap_byte_m10k bg_lo_ram(clk,accept&&bg&&a_we&&a_be[0],ai,a_din[7:0],pix_addr,cpu_bg_q[7:0],bg_q[7:0]);
`else
 always_ff @(posedge clk)begin
   if(accept && !bg)begin
      if(a_we&&a_be[1])fg_hi[ai]<=a_din[15:8];
      if(a_we&&a_be[0])fg_lo[ai]<=a_din[7:0];
      cpu_fg_q<={fg_hi[ai],fg_lo[ai]};
   end else if(accept)begin
      if(a_we&&a_be[1])bg_hi[ai]<=a_din[15:8];
      if(a_we&&a_be[0])bg_lo[ai]<=a_din[7:0];
      cpu_bg_q<={bg_hi[ai],bg_lo[ai]};
   end
   fg_q<={fg_hi[pix_addr],fg_lo[pix_addr]};
   bg_q<={bg_hi[pix_addr],bg_lo[pix_addr]};
 end
`endif
 always_ff @(posedge clk)begin
   if(accept)cpu_bank<=bg;

   fwd<={ {2{collision&&bg}}&a_be, {2{collision&&!bg}}&a_be };
   fwd_data<=a_din;
 end
 assign pix_data={fwd[3]?fwd_data[15:8]:bg_q[15:8],fwd[2]?fwd_data[7:0]:bg_q[7:0],
                  fwd[1]?fwd_data[15:8]:fg_q[15:8],fwd[0]?fwd_data[7:0]:fg_q[7:0]};
 always_ff @(posedge clk)begin
   a_ack<=0;
   if(reset)begin blocked<=0;pending_new<=0;inflight<=0;a_dout<=0;end
   else begin
    if(!a_req)begin blocked<=0;pending_new<=0;end
    else if(a_new)pending_new<=1;
    if(inflight)begin a_dout<=cpu_bank?cpu_bg_q:cpu_fg_q;a_ack<=1;inflight<=0;blocked<=1;end
    else if(accept)begin inflight<=1;blocked<=0;pending_new<=0;end
   end
 end
endmodule
`ifdef BAZ_BITMAP_EXPLICIT_RAM
module baz_bitmap_byte_m10k(
 input wire clk,we,input wire [15:0] cpu_addr,input wire [7:0] cpu_data,
 input wire [15:0] pixel_addr,output wire [7:0] cpu_q,pixel_q
);
 altsyncram #(
  .operation_mode("BIDIR_DUAL_PORT"), .intended_device_family("Cyclone V"),
  .ram_block_type("M10K"), .width_a(8), .widthad_a(16), .numwords_a(65536),
  .width_b(8), .widthad_b(16), .numwords_b(65536),
  .width_byteena_a(1), .width_byteena_b(1),
  .address_reg_b("CLOCK0"), .rdcontrol_reg_b("CLOCK0"),
  .indata_reg_b("CLOCK0"), .wrcontrol_wraddress_reg_b("CLOCK0"), .byteena_reg_b("CLOCK0"),
  .outdata_reg_a("UNREGISTERED"), .outdata_reg_b("UNREGISTERED"),
  .clock_enable_input_a("BYPASS"), .clock_enable_input_b("BYPASS"),
  .clock_enable_output_a("BYPASS"), .clock_enable_output_b("BYPASS"),
  .read_during_write_mode_port_a("NEW_DATA_NO_NBE_READ"),
  .read_during_write_mode_port_b("NEW_DATA_NO_NBE_READ"),
  .read_during_write_mode_mixed_ports("DONT_CARE"), .power_up_uninitialized("FALSE")
 ) ram (
  .clock0(clk),.clock1(1'b1),.clocken0(1'b1),.clocken1(1'b1),.clocken2(1'b1),.clocken3(1'b1),
  .aclr0(1'b0),.aclr1(1'b0),
  .address_a(cpu_addr),.address_b(pixel_addr),.data_a(cpu_data),.data_b(8'd0),
  .wren_a(we),.wren_b(1'b0),.rden_a(1'b1),.rden_b(1'b1),
  .byteena_a(1'b1),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),
  .q_a(cpu_q),.q_b(pixel_q),.eccstatus()
 );
endmodule
`undef BAZ_BITMAP_EXPLICIT_RAM
`endif


module sdram_cntl_proven #(
    parameter integer CLK_HZ = 48_000_000,
    parameter integer BURST_WORDS = 256
)(
    input  logic        clk,
`ifdef SDRAM_PHASE_CAPTURE
    input  logic        clk_mem,
    input  logic        clk_cap,
`endif
    input  logic        reset,
    input  logic [22:0] a_addr,
    input  logic        a_we,
    input  logic [1:0]  a_be,
    input  logic [15:0] a_din,
    input  logic        a_req,
    input  logic        a_new,
    output logic        a_ack,
    output logic [15:0] a_dout,
    output logic        dbg_idle,
    output wire         owner_idle,
    input  logic [22:0] b_addr,
    input  logic        b_req,
    output logic        b_busy,
    output logic        b_valid,
    output logic [31:0] b_dout,
    output logic        b_done,
    input  logic [22:0] s_addr,
    input  logic        s_req,
    output logic        s_busy,
    output logic        s_valid,
    output logic [15:0] s_dout,
    output logic        s_done,
    output logic        DRAM_CLK,
    output logic [12:0] DRAM_ADDR,
    output logic [1:0]  DRAM_BA,
    output logic        DRAM_CKE,
    output logic        DRAM_CS_N,
    output logic        DRAM_RAS_N,
    output logic        DRAM_CAS_N,
    output logic        DRAM_WE_N,
    inout  wire [15:0]  DRAM_DQ,
    output logic [1:0]  DRAM_DQM
);
    wire local_a = a_addr[22:17] == 6'h2c;
    wire local_b = b_addr[22:17] == 6'h2c;
    wire a_ack_l, a_ack_e, ext_idle, local_idle;
    wire [15:0] a_dout_l,a_dout_e;

    logic last_a_local;
    always_ff @(posedge clk) begin
        if(reset) last_a_local<=0;
        else if(a_ack_l || a_ack_e) last_a_local<=a_ack_l;
    end
    assign a_ack=a_ack_l|a_ack_e;
    assign a_dout=(a_ack_l || (!a_ack_e && last_a_local)) ? a_dout_l : a_dout_e;
    assign dbg_idle=ext_idle && !(local_a && a_req);
    assign owner_idle=ext_idle && local_idle && !a_ack_e;
    assign b_busy=1'b0; assign b_valid=1'b1; assign b_done=1'b0;
    baz_bitmap_pixels bitmap(
       .clk(clk), .reset(reset), .a_addr(a_addr[16:0]), .a_we(a_we),
       .a_be(a_be), .a_din(a_din), .a_req(a_req && local_a), .a_new(a_new && local_a),
       .a_ack(a_ack_l), .a_dout(a_dout_l), .owner_idle(local_idle),
       .pix_addr(b_addr[15:0]), .pix_data(b_dout)
    );
    sdram_cntl_proven_external #(.CLK_HZ(CLK_HZ),.BURST_WORDS(BURST_WORDS)) external_mem(
      .clk(clk), 
`ifdef SDRAM_PHASE_CAPTURE
      .clk_mem(clk_mem), .clk_cap(clk_cap),
`endif
      .reset(reset), .a_addr(a_addr), .a_we(a_we), .a_be(a_be), .a_din(a_din),
      .a_req(a_req && !local_a), .a_new(a_new && !local_a),
      .a_ack(a_ack_e), .a_dout(a_dout_e), .dbg_idle(ext_idle),
      .b_addr(23'd0), .b_req(1'b0), .b_busy(), .b_valid(), .b_dout(), .b_done(),
      .s_addr(s_addr), .s_req(s_req), .s_busy(s_busy), .s_valid(s_valid), .s_dout(s_dout), .s_done(s_done),
      .DRAM_CLK(DRAM_CLK), .DRAM_ADDR(DRAM_ADDR), .DRAM_BA(DRAM_BA), .DRAM_CKE(DRAM_CKE),
      .DRAM_CS_N(DRAM_CS_N), .DRAM_RAS_N(DRAM_RAS_N), .DRAM_CAS_N(DRAM_CAS_N),
      .DRAM_WE_N(DRAM_WE_N), .DRAM_DQ(DRAM_DQ), .DRAM_DQM(DRAM_DQM)
    );
endmodule


// Transfer Port A (and stop admission of new sprite reads) only after prior
// local/external transactions drain. Existing requests complete in controller;
// request and ACK routing is closed on a pending transition. A held FIFO head
// survives this bubble; both controllers see req low and release duplicate guard.
module baz_expro02_porta_owner(
  input logic clk, power_reset, load_selected, load_busy, clear_busy, transport_idle, sd_ack,
  input logic [22:0] game_addr, load_addr, clear_addr,
  input logic game_we, game_req, game_new,
  input logic [1:0] game_be,
  input logic [15:0] game_din, load_din,
  input logic load_req, load_new, clear_req, clear_new,
  output logic [22:0] pa_addr,
  output logic pa_we, pa_req, pa_new,
  output logic [1:0] pa_be,
  output logic [15:0] pa_din,
  output wire game_ack, load_ack, clear_ack, sprite_allow
);
  localparam logic [1:0] GAME=2'd0, LOAD=2'd1, CLEAR=2'd2;
  logic [1:0] owner;
  wire [1:0] wanted = (load_selected || load_busy) ? LOAD : clear_busy ? CLEAR : GAME;
  wire enabled = (owner == wanted) && !power_reset;
  always_ff @(posedge clk) begin
    if (power_reset) owner <= GAME;
    else if (owner != wanted && transport_idle && !sd_ack) owner <= wanted;
  end
  assign game_ack = sd_ack && enabled && owner == GAME;
  assign load_ack = sd_ack && enabled && owner == LOAD;
  assign clear_ack = sd_ack && enabled && owner == CLEAR;
  assign sprite_allow = enabled && owner == GAME;
  always_comb begin
    pa_addr=game_addr; pa_we=game_we; pa_be=game_be; pa_din=game_din;
    pa_req=game_req; pa_new=game_new;
    case(owner)
      LOAD: begin
        pa_addr=load_addr; pa_we=1'b1; pa_be=2'b11; pa_din=load_din;
        pa_req=load_req; pa_new=load_new;
      end
      CLEAR: begin
        pa_addr=clear_addr; pa_we=1'b1; pa_be=2'b11; pa_din=16'h0000;
        pa_req=clear_req; pa_new=clear_new;
      end
      default: begin end
    endcase
    pa_req=pa_req && enabled;
    pa_new=pa_new && enabled;
  end
endmodule

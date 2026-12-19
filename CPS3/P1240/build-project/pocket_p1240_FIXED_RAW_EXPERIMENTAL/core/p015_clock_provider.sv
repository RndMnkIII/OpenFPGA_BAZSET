// P015 first physical Pocket build candidate. PLL frequencies/phase requests are
// explicit; fitter-reported actual clocks and timing remain mandatory gates.
module p015_clock_provider(
 input wire clk_74a, clk_74b,
 output wire sys_clk, clk24, vid_clk, vid_clk90,
 output wire mclk, mem_clk, dram_clk_fwd, cram0_clk_fwd, cram1_clk_fwd,
 output wire cold_reset, qualified_lock, audio_ready,
 output wire [2:0] clock_diag
);
 wire sys_lock, mem_lock, audio_lock;
 wire [3:0] sys_clks;
 wire [1:0] mem_clks;
 wire [0:0] audio_clks;
 // Initial one-shot reset pulses in each independent reference domain.
 // No automatic relock/restart after post-release lock loss.
 reg [3:0] init_a=0, init_b=0;
 always @(posedge clk_74a) if(!(&init_a)) init_a<=init_a+1'b1;
 always @(posedge clk_74b) if(!(&init_b)) init_b<=init_b+1'b1;
 wire pll_rst_a=!(&init_a), pll_rst_b=!(&init_b);
 // 74.25 MHz -> requested exact integer 128/99; all game/video
 // outputs share one PLL to preserve related phase and synchronous CEs.
 altera_pll #(
   .fractional_vco_multiplier("false"),
   .reference_clock_frequency("74.25 MHz"),
   .operation_mode("normal"),
   .number_of_clocks(4),
   .output_clock_frequency0("96.0 MHz"), .phase_shift0("0 ps"), .duty_cycle0(50),
   .output_clock_frequency1("24.0 MHz"), .phase_shift1("0 ps"), .duty_cycle1(50),
   .output_clock_frequency2("48.0 MHz"), .phase_shift2("0 ps"), .duty_cycle2(50),
   .output_clock_frequency3("48.0 MHz"), .phase_shift3("5208 ps"), .duty_cycle3(50),
   .pll_type("General"), .pll_subtype("General")
 ) game_pll(
   .rst(pll_rst_a), .outclk(sys_clks), .locked(sys_lock),
   .fboutclk(), .fbclk(1'b0), .refclk(clk_74a)
 );
 assign {vid_clk90,vid_clk,clk24,sys_clk}=sys_clks;
 // 60 MHz controller and deliberately delayed pin forward source.
 // Vendor-legal +5.093 ns approximates the exact P004/P005 pin simulation phase.
 // Same forward source intentionally serves all three memories. CRAM
 // controllers perform independent low-phase gating; FPGA I/O phase/timing
 // and glitch integrity NOT established by the simulation.
 altera_pll #(
   .fractional_vco_multiplier("false"),
   .reference_clock_frequency("74.25 MHz"),
   .operation_mode("normal"),
   .number_of_clocks(2),
   .output_clock_frequency0("79995535 Hz"), .phase_shift0("0 ps"), .duty_cycle0(50),
   .output_clock_frequency1("79995535 Hz"), .phase_shift1("4297 ps"), .duty_cycle1(50),
   .pll_type("General"), .pll_subtype("General")
 ) memory_pll(
   .rst(pll_rst_a), .outclk(mem_clks), .locked(mem_lock),
   .fboutclk(), .fbclk(1'b0), .refclk(clk_74a)
 );
 assign mem_clk=mem_clks[0];
 assign dram_clk_fwd=mem_clks[1];
 assign cram0_clk_fwd=mem_clks[1];
 assign cram1_clk_fwd=mem_clks[1];
 // Independent 74b reference drives the audio master fPLL.
 // Nominal 12.288 MHz matches the qualified stereo controller contract.
 altera_pll #(
   .fractional_vco_multiplier("true"),
   .reference_clock_frequency("74.25 MHz"),
   .operation_mode("normal"),
   .number_of_clocks(1),
   .output_clock_frequency0("12.288 MHz"), .phase_shift0("0 ps"), .duty_cycle0(50),
   .pll_type("General"), .pll_subtype("General")
 ) audio_pll(
   .rst(pll_rst_b), .outclk(audio_clks), .locked(audio_lock),
   .fboutclk(), .fbclk(1'b0), .refclk(clk_74b)
 );
 assign mclk=audio_clks[0];
 // Start RAM qualification before the independent APF bridge POR expires.
 // 1024 reference cycles plus 64 consecutive stable lock samples. Runtime loss permanently drops
 // qualified_lock but does not restart/drain active physical memory.
 // Quartus 17.0 eliminated the P009 one-way initialization register:
 // replace with a multi-state, explicitly fed-back one-shot sequencer.
 // The host and lock counters saturate; the output is a decode of state
 // rather than a single register with only one assigned constant.
 (* keep = "true" *) wire all_lock;
 assign all_lock=sys_lock && mem_lock;
 assign clock_diag={audio_lock,mem_lock,sys_lock};
 assign audio_ready=audio_lock;
 (* preserve = "true" *) reg [10:0] host_count=0;
 (* preserve = "true" *) reg [6:0] lock_count=0;
 (* preserve = "true", altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) reg [1:0] lock_sync=0;
 localparam WAIT=2'b00, RUN=2'b01, FAULT=2'b10;
 (* preserve = "true" *) reg [1:0] state=WAIT;
 // Loss latch can asynchronously set even with halted host clock; it is
 // synchronously cleared before release, never during RUN or FAULT.
 (* preserve = "true" *) reg loss_latch=1'b1;
 always @(posedge clk_74a or negedge all_lock)
   if(!all_lock) begin lock_sync<=0; loss_latch<=1'b1; end
   else begin
     lock_sync<={lock_sync[0],1'b1};
     if(state==WAIT) loss_latch<=1'b0;
     else loss_latch<=loss_latch;
   end
 always @(posedge clk_74a) begin
   if(!host_count[10]) host_count<=host_count+1'b1;
   if(!lock_sync[1]) lock_count<=0;
   else if(!lock_count[6]) lock_count<=lock_count+1'b1;
   case(state)
     WAIT: if(host_count[10] && lock_count[6] && lock_sync[1] && !loss_latch)
       state<=RUN;
       else state<=WAIT;
     RUN: if(loss_latch || !lock_sync[1]) state<=FAULT;
       else state<=RUN;
     FAULT: state<=FAULT;
     default: state<=FAULT;
   endcase
 end
 assign cold_reset=(state==WAIT);
 assign qualified_lock=(state==RUN) && all_lock && !loss_latch;
endmodule

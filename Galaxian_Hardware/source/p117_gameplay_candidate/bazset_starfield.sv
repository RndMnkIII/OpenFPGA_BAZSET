// Original small 17-bit procedural star generator, no stored imagery.
// Hardware clock/taps/color reference: BSD-3-Clause MAME galaxian_v.cpp,
// pinned afb4e147df7f6bed9d872664387fe07bf7dbbf4d.
// Two RNG samples per native pixel, 512 clocks/row, 256 rows/frame.
// The native-resolution projection prioritizes the longer second sample.
// 3-master-clock subpixel output is available as separate samples but NOT
// yet qualified against a scaled physical display.
module bazset_starfield(
 input wire clk,reset,pixel_ce,enabled,flip_x,
 input wire [8:0] hpos,vpos,
 output wire sample0_valid,sample1_valid,
 output wire [5:0] sample0_color,sample1_color,
 output wire [23:0] native_rgb,
 input wire pause_active
);
 reg [16:0] state,frame_seed;
 reg enabled_d;
 function automatic [16:0] forward(input [16:0] a);
   forward={a[12]^~a[0],a[16:1]};
 endfunction
 function automatic [16:0] reverse(input [16:0] a);
   reverse={a[15:0],~(a[16]^a[11])};
 endfunction
 function automatic [7:0] level(input [1:0] a);
   case(a)
     0:level=0;1:level=194;2:level=214;3:level=255;
     default:level=0;
   endcase
 endfunction
 function automatic [23:0] rgb6(input [5:0] a);
   rgb6={level({a[4],a[5]}),level({a[2],a[3]}),level({a[0],a[1]})};
 endfunction
 wire in_grid=(hpos<256)&&(vpos<256);
 wire end_frame=(hpos==383)&&(vpos==263);
 // The hardware clear is released on enable. Start at all-zero state;
 // clear on disable, even when the pixel clock enable is stopped.
 // Fold the exact original 644-value inverse-distance table and
 // hmaster mapping into a 512-entry table keyed by all nine hpos bits.
 // Single-clock ROM: registered address, no additional output register.
 // The portable model uses an identical one-cycle read.
 wire [16:0] phase_seed;
 `ifdef GALAXIAN_EXPLICIT_M10K
 altsyncram #(
  .operation_mode("ROM"), .width_a(17), .widthad_a(9), .numwords_a(512),
  .outdata_reg_a("UNREGISTERED"), .ram_block_type("M10K"),
  .intended_device_family("Cyclone V"), .init_file("p095_phase_seed.mif"),
  .clock_enable_input_a("BYPASS"), .clock_enable_output_a("BYPASS"),
  .power_up_uninitialized("FALSE")
 ) p095_phase_seed_bank(.clock0(clk),.clock1(1'b0),.clocken0(1'b1),.clocken1(1'b1),
  .clocken2(1'b1),.clocken3(1'b1),.aclr0(1'b0),.aclr1(1'b0),
  .address_a(hpos),.addressstall_a(1'b0),.data_a(17'd0),
  .byteena_a(1'b1),.wren_a(1'b0),.rden_a(1'b1),.q_a(phase_seed));
 `else
 (* romstyle="M10K" *) reg [16:0] p095_phase_seed_rom[0:511];
 reg [16:0] p095_phase_seed_q;
 initial $readmemh("p095_phase_seed.hex",p095_phase_seed_rom);
 always @(posedge clk) p095_phase_seed_q<=p095_phase_seed_rom[hpos];
 assign phase_seed=p095_phase_seed_q;
 `endif
  reg [8:0] phase_h,phase_v;
 // Registered seed lookup matches the beam position at CPU write strobe,
 // one system clock before the rising enable signal is observable.
 always @(posedge clk)begin
   phase_h<=hpos;phase_v<=vpos;
 end
 wire moved=(phase_h<256)&&((phase_h!=hpos)||(phase_v!=vpos));
 wire [16:0] rise_seed=moved?forward(forward(phase_seed)):phase_seed;
 wire [16:0] q=enabled&&!enabled_d?rise_seed:state;

 wire [16:0] q1=forward(q);
 wire gated=enabled&&!reset&&in_grid&&(vpos[0]^hpos[3]);
 assign sample0_valid=gated&&(&q[16:9])&&!q[0];
 assign sample1_valid=gated&&(&q1[16:9])&&!q1[0];
 assign sample0_color=~q[8:3];
 assign sample1_color=~q1[8:3];
 assign native_rgb=sample1_valid?rgb6(sample1_color):sample0_valid?rgb6(sample0_color):24'h0;
 always @(posedge clk)begin
   if(reset)begin state<=0;frame_seed<=0;enabled_d<=0;end
   else begin
     enabled_d<=enabled;
     if(enabled&&pixel_ce&&hpos==0&&vpos==0)frame_seed<=q;
     if(!enabled)begin state<=0;frame_seed<=0;end
     else if(pixel_ce&&end_frame&&pause_active)state<=frame_seed;
     else if(pixel_ce&&in_grid)state<=forward(q1);
     // 131072 forward steps per full grid = +1 modulo the RNG period.
     // Nonflipped hardware skips two clocks: net -1, by inverse stepping.
     else if(pixel_ce&&end_frame&&!flip_x)state<=reverse(reverse(q));
     else if(!enabled_d)state<=rise_seed;
   end
 end
endmodule


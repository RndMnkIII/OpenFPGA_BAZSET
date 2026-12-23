// P004: audio frame cadence drives rate selection, not a free-running /4 FIFO producer.
// Inputs: actual jtframe_rcmix sample and mixed bus at 96 MHz (sample every 500 cycles).
// MCLK: 12.288 MHz nominal, request on each 256-clock I2S frame boundary.
// The request is synchronized into source clock; interpolate between its surrounding
// post-mixer samples. At nominal clocks this is 4:1; with drift 3/4/5 spacing
// is allowed without cumulative queue growth. Pair delivered one destination frame later.
module p004_audio_rate_match (
    input logic source_clk,mclk,rst,
    input logic mix_sample,
    input logic signed [15:0] mixed_l,mixed_r,
    input logic out_ready,
    output logic out_valid,
    output logic signed [15:0] out_l,out_r,
    output logic fault
);
    (* async_reg="true" *) logic [1:0] src_reset,dst_reset;
    always_ff @(posedge source_clk or posedge rst)
      if(rst) src_reset<=2'b11;
      else src_reset<={src_reset[0],1'b0};
    always_ff @(posedge mclk or posedge rst)
      if(rst) dst_reset<=2'b11;
      else dst_reset<={dst_reset[0],1'b0};

    // Same reset and frame phase as p003_audio_i2s. At initial phase 0 the
    // serializer may emit silence; subsequent frame requests replenish it.
    logic [7:0] frame_count;
    logic req_toggle;
    always_ff @(posedge mclk or posedge dst_reset[1])
      if(dst_reset[1]) begin frame_count<=0; req_toggle<=0; end else begin
        frame_count<=frame_count+1'b1;
        if(frame_count==0) req_toggle<=~req_toggle;
      end

    (* async_reg="true" *) logic req_sync1,req_sync2;
    logic req_seen, sample_d1,sample_d2;
    logic have_sample, waiting, no_prev;
    logic [8:0] age;
    logic [9:0] request_frac, request_inv;
    logic signed [15:0] prev_l,prev_r;

    // Q9 fraction ~= elapsed/500: t*512/500 = t*1.024.
    // Use t + round(3*t/128) = t*1.0234375; error <= 1 Q9 step.
    // Convex interpolation is full signed range safe; ties round toward +inf.
    // P725: compute the Q9 weights at request acceptance, before the next
    // mixer sample. Independent signed products replace subtract/multiply/
    // postshift add with parallel products and a single rounded sum.
    function automatic logic [9:0] fraction(input logic [8:0] t);
      logic [10:0] adjust;
      adjust=11'(t)*11'd3+11'd64;
      return 10'(t)+10'(adjust>>7);
    endfunction
    wire [8:0] age_at_request=age < 9'd499 ? age+1'b1 : 9'd499;
    wire [9:0] next_frac=fraction(age_at_request);
    function automatic logic signed [15:0] interp(
      input logic signed [15:0] a,b,input logic [9:0] f,inv
    );
      logic signed [26:0] product_a,product_b;
      logic signed [27:0] sum;
      product_a=a*$signed({1'b0,inv});
      product_b=b*$signed({1'b0,f});
      sum=28'(product_a)+28'(product_b)+28'sd256;
      return 16'(sum>>>9);
    endfunction

    always_ff @(posedge source_clk or posedge src_reset[1]) begin
      if(src_reset[1]) begin
        req_sync1<=0; req_sync2<=0; req_seen<=0;
        sample_d1<=0; sample_d2<=0;
        have_sample<=0; waiting<=0; no_prev<=0;
        age<=0; request_frac<=0; request_inv<=10'd512; prev_l<=0; prev_r<=0;
        out_valid<=0; out_l<=0; out_r<=0; fault<=0;
      end else begin
        req_sync1<=req_toggle; req_sync2<=req_sync1;
        // mix_sample cen clocks global pole at t; mixed observes it at t+1.
        // At t+2 the registered mixed bus is valid and stable pre-edge.
        sample_d1<=mix_sample; sample_d2<=sample_d1;
        if(out_valid && out_ready) out_valid<=0;
        if(sample_d2) begin
          if(have_sample && age!=9'd499) fault<=1;
          prev_l<=mixed_l; prev_r<=mixed_r;
          have_sample<=1; age<=0;
          if(waiting) begin
            out_l<=no_prev?mixed_l:interp(prev_l,mixed_l,request_frac,request_inv);
            out_r<=no_prev?mixed_r:interp(prev_r,mixed_r,request_frac,request_inv);
            out_valid<=1; waiting<=0;
          end
        end else if(have_sample) begin
          if(age==9'd499) fault<=1;
          if(age!=9'd511) age<=age+1'b1;
        end
        if(req_sync2!=req_seen) begin
          req_seen<=req_sync2;
          if(waiting || (out_valid && !out_ready)) begin
            fault<=1; // do not overwrite a pair already waiting for acceptance
          end else if(sample_d2) begin
            // exact sample boundary: no interpolation needed
            out_l<=mixed_l; out_r<=mixed_r; out_valid<=1;
          end else begin
            waiting<=1; no_prev<=!have_sample;
            request_frac<=next_frac; request_inv<=10'd512-next_frac;
          end
        end
      end
    end
endmodule


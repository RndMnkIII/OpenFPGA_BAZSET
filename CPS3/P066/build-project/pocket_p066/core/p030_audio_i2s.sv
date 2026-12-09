// P003 standalone, independent stereo asynchronous FIFO + I2S candidate.
// Assumptions: mclk=12.288 MHz, common reset asserted in both domains,
// source presents coherent signed 16-bit L/R pairs at nominal 48 kHz.
module p003_audio_i2s #(
    parameter integer AW=3  // FIFO depth = 2**AW; AW >= 2
)(
    input  logic sample_clk, mclk, rst,
    input  logic sample_valid,
    input  logic signed [15:0] sample_l, sample_r,
    output logic sample_ready,
    output logic bclk, lrck, sdata,
    output logic underflow // one mclk pulse at an empty frame boundary
);
    localparam integer DEPTH=1<<AW;
    logic [31:0] fifo [0:DEPTH-1];
    logic [AW:0] wbin,wgray,rbin,rgray;
    (* async_reg="true" *) logic [AW:0] rgray_w1,rgray_w2,wgray_r1,wgray_r2;
    (* async_reg="true" *) logic [1:0] wreset,rreset;
    always_ff @(posedge sample_clk or posedge rst)
      if(rst) wreset<=2'b11;
      else wreset<={wreset[0],1'b0};
    always_ff @(posedge mclk or posedge rst)
      if(rst) rreset<=2'b11;
      else rreset<={rreset[0],1'b0};

    function automatic logic [AW:0] togray(input logic [AW:0] n);
      return n^(n>>1);
    endfunction
    wire full=(wgray=={~rgray_w2[AW:AW-1],rgray_w2[AW-2:0]});
    wire empty=(rgray==wgray_r2);
    always_comb sample_ready=!(rst || wreset[1] || full);

    always_ff @(posedge sample_clk or posedge wreset[1]) begin
      if(wreset[1]) begin
        wbin<='0; wgray<='0; rgray_w1<='0; rgray_w2<='0;
      end else begin
        rgray_w1<=rgray; rgray_w2<=rgray_w1;
        if(sample_valid && sample_ready) begin
          wbin<=wbin+1'b1; wgray<=togray(wbin+1'b1);
        end
      end
    end
    // No memory reset needed: invalidated pointer state prevents stale reads.
    // Do not separate channels; publish the stereo pair before pointer advances.
    always_ff @(posedge sample_clk)
      if(sample_valid && !full)
        fifo[wbin[AW-1:0]]<={sample_l,sample_r};

    logic [1:0] mphase;
    logic [5:0] slot;
    logic [31:0] frame;
    always_ff @(posedge mclk or posedge rreset[1]) begin
      if(rreset[1]) begin
        rbin<='0; rgray<='0; wgray_r1<='0; wgray_r2<='0;
        mphase<=2'd3; slot<='0; frame<='0;
        bclk<=0; lrck<=0; sdata<=0; underflow<=0;
      end else begin
        wgray_r1<=wgray; wgray_r2<=wgray_r1;
        mphase<=mphase+1'b1;
        underflow<=0;
        if(mphase==2'd1) bclk<=1;
        if(mphase==2'd3) begin
          bclk<=0;
          // LRCK changes with the falling BCLK edge, one full bit before MSB.
          lrck<=slot[5];
          sdata<=0;
          if(slot==0) begin
            if(empty) begin
              frame<=0; underflow<=1;
            end else begin
              frame<=fifo[rbin[AW-1:0]];
              rbin<=rbin+1'b1; rgray<=togray(rbin+1'b1);
            end
          end else if(slot>=1 && slot<=16) begin
            sdata<=frame[32-int'(slot)];
          end else if(slot>=33 && slot<=48) begin
            sdata<=frame[48-int'(slot)];
          end
          slot<=slot+1'b1;
        end
      end
    end
endmodule

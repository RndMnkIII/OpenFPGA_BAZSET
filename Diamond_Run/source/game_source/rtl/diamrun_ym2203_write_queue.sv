// Diamond Run B22: one-clock accepted Z80 YM2203 write event FIFO.
// Host/CPU writes are a one-sys-clock pulse; JT03 samples only at 1.5MHz.
// The FIFO retains {chip,address,data} until an actual YM enable and
// inserts an idle YM enable between writes so wr_n returns high.
// Overflow is sticky/fatal to qualification: do NOT silently skip writes.
// Not validated as physical YM bus electrical timing or fitted hardware.
module diamrun_ym2203_write_queue #(
    parameter integer DEPTH=16
)(
    input wire clk_sys,
    input wire reset,
    input wire cen_ym_1p5,
    input wire ym0_write,
    input wire ym1_write,
    input wire ym_reg_addr,
    input wire [7:0] write_data,
    output wire [7:0] ym_data,
    output wire ym_addr,
    output wire ym0_cs_n,
    output wire ym1_cs_n,
    output wire ym_wr_n,
    output reg overflow_sticky,
    output reg [31:0] enqueued,
    output reg [31:0] committed,
    output reg [31:0] committed0,
    output reg [31:0] committed1,
    output reg [$clog2(DEPTH+1)-1:0] queued
);
    localparam integer PTR_W=$clog2(DEPTH);
    reg [9:0] mem [0:DEPTH-1];
    reg [PTR_W-1:0] rp,wp;
    reg gap;
    wire [9:0] head_word=mem[rp];
    assign ym_addr=head_word[8];
    assign ym_data=head_word[7:0];
    wire active = !reset && !overflow_sticky && queued!=0 && !gap;
    assign ym0_cs_n = !(active && !head_word[9]);
    assign ym1_cs_n = !(active && head_word[9]);
    assign ym_wr_n = !active;
    wire retire = active && cen_ym_1p5;
    wire input_valid = ym0_write || ym1_write;
    wire double_write = ym0_write && ym1_write;
    wire space_available=(queued < DEPTH) || retire;
    wire accept = !reset && !overflow_sticky && input_valid &&
                  !double_write && space_available;
    wire fault = !reset && !overflow_sticky && input_valid &&
                (double_write || !space_available);
    initial begin
      if(DEPTH<2 || (DEPTH & (DEPTH-1))!=0)
         $error("YM staging DEPTH must be power of 2 >=2");
    end
    always @(posedge clk_sys) begin
      if(reset) begin
        overflow_sticky<=0;
        rp<=0;wp<=0;queued<=0;gap<=0;
        enqueued<=0;committed<=0;committed0<=0;committed1<=0;
      end else begin
        if(fault) overflow_sticky<=1;
        if(accept) begin
          mem[wp]<={ym1_write,ym_reg_addr,write_data};
          wp<=wp+1'b1;
          enqueued<=enqueued+1'b1;
        end
        if(cen_ym_1p5) begin
          if(retire) begin
            rp<=rp+1'b1;
            committed<=committed+1'b1;
            if(head_word[9]) committed1<=committed1+1'b1;
            else committed0<=committed0+1'b1;
            gap<=1;
          end else if(gap) gap<=0;
        end
        if(accept && !retire) queued<=queued+1'b1;
        else if(retire && !accept) queued<=queued-1'b1;
      end
    end
endmodule

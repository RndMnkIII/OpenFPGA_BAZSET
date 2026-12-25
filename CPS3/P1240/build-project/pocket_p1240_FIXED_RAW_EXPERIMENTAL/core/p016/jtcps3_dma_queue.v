/* CPS3 asynchronous-DMA trigger queue.
 *
 * MAME executes Character and Palette DMA synchronously, even while the
 * emulated DMA status bit is already set. FPGA engines are asynchronous and
 * substantially longer lived, so dropping writes while engine_busy loses
 * complete asset loads. This small FIFO preserves trigger order and presents
 * one-cycle go pulses whenever the selected engine becomes idle.
 */
module jtcps3_dma_queue #(
    parameter AW=22,
    // Red Earth can issue twelve large activations in thirteen frames while
    // loading a stage.  Keep enough elasticity for that burst plus later
    // small animation uploads; synthesis maps this 64x22 FIFO cheaply.
    parameter DEPTH=64,
    parameter PW=6
)(
    input             rst,
    input             clk,
    input             req,
    input      [AW-1:0] req_addr,
    input             engine_busy,
    output reg        go,
    output reg [AW-1:0] run_addr,
    output            work,
    output reg        overflow,
    output     [PW:0] pending,
    output             req_event
);

// SoCKit already uses all 553 M10Ks.  Both instantiated FIFOs are deliberately
// shallow (64x22 Character and 64x81 effective Palette after constant folding)
// and fit comfortably in MLABs; leaving AUTO made Quartus spend an unavailable
// extra M10K on Palette and fail every fitter seed.
(* ramstyle = "M10K" *) reg [AW-1:0] fifo[0:DEPTH-1];
reg [PW-1:0] rp, wp;
reg [PW:0] count;
reg req_l;
// CPU register writes are level-held until cache_ok.  Convert that bus
// transaction into exactly one queue event; otherwise a two/three-cycle
// internal acknowledge duplicates the complete Character-DMA job.
assign req_event = req & ~req_l;
wire dispatch = !engine_busy && !go && count!=0;

assign pending = count;
assign work = engine_busy | go | (count!=0) | req_event;

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        go<=0; run_addr<=0; rp<=0; wp<=0; count<=0; overflow<=0; req_l<=0;
    end else begin
        req_l<=req;
        go<=0;
        // Keep overflow visible while queued/active work is being drained, but
        // recover automatically afterwards.  A permanently sticky overflow
        // blocked the sprite snapshot gate forever and left the SH-2 frozen.
        if( count==0 && !engine_busy && !req_event ) overflow<=0;
        case( {req_event,dispatch} )
        2'b01: begin
            run_addr<=fifo[rp]; rp<=rp+1'b1; count<=count-1'b1; go<=1;
        end
        2'b10: begin
            if( !engine_busy && !go && count==0 ) begin
                run_addr<=req_addr; go<=1;
            end else if( count<DEPTH ) begin
                fifo[wp]<=req_addr; wp<=wp+1'b1; count<=count+1'b1;
            end else overflow<=1;
        end
        2'b11: begin
            // Consume the oldest and append the simultaneous new request.
            run_addr<=fifo[rp]; rp<=rp+1'b1; go<=1;
            fifo[wp]<=req_addr; wp<=wp+1'b1;
        end
        default: ;
        endcase
    end
end
endmodule

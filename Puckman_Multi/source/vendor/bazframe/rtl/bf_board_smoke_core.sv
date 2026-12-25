// Original synthetic diagnostic source. Not a game, PLL, scaler, or pin
// driver: all outputs are synchronous to the single supplied real clock.
// Keep rst tied to local platform reset, NOT image/game reset, so diagnostic
// raster cadence continues during game/session resets. The input button is
// already synchronized; a frame-boundary snapshot prevents tearing.
module bf_board_smoke_core #(
    parameter integer PIXEL_NUM=1, PIXEL_DEN=1,
    parameter integer H_FRONT=4, H_SYNC=8, H_BACK=8, H_ACTIVE=320,
    parameter integer V_SYNC=2, V_BACK=18, V_ACTIVE=240, V_FRONT=2,
    parameter bit ENABLE_PCM=0,
    parameter integer PCM_NUM=8, PCM_DEN=12375
)(
    input wire clk,rst,button_pressed,
    output wire pixel_ce,frame_start,raster_qualified,
    output wire hs,vs,hblank,vblank,
    output reg [23:0] rgb,
    output reg frame_heartbeat,
    output wire sample_valid,
    output wire signed [15:0] left,right
);
    // At unit CE rate, four ticks preceding HS guarantee the conservative
    // VS/HS separation. Two intervening blank ticks after HS guarantee HS/DE
    // spacing even with a one-tick native HS. The whole previous line ends
    // before the next sync. Bounded dimensions avoid signed total overflow.
    localparam integer HT=H_FRONT+H_SYNC+H_BACK+H_ACTIVE;
    localparam integer VT=V_SYNC+V_BACK+V_ACTIVE+V_FRONT;
    localparam integer HA=H_FRONT+H_SYNC+H_BACK, VA=V_SYNC+V_BACK;
    localparam integer XW=HT<2?1:$clog2(HT), YW=VT<2?1:$clog2(VT);
    localparam integer MARK_W=H_ACTIVE<8?1:H_ACTIVE/8;
    localparam integer MARK_H=V_ACTIVE<8?1:V_ACTIVE/8;
    initial if(PIXEL_NUM<1 || PIXEL_DEN<PIXEL_NUM ||
               PCM_NUM<1 || PCM_DEN<PCM_NUM ||
               H_FRONT<4 || H_SYNC<1 || H_BACK<2 || H_ACTIVE<2 ||
               V_SYNC<1 || V_BACK<1 || V_ACTIVE<2 || V_FRONT<1 ||
               H_FRONT>32767 || H_SYNC>32767 || H_BACK>32767 || H_ACTIVE>32767 ||
               V_SYNC>32767 || V_BACK>32767 || V_ACTIVE>32767 || V_FRONT>32767 ||
               HT>65535 || VT>65535)
        $fatal(1,"Invalid board smoke raster or cadence");
    reg [XW-1:0] x;
    reg [YW-1:0] y;
    reg preroll,button_latched;
    wire pixel_tick;
    bf_clock_enable #(.NUM(PIXEL_NUM),.DEN(PIXEL_DEN)) pixel_rate(
        .clk(clk),.rst(rst),.run(1'b1),.tick(pixel_tick));
    // One inactive native sample after reset allows the emitter to observe a
    // real VS rising edge, even on the very first frame. No fictitious VS.
    assign pixel_ce=pixel_tick && !rst;
    assign raster_qualified=!rst && !preroll;
    assign frame_start=pixel_ce && raster_qualified && x==0 && y==0;
    assign hs=raster_qualified && x>=XW'(H_FRONT) && x<XW'(H_FRONT+H_SYNC);
    assign vs=raster_qualified && y<YW'(V_SYNC);
    assign hblank=!raster_qualified || x<XW'(HA);
    assign vblank=!raster_qualified || y<YW'(VA) || y>=YW'(VA+V_ACTIVE);
    always @(posedge clk) begin
        if(rst)begin
            x<=0;y<=0;preroll<=1;frame_heartbeat<=0;button_latched<=0;
        end else if(pixel_ce) begin
            if(preroll)preroll<=0;
            else begin
                if(frame_start)begin
                    frame_heartbeat<=~frame_heartbeat;
                    button_latched<=button_pressed;
                end
                if(x==XW'(HT-1))begin
                    x<=0;
                    if(y==YW'(VT-1))y<=0;
                    else y<=y+1'b1;
                end else x<=x+1'b1;
            end
        end
    end

    // Four solid primary/white quadrants reveal channel swaps and geometry.
    // Upper-left frame-latched button marker: cyan idle, magenta pressed.
    // Upper-right heartbeat marker: alternating white and dark gray.
    // No framebuffer, RAM, multiplication, or variable division.
    always @* begin
        rgb=0;
        if(!hblank && !vblank)begin
            if(y<YW'(VA+MARK_H) && x<XW'(HA+MARK_W))
                rgb=button_latched?24'hff00ff:24'h00ffff;
            else if(y<YW'(VA+MARK_H) && x>=XW'(HT-MARK_W))
                rgb=frame_heartbeat?24'hffffff:24'h202020;
            else if(y<YW'(VA+V_ACTIVE/2))
                rgb=x<XW'(HA+H_ACTIVE/2)?24'hff0000:24'h00ff00;
            else
                rgb=x<XW'(HA+H_ACTIVE/2)?24'h0000ff:24'hffffff;
        end
    end

    generate if(ENABLE_PCM)begin : g_pcm
        wire pcm_tick;
        reg [5:0] tone_phase;
        bf_clock_enable #(.NUM(PCM_NUM),.DEN(PCM_DEN)) sample_rate(
            .clk(clk),.rst(rst),.run(1'b1),.tick(pcm_tick));
        assign sample_valid=pcm_tick && !rst;
        always @(posedge clk)
            if(rst)tone_phase<=0;
            else if(sample_valid)tone_phase<=tone_phase+1'b1;
        // Distinct signed levels and square-wave periods expose swapping,
        // clipping and framing errors. Tones are diagnostic, not game sound.
        assign left=rst?16'sd0:(tone_phase[4]?-16'sd2048:16'sd2048);
        assign right=rst?16'sd0:(tone_phase[5]?16'sd1024:-16'sd1024);
    end else begin : g_silent
        assign sample_valid=0;
        assign left=0;
        assign right=0;
    end endgenerate
endmodule

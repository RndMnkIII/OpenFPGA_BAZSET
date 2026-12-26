// PR2 local idle APF raster and guarded, frame-boundary handoff.
// Independent of guest reset. APF default slot 0 = 640x240 in video.json.
// 53.693175 MHz / (3413 * 262) = ~60.05 Hz. One sacrificial lead line,
// then 240 real lines (APF scaler drops first line after VS).
// No diagnostic content counters are asserted for synthetic pixels.
module pr2_apf_idle_mux #(
 parameter integer H_TOTAL=3413,V_TOTAL=262, PIXELS=640,PIX_DIV=5,
 parameter integer X_START=100, ACTIVE_LINES=240, HS_AT=4,
 parameter integer G_MIN_HS=200,G_MAX_HS=700,G_MIN_CONTENT=1,
 parameter integer G_MAX_CONTENT=700, FRAME_LIMIT=2100000
)(
 input wire clk,rst,blocked,
 input wire g_hs,g_vs,g_de,g_skip,g_content_de,
 input wire [23:0] g_rgb,
 output reg hs=0, output reg vs=0, output reg de=0, output reg skip=0, output reg content_de=0,
 output reg [23:0] rgb=0,
 output reg using_guest=0,
 (* preserve, dont_merge *) output reg [3:0] diagnostic_video_bits=0
);
 localparam integer X_END=X_START+PIXELS*PIX_DIV;
 localparam integer LAST_DATA=ACTIVE_LINES+1;
 localparam integer HC_W=$clog2(H_TOTAL), VC_W=$clog2(V_TOTAL);
 localparam integer PIX_W=$clog2(PIX_DIV+1), AGE_W=$clog2(FRAME_LIMIT+1);
 localparam [AGE_W-1:0] AGE_LIMIT=FRAME_LIMIT;
 // WAIT timeout is checked only on a horizontal terminal edge. On the
 // n-th WAIT line terminal edge, old age=min(FRAME_LIMIT,n*H_TOTAL-1).
 // Therefore the exact terminal edge is floor(FRAME_LIMIT/H_TOTAL)+1.
 localparam integer WAIT_LINES=FRAME_LIMIT/H_TOTAL+1;
 localparam integer WAIT_W=(WAIT_LINES<=1)?1:$clog2(WAIT_LINES);
 localparam [WAIT_W-1:0] WAIT_LAST=WAIT_LINES-1;
 localparam [1:0] IDLE=0,WAIT_GUEST=1,GUEST=2,RECOVER=3;
 reg [1:0] state=IDLE;
 reg [HC_W-1:0] x=0;
 reg [VC_W-1:0] y=0;
 reg [PIX_W-1:0] pxdiv=0;
 reg [AGE_W-1:0] age=0;
 reg [WAIT_W-1:0] wait_lines=0;
 reg [2:0] recovery=0;
 reg frame_seen=0, g_content_d=0, g_hs_d=0, g_vs_d=0;
 reg [1:0] good=0;
 reg [9:0] hs_count=0, content_count=0;
 wire guest_vs_edge=g_vs&&!g_vs_d;
 wire guest_timing_good=frame_seen&&hs_count>=G_MIN_HS&&hs_count<=G_MAX_HS;
 wire guest_frame_good=guest_timing_good&&
                       content_count>=G_MIN_CONTENT&&content_count<=G_MAX_CONTENT;
 wire qualified_guest=good>=2&&!blocked;
 wire valid_handoff=qualified_guest&&guest_vs_edge&&guest_frame_good&&!g_de&&!g_hs;
 always @(posedge clk) begin
   if(rst) diagnostic_video_bits<=0;
   else if(!blocked) begin
     if(guest_vs_edge) begin
       diagnostic_video_bits[0]<=1;
       if(guest_timing_good) diagnostic_video_bits[1]<=1;
       if(guest_frame_good) diagnostic_video_bits[2]<=1;
     end
     if(using_guest) diagnostic_video_bits[3]<=1;
   end
 end
 wire data_line=y>=1&&y<=LAST_DATA;
 wire idle_de=data_line&&x>=X_START&&x<X_END;
 wire idle_eol=data_line&&x==X_END;
 // Guest age is zeroed or incremented only until AGE_LIMIT.
 // Equality suffices at this invariant bound (no greater-than carry chain).
 wire guest_stale=age==AGE_LIMIT;
 // Recognizable fixed signature, no extra register, CDC or stage logic.
 // Draw two unequal bright cyan horizontal rectangles on black only
 // during emitted idle DE. The first sacrificial line stays black.
 wire fixed_marker=idle_de&&
   ((y>=106&&y<118&&x>=X_START+64*PIX_DIV&&x<X_START+576*PIX_DIV)||
    (y>=126&&y<138&&x>=X_START+256*PIX_DIV&&x<X_START+384*PIX_DIV));
 always @(posedge clk) begin
  if (rst) begin
   state<=IDLE;x<=0;y<=0;pxdiv<=0;age<=0;wait_lines<=0;recovery<=0;
   hs<=0;vs<=0;de<=0;skip<=0;rgb<=0;content_de<=0;using_guest<=0;
   good<=0;frame_seen<=0;g_content_d<=0;g_hs_d<=0;g_vs_d<=0;
   hs_count<=0;content_count<=0;
  end else begin
   // Wait for two fully observed, consecutive guest fields with plausible
   // line counts. Keep observing even while the synthetic raster runs.
   g_content_d<=g_content_de;g_hs_d<=g_hs;g_vs_d<=g_vs;
   if(blocked) begin
    good<=0;frame_seen<=0;age<=0;hs_count<=0;content_count<=0;
   end else if(guest_vs_edge) begin
    if(guest_frame_good)begin if(good!=2'd3)good<=good+1'b1;end
    else good<=0;
    frame_seen<=1;age<=0;hs_count<=0;content_count<=0;
   end else begin
    if(age!=AGE_LIMIT)age<=age+1'b1;
    else begin good<=0;frame_seen<=0;end
    if(g_hs&&!g_hs_d&&hs_count!=1023)hs_count<=hs_count+1'b1;
    if(!g_content_de&&g_content_d&&content_count!=1023)content_count<=content_count+1'b1;
   end
   // Output flops remove asynchronous/combinational pin switching.
   hs<=0;vs<=0;de<=0;skip<=0;rgb<=0;content_de<=0;using_guest<=0;
   case(state)
    IDLE,WAIT_GUEST: begin
     // A full idle active field is completed before entering wait.
     // Continue horizontal sync in vertical blank until next qualified
     // guest VS, itself output with all original APF frame feature bits.
     if(state==WAIT_GUEST&&valid_handoff)begin
      state<=GUEST;using_guest<=1;hs<=g_hs;vs<=g_vs;de<=g_de;
      skip<=g_skip;rgb<=g_rgb;content_de<=g_content_de;
     end else begin
      hs<=x==HS_AT;
      vs<=state==IDLE&&x==0&&y==0;
      de<=idle_de;skip<=idle_de&&pxdiv!=0;
      if(fixed_marker)rgb<=24'h00FFFF;
      if(idle_eol)rgb<=24'h000000; // EOL scaler slot 0, exact APF encoding.
      if(x==X_START-1)pxdiv<=0;
      else if(idle_de)begin if(pxdiv==PIX_DIV-1)pxdiv<=0;else pxdiv<=pxdiv+1'b1;end
      if(x==H_TOTAL-1)begin
       x<=0;pxdiv<=0;
       if(state==WAIT_GUEST)begin
        // Bounded extension of vertical blank; never freeze indefinitely.
        if(blocked||!qualified_guest||wait_lines==WAIT_LAST)begin state<=IDLE;y<=0;end
        else wait_lines<=wait_lines+1'b1;
       end else if(y==LAST_DATA&&qualified_guest)begin
        state<=WAIT_GUEST;y<=y+1'b1;wait_lines<=0;
       end else if(y==V_TOTAL-1)y<=0;
       else y<=y+1'b1;
      end else x<=x+1'b1;
     end
    end
    GUEST: begin
     // Loss of guest timing/reset may be mid-frame. Immediately stop
     // displaying guest pixels, then emit a fresh explicit idle VS after
     // a fixed quiet guard. Do not fake completion of an interrupted line.
     if(blocked||guest_stale||(guest_vs_edge&&!guest_timing_good&&good==0))begin
      state<=RECOVER;recovery<=0;x<=0;y<=0;pxdiv<=0;
     end else begin
      using_guest<=1;hs<=g_hs;vs<=g_vs;de<=g_de;skip<=g_skip;
      rgb<=g_rgb;content_de<=g_content_de;
     end
    end
    default: begin
     if(recovery==7)begin state<=IDLE;x<=0;y<=0;pxdiv<=0;end
     else recovery<=recovery+1'b1;
    end
   endcase
  end
 end
endmodule


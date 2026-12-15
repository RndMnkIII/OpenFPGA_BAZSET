// M363 GP2 EEPROM HPS manual Save: 60Hz native-frame fail timeout,
// strict rising HPS upload AFTER user click, no false Save OK on other
// overlapping automatic uploads; original R77 untouched.
module gp2_eeprom_manual_save_m363 #(
 parameter [9:0] MAX_WAIT_FRAMES=10'd600
)(
 input wire clk,reset,active,frame_tick,
 input wire save_button,hps_index2_upload,hps_auto_pending,hps_upload_stale,
 output reg request=0,
 output reg completed=0,
 output reg refused=0
);
localparam IDLE=2'd0,AWAIT_UPLOAD=2'd1,AWAIT_END=2'd2,WAIT_PREEXISTING_UPLOAD=2'd3;
reg [1:0] state=IDLE;
reg [9:0] wait_frames=0;
reg save_d=0,upload_d=0;
wire save_edge=save_button&&!save_d;
wire upload_rise=hps_index2_upload&&!upload_d;
wire upload_fall=!hps_index2_upload&&upload_d;
always @(posedge clk)begin
 completed<=0;refused<=0;
 if(reset||!active)begin
  request<=0;state<=IDLE;wait_frames<=0;
  save_d<=0;upload_d<=0;
 end else begin
  save_d<=save_button;
  upload_d<=hps_index2_upload;
  case(state)
   IDLE:begin
    request<=0;wait_frames<=0;
    if(save_edge)begin
     // Autostart EEPROM upload must not satisfy a subsequent MANUAL
     // save. Defer until any queued/prior upload drains; issue its OWN
     // later HPS request and await ONLY that new upload edge.
     if(hps_auto_pending)begin
      request<=0;state<=WAIT_PREEXISTING_UPLOAD;
     end else begin
      request<=1;state<=AWAIT_UPLOAD;
     end
    end
   end
   WAIT_PREEXISTING_UPLOAD:begin
    request<=0;
    if(!hps_auto_pending)begin
     request<=1;state<=AWAIT_UPLOAD;wait_frames<=0;
    end else if(frame_tick)begin
     if(wait_frames>=MAX_WAIT_FRAMES-1'b1)begin
      request<=0;state<=IDLE;wait_frames<=0;refused<=1;
     end else wait_frames<=wait_frames+1'b1;
    end
   end
   AWAIT_UPLOAD:begin
    if(upload_rise)state<=AWAIT_END;
    else if(frame_tick)begin
     if(wait_frames>=MAX_WAIT_FRAMES-1'b1)begin
      request<=0;state<=IDLE;wait_frames<=0;refused<=1;
     end else wait_frames<=wait_frames+1'b1;
    end
   end
   AWAIT_END:begin
    if(upload_fall)begin
     if(hps_upload_stale)begin
      // Manual upload transferred an out-of-date EEPROM snapshot.
      // Do not claim Save OK. Wait while GP2's sticky dirty flag
      // forces an automatic fresh backup, then request a DISTINCT
      // user manual HPS index2 upload before showing Save OK.
      request<=0;state<=WAIT_PREEXISTING_UPLOAD;wait_frames<=0;
     end else begin
      request<=0;state<=IDLE;wait_frames<=0;completed<=1;
     end
    end else if(frame_tick)begin
     if(wait_frames>=MAX_WAIT_FRAMES-1'b1)begin
      request<=0;state<=IDLE;wait_frames<=0;refused<=1;
     end else wait_frames<=wait_frames+1'b1;
    end
   end
   default:begin state<=IDLE;request<=0;wait_frames<=0;end
  endcase
 end
end
endmodule

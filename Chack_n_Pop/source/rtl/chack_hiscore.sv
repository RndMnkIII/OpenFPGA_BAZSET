// SPDX-License-Identifier: GPL-3.0-or-later
// Authentic MAME 0.289 hiscore.dat chaknpop:
// @:maincpu,program,8449,1f,04,00
// @:maincpu,program,8466,1,14,14  (inside the 31-byte score block)
// Safe bounded 31-byte NVRAM, quiet restore only after live game's 3 sentinels.
// Native Z80 must be stalled during RAM snapshot/inject, never during HPS I/O.
module chack_hiscore(
 input logic clk,reset,rom_ready,save_req,
 input logic ioctl_download,ioctl_wr,ioctl_upload,
 input logic [15:0] ioctl_index,
 input logic [26:0] ioctl_addr,
 input logic [7:0] ioctl_dout,
 output logic [7:0] ioctl_din,
 output logic upload_req,
 output wire hold_game,
 output wire [10:0] ram_addr,
 input logic [7:0] ram_dout,
 output wire ram_wr,
 output wire [7:0] ram_wdata,
 output logic save_done,save_refused,restored,table_ready
);
 localparam integer N=31;
 (* ramstyle="M10K" *) logic [7:0] saved[0:N-1];
 // Quartus 17 demands enum literals match the 4-bit base type exactly.
 typedef enum logic [3:0] {WAIT=4'd0,C0SET=4'd1,C0GET=4'd2,C1SET=4'd3,C1GET=4'd4,
  C2SET=4'd5,C2GET=4'd6,RESTORE=4'd7,SNAP_SET=4'd8,SNAP_GET=4'd9,SNAP_TEST=4'd10,
  UP_REQ=4'd11,UP_WAIT=4'd12,UP_DONE=4'd13} mode_t;
 mode_t mode=WAIT;
 logic [5:0] offset=0;
 logic [15:0] timer=0;
 logic save_edge=0,save_pending=0,loaded=0,dl_active=0;
 logic [5:0] next_addr=0;
 wire download_nv=ioctl_download && ioctl_index==16'd2;
 wire loading_byte=download_nv && ioctl_wr;
 wire live_good=(saved[0]==8'h04 && saved[29]==8'h14 && saved[30]==8'h00);
 assign hold_game=(mode==RESTORE || mode==SNAP_SET || mode==SNAP_GET);
 assign ram_addr= (mode==C0SET || mode==C0GET)?11'h449:
                  (mode==C1SET || mode==C1GET)?11'h466:
                  (mode==C2SET || mode==C2GET)?11'h467:
                   11'h449+{5'd0,offset};
 assign ram_wr=(mode==RESTORE);
 assign ram_wdata=saved[offset];
 always_ff @(posedge clk)begin
  ioctl_din<=((ioctl_addr<27'd31)?saved[ioctl_addr[4:0]]:8'h00);
  save_done<=0;
  save_refused<=0;
  save_edge<=save_req;
  if(save_req && !save_edge)save_pending<=1;
  if(!download_nv && dl_active) dl_active<=0;
  if(loading_byte)begin
   if(ioctl_addr==0)begin
    loaded<=0;dl_active<=1;next_addr<=1;
    saved[0]<=ioctl_dout;
   end else if(dl_active && ioctl_addr=={21'd0,next_addr} && ioctl_addr<N)begin
    saved[ioctl_addr[4:0]]<=ioctl_dout;
    next_addr<=next_addr+1;
    if(ioctl_addr==N-1)begin
      loaded<=1;dl_active<=0;
    end
   end else begin
    loaded<=0;dl_active<=0;
   end
  end
  if(reset)begin
   mode<=WAIT;timer<=0;offset<=0;
   restored<=0;upload_req<=0;table_ready<=0;save_pending<=0;
  end else begin
   case(mode)
    WAIT:begin
      timer<=timer+1;
      if(rom_ready && (&timer || save_pending || (loaded && !restored)))mode<=C0SET;
    end
    C0SET:mode<=C0GET;
    C0GET:begin
      if(ram_dout==8'h04)mode<=C1SET;
      else begin
       table_ready<=0;mode<=WAIT;
       if(save_pending)begin save_pending<=0;save_refused<=1;end
      end
    end
    C1SET:mode<=C1GET;
    C1GET:begin
      if(ram_dout==8'h14)mode<=C2SET;
      else begin
       table_ready<=0;mode<=WAIT;
       if(save_pending)begin save_pending<=0;save_refused<=1;end
      end
    end
    C2SET:mode<=C2GET;
    C2GET:begin
      if(ram_dout==8'h00)begin
       table_ready<=1;offset<=0;
       if(loaded && !restored && live_good)mode<=RESTORE;
       else if(save_pending)begin save_pending<=0;mode<=SNAP_SET;end
       else mode<=WAIT;
      end else begin
       table_ready<=0;mode<=WAIT;
       if(save_pending)begin save_pending<=0;save_refused<=1;end
      end
    end
    RESTORE:begin
      if(offset==N-1)begin restored<=1;mode<=WAIT;end
      else offset<=offset+1;
    end
    SNAP_SET:mode<=SNAP_GET;
    SNAP_GET:begin
      saved[offset]<=ram_dout;
      if(offset==N-1)mode<=SNAP_TEST;
      else begin offset<=offset+1;mode<=SNAP_SET;end
    end
    SNAP_TEST:begin
      if(live_good)mode<=UP_REQ;
      else begin save_refused<=1;mode<=WAIT;end
    end
    UP_REQ:begin loaded<=1;upload_req<=1;mode<=UP_WAIT;end
    UP_WAIT:if(ioctl_upload)begin upload_req<=0;mode<=UP_DONE;end
    UP_DONE:if(!ioctl_upload)begin save_done<=1;mode<=WAIT;end
    default:mode<=WAIT;
   endcase
  end
 end
endmodule

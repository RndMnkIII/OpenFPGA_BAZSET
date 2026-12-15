// U77 atomic bundled-game-ID CDC for original MiSTer ROM uploads.
// clk48 latches game ID only on completed ROM0 upload; 96MHz receives
// mailbox payload only after a *synchronized request toggle*. Source
// holds payload stable until destination synchronously acknowledges it.
// A change of game ID WITHOUT a new ROM upload fails closed (no old
// game authorization). Normal uploader asserts rom_loaded low between
// new games, including same-game reload, and each re-upload gets epoch++.
// No per-bit separately-synchronized game-ID output or invented ROM bytes.
`timescale 1ns/1ps
`default_nettype none
module kaneko_unified_rom_epoch_96(
 input wire clk48,input wire clk96,input wire por_reset,
 input wire rom_loaded_48,input wire [7:0] game_id_48,
 output wire rom_loaded_96,output reg [7:0] game_id_96=0,
 output reg [15:0] rom_epoch=0
);
 reg loaded_d48=0,invalid48=0,pending48=0;
 reg [7:0] observed_id48=0,pending_id48=0,mailbox_id48=0;
 reg request_toggle48=0;
 (* async_reg="true" *) reg ack_meta48=0,ack_sync48=0;
 reg ack_toggle96=0;
 (* async_reg="true" *) reg req_meta96=0,req_sync96=0;
 (* async_reg="true" *) reg live_meta96=0,live_sync96=0;
 (* async_reg="true" *) reg valid_meta96=0,valid_sync96=0;
 reg consumed_toggle96=0,epoch_valid96=0;
 wire live_source48=rom_loaded_48 && !invalid48;
 always @(posedge clk48)begin
  if(por_reset)begin
   loaded_d48<=0;invalid48<=0;pending48<=0;
   observed_id48<=0;pending_id48<=0;mailbox_id48<=0;
   request_toggle48<=0;ack_meta48<=0;ack_sync48<=0;
  end else begin
   ack_meta48<=ack_toggle96;
   ack_sync48<=ack_meta48;
   loaded_d48<=rom_loaded_48;
   if(!rom_loaded_48)begin
    invalid48<=0;pending48<=0;
   end else if(!loaded_d48)begin
    observed_id48<=game_id_48;
    pending_id48<=game_id_48;
    pending48<=1;
    invalid48<=0;
   end else if(game_id_48!=observed_id48)begin
    // A game ID transition while loaded is prohibited: no 96MHz grant.
    invalid48<=1;
   end
   if(pending48 && request_toggle48==ack_sync48 &&
      rom_loaded_48 && !invalid48 && game_id_48==pending_id48)begin
    mailbox_id48<=pending_id48;
    request_toggle48<=~request_toggle48;
    pending48<=0;
   end
  end
 end
 always @(posedge clk96)begin
  if(por_reset)begin
   req_meta96<=0;req_sync96<=0;consumed_toggle96<=0;
   ack_toggle96<=0;live_meta96<=0;live_sync96<=0;
   valid_meta96<=0;valid_sync96<=0;
   game_id_96<=0;rom_epoch<=0;epoch_valid96<=0;
  end else begin
   req_meta96<=request_toggle48;req_sync96<=req_meta96;
   live_meta96<=rom_loaded_48;live_sync96<=live_meta96;
   valid_meta96<=live_source48;valid_sync96<=valid_meta96;
   if(!live_sync96 || !valid_sync96)
    epoch_valid96<=0;
   if(req_sync96!=consumed_toggle96)begin
    consumed_toggle96<=req_sync96;
    ack_toggle96<=req_sync96;
    // Captured 48MHz game payload was held stable BEFORE request
    // toggle crossed two synchronizers, so data sampling is atomic.
    if(live_sync96 && valid_sync96)begin
     game_id_96<=mailbox_id48;
     rom_epoch<=rom_epoch+16'd1;
     epoch_valid96<=1;
    end
   end
  end
 end
 assign rom_loaded_96=live_sync96 && valid_sync96 && epoch_valid96;
endmodule
`default_nettype wire

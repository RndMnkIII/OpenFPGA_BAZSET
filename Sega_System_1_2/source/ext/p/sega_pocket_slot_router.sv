// Eight-byte header: ASCII S1, 4 mode bytes (least significant first), 2 DIP bytes.
// All input signals are synchronous to clk. Reset starts a new transaction.
// Bytes must be ordered, exactly once, at addresses 0 through TOTAL_BYTES-1.
// Complete is only valid on a separate cycle after the last byte; duplicate
// completion after acceptance is harmless. Any malformed transfer latches
// error and blocks writes until reset. Header fields become visible atomically
// with ready. Already written payload bytes are not rolled back: the consumer
// must hold the board in reset until ready, and fully overwrite on reload.
module sega_pocket_slot_router #(parameter integer PAYLOAD_BYTES=524288, DIP_HEADER_BUNDLE=0)(
 input wire clk, reset, byte_wr, complete,
 input wire [26:0] byte_addr,
 input wire [7:0] byte_data,
 output reg ready, error,
 output wire [31:0] sysmode,
 output wire [7:0] dip0, dip1,
 output wire rom_write,
 output wire [24:0] rom_addr,
 output wire [7:0] rom_byte
);
 localparam integer TOTAL_BYTES=PAYLOAD_BYTES+8;
 localparam integer COUNT_WIDTH=$clog2(TOTAL_BYTES+1);
 reg [COUNT_WIDTH-1:0] count;
 wire [26:0] count_addr={{(27-COUNT_WIDTH){1'b0}},count};
 localparam [COUNT_WIDTH-1:0] LAST_COUNT=TOTAL_BYTES;
 reg [31:0] staged_mode;
 reg [7:0] staged_dip0,staged_dip1;
 wire header_ok=(count!=0||byte_data==8'h53) && (count!=1||byte_data==8'h31);
 wire accept=byte_wr && !complete && !reset && !error && !ready &&
             byte_addr==count_addr && count<LAST_COUNT && header_ok;
 wire malformed_byte=byte_wr && !accept;
 wire malformed_finish=complete && !ready && (byte_wr || count!=LAST_COUNT);
 assign sysmode=ready ? staged_mode : 32'd0;
 // Live host capture is gated by durable setup_done; send unmasked immutable defaults.
 // Other consumers retain the existing ready-mask contract.
 assign dip0=(DIP_HEADER_BUNDLE||ready) ? staged_dip0 : 8'hff;
 assign dip1=(DIP_HEADER_BUNDLE||ready) ? staged_dip1 : 8'hff;
 assign rom_write=accept && count>=8;
 assign rom_addr=rom_write ? count_addr[24:0]-25'd8 : 25'd0;
 assign rom_byte=byte_data;
 always @(posedge clk) begin
   if(reset) begin
     count<=0; ready<=0; error<=0;

     staged_mode<=0; staged_dip0<=8'hff; staged_dip1<=8'hff;
   end else if (error || malformed_byte || malformed_finish) begin
     ready<=0; error<=1;

   end else if(accept) begin
     count<=count+1'b1;
     case(count)
       2: staged_mode[7:0]<=byte_data;
       3: staged_mode[15:8]<=byte_data;
       4: staged_mode[23:16]<=byte_data;
       5: staged_mode[31:24]<=byte_data;
       6: staged_dip0<=byte_data;
       7: staged_dip1<=byte_data;
     endcase
   end else if(complete && !ready) begin
     ready<=1;

   end
 end
endmodule


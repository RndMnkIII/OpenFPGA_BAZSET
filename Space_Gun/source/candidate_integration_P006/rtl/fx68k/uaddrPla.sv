//
// FX68K
//
// Opcode to uaddr entry routines (A2-A2-A3) PLA
//

`timescale 1 ns / 1 ns

`define NMA_BITS   10

`define SFTM1 'h3C7
`define SRRW1 'h382
`define SRIW1 'h381
`define SRRL1 'h386
`define SRIL1 'h385
`define BSRI1 'h089
`define BSRW1 'h0A9
`define BBCI1 'h308
`define BBCW1 'h068
`define RLQL1 'h23B
`define ADRW1 'h006
`define PINW1 'h21C
`define PDCW1 'h103
`define ADSW1 'h1C2
`define AIXW0 'h1E3
`define ABWW1 'h00A
`define ABLW1 'h1E2
`define TRAP1 'h1D0
`define LINK1 'h30B
`define UNLK1 'h119
`define LUSP1 'h2F5
`define SUSP1 'h230
`define TRPV1 'h06D
`define RSET1 'h3A6
`define B 'h363
`define STOP1 'h3A2
`define RTR1 'h12A
`define RTS1 'h126


module pla_lined(
   input [3:0] movEa,
   input [3:0] col,

   input [15:0] opcode,
   input [15:0] lineBmap,
   
   output palIll,
   output logic [`NMA_BITS-1:0] plaA1,
   output logic [`NMA_BITS-1:0] plaA2,
   output logic [`NMA_BITS-1:0] plaA3
   );

   wire [3:0] line = opcode[ 15:12];
   wire [2:0] row86 = opcode[8:6];
   
   logic [15:0] arIll;
   logic [`NMA_BITS-1:0] arA1[ 15:0];
   logic [`NMA_BITS-1:0] arA23[ 15:0];
   logic [`NMA_BITS-1:0] scA3;

   logic illMisc;
   logic [`NMA_BITS-1:0] a1Misc;
   
   /*
   reg [`NMA_BITS-1:0] lineMask[ 15:0];  
   always_comb begin
       integer i;
       for( i = 0; i < 16; i = i + 1)
         lineMask[i] = { 16{lineBmap[ i]}};
   end
   */


   // P005 exact EA-column factoring. Shared truth tables; no clock or latency change.
   // Pure shared table: evaluate in the SAME consumer event as original col.
   // A separate always_comb decode adds a delta and can change retained fields
   // when an outer opcode case has no X/Z match.
   function automatic [196:0] pla_col_lookup(input [3:0] selected_col);
      case (selected_col)
         4'd0: pla_col_lookup = 197'bxxxxxxx000000000000xxxx00000000000000000000000000000000000000000000000xxxxxxxxxxxxx000xxxxx000000000000000000xx0000000000000000000000000000x0000000000xx00000000000000000000000000x0000000000xxxxxxx0;
         4'd1: pla_col_lookup = 197'b0000000100111101100xxxx0xxxxxx111110000000100000000000000000000000xxxxxxxxxxxxxxxxx0xxxxxxx0xxxxxxxxxx1xxxxx1xxxxxxxxxx1xxxxxxxxxxxxxxxx100x1001110010xx1010110010xxxxxxxxxxxxxxx1xxxxxxxxxx1xxxxxxx0;
         4'd2: pla_col_lookup = 197'b0001111101100001100000010110000001111010101001000111110111010010000101000000000000010100000101100101010110010001100001100110111100011110011x10010111100x100001111001100011100001000011000100000000001;
         4'd3: pla_col_lookup = 197'b0101111111100001000010010100001001110010101000000010110101011010000001xxxxxxxxxxxxx001100001xxxxxxxxxx1xxxxx1001111001000110011101111100010x11001111000x110111110000110111000001000001100110000100011;
         4'd4: pla_col_lookup = 197'b0010101101111100110001100011100001011001110011011101011111000101001111xxxxxxxxxxxxx011xxxxx001110101010xxxxx1000000000100001111010011010001x00110110100x001001101011000010111100000110000000011000101;
         4'd5: pla_col_lookup = 197'b1101001101001011000110011100000010000110100011010111010001111011101111011111100000010001110110100011000010010001000010101111110110010010001x10110100100x101001001001000001000110000010001000001001101;
         4'd6: pla_col_lookup = 197'b0100001100111101000010100100100110010111110111111101001101011001101110110010100001111000110110110100010011010000000110100001100010000010001x00110000100x001000001011001011001110000110011000011011101;
         4'd7: pla_col_lookup = 197'b1101111111000011000110011100001001100010100001010011010001111010001001100110010010010111110110111111000100010001010001101111011111011110000x10100111100x101101111001010001000001000010100100001100001;
         4'd8: pla_col_lookup = 197'b1100001100011011000110111100100110000111100111110111001001111001101110110011011001010011010110110111000101010001000110101011100110000010001x10110000100x101000001001001001001110000010011000001011101;
         4'd9: pla_col_lookup = 197'bxxxxxxx0xxxxxxxxxxxxxxxx110000xxxxxxxxxxxxxxxx0101110100011110111011110111111000000100011101xxxxxxxxxx101001000100001010xxxxxxx1100100100xxxxxxxxxxxx10x1010010010xxxxxxxxxxxxxxx1xxxxxxxxxx1xxxxxxx0;
         4'd10: pla_col_lookup = 197'bxxxxxxx0xxxxxxxxxxxxxxxx010010xxxxxxxxxxxxxxxx1111010011010110011011101100101000011110001101xxxxxxxxxx101101000000011010xxxxxxx0100000100xxxxxxxxxxxx10x0010000010xxxxxxxxxxxxxxx1xxxxxxxxxx1xxxxxxx0;
         4'd11: pla_col_lookup = 197'bxxxxxxx0xxxxxxxxxxxxxxxx010010xxxxxxxxxxxxxxxx110011001101011000101000xxxxxxxxxxxxx000xxxxx0xxxxxxxxxx1xxxxx101101011110xxxxxxxxxxxxxxxx1xxxxxxxxxxxx1x01011000110xxxxxxxxxxxxxxx1x0011010000xxxxxxx0;
         4'd12: pla_col_lookup = 197'bxxxxxxx0xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx0xxxxxxx0xxxxxxxxxx1xxxxx1xxxxxxxxxx1xxxxxxxxxxxxxxxx1xxxxxxxxxxxx1xxxxxxxxxxx1xxxxxxxxxxxxxxx1xxxxxxxxxx1xxxxxxx0;
         4'd13: pla_col_lookup = 197'bxxxxxxx0xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx0xxxxxxx0xxxxxxxxxx1xxxxx1xxxxxxxxxx1xxxxxxxxxxxxxxxx1xxxxxxxxxxxx1xxxxxxxxxxx1xxxxxxxxxxxxxxx1xxxxxxxxxx1xxxxxxx0;
         4'd14: pla_col_lookup = 197'bxxxxxxx0xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx0xxxxxxx0xxxxxxxxxx1xxxxx1xxxxxxxxxx1xxxxxxxxxxxxxxxx1xxxxxxxxxxxx1xxxxxxxxxxx1xxxxxxxxxxxxxxx1xxxxxxxxxx1xxxxxxx0;
         4'd15: pla_col_lookup = 197'bxxxxxxx0xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx0xxxxxxx0xxxxxxxxxx1xxxxx1xxxxxxxxxx1xxxxxxxxxxxxxxxx1xxxxxxxxxxxx1xxxxxxxxxxx1xxxxxxxxxxxxxxx1xxxxxxxxxx1xxxxxxx0;
         default: pla_col_lookup = 197'bxxxxxxx0xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx0xxxxxxx0xxxxxxxxxx1xxxxx1xxxxxxxxxx1xxxxxxxxxxxxxxxx1xxxxxxxxxxxx1xxxxxxxxxxx1xxxxxxxxxxxxxxx1xxxxxxxxxx1xxxxxxx0;
      endcase
   endfunction

   assign palIll = (| (arIll & lineBmap));
   
   // Only line 0 has 3 subs
   assign plaA1 = arA1[ line];
   assign plaA2 = arA23[ line];
   assign plaA3 = lineBmap[0] ? scA3 : arA23[ line];
   
   
   // Simple lines
   always_comb begin
      // Line 6: Branch
      arIll[ 'h6] = 1'b0;
      arA23[ 'h6] = 'X;
      if( opcode[ 11:8] == 4'h1)
         arA1[ 'h6] = (| opcode[7:0]) ? `BSRI1 : `BSRW1;
      else
         arA1[ 'h6] = (| opcode[7:0]) ? `BBCI1 : `BBCW1;
                         
      // Line 7: moveq
      arIll[ 'h7] = opcode[ 8];
      arA23[ 'h7] = 'X;
      arA1[ 'h7] = `RLQL1;

      // Line A & F      
      arIll[ 'ha] = 1'b1;       arIll[ 'hf] = 1'b1;
      arA1[ 'ha]  = 'X;         arA1[ 'hf]  = 'X;
      arA23[ 'ha] = 'X;         arA23[ 'hf] = 'X;
      
   end   

   // Special lines

   // Line e: shifts
   always_comb begin
      logic [196:0] pla_col_shared;
      pla_col_shared = pla_col_lookup(col);
      if( ~opcode[11] & opcode[7] & opcode[6])
      begin
         arA23[ 'he] = `SFTM1;
         begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'he] = ~pla_col_shared[0];
       arA1[ 'he] = {pla_col_shared[1], pla_col_shared[2], pla_col_shared[3], pla_col_shared[3], pla_col_shared[4], pla_col_shared[1], pla_col_shared[5], ~pla_col_shared[6], ~pla_col_shared[1], pla_col_shared[7]};
    end
      end
      else
      begin
         arA23[ 'he] = 'X;
         unique case( opcode[ 7:6])
         2'b00,
         2'b01: begin
                  arIll[ 'he] = 1'b0;
                  arA1[ 'he]  = opcode[ 5] ? `SRRW1 : `SRIW1;
               end
         2'b10: begin
                  arIll[ 'he] = 1'b0;
                  arA1[ 'he]  = opcode[ 5] ? `SRRL1 : `SRIL1;
              end
         2'b11: begin arIll[ 'he] = 1'b1; arA1[ 'he]  = 'X; end
         endcase
      end
   end

   // Misc. line 4 row
   always_comb begin
      illMisc = 1'b0;
      case( opcode[ 5:3])
      3'b000,
      3'b001:      a1Misc = `TRAP1;
      3'b010:      a1Misc = `LINK1;
      3'b011:      a1Misc = `UNLK1;
      3'b100:      a1Misc = `LUSP1;
      3'b101:      a1Misc = `SUSP1;
      
      3'b110:   
         case( opcode[ 2:0])
         3'b110:   a1Misc = `TRPV1;
         3'b000:   a1Misc = `RSET1;
         3'b001:   a1Misc = `B;
         3'b010:   a1Misc = `STOP1;
         3'b011:   a1Misc = `RTR1;
         3'b111:   a1Misc = `RTR1;
         3'b101:   a1Misc = `RTS1;
         default:  begin  illMisc = 1'b1; a1Misc = 'X; end
         endcase
         
      default:  begin  illMisc = 1'b1; a1Misc = 'X; end
      endcase
   end

//
// Past here
//


//
// Line: 0
//
always_comb begin
      logic [196:0] pla_col_shared;
      pla_col_shared = pla_col_lookup(col);

if( (opcode[11:6] & 'h1F) == 'h8) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[8];
       arA1[ 'h0] = {~pla_col_shared[9], pla_col_shared[9], ~pla_col_shared[9], pla_col_shared[9], ~pla_col_shared[9], ~pla_col_shared[9], ~pla_col_shared[9], pla_col_shared[9], pla_col_shared[9], ~pla_col_shared[9]};
       arA23[ 'h0] = {pla_col_shared[10], ~pla_col_shared[11], pla_col_shared[12], pla_col_shared[12], pla_col_shared[13], pla_col_shared[10], pla_col_shared[14], pla_col_shared[15], pla_col_shared[16], pla_col_shared[17]};
       scA3 = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( (opcode[11:6] & 'h37) == 'h0) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[8];
       arA1[ 'h0] = {~pla_col_shared[9], pla_col_shared[9], ~pla_col_shared[9], pla_col_shared[9], ~pla_col_shared[9], ~pla_col_shared[9], ~pla_col_shared[9], pla_col_shared[9], pla_col_shared[9], ~pla_col_shared[9]};
       arA23[ 'h0] = {pla_col_shared[10], ~pla_col_shared[11], pla_col_shared[12], pla_col_shared[12], pla_col_shared[13], pla_col_shared[10], pla_col_shared[14], pla_col_shared[15], pla_col_shared[16], pla_col_shared[17]};
       scA3 = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( (opcode[11:6] & 'h1F) == 'h9) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[8];
       arA1[ 'h0] = {~pla_col_shared[9], pla_col_shared[9], ~pla_col_shared[9], pla_col_shared[9], ~pla_col_shared[9], ~pla_col_shared[9], ~pla_col_shared[9], pla_col_shared[9], pla_col_shared[9], ~pla_col_shared[9]};
       arA23[ 'h0] = {pla_col_shared[10], ~pla_col_shared[11], pla_col_shared[12], pla_col_shared[12], pla_col_shared[13], pla_col_shared[10], pla_col_shared[14], pla_col_shared[15], pla_col_shared[16], pla_col_shared[17]};
       scA3 = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( (opcode[11:6] & 'h37) == 'h1) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[8];
       arA1[ 'h0] = {~pla_col_shared[9], pla_col_shared[9], ~pla_col_shared[9], pla_col_shared[9], ~pla_col_shared[9], ~pla_col_shared[9], ~pla_col_shared[9], pla_col_shared[9], pla_col_shared[9], ~pla_col_shared[9]};
       arA23[ 'h0] = {pla_col_shared[10], ~pla_col_shared[11], pla_col_shared[12], pla_col_shared[12], pla_col_shared[13], pla_col_shared[10], pla_col_shared[14], pla_col_shared[15], pla_col_shared[16], pla_col_shared[17]};
       scA3 = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( (opcode[11:6] & 'h1F) == 'hA) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[19];
       arA1[ 'h0] = {~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], pla_col_shared[20]};
       arA23[ 'h0] = {pla_col_shared[20], ~pla_col_shared[21], pla_col_shared[22], pla_col_shared[23], pla_col_shared[24], pla_col_shared[25], ~pla_col_shared[22], ~pla_col_shared[26], pla_col_shared[27], pla_col_shared[28]};
       scA3 = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( (opcode[11:6] & 'h37) == 'h2) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[19];
       arA1[ 'h0] = {~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], pla_col_shared[20]};
       arA23[ 'h0] = {pla_col_shared[20], ~pla_col_shared[21], pla_col_shared[22], pla_col_shared[23], pla_col_shared[24], pla_col_shared[25], ~pla_col_shared[22], ~pla_col_shared[26], pla_col_shared[27], pla_col_shared[28]};
       scA3 = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( (opcode[11:6] & 'h37) == 'h10) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[19];
       arA1[ 'h0] = {~pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20]};
       arA23[ 'h0] = {pla_col_shared[29], ~pla_col_shared[21], pla_col_shared[22], pla_col_shared[22], pla_col_shared[30], pla_col_shared[29], pla_col_shared[31], pla_col_shared[32], pla_col_shared[33], pla_col_shared[34]};
       scA3 = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( (opcode[11:6] & 'h37) == 'h11) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[19];
       arA1[ 'h0] = {~pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20]};
       arA23[ 'h0] = {pla_col_shared[29], ~pla_col_shared[21], pla_col_shared[22], pla_col_shared[22], pla_col_shared[30], pla_col_shared[29], pla_col_shared[31], pla_col_shared[32], pla_col_shared[33], pla_col_shared[34]};
       scA3 = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( (opcode[11:6] & 'h37) == 'h12) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[19];
       arA1[ 'h0] = {~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], pla_col_shared[20]};
       arA23[ 'h0] = {pla_col_shared[20], ~pla_col_shared[21], pla_col_shared[22], pla_col_shared[23], pla_col_shared[24], pla_col_shared[25], ~pla_col_shared[22], ~pla_col_shared[26], pla_col_shared[27], pla_col_shared[28]};
       scA3 = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( (opcode[11:6] & 'h7) == 'h4) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[35];
       arA1[ 'h0] = {~pla_col_shared[36], ~pla_col_shared[37], ~pla_col_shared[38], ~pla_col_shared[38], ~pla_col_shared[39], pla_col_shared[40], pla_col_shared[41], ~pla_col_shared[42], ~pla_col_shared[43], ~pla_col_shared[44]};
       arA23[ 'h0] = {pla_col_shared[45], pla_col_shared[45], ~pla_col_shared[45], pla_col_shared[45], ~pla_col_shared[45], pla_col_shared[45], ~pla_col_shared[45], pla_col_shared[45], ~pla_col_shared[45], ~pla_col_shared[45]};
       scA3 = {~pla_col_shared[46], pla_col_shared[46], pla_col_shared[46], pla_col_shared[46], pla_col_shared[46], ~pla_col_shared[46], pla_col_shared[46], ~pla_col_shared[46], pla_col_shared[46], ~pla_col_shared[46]};
    end
end

else if( (opcode[11:6] & 'h7) == 'h5) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[47];
       arA1[ 'h0] = {~pla_col_shared[48], ~pla_col_shared[49], ~pla_col_shared[50], ~pla_col_shared[50], ~pla_col_shared[51], pla_col_shared[52], ~pla_col_shared[53], ~pla_col_shared[54], ~pla_col_shared[55], ~pla_col_shared[56]};
       arA23[ 'h0] = {pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57]};
       scA3 = {pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( (opcode[11:6] & 'h7) == 'h7) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[47];
       arA1[ 'h0] = {~pla_col_shared[48], ~pla_col_shared[49], ~pla_col_shared[50], ~pla_col_shared[50], ~pla_col_shared[51], pla_col_shared[55], ~pla_col_shared[58], ~pla_col_shared[54], ~pla_col_shared[55], ~pla_col_shared[56]};
       arA23[ 'h0] = {pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57]};
       scA3 = {pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( (opcode[11:6] & 'h7) == 'h6) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[47];
       arA1[ 'h0] = {~pla_col_shared[48], ~pla_col_shared[49], ~pla_col_shared[50], ~pla_col_shared[50], ~pla_col_shared[51], pla_col_shared[55], ~pla_col_shared[58], pla_col_shared[59], ~pla_col_shared[55], ~pla_col_shared[56]};
       arA23[ 'h0] = {pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57]};
       scA3 = {pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( opcode[11:6] == 'h20) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[60];
       arA1[ 'h0] = {~pla_col_shared[61], pla_col_shared[61], ~pla_col_shared[61], pla_col_shared[61], ~pla_col_shared[61], ~pla_col_shared[61], ~pla_col_shared[61], pla_col_shared[61], pla_col_shared[61], ~pla_col_shared[61]};
       arA23[ 'h0] = {~pla_col_shared[62], ~pla_col_shared[63], ~pla_col_shared[64], ~pla_col_shared[64], ~pla_col_shared[65], pla_col_shared[66], pla_col_shared[67], ~pla_col_shared[68], ~pla_col_shared[66], ~pla_col_shared[69]};
       scA3 = {~pla_col_shared[46], pla_col_shared[46], pla_col_shared[46], pla_col_shared[46], pla_col_shared[46], ~pla_col_shared[46], pla_col_shared[46], ~pla_col_shared[46], pla_col_shared[46], ~pla_col_shared[46]};
    end
end

else if( opcode[11:6] == 'h21) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[19];
       arA1[ 'h0] = {~pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20]};
       arA23[ 'h0] = {~pla_col_shared[33], ~pla_col_shared[21], ~pla_col_shared[70], ~pla_col_shared[70], ~pla_col_shared[71], pla_col_shared[29], ~pla_col_shared[72], ~pla_col_shared[73], ~pla_col_shared[29], ~pla_col_shared[74]};
       scA3 = {pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( opcode[11:6] == 'h23) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[19];
       arA1[ 'h0] = {~pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20]};
       arA23[ 'h0] = {~pla_col_shared[33], ~pla_col_shared[21], ~pla_col_shared[70], ~pla_col_shared[70], ~pla_col_shared[71], pla_col_shared[29], ~pla_col_shared[72], ~pla_col_shared[73], ~pla_col_shared[29], ~pla_col_shared[74]};
       scA3 = {pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( opcode[11:6] == 'h22) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[19];
       arA1[ 'h0] = {~pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20]};
       arA23[ 'h0] = {~pla_col_shared[33], ~pla_col_shared[21], ~pla_col_shared[70], ~pla_col_shared[70], ~pla_col_shared[71], pla_col_shared[29], ~pla_col_shared[72], pla_col_shared[32], ~pla_col_shared[29], ~pla_col_shared[74]};
       scA3 = {pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( opcode[11:6] == 'h30) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[19];
       arA1[ 'h0] = {~pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20]};
       arA23[ 'h0] = {pla_col_shared[29], ~pla_col_shared[21], pla_col_shared[22], pla_col_shared[22], pla_col_shared[30], pla_col_shared[29], ~pla_col_shared[72], pla_col_shared[32], pla_col_shared[33], pla_col_shared[34]};
       scA3 = {pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( opcode[11:6] == 'h31) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[19];
       arA1[ 'h0] = {~pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], ~pla_col_shared[20]};
       arA23[ 'h0] = {pla_col_shared[29], ~pla_col_shared[21], pla_col_shared[22], pla_col_shared[22], pla_col_shared[30], pla_col_shared[29], ~pla_col_shared[72], pla_col_shared[32], pla_col_shared[33], pla_col_shared[34]};
       scA3 = {pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( opcode[11:6] == 'h32) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h0] = pla_col_shared[19];
       arA1[ 'h0] = {~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], ~pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], pla_col_shared[20], pla_col_shared[20]};
       arA23[ 'h0] = {pla_col_shared[20], ~pla_col_shared[21], pla_col_shared[22], pla_col_shared[23], pla_col_shared[24], pla_col_shared[25], pla_col_shared[70], ~pla_col_shared[26], pla_col_shared[27], pla_col_shared[28]};
       scA3 = {pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else begin arIll[ 'h0] = 1'b1; arA1[ 'h0] = 'X   ; arA23[ 'h0] = 'X; scA3 = 'X; end

end


//
// Line: 4
//
always_comb begin
      logic [196:0] pla_col_shared;
      pla_col_shared = pla_col_lookup(col);

if( (opcode[11:6] & 'h27) == 'h0) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = pla_col_shared[19];
       arA1[ 'h4] = {pla_col_shared[29], ~pla_col_shared[21], pla_col_shared[22], pla_col_shared[22], ~pla_col_shared[71], ~pla_col_shared[33], pla_col_shared[31], pla_col_shared[32], ~pla_col_shared[29], ~pla_col_shared[74]};
       arA23[ 'h4] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18]};
    end
end

else if( (opcode[11:6] & 'h27) == 'h1) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = pla_col_shared[19];
       arA1[ 'h4] = {pla_col_shared[29], ~pla_col_shared[21], pla_col_shared[22], pla_col_shared[22], ~pla_col_shared[71], ~pla_col_shared[33], pla_col_shared[31], pla_col_shared[32], ~pla_col_shared[29], ~pla_col_shared[74]};
       arA23[ 'h4] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18]};
    end
end

else if( (opcode[11:6] & 'h27) == 'h2) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = pla_col_shared[19];
       arA1[ 'h4] = {pla_col_shared[20], ~pla_col_shared[21], pla_col_shared[22], pla_col_shared[23], ~pla_col_shared[75], ~pla_col_shared[27], pla_col_shared[70], ~pla_col_shared[26], ~pla_col_shared[25], ~pla_col_shared[76]};
       arA23[ 'h4] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18]};
    end
end

else if( opcode[11:6] == 'h3) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = pla_col_shared[19];
       arA1[ 'h4] = {~pla_col_shared[33], ~pla_col_shared[21], ~pla_col_shared[70], pla_col_shared[22], ~pla_col_shared[71], pla_col_shared[29], pla_col_shared[31], ~pla_col_shared[73], pla_col_shared[33], ~pla_col_shared[74]};
       arA23[ 'h4] = {~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( opcode[11:6] == 'h13) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = pla_col_shared[77];
       arA1[ 'h4] = {~pla_col_shared[78], ~pla_col_shared[79], pla_col_shared[80], pla_col_shared[80], pla_col_shared[81], pla_col_shared[82], pla_col_shared[83], pla_col_shared[84], pla_col_shared[78], ~pla_col_shared[85]};
       arA23[ 'h4] = {pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[86], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87]};
    end
end

else if( opcode[11:6] == 'h1B) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = pla_col_shared[77];
       arA1[ 'h4] = {~pla_col_shared[78], ~pla_col_shared[79], pla_col_shared[80], pla_col_shared[80], pla_col_shared[81], pla_col_shared[82], pla_col_shared[83], pla_col_shared[84], pla_col_shared[78], ~pla_col_shared[85]};
       arA23[ 'h4] = {pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[86], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87]};
    end
end

else if( opcode[11:6] == 'h20) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = pla_col_shared[19];
       arA1[ 'h4] = {pla_col_shared[29], ~pla_col_shared[21], pla_col_shared[22], pla_col_shared[22], ~pla_col_shared[71], ~pla_col_shared[33], ~pla_col_shared[72], pla_col_shared[32], ~pla_col_shared[29], ~pla_col_shared[74]};
       arA23[ 'h4] = {pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18]};
    end
end

else if( opcode[11:6] == 'h21) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = pla_col_shared[88];
       arA1[ 'h4] = {~pla_col_shared[89], ~pla_col_shared[90], pla_col_shared[91], ~pla_col_shared[90], pla_col_shared[89], pla_col_shared[89], pla_col_shared[89], pla_col_shared[92], pla_col_shared[91], ~pla_col_shared[93]};
       arA23[ 'h4] = {pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57]};
    end
end

else if( opcode[11:6] == 'h22) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = pla_col_shared[94];
       arA1[ 'h4] = {pla_col_shared[95], ~pla_col_shared[96], pla_col_shared[97], pla_col_shared[98], ~pla_col_shared[96], ~pla_col_shared[99], pla_col_shared[100], pla_col_shared[101], ~pla_col_shared[102], ~pla_col_shared[103]};
       arA23[ 'h4] = {pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57]};
    end
end

else if( opcode[11:6] == 'h23) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = pla_col_shared[94];
       arA1[ 'h4] = {~pla_col_shared[98], pla_col_shared[102], pla_col_shared[97], pla_col_shared[98], ~pla_col_shared[96], ~pla_col_shared[99], pla_col_shared[100], pla_col_shared[101], ~pla_col_shared[102], pla_col_shared[104]};
       arA23[ 'h4] = {pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57]};
    end
end

else if( opcode[11:6] == 'h28) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = pla_col_shared[19];
       arA1[ 'h4] = {pla_col_shared[29], ~pla_col_shared[21], pla_col_shared[22], pla_col_shared[22], ~pla_col_shared[71], pla_col_shared[29], ~pla_col_shared[72], ~pla_col_shared[73], pla_col_shared[33], ~pla_col_shared[74]};
       arA23[ 'h4] = {~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( opcode[11:6] == 'h29) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = pla_col_shared[19];
       arA1[ 'h4] = {pla_col_shared[29], ~pla_col_shared[21], pla_col_shared[22], pla_col_shared[22], ~pla_col_shared[71], pla_col_shared[29], ~pla_col_shared[72], ~pla_col_shared[73], pla_col_shared[33], ~pla_col_shared[74]};
       arA23[ 'h4] = {~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( opcode[11:6] == 'h2A) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = pla_col_shared[19];
       arA1[ 'h4] = {pla_col_shared[20], ~pla_col_shared[21], pla_col_shared[22], pla_col_shared[23], ~pla_col_shared[75], pla_col_shared[25], pla_col_shared[70], ~pla_col_shared[26], pla_col_shared[27], ~pla_col_shared[76]};
       arA23[ 'h4] = {~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( opcode[11:6] == 'h2B) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = pla_col_shared[19];
       arA1[ 'h4] = {~pla_col_shared[33], ~pla_col_shared[21], pla_col_shared[22], ~pla_col_shared[70], pla_col_shared[30], pla_col_shared[29], pla_col_shared[31], ~pla_col_shared[73], pla_col_shared[33], ~pla_col_shared[74]};
       arA23[ 'h4] = {~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18]};
    end
end

else if( (opcode[11:6] & 'h3E) == 'h32) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = ~pla_col_shared[105];
       arA1[ 'h4] = {pla_col_shared[106], ~pla_col_shared[106], pla_col_shared[107], pla_col_shared[107], ~pla_col_shared[106], pla_col_shared[108], pla_col_shared[109], ~pla_col_shared[110], ~pla_col_shared[107], ~pla_col_shared[106]};
       arA23[ 'h4] = {pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57]};
    end
end

else if( (opcode[11:6] & 'h7) == 'h6) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = pla_col_shared[77];
       arA1[ 'h4] = {pla_col_shared[82], ~pla_col_shared[79], pla_col_shared[80], ~pla_col_shared[111], pla_col_shared[81], ~pla_col_shared[78], pla_col_shared[83], pla_col_shared[84], ~pla_col_shared[82], pla_col_shared[112]};
       arA23[ 'h4] = {pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[86]};
    end
end

else if( (opcode[11:6] & 'h7) == 'h7) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = ~pla_col_shared[113];
       arA1[ 'h4] = {~pla_col_shared[114], pla_col_shared[115], ~pla_col_shared[116], ~pla_col_shared[117], ~pla_col_shared[117], ~pla_col_shared[118], pla_col_shared[114], pla_col_shared[119], pla_col_shared[120], ~pla_col_shared[121]};
       arA23[ 'h4] = {pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57]};
    end
end

else if( opcode[11:6] == 'h3A) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = ~pla_col_shared[113];
       arA1[ 'h4] = {~pla_col_shared[115], pla_col_shared[115], pla_col_shared[122], ~pla_col_shared[123], ~pla_col_shared[116], ~pla_col_shared[117], pla_col_shared[117], pla_col_shared[117], ~pla_col_shared[124], ~pla_col_shared[121]};
       arA23[ 'h4] = {pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57]};
    end
end

else if( opcode[11:6] == 'h3B) begin
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h4] = ~pla_col_shared[113];
       arA1[ 'h4] = {~pla_col_shared[115], pla_col_shared[115], pla_col_shared[122], ~pla_col_shared[123], pla_col_shared[125], ~pla_col_shared[117], pla_col_shared[117], ~pla_col_shared[117], pla_col_shared[126], ~pla_col_shared[121]};
       arA23[ 'h4] = {pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57], pla_col_shared[57]};
    end
end

else if( opcode[11:6] == 'h39) begin
     arIll[ 'h4] = illMisc; arA1[ 'h4] = a1Misc   ; arA23[ 'h4] = 'X;
end

else begin arIll[ 'h4] = 1'b1; arA1[ 'h4] = 'X   ; arA23[ 'h4] = 'X; end

end

always_comb begin
      logic [196:0] pla_col_shared;
      pla_col_shared = pla_col_lookup(col);

//
// Line: 1
//
unique case( movEa)

0: // Row: 0
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h1] = pla_col_shared[77];
       arA1[ 'h1] = {pla_col_shared[82], ~pla_col_shared[79], pla_col_shared[80], pla_col_shared[80], ~pla_col_shared[127], pla_col_shared[82], pla_col_shared[83], pla_col_shared[84], pla_col_shared[78], ~pla_col_shared[85]};
       arA23[ 'h1] = {~pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[86], pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[86], pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

2: // Row: 2
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h1] = pla_col_shared[77];
       arA1[ 'h1] = {~pla_col_shared[78], pla_col_shared[128], ~pla_col_shared[111], ~pla_col_shared[111], ~pla_col_shared[127], ~pla_col_shared[78], ~pla_col_shared[129], pla_col_shared[84], ~pla_col_shared[82], pla_col_shared[112]};
       arA23[ 'h1] = {~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[86]};
    end

3: // Row: 3
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h1] = pla_col_shared[77];
       arA1[ 'h1] = {~pla_col_shared[78], pla_col_shared[128], ~pla_col_shared[111], ~pla_col_shared[111], ~pla_col_shared[127], ~pla_col_shared[78], ~pla_col_shared[129], ~pla_col_shared[130], ~pla_col_shared[82], pla_col_shared[112]};
       arA23[ 'h1] = {~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[86]};
    end

4: // Row: 4
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h1] = pla_col_shared[77];
       arA1[ 'h1] = {~pla_col_shared[78], pla_col_shared[128], ~pla_col_shared[111], ~pla_col_shared[111], ~pla_col_shared[127], ~pla_col_shared[78], ~pla_col_shared[129], pla_col_shared[84], pla_col_shared[78], pla_col_shared[112]};
       arA23[ 'h1] = {~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[86]};
    end

5: // Row: 5
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h1] = pla_col_shared[77];
       arA1[ 'h1] = {~pla_col_shared[78], pla_col_shared[128], ~pla_col_shared[111], ~pla_col_shared[111], pla_col_shared[81], ~pla_col_shared[78], ~pla_col_shared[129], pla_col_shared[84], ~pla_col_shared[82], pla_col_shared[112]};
       arA23[ 'h1] = {~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87]};
    end

6: // Row: 6
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h1] = pla_col_shared[77];
       arA1[ 'h1] = {pla_col_shared[82], ~pla_col_shared[79], ~pla_col_shared[111], ~pla_col_shared[111], ~pla_col_shared[127], pla_col_shared[82], ~pla_col_shared[129], pla_col_shared[84], ~pla_col_shared[82], ~pla_col_shared[85]};
       arA23[ 'h1] = {~pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[86], pla_col_shared[86]};
    end

7: // Row: 7
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h1] = pla_col_shared[77];
       arA1[ 'h1] = {~pla_col_shared[78], pla_col_shared[128], ~pla_col_shared[111], ~pla_col_shared[111], pla_col_shared[81], ~pla_col_shared[78], ~pla_col_shared[129], pla_col_shared[84], pla_col_shared[78], ~pla_col_shared[85]};
       arA23[ 'h1] = {~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[86]};
    end

8: // Row: 8
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h1] = pla_col_shared[77];
       arA1[ 'h1] = {pla_col_shared[82], ~pla_col_shared[79], ~pla_col_shared[111], ~pla_col_shared[111], ~pla_col_shared[127], pla_col_shared[82], ~pla_col_shared[129], pla_col_shared[84], ~pla_col_shared[82], pla_col_shared[112]};
       arA23[ 'h1] = {~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[86]};
    end
default:  begin arIll[ 'h1] = 1'b1; arA1[ 'h1] = 'X   ; arA23[ 'h1] = 'X; end
endcase

//
// Line: 2
//
unique case( movEa)

0: // Row: 0
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h2] = pla_col_shared[35];
       arA1[ 'h2] = {pla_col_shared[131], ~pla_col_shared[37], pla_col_shared[132], pla_col_shared[133], ~pla_col_shared[134], pla_col_shared[135], ~pla_col_shared[132], pla_col_shared[136], pla_col_shared[137], ~pla_col_shared[138]};
       arA23[ 'h2] = {~pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[86], pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

1: // Row: 1
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h2] = pla_col_shared[35];
       arA1[ 'h2] = {pla_col_shared[131], ~pla_col_shared[37], pla_col_shared[132], pla_col_shared[133], ~pla_col_shared[134], pla_col_shared[135], ~pla_col_shared[132], pla_col_shared[136], pla_col_shared[137], ~pla_col_shared[138]};
       arA23[ 'h2] = {~pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[86], pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

2: // Row: 2
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h2] = pla_col_shared[35];
       arA1[ 'h2] = {~pla_col_shared[139], pla_col_shared[133], ~pla_col_shared[38], ~pla_col_shared[37], ~pla_col_shared[134], ~pla_col_shared[137], ~pla_col_shared[132], pla_col_shared[136], pla_col_shared[137], ~pla_col_shared[138]};
       arA23[ 'h2] = {~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87]};
    end

3: // Row: 3
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h2] = pla_col_shared[35];
       arA1[ 'h2] = {~pla_col_shared[139], pla_col_shared[133], ~pla_col_shared[38], ~pla_col_shared[37], ~pla_col_shared[134], ~pla_col_shared[137], ~pla_col_shared[132], ~pla_col_shared[140], pla_col_shared[137], ~pla_col_shared[138]};
       arA23[ 'h2] = {~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87]};
    end

4: // Row: 4
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h2] = pla_col_shared[35];
       arA1[ 'h2] = {~pla_col_shared[139], pla_col_shared[133], ~pla_col_shared[38], ~pla_col_shared[37], ~pla_col_shared[134], ~pla_col_shared[137], ~pla_col_shared[132], ~pla_col_shared[140], pla_col_shared[137], pla_col_shared[141]};
       arA23[ 'h2] = {~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[86]};
    end

5: // Row: 5
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h2] = pla_col_shared[35];
       arA1[ 'h2] = {~pla_col_shared[139], pla_col_shared[133], ~pla_col_shared[38], ~pla_col_shared[37], pla_col_shared[142], ~pla_col_shared[137], ~pla_col_shared[132], ~pla_col_shared[140], ~pla_col_shared[135], pla_col_shared[141]};
       arA23[ 'h2] = {~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87]};
    end

6: // Row: 6
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h2] = pla_col_shared[35];
       arA1[ 'h2] = {pla_col_shared[131], ~pla_col_shared[37], ~pla_col_shared[38], ~pla_col_shared[37], ~pla_col_shared[134], pla_col_shared[135], ~pla_col_shared[132], ~pla_col_shared[140], ~pla_col_shared[135], ~pla_col_shared[138]};
       arA23[ 'h2] = {~pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[86]};
    end

7: // Row: 7
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h2] = pla_col_shared[35];
       arA1[ 'h2] = {~pla_col_shared[139], pla_col_shared[133], ~pla_col_shared[38], ~pla_col_shared[37], pla_col_shared[142], ~pla_col_shared[137], ~pla_col_shared[132], ~pla_col_shared[140], pla_col_shared[137], ~pla_col_shared[138]};
       arA23[ 'h2] = {~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[86]};
    end

8: // Row: 8
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h2] = pla_col_shared[35];
       arA1[ 'h2] = {pla_col_shared[131], ~pla_col_shared[37], ~pla_col_shared[38], ~pla_col_shared[37], ~pla_col_shared[134], pla_col_shared[135], ~pla_col_shared[132], ~pla_col_shared[140], ~pla_col_shared[135], pla_col_shared[141]};
       arA23[ 'h2] = {~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[86], pla_col_shared[86], pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[86]};
    end
default:  begin arIll[ 'h2] = 1'b1; arA1[ 'h2] = 'X   ; arA23[ 'h2] = 'X; end
endcase

//
// Line: 3
//
unique case( movEa)

0: // Row: 0
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h3] = pla_col_shared[35];
       arA1[ 'h3] = {pla_col_shared[43], ~pla_col_shared[37], pla_col_shared[132], pla_col_shared[132], ~pla_col_shared[143], pla_col_shared[43], pla_col_shared[41], pla_col_shared[144], pla_col_shared[145], ~pla_col_shared[146]};
       arA23[ 'h3] = {~pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[86], pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[86], pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

1: // Row: 1
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h3] = pla_col_shared[35];
       arA1[ 'h3] = {~pla_col_shared[145], pla_col_shared[133], pla_col_shared[132], ~pla_col_shared[38], ~pla_col_shared[143], ~pla_col_shared[145], ~pla_col_shared[147], pla_col_shared[144], pla_col_shared[145], ~pla_col_shared[146]};
       arA23[ 'h3] = {pla_col_shared[86], ~pla_col_shared[86], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[86]};
    end

2: // Row: 2
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h3] = pla_col_shared[35];
       arA1[ 'h3] = {~pla_col_shared[145], pla_col_shared[133], ~pla_col_shared[38], ~pla_col_shared[38], ~pla_col_shared[143], ~pla_col_shared[145], ~pla_col_shared[147], pla_col_shared[144], ~pla_col_shared[43], pla_col_shared[148]};
       arA23[ 'h3] = {~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[86]};
    end

3: // Row: 3
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h3] = pla_col_shared[35];
       arA1[ 'h3] = {~pla_col_shared[145], pla_col_shared[133], ~pla_col_shared[38], ~pla_col_shared[38], ~pla_col_shared[143], ~pla_col_shared[145], ~pla_col_shared[147], ~pla_col_shared[149], ~pla_col_shared[43], pla_col_shared[148]};
       arA23[ 'h3] = {~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[86]};
    end

4: // Row: 4
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h3] = pla_col_shared[35];
       arA1[ 'h3] = {~pla_col_shared[145], pla_col_shared[133], ~pla_col_shared[38], ~pla_col_shared[38], ~pla_col_shared[143], ~pla_col_shared[145], ~pla_col_shared[147], pla_col_shared[144], pla_col_shared[145], pla_col_shared[148]};
       arA23[ 'h3] = {~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[86]};
    end

5: // Row: 5
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h3] = pla_col_shared[35];
       arA1[ 'h3] = {~pla_col_shared[145], pla_col_shared[133], ~pla_col_shared[38], ~pla_col_shared[38], pla_col_shared[150], ~pla_col_shared[145], ~pla_col_shared[147], pla_col_shared[144], ~pla_col_shared[43], pla_col_shared[148]};
       arA23[ 'h3] = {~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87]};
    end

6: // Row: 6
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h3] = pla_col_shared[35];
       arA1[ 'h3] = {pla_col_shared[43], ~pla_col_shared[37], ~pla_col_shared[38], ~pla_col_shared[38], ~pla_col_shared[143], pla_col_shared[43], ~pla_col_shared[147], pla_col_shared[144], ~pla_col_shared[43], ~pla_col_shared[146]};
       arA23[ 'h3] = {~pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[86], pla_col_shared[86]};
    end

7: // Row: 7
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h3] = pla_col_shared[35];
       arA1[ 'h3] = {~pla_col_shared[145], pla_col_shared[133], ~pla_col_shared[38], ~pla_col_shared[38], pla_col_shared[150], ~pla_col_shared[145], ~pla_col_shared[147], pla_col_shared[144], pla_col_shared[145], ~pla_col_shared[146]};
       arA23[ 'h3] = {~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[86]};
    end

8: // Row: 8
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h3] = pla_col_shared[35];
       arA1[ 'h3] = {pla_col_shared[43], ~pla_col_shared[37], ~pla_col_shared[38], ~pla_col_shared[38], ~pla_col_shared[143], pla_col_shared[43], ~pla_col_shared[147], pla_col_shared[144], ~pla_col_shared[43], pla_col_shared[148]};
       arA23[ 'h3] = {~pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[86]};
    end
default:  begin arIll[ 'h3] = 1'b1; arA1[ 'h3] = 'X   ; arA23[ 'h3] = 'X; end
endcase

//
// Line: 5
//
unique case( row86)

3'b000: // Row: 0
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h5] = pla_col_shared[19];
       arA1[ 'h5] = {~pla_col_shared[33], pla_col_shared[23], ~pla_col_shared[70], ~pla_col_shared[70], pla_col_shared[30], ~pla_col_shared[33], ~pla_col_shared[72], pla_col_shared[32], pla_col_shared[33], pla_col_shared[34]};
       arA23[ 'h5] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b001: // Row: 1
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h5] = pla_col_shared[47];
       arA1[ 'h5] = {~pla_col_shared[151], pla_col_shared[152], ~pla_col_shared[50], ~pla_col_shared[50], pla_col_shared[153], ~pla_col_shared[151], ~pla_col_shared[58], pla_col_shared[154], pla_col_shared[151], pla_col_shared[155]};
       arA23[ 'h5] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b010: // Row: 2
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h5] = pla_col_shared[47];
       arA1[ 'h5] = {~pla_col_shared[156], pla_col_shared[152], ~pla_col_shared[50], ~pla_col_shared[49], pla_col_shared[157], ~pla_col_shared[158], ~pla_col_shared[159], ~pla_col_shared[160], pla_col_shared[158], pla_col_shared[161]};
       arA23[ 'h5] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b011: // Row: 3
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h5] = pla_col_shared[47];
       arA1[ 'h5] = {~pla_col_shared[48], ~pla_col_shared[162], ~pla_col_shared[163], pla_col_shared[164], pla_col_shared[165], pla_col_shared[55], pla_col_shared[166], ~pla_col_shared[54], pla_col_shared[151], pla_col_shared[155]};
       arA23[ 'h5] = {~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18]};
    end

3'b100: // Row: 4
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h5] = pla_col_shared[19];
       arA1[ 'h5] = {~pla_col_shared[33], pla_col_shared[23], ~pla_col_shared[70], ~pla_col_shared[70], pla_col_shared[30], ~pla_col_shared[33], ~pla_col_shared[72], pla_col_shared[32], pla_col_shared[33], pla_col_shared[34]};
       arA23[ 'h5] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b101: // Row: 5
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h5] = pla_col_shared[47];
       arA1[ 'h5] = {~pla_col_shared[151], pla_col_shared[152], ~pla_col_shared[50], ~pla_col_shared[50], pla_col_shared[153], ~pla_col_shared[151], ~pla_col_shared[58], pla_col_shared[154], pla_col_shared[151], pla_col_shared[155]};
       arA23[ 'h5] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b110: // Row: 6
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h5] = pla_col_shared[47];
       arA1[ 'h5] = {~pla_col_shared[156], pla_col_shared[152], ~pla_col_shared[50], ~pla_col_shared[49], pla_col_shared[157], ~pla_col_shared[158], ~pla_col_shared[159], ~pla_col_shared[160], pla_col_shared[158], pla_col_shared[161]};
       arA23[ 'h5] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b111: // Row: 7
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h5] = pla_col_shared[47];
       arA1[ 'h5] = {~pla_col_shared[48], ~pla_col_shared[162], ~pla_col_shared[163], pla_col_shared[164], pla_col_shared[165], pla_col_shared[55], pla_col_shared[166], ~pla_col_shared[54], pla_col_shared[151], pla_col_shared[155]};
       arA23[ 'h5] = {~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], pla_col_shared[18]};
    end
endcase

//
// Line: 8
//
unique case( row86)

3'b000: // Row: 0
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h8] = pla_col_shared[77];
       arA1[ 'h8] = {pla_col_shared[82], ~pla_col_shared[79], ~pla_col_shared[111], ~pla_col_shared[111], pla_col_shared[81], pla_col_shared[82], pla_col_shared[83], pla_col_shared[84], pla_col_shared[78], ~pla_col_shared[85]};
       arA23[ 'h8] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b001: // Row: 1
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h8] = pla_col_shared[77];
       arA1[ 'h8] = {pla_col_shared[82], ~pla_col_shared[79], ~pla_col_shared[111], ~pla_col_shared[111], pla_col_shared[81], pla_col_shared[82], pla_col_shared[83], pla_col_shared[84], pla_col_shared[78], ~pla_col_shared[85]};
       arA23[ 'h8] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b010: // Row: 2
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h8] = pla_col_shared[77];
       arA1[ 'h8] = {pla_col_shared[167], ~pla_col_shared[79], ~pla_col_shared[111], ~pla_col_shared[79], pla_col_shared[168], pla_col_shared[169], pla_col_shared[111], ~pla_col_shared[170], pla_col_shared[171], ~pla_col_shared[172]};
       arA23[ 'h8] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b011: // Row: 3
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h8] = pla_col_shared[77];
       arA1[ 'h8] = {pla_col_shared[82], pla_col_shared[128], ~pla_col_shared[111], pla_col_shared[80], ~pla_col_shared[127], pla_col_shared[82], pla_col_shared[83], ~pla_col_shared[130], ~pla_col_shared[82], pla_col_shared[112]};
       arA23[ 'h8] = {pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[87]};
    end

3'b100: // Row: 4
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h8] = pla_col_shared[47];
       arA1[ 'h8] = {pla_col_shared[55], ~pla_col_shared[49], ~pla_col_shared[163], ~pla_col_shared[163], pla_col_shared[153], pla_col_shared[55], ~pla_col_shared[53], ~pla_col_shared[54], pla_col_shared[48], ~pla_col_shared[173]};
       arA23[ 'h8] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b101: // Row: 5
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h8] = ~pla_col_shared[0];
       arA1[ 'h8] = {pla_col_shared[1], pla_col_shared[2], pla_col_shared[3], pla_col_shared[3], pla_col_shared[4], pla_col_shared[1], pla_col_shared[5], ~pla_col_shared[6], ~pla_col_shared[1], pla_col_shared[7]};
       arA23[ 'h8] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b110: // Row: 6
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h8] = ~pla_col_shared[0];
       arA1[ 'h8] = {pla_col_shared[18], pla_col_shared[2], pla_col_shared[3], pla_col_shared[2], pla_col_shared[174], pla_col_shared[175], ~pla_col_shared[3], pla_col_shared[176], ~pla_col_shared[175], ~pla_col_shared[177]};
       arA23[ 'h8] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b111: // Row: 7
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h8] = pla_col_shared[77];
       arA1[ 'h8] = {pla_col_shared[82], pla_col_shared[128], ~pla_col_shared[111], pla_col_shared[80], ~pla_col_shared[127], pla_col_shared[82], ~pla_col_shared[129], ~pla_col_shared[130], ~pla_col_shared[82], pla_col_shared[112]};
       arA23[ 'h8] = {pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[86], pla_col_shared[87]};
    end
endcase

//
// Line: 9
//
unique case( row86)

3'b000: // Row: 0
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h9] = pla_col_shared[77];
       arA1[ 'h9] = {pla_col_shared[82], ~pla_col_shared[79], ~pla_col_shared[111], ~pla_col_shared[111], pla_col_shared[81], pla_col_shared[82], pla_col_shared[83], pla_col_shared[84], pla_col_shared[78], ~pla_col_shared[85]};
       arA23[ 'h9] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b001: // Row: 1
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h9] = pla_col_shared[35];
       arA1[ 'h9] = {pla_col_shared[43], ~pla_col_shared[37], ~pla_col_shared[38], ~pla_col_shared[38], pla_col_shared[150], pla_col_shared[43], pla_col_shared[41], pla_col_shared[144], pla_col_shared[145], ~pla_col_shared[146]};
       arA23[ 'h9] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b010: // Row: 2
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h9] = pla_col_shared[35];
       arA1[ 'h9] = {pla_col_shared[131], ~pla_col_shared[37], ~pla_col_shared[38], ~pla_col_shared[37], pla_col_shared[142], pla_col_shared[135], pla_col_shared[38], ~pla_col_shared[140], pla_col_shared[137], ~pla_col_shared[138]};
       arA23[ 'h9] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b011: // Row: 3
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h9] = pla_col_shared[35];
       arA1[ 'h9] = {pla_col_shared[43], ~pla_col_shared[37], ~pla_col_shared[38], ~pla_col_shared[38], pla_col_shared[150], pla_col_shared[43], ~pla_col_shared[147], pla_col_shared[144], pla_col_shared[145], ~pla_col_shared[146]};
       arA23[ 'h9] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b100: // Row: 4
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h9] = pla_col_shared[47];
       arA1[ 'h9] = {pla_col_shared[55], ~pla_col_shared[49], ~pla_col_shared[163], ~pla_col_shared[163], pla_col_shared[153], pla_col_shared[55], pla_col_shared[166], pla_col_shared[154], pla_col_shared[48], ~pla_col_shared[173]};
       arA23[ 'h9] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b101: // Row: 5
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h9] = pla_col_shared[47];
       arA1[ 'h9] = {pla_col_shared[55], ~pla_col_shared[49], ~pla_col_shared[163], ~pla_col_shared[163], pla_col_shared[153], pla_col_shared[55], pla_col_shared[166], pla_col_shared[154], pla_col_shared[48], ~pla_col_shared[173]};
       arA23[ 'h9] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b110: // Row: 6
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h9] = pla_col_shared[47];
       arA1[ 'h9] = {pla_col_shared[178], ~pla_col_shared[49], ~pla_col_shared[163], ~pla_col_shared[162], pla_col_shared[157], pla_col_shared[179], pla_col_shared[163], ~pla_col_shared[180], pla_col_shared[181], ~pla_col_shared[182]};
       arA23[ 'h9] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b111: // Row: 7
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'h9] = pla_col_shared[35];
       arA1[ 'h9] = {pla_col_shared[131], ~pla_col_shared[37], ~pla_col_shared[38], ~pla_col_shared[37], pla_col_shared[142], pla_col_shared[135], pla_col_shared[38], ~pla_col_shared[140], pla_col_shared[137], ~pla_col_shared[138]};
       arA23[ 'h9] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[87]};
    end
endcase

//
// Line: B
//
unique case( row86)

3'b000: // Row: 0
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hb] = pla_col_shared[77];
       arA1[ 'hb] = {pla_col_shared[82], ~pla_col_shared[79], ~pla_col_shared[111], ~pla_col_shared[111], pla_col_shared[81], ~pla_col_shared[78], pla_col_shared[83], pla_col_shared[84], pla_col_shared[78], ~pla_col_shared[85]};
       arA23[ 'hb] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b001: // Row: 1
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hb] = pla_col_shared[35];
       arA1[ 'hb] = {pla_col_shared[43], ~pla_col_shared[37], ~pla_col_shared[38], ~pla_col_shared[38], pla_col_shared[150], ~pla_col_shared[145], pla_col_shared[41], pla_col_shared[144], pla_col_shared[145], ~pla_col_shared[146]};
       arA23[ 'hb] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b010: // Row: 2
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hb] = pla_col_shared[35];
       arA1[ 'hb] = {pla_col_shared[131], ~pla_col_shared[37], ~pla_col_shared[38], ~pla_col_shared[37], pla_col_shared[142], ~pla_col_shared[137], pla_col_shared[38], ~pla_col_shared[140], pla_col_shared[137], ~pla_col_shared[138]};
       arA23[ 'hb] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b011: // Row: 3
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hb] = pla_col_shared[35];
       arA1[ 'hb] = {pla_col_shared[43], ~pla_col_shared[37], ~pla_col_shared[38], ~pla_col_shared[38], pla_col_shared[150], ~pla_col_shared[145], ~pla_col_shared[147], pla_col_shared[144], pla_col_shared[145], ~pla_col_shared[146]};
       arA23[ 'hb] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b100: // Row: 4
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hb] = pla_col_shared[47];
       arA1[ 'hb] = {pla_col_shared[55], ~pla_col_shared[162], pla_col_shared[159], pla_col_shared[164], pla_col_shared[165], pla_col_shared[55], pla_col_shared[166], pla_col_shared[59], pla_col_shared[48], pla_col_shared[183]};
       arA23[ 'hb] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b101: // Row: 5
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hb] = pla_col_shared[47];
       arA1[ 'hb] = {pla_col_shared[55], ~pla_col_shared[162], pla_col_shared[159], pla_col_shared[164], pla_col_shared[165], pla_col_shared[55], pla_col_shared[166], pla_col_shared[59], pla_col_shared[48], pla_col_shared[183]};
       arA23[ 'hb] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b110: // Row: 6
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hb] = pla_col_shared[47];
       arA1[ 'hb] = {pla_col_shared[178], ~pla_col_shared[162], pla_col_shared[159], pla_col_shared[184], pla_col_shared[185], pla_col_shared[179], ~pla_col_shared[159], ~pla_col_shared[160], pla_col_shared[181], pla_col_shared[186]};
       arA23[ 'hb] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b111: // Row: 7
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hb] = pla_col_shared[35];
       arA1[ 'hb] = {pla_col_shared[131], ~pla_col_shared[37], ~pla_col_shared[38], ~pla_col_shared[37], pla_col_shared[142], ~pla_col_shared[137], pla_col_shared[38], ~pla_col_shared[140], pla_col_shared[137], ~pla_col_shared[138]};
       arA23[ 'hb] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87]};
    end
endcase

//
// Line: C
//
unique case( row86)

3'b000: // Row: 0
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hc] = pla_col_shared[77];
       arA1[ 'hc] = {pla_col_shared[82], ~pla_col_shared[79], ~pla_col_shared[111], ~pla_col_shared[111], pla_col_shared[81], pla_col_shared[82], pla_col_shared[83], pla_col_shared[84], pla_col_shared[78], ~pla_col_shared[85]};
       arA23[ 'hc] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b001: // Row: 1
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hc] = pla_col_shared[77];
       arA1[ 'hc] = {pla_col_shared[82], ~pla_col_shared[79], ~pla_col_shared[111], ~pla_col_shared[111], pla_col_shared[81], pla_col_shared[82], pla_col_shared[83], pla_col_shared[84], pla_col_shared[78], ~pla_col_shared[85]};
       arA23[ 'hc] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b010: // Row: 2
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hc] = pla_col_shared[77];
       arA1[ 'hc] = {pla_col_shared[167], ~pla_col_shared[79], ~pla_col_shared[111], ~pla_col_shared[79], pla_col_shared[168], pla_col_shared[169], pla_col_shared[111], ~pla_col_shared[170], pla_col_shared[171], ~pla_col_shared[172]};
       arA23[ 'hc] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b011: // Row: 3
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hc] = pla_col_shared[77];
       arA1[ 'hc] = {pla_col_shared[82], ~pla_col_shared[79], pla_col_shared[80], ~pla_col_shared[111], pla_col_shared[81], ~pla_col_shared[78], ~pla_col_shared[129], pla_col_shared[84], ~pla_col_shared[82], ~pla_col_shared[85]};
       arA23[ 'hc] = {pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[86]};
    end

3'b100: // Row: 4
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hc] = pla_col_shared[47];
       arA1[ 'hc] = {pla_col_shared[55], ~pla_col_shared[49], ~pla_col_shared[163], ~pla_col_shared[163], pla_col_shared[153], pla_col_shared[55], ~pla_col_shared[53], ~pla_col_shared[54], pla_col_shared[48], ~pla_col_shared[173]};
       arA23[ 'hc] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b101: // Row: 5
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hc] = pla_col_shared[47];
       arA1[ 'hc] = {~pla_col_shared[151], ~pla_col_shared[49], ~pla_col_shared[50], ~pla_col_shared[50], ~pla_col_shared[187], pla_col_shared[55], pla_col_shared[188], pla_col_shared[59], ~pla_col_shared[55], ~pla_col_shared[173]};
       arA23[ 'hc] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b110: // Row: 6
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hc] = ~pla_col_shared[189];
       arA1[ 'hc] = {~pla_col_shared[190], ~pla_col_shared[191], ~pla_col_shared[192], ~pla_col_shared[191], ~pla_col_shared[193], pla_col_shared[194], pla_col_shared[192], pla_col_shared[195], ~pla_col_shared[194], ~pla_col_shared[196]};
       arA23[ 'hc] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b111: // Row: 7
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hc] = pla_col_shared[77];
       arA1[ 'hc] = {pla_col_shared[82], ~pla_col_shared[79], pla_col_shared[80], ~pla_col_shared[111], pla_col_shared[81], ~pla_col_shared[78], ~pla_col_shared[129], pla_col_shared[84], ~pla_col_shared[82], ~pla_col_shared[85]};
       arA23[ 'hc] = {pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[86]};
    end
endcase

//
// Line: D
//
unique case( row86)

3'b000: // Row: 0
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hd] = pla_col_shared[77];
       arA1[ 'hd] = {pla_col_shared[82], ~pla_col_shared[79], ~pla_col_shared[111], ~pla_col_shared[111], pla_col_shared[81], pla_col_shared[82], pla_col_shared[83], pla_col_shared[84], pla_col_shared[78], ~pla_col_shared[85]};
       arA23[ 'hd] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b001: // Row: 1
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hd] = pla_col_shared[35];
       arA1[ 'hd] = {pla_col_shared[43], ~pla_col_shared[37], ~pla_col_shared[38], ~pla_col_shared[38], pla_col_shared[150], pla_col_shared[43], pla_col_shared[41], pla_col_shared[144], pla_col_shared[145], ~pla_col_shared[146]};
       arA23[ 'hd] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b010: // Row: 2
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hd] = pla_col_shared[35];
       arA1[ 'hd] = {pla_col_shared[131], ~pla_col_shared[37], ~pla_col_shared[38], ~pla_col_shared[37], pla_col_shared[142], pla_col_shared[135], pla_col_shared[38], ~pla_col_shared[140], pla_col_shared[137], ~pla_col_shared[138]};
       arA23[ 'hd] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b011: // Row: 3
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hd] = pla_col_shared[35];
       arA1[ 'hd] = {pla_col_shared[43], ~pla_col_shared[37], ~pla_col_shared[38], ~pla_col_shared[38], pla_col_shared[150], pla_col_shared[43], ~pla_col_shared[147], pla_col_shared[144], pla_col_shared[145], ~pla_col_shared[146]};
       arA23[ 'hd] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[87]};
    end

3'b100: // Row: 4
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hd] = pla_col_shared[47];
       arA1[ 'hd] = {pla_col_shared[55], ~pla_col_shared[49], ~pla_col_shared[163], ~pla_col_shared[163], pla_col_shared[153], pla_col_shared[55], pla_col_shared[166], pla_col_shared[154], pla_col_shared[48], ~pla_col_shared[173]};
       arA23[ 'hd] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b101: // Row: 5
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hd] = pla_col_shared[47];
       arA1[ 'hd] = {pla_col_shared[55], ~pla_col_shared[49], ~pla_col_shared[163], ~pla_col_shared[163], pla_col_shared[153], pla_col_shared[55], pla_col_shared[166], pla_col_shared[154], pla_col_shared[48], ~pla_col_shared[173]};
       arA23[ 'hd] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b110: // Row: 6
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hd] = pla_col_shared[47];
       arA1[ 'hd] = {pla_col_shared[178], ~pla_col_shared[49], ~pla_col_shared[163], ~pla_col_shared[162], pla_col_shared[157], pla_col_shared[179], pla_col_shared[163], ~pla_col_shared[180], pla_col_shared[181], ~pla_col_shared[182]};
       arA23[ 'hd] = {~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], ~pla_col_shared[18], pla_col_shared[18], ~pla_col_shared[18]};
    end

3'b111: // Row: 7
    begin // shared EA-column lookup; exact case/default semantics
       arIll[ 'hd] = pla_col_shared[35];
       arA1[ 'hd] = {pla_col_shared[131], ~pla_col_shared[37], ~pla_col_shared[38], ~pla_col_shared[37], pla_col_shared[142], pla_col_shared[135], pla_col_shared[38], ~pla_col_shared[140], pla_col_shared[137], ~pla_col_shared[138]};
       arA23[ 'hd] = {pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], ~pla_col_shared[87], pla_col_shared[87], pla_col_shared[87], ~pla_col_shared[86], pla_col_shared[86], ~pla_col_shared[86], ~pla_col_shared[87]};
    end
endcase
end


endmodule

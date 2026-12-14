// LEAN ORIGINAL GALAXIAN BOARD specialization; retain only standard 2bpp modes 0..3.
// Do not use with derivative boards; same public ports for migration.
// Independent graphics address extension rules for several board families.
// Mode is separate from address-map profile because the same decoder can
// have differing tile/sprite wiring. No original graphics data.
module bazset_gfx_code_mapper(
 input wire [3:0] mode,input wire [4:0] bank,
 input wire [7:0] tile_code,tile_attr,
 input wire [5:0] sprite_code,input wire [7:0] sprite_attr,
 output reg [9:0] tile_extended,
 output reg [7:0] sprite_extended
);
 always @* begin
   tile_extended={2'd0,tile_code};
   sprite_extended={2'd0,sprite_code};
   case(mode)
   1:begin // Moon Cresta bank enable and high-code gates
     if(bank[2]&&tile_code[7:6]==2'b10)tile_extended={1'b0,1'b1,bank[1:0],tile_code[5:0]};
     if(bank[2]&&sprite_code[5:4]==2'b10)sprite_extended={1'b0,1'b1,bank[1:0],sprite_code[3:0]};
   end
   2:begin tile_extended={1'b0,tile_attr[5],tile_code};sprite_extended={1'b0,sprite_attr[5],sprite_code};end
   3:begin
      // Pisces/UniWars use bank 0 or 1, Sky Base uses all four banks.
      tile_extended={bank[1:0],tile_code};
      sprite_extended={bank[1:0],sprite_code};
   end
   default:;
   endcase
 end
endmodule



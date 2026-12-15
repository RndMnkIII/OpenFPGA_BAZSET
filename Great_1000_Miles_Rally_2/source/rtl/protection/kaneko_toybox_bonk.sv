// Bonk TBSOP01 behavioral command engine, byte-accurate to MAME 0.289.
// start is issued after all four COM latches have reached FFFF.
// command/dest/subcmd are shared-RAM words at 0x10/0x12/0x14.
`timescale 1ns/1ps
`default_nettype none
module kaneko_toybox_bonk(
 input logic clk,input logic reset,input logic start,
 input logic [15:0] command,input logic [15:0] dest_byte,input logic [15:0] subcmd,
 input logic [15:0] dsw,
 output logic busy,output logic done,
 output logic ram_we,output logic [15:0] ram_byte_addr,output logic [7:0] ram_wdata,
 output logic eeprom_load_req,output logic eeprom_save_req,output logic eeprom_default_req,
 output logic rom_req,output logic [15:0] rom_addr,input logic rom_ready,input logic [7:0] rom_rdata
);
 (* ramstyle = "M10K" *) logic [7:0] r34[0:17],r30[0:655],r31[0:111],r32[0:127],r33[0:2559];
 logic [15:0] desc_start[0:63],desc_count[0:63];
 initial begin
  $readmemh("rtl/protection/bonk_mcu_4_34_bytes.hex",r34);
  $readmemh("rtl/protection/bonk_mcu_4_30_bytes.hex",r30);
  $readmemh("rtl/protection/bonk_mcu_4_31_bytes.hex",r31);
  $readmemh("rtl/protection/bonk_mcu_4_32_bytes.hex",r32);
  $readmemh("rtl/protection/bonk_mcu_4_33_bytes.hex",r33);
  $readmemh("rtl/protection/bonk_toybox_desc_start.hex",desc_start);
  $readmemh("rtl/protection/bonk_toybox_desc_count.hex",desc_count);
 end
 typedef enum logic[2:0]{IDLE,FIXED,GENERIC,DSW_HI,DSW_LO} st_t;
 st_t st;
 logic [15:0] idx,count;
 logic [15:0] base;
 logic [15:0] romstart;
 logic [5:0] active_sub;
 function automatic [7:0] dec_key(input [15:0] a);
  case(a[7:0])
   8'h00:dec_key=8'h7b;
   8'h01:dec_key=8'h82;
   8'h02:dec_key=8'hf0;
   8'h03:dec_key=8'hbc;
   8'h04:dec_key=8'h7f;
   8'h05:dec_key=8'h1d;
   8'h06:dec_key=8'ha2;
   8'h07:dec_key=8'hc5;
   8'h08:dec_key=8'h2a;
   8'h09:dec_key=8'hfa;
   8'h0a:dec_key=8'h55;
   8'h0b:dec_key=8'hee;
   8'h0c:dec_key=8'h1a;
   8'h0d:dec_key=8'hd0;
   8'h0e:dec_key=8'h59;
   8'h0f:dec_key=8'h76;
   8'h10:dec_key=8'h5e;
   8'h11:dec_key=8'h75;
   8'h12:dec_key=8'h79;
   8'h13:dec_key=8'h16;
   8'h14:dec_key=8'ha5;
   8'h15:dec_key=8'hf6;
   8'h16:dec_key=8'h84;
   8'h17:dec_key=8'hed;
   8'h18:dec_key=8'h0f;
   8'h19:dec_key=8'h2e;
   8'h1a:dec_key=8'hf2;
   8'h1b:dec_key=8'h36;
   8'h1c:dec_key=8'h61;
   8'h1d:dec_key=8'hac;
   8'h1e:dec_key=8'hcd;
   8'h1f:dec_key=8'hab;
   8'h20:dec_key=8'h01;
   8'h21:dec_key=8'h3b;
   8'h22:dec_key=8'h01;
   8'h23:dec_key=8'h87;
   8'h24:dec_key=8'h73;
   8'h25:dec_key=8'hab;
   8'h26:dec_key=8'hce;
   8'h27:dec_key=8'h5d;
   8'h28:dec_key=8'hd4;
   8'h29:dec_key=8'h1d;
   8'h2a:dec_key=8'h68;
   8'h2b:dec_key=8'h2a;
   8'h2c:dec_key=8'h35;
   8'h2d:dec_key=8'hea;
   8'h2e:dec_key=8'h13;
   8'h2f:dec_key=8'h27;
   8'h30:dec_key=8'h00;
   8'h31:dec_key=8'haa;
   8'h32:dec_key=8'h46;
   8'h33:dec_key=8'h36;
   8'h34:dec_key=8'h6e;
   8'h35:dec_key=8'h65;
   8'h36:dec_key=8'h80;
   8'h37:dec_key=8'h7e;
   8'h38:dec_key=8'h19;
   8'h39:dec_key=8'he2;
   8'h3a:dec_key=8'h96;
   8'h3b:dec_key=8'hab;
   8'h3c:dec_key=8'hac;
   8'h3d:dec_key=8'ha5;
   8'h3e:dec_key=8'h6c;
   8'h3f:dec_key=8'h63;
   8'h40:dec_key=8'h4a;
   8'h41:dec_key=8'h6f;
   8'h42:dec_key=8'h87;
   8'h43:dec_key=8'hf6;
   8'h44:dec_key=8'h6a;
   8'h45:dec_key=8'hac;
   8'h46:dec_key=8'h38;
   8'h47:dec_key=8'he2;
   8'h48:dec_key=8'h1f;
   8'h49:dec_key=8'h87;
   8'h4a:dec_key=8'hf9;
   8'h4b:dec_key=8'haa;
   8'h4c:dec_key=8'hf5;
   8'h4d:dec_key=8'h41;
   8'h4e:dec_key=8'h60;
   8'h4f:dec_key=8'ha6;
   8'h50:dec_key=8'h42;
   8'h51:dec_key=8'hb9;
   8'h52:dec_key=8'h30;
   8'h53:dec_key=8'hf2;
   8'h54:dec_key=8'hc3;
   8'h55:dec_key=8'h1c;
   8'h56:dec_key=8'h4e;
   8'h57:dec_key=8'h4b;
   8'h58:dec_key=8'h08;
   8'h59:dec_key=8'h10;
   8'h5a:dec_key=8'h42;
   8'h5b:dec_key=8'h32;
   8'h5c:dec_key=8'hbf;
   8'h5d:dec_key=8'hb2;
   8'h5e:dec_key=8'hc5;
   8'h5f:dec_key=8'h0f;
   8'h60:dec_key=8'h7a;
   8'h61:dec_key=8'hab;
   8'h62:dec_key=8'h97;
   8'h63:dec_key=8'hf6;
   8'h64:dec_key=8'he7;
   8'h65:dec_key=8'hb3;
   8'h66:dec_key=8'h46;
   8'h67:dec_key=8'hf8;
   8'h68:dec_key=8'hec;
   8'h69:dec_key=8'h2b;
   8'h6a:dec_key=8'h7d;
   8'h6b:dec_key=8'h5f;
   8'h6c:dec_key=8'hb1;
   8'h6d:dec_key=8'h10;
   8'h6e:dec_key=8'h03;
   8'h6f:dec_key=8'he4;
   8'h70:dec_key=8'h0f;
   8'h71:dec_key=8'h22;
   8'h72:dec_key=8'hdf;
   8'h73:dec_key=8'h8d;
   8'h74:dec_key=8'h10;
   8'h75:dec_key=8'h66;
   8'h76:dec_key=8'ha7;
   8'h77:dec_key=8'h7e;
   8'h78:dec_key=8'h96;
   8'h79:dec_key=8'hbd;
   8'h7a:dec_key=8'h5a;
   8'h7b:dec_key=8'haf;
   8'h7c:dec_key=8'haa;
   8'h7d:dec_key=8'h43;
   8'h7e:dec_key=8'hdf;
   8'h7f:dec_key=8'h10;
   8'h80:dec_key=8'h7c;
   8'h81:dec_key=8'h04;
   8'h82:dec_key=8'he2;
   8'h83:dec_key=8'h9d;
   8'h84:dec_key=8'h66;
   8'h85:dec_key=8'hd7;
   8'h86:dec_key=8'hf0;
   8'h87:dec_key=8'h02;
   8'h88:dec_key=8'h58;
   8'h89:dec_key=8'h8a;
   8'h8a:dec_key=8'h55;
   8'h8b:dec_key=8'h17;
   8'h8c:dec_key=8'h16;
   8'h8d:dec_key=8'he2;
   8'h8e:dec_key=8'he2;
   8'h8f:dec_key=8'h52;
   8'h90:dec_key=8'haf;
   8'h91:dec_key=8'hd9;
   8'h92:dec_key=8'hf9;
   8'h93:dec_key=8'h0d;
   8'h94:dec_key=8'h59;
   8'h95:dec_key=8'h70;
   8'h96:dec_key=8'h86;
   8'h97:dec_key=8'h3c;
   8'h98:dec_key=8'h05;
   8'h99:dec_key=8'hd1;
   8'h9a:dec_key=8'h52;
   8'h9b:dec_key=8'ha7;
   8'h9c:dec_key=8'hf0;
   8'h9d:dec_key=8'hbf;
   8'h9e:dec_key=8'h17;
   8'h9f:dec_key=8'hd0;
   8'ha0:dec_key=8'h23;
   8'ha1:dec_key=8'h15;
   8'ha2:dec_key=8'hfe;
   8'ha3:dec_key=8'h23;
   8'ha4:dec_key=8'hf2;
   8'ha5:dec_key=8'h80;
   8'ha6:dec_key=8'h60;
   8'ha7:dec_key=8'h6f;
   8'ha8:dec_key=8'h95;
   8'ha9:dec_key=8'h89;
   8'haa:dec_key=8'h67;
   8'hab:dec_key=8'h65;
   8'hac:dec_key=8'hc9;
   8'had:dec_key=8'h0e;
   8'hae:dec_key=8'hfc;
   8'haf:dec_key=8'h16;
   8'hb0:dec_key=8'hd6;
   8'hb1:dec_key=8'h8a;
   8'hb2:dec_key=8'h9f;
   8'hb3:dec_key=8'h25;
   8'hb4:dec_key=8'h2c;
   8'hb5:dec_key=8'h0f;
   8'hb6:dec_key=8'h2d;
   8'hb7:dec_key=8'he4;
   8'hb8:dec_key=8'h51;
   8'hb9:dec_key=8'hb2;
   8'hba:dec_key=8'ha8;
   8'hbb:dec_key=8'h18;
   8'hbc:dec_key=8'h3a;
   8'hbd:dec_key=8'h5d;
   8'hbe:dec_key=8'h66;
   8'hbf:dec_key=8'ha0;
   8'hc0:dec_key=8'h9f;
   8'hc1:dec_key=8'hb0;
   8'hc2:dec_key=8'h58;
   8'hc3:dec_key=8'hea;
   8'hc4:dec_key=8'h78;
   8'hc5:dec_key=8'h72;
   8'hc6:dec_key=8'h08;
   8'hc7:dec_key=8'h6a;
   8'hc8:dec_key=8'h90;
   8'hc9:dec_key=8'hb6;
   8'hca:dec_key=8'ha4;
   8'hcb:dec_key=8'hf5;
   8'hcc:dec_key=8'h08;
   8'hcd:dec_key=8'h19;
   8'hce:dec_key=8'h60;
   8'hcf:dec_key=8'h4e;
   8'hd0:dec_key=8'h92;
   8'hd1:dec_key=8'hbd;
   8'hd2:dec_key=8'hf1;
   8'hd3:dec_key=8'h05;
   8'hd4:dec_key=8'h67;
   8'hd5:dec_key=8'h4f;
   8'hd6:dec_key=8'h24;
   8'hd7:dec_key=8'h99;
   8'hd8:dec_key=8'h69;
   8'hd9:dec_key=8'h1d;
   8'hda:dec_key=8'h0c;
   8'hdb:dec_key=8'h6d;
   8'hdc:dec_key=8'he7;
   8'hdd:dec_key=8'h74;
   8'hde:dec_key=8'h88;
   8'hdf:dec_key=8'h22;
   8'he0:dec_key=8'h2d;
   8'he1:dec_key=8'h15;
   8'he2:dec_key=8'h7a;
   8'he3:dec_key=8'ha2;
   8'he4:dec_key=8'h37;
   8'he5:dec_key=8'ha9;
   8'he6:dec_key=8'ha0;
   8'he7:dec_key=8'hb0;
   8'he8:dec_key=8'h2c;
   8'he9:dec_key=8'hfb;
   8'hea:dec_key=8'h27;
   8'heb:dec_key=8'he5;
   8'hec:dec_key=8'h4f;
   8'hed:dec_key=8'hb6;
   8'hee:dec_key=8'hcd;
   8'hef:dec_key=8'h75;
   8'hf0:dec_key=8'hdc;
   8'hf1:dec_key=8'h39;
   8'hf2:dec_key=8'hce;
   8'hf3:dec_key=8'h6f;
   8'hf4:dec_key=8'h1f;
   8'hf5:dec_key=8'hfe;
   8'hf6:dec_key=8'hcc;
   8'hf7:dec_key=8'hb5;
   8'hf8:dec_key=8'he6;
   8'hf9:dec_key=8'hda;
   8'hfa:dec_key=8'hd8;
   8'hfb:dec_key=8'hee;
   8'hfc:dec_key=8'h85;
   8'hfd:dec_key=8'hee;
   8'hfe:dec_key=8'h2f;
   8'hff:dec_key=8'h04;
   default:dec_key=8'h00;
  endcase
 endfunction
 always_comb begin
  rom_req=(st==GENERIC)&&(count!=0);
  rom_addr=romstart+idx;
 end
 always_ff @(posedge clk) begin
  done<=0;ram_we<=0;eeprom_load_req<=0;eeprom_save_req<=0;eeprom_default_req<=0;
  if(reset) begin st<=IDLE;busy<=0;idx<=0;count<=0;base<=0;romstart<=0;active_sub<=0;ram_byte_addr<=0;ram_wdata<=0; end
  else case(st)
   IDLE: if(start) begin
    base<=dest_byte;idx<=0;
    case(command[15:8])
     8'h02:begin eeprom_load_req<=1;done<=1;end
     8'h42:begin eeprom_save_req<=1;done<=1;end
     8'h43:begin eeprom_default_req<=1;done<=1;end
     8'h03:begin busy<=1;st<=DSW_HI;end
     8'h04:begin
      active_sub<=subcmd[5:0];busy<=1;
      case(subcmd)
       16'h0034:begin count<=18;st<=FIXED;end
       16'h0030:begin count<=656;st<=FIXED;end
       16'h0031:begin count<=112;st<=FIXED;end
       16'h0032:begin count<=128;st<=FIXED;end
       16'h0033:begin count<=2560;st<=FIXED;end
       default:begin
        romstart<=desc_start[subcmd[5:0]];
        count<=desc_count[subcmd[5:0]];
        st<=GENERIC;
       end
      endcase
     end
     default:done<=1;
    endcase
   end
   DSW_HI:begin ram_we<=1;ram_byte_addr<=base;ram_wdata<=dsw[15:8];st<=DSW_LO;end
   DSW_LO:begin ram_we<=1;ram_byte_addr<=base+1'b1;ram_wdata<=dsw[7:0];busy<=0;done<=1;st<=IDLE;end
   FIXED:begin
    ram_we<=1;ram_byte_addr<=base+idx;
    case(active_sub)
     6'h34:ram_wdata<=r34[idx[4:0]];
     6'h30:ram_wdata<=r30[idx[9:0]];
     6'h31:ram_wdata<=r31[idx[6:0]];
     6'h32:ram_wdata<=r32[idx[6:0]];
     default:ram_wdata<=r33[idx[11:0]];
    endcase
    if(idx+1>=count)begin busy<=0;done<=1;st<=IDLE;end
    idx<=idx+1'b1;
   end
   GENERIC:begin
    if(count==0)begin busy<=0;done<=1;st<=IDLE;end
    else if(rom_ready) begin
     // MAME handle_04_subcommand writes a little-endian byte view of
     // shared uint16_t RAM. Our MCU byte port is 68000 big-endian, so
     // invert only the destination byte lane for generic level data.
     ram_we<=1;ram_byte_addr<=(base+idx)^16'h0001;
     // MAME decrypts the full MCU ROM in place with table[(address^1)&ff].
     // We fetch from raw upper-half MCU ROM, so the upper 0x10000 does not
     // change the low-byte key index.
     ram_wdata<=rom_rdata + dec_key((romstart+idx)^16'h0001);
     if(idx+1>=count)begin busy<=0;done<=1;st<=IDLE;end
     idx<=idx+1'b1;
    end
   end
   default:st<=IDLE;
  endcase
 end
endmodule
`default_nettype wire

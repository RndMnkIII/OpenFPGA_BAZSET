// Original game data: attract bit established by native MAME service menu;
// six cheats from Pugsy MAME cheat 0.279, dragngun.xml and dragngunj.xml.
// Transform only selected lanes, so unrelated RAM and masked reads stay exact.
module dg_b02_game_options(input wire enabled,attract,input wire [5:0] cheats,
 input wire [31:0] addr,raw_read,raw_write,input wire [3:0] sel,
 output wire [31:0] rdata,wdata);
 reg [31:0] mask,value;
 wire [31:0] lanes={{8{sel[3]}},{8{sel[2]}},{8{sel[1]}},{8{sel[0]}}};
 wire [31:0] selected_mask=mask&lanes;
 wire [31:0] cheat_read=(raw_read&~selected_mask)|(value&selected_mask);
 assign wdata=(raw_write&~selected_mask)|(value&selected_mask);
 assign rdata=enabled&&addr[31:2]==30'h47dd1&&sel[0]?
 ((cheat_read&32'hfffffffb)|{29'b0,attract,2'b0}):cheat_read;
 always @* begin
  mask=0;value=0;
  if(enabled)case(addr[31:2])
  30'h40002:if(cheats[0])begin mask=32'hff;value=32'h20;end
  30'h40022:if(cheats[1])begin mask=32'h00ff0000;value=32'h000a0000;end
  30'h40024:if(cheats[2])begin mask=32'hffff;value=32'h04ff;end
  30'h40042:if(cheats[3])begin mask=32'hff;value=32'h20;end
  30'h40062:if(cheats[4])begin mask=32'h00ff0000;value=32'h000a0000;end
  30'h40064:if(cheats[5])begin mask=32'hffff;value=32'h04ff;end
  default:begin end
  endcase
 end
endmodule

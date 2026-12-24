module p519_sd_regions(input logic [1:0] profile,input logic p2_si,input logic [4:0] region,
 output logic cold,output logic [1:0] slot);
 always_comb begin
 cold=0;slot=0;
 case(profile)
 0: begin cold=0;slot=0;end // P1129 NG and RE resident; natural GFX map
   1: begin cold=0;slot=0;end // P904: all profile1 graphics resident
 2: if(!p2_si&&(region==22||region==23))begin cold=1;slot={1'b0,region[0]};end
 3: case(region) 24:begin cold=1;slot=0;end 25:begin cold=1;slot=1;end 26:begin cold=1;slot=2;end 28:begin cold=1;slot=3;end default:;endcase
 endcase
 end
endmodule
module p519_sd_file(input logic [1:0] profile,input logic p2_si,input logic [22:0] packed_offset,
 output logic [31:0] file_offset);
 logic [4:0] region;
 always_comb begin
 case(profile)
 0:region=5'd15+{3'd0,packed_offset[22:21]};
 1:region={3'b011,packed_offset[22:21]};
 2:region=(p2_si?5'd18:5'd22)+{3'd0,packed_offset[22:21]};
 3:case(packed_offset[22:21]) 0:region=24;1:region=25;2:region=26;3:region=28;endcase
 endcase
 file_offset=(profile==0?32'h00880020:32'h01080020)+{6'b0,region,packed_offset[20:0]};
 end
endmodule

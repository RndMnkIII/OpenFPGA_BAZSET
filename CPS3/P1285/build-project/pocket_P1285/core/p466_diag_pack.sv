// Pure field pack: preserve five-game report EXACT, reuse existing fields only for qualified raw 3S.
// legacy fields come from existing recorder and P463 RTC-at-Stop metadata.
module p466_diag_pack(
 input wire thirdstrike_qualified,
 input wire [31:0] legacy_fields[0:14],
 input wire [31:0] pf_bytes,pf_counts,shadow_audio,
 input wire [23:0] profile_audio,
 output wire [31:0] fields[0:14]
);
 wire v2=thirdstrike_qualified&&(legacy_fields[0]==32'h882a5183||legacy_fields[0]==32'h8ded50bf);
 genvar i;
 generate
 for(i=0;i<15;i=i+1)begin:field
  if(i==7)assign fields[i]=v2?pf_bytes:legacy_fields[i];
  else if(i==8)assign fields[i]=v2?pf_counts:legacy_fields[i];
  else if(i==9)assign fields[i]=v2?(shadow_audio|{27'b0,(legacy_fields[9][2]||legacy_fields[9][8]),4'b0}):legacy_fields[i];
  else if(i==10)assign fields[i]=v2?{legacy_fields[10][31:24],profile_audio|{legacy_fields[9][0],2'b0,(|legacy_fields[9][31:28]),20'b0}}:legacy_fields[i];
  else if(i==12)assign fields[i]=v2?({1'b1,legacy_fields[i][30:0]}):legacy_fields[i];
  else assign fields[i]=legacy_fields[i];
 end
 endgenerate
endmodule

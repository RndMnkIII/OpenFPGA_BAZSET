// P447 independent all-raw Third Strike physical map; isolated proof only.
// Bank 0 SDR, 1 PSRAM1, 2 PSRAM2. Caller owns frozen profile and shadow lifetime.
module p463_ts_runtime_map(
 input logic active,is_write,input logic [2:0] owner,
 input logic [26:0] addr,input logic [5:0] nbytes,
 input logic shadow_slot_valid,input logic [10:0] shadow_page_tag,shadow_slot,
 output logic valid,shadow_required,output logic [1:0] bank,output logic [25:0] paddr,
 output logic [10:0] shadow_page,output logic [11:0] shadow_offset
);
 localparam logic [27:0] GFX_START=28'h02000000,GFX_PS2_START=28'h03200000,GFX_PS2_END=28'h04200000,GFX_END=28'h06000000;
 logic [27:0] a,e;
 logic span_valid;
 assign a={1'b0,addr};
 assign e=a+{22'd0,nbytes};
 assign span_valid=(nbytes!=0 && nbytes<=16 && ({2'b00,addr[3:0]}+nbytes)<=16)
         || (nbytes==32 && addr[4:0]==0);
 assign shadow_page=addr[22:12];
 assign shadow_offset=addr[11:0];
 always_comb begin
  valid=0;shadow_required=0;bank=0;paddr=0;
  if(active && span_valid && owner<=4)begin
   if(e<=28'h0080000 && owner==3 && !is_write)begin
    valid=1;paddr=26'h3e00000+26'(a);
   end else if(a>=28'h0080000 && e<=28'h0180000 && (owner==3||(owner==4&&!is_write)))begin
    valid=1;paddr=26'h3e00000+26'(a);
   end else if(a>=28'h0800000 && e<=28'h1000000 && ((owner==0&&!is_write)||owner==2))begin
    shadow_required=1;
    if(shadow_slot_valid && shadow_page_tag==shadow_page && shadow_slot<11'd1280)begin
      valid=1;paddr=26'h3800000+{3'd0,shadow_slot,shadow_offset};
    end
   end else if(a>=28'h1000000 && e<=GFX_START && owner==3&&!is_write)begin
    valid=1;bank=1;paddr=26'(a-28'h1000000);
   end else if(a>=GFX_START && e<=GFX_END && !is_write && (owner==1||owner==2||owner==3))begin
    if(e<=GFX_PS2_START)begin valid=1;paddr=26'(a-GFX_START);end
    else if(a>=GFX_PS2_START && e<=GFX_PS2_END)begin valid=1;bank=2;paddr=26'(a-GFX_PS2_START);end
    else if(a>=GFX_PS2_END)begin valid=1;paddr=26'(a-28'h3000000);end
   end else if(a>=28'h6000000 && e<=28'h6100000 && owner==2 && !is_write)begin
    valid=1;bank=0;paddr=26'h3d00000+26'(a-28'h6000000);
   end else if(a>=28'h7000000 && e<=28'h7800000 && ((owner==0&&!is_write)||owner==2))begin
    valid=1;bank=0;paddr=26'h3000000+26'(a-28'h7000000);
   end else if(a>=28'h7800000 && e<=28'h7880000 && owner==2)begin
    valid=1;paddr=26'h3f80000+26'(a-28'h7800000);
   end
  end
 end
endmodule

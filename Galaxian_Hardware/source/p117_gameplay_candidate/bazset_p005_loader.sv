
// Lean Galaxian-family GXHW v1 sequential payload validator.
// Accepts header and region bytes in order, writes only while execution is
// held, and asserts loaded only after geometry, CRCs and exact host finish.
// Only 23 selected ROM sets; 17 exact profile/control pairs and three geometry shapes.
module bazset_p005_loader(
 input wire clk,reset,start,abort_load,finish,
 input wire byte_valid,input wire [7:0] byte_data,
 output wire byte_ready,
 output reg failed,loaded,
 output wire execution_hold,
 output reg [2:0] profile,
 output reg [7:0] controls,
 output reg [2:0] flags,
 output reg region_we,
 output reg [2:0] region_id,
 output reg [15:0] region_addr,
 output reg [7:0] region_data,
 output wire [31:0] received, output wire finish_ready, output reg [16:0] gfx_bytes, output reg [10:0] prom_bytes
);
 localparam [2:0] IDLE=0,HDR=1,CHECK=2,REGION=3,NEXT=4,WAITFIN=5,DONE=6,ERROR=7;
 reg [2:0] state;
 // The largest accepted tuple is 82016 bytes; each region is <=65536.
 reg [0:0] hp_packed;
 wire [7:0] hp={1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,hp_packed[0]};
 reg [5:0] hctl_packed;
 wire [7:0] hctl={1'b0,1'b0,hctl_packed[5],hctl_packed[4],hctl_packed[3],hctl_packed[2],hctl_packed[1],hctl_packed[0]};
 wire [7:0] hflags={1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0};
 wire [31:0] hlen0={1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b1,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0};
 reg [2:0] hlen1_packed;
 wire [31:0] hlen1={1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,hlen1_packed[2],hlen1_packed[1],hlen1_packed[0],1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0};
 wire [31:0] hlen2={1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b1,1'b0,1'b0,1'b0,1'b0,1'b0};
 wire [31:0] hlen3={1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0};
 wire [31:0] hlen4={1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0};
 reg [2:0] htotal_packed;
 wire [31:0] htotal={1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b1,1'b0,htotal_packed[2],htotal_packed[1],htotal_packed[0],1'b0,1'b0,1'b0,1'b0,1'b0,1'b1,1'b1,1'b0,1'b0,1'b0,1'b0,1'b0};
 reg [31:0] hc0;
 reg [31:0] hc1;
 reg [31:0] hc2;
 reg hc3_bad; wire [31:0] hc3={31'd0,hc3_bad};
 reg hc4_bad; wire [31:0] hc4={31'd0,hc4_bad};
 reg [31:0] hcrc;
 reg header_constant_bad;
 reg [31:0] crc;
 reg [16:0] idx;
 reg [16:0] count;
 reg [2:0] cur;
 reg [16:0] current_length;
 reg [31:0] current_crc;
 assign received={15'd0,count};
 function [31:0] crc_byte(input [31:0] prev,input [7:0] b);
 reg [31:0] t;integer k;
 begin t=prev^{24'd0,b};for(k=0;k<8;k=k+1)t=t[0]?((t>>1)^32'hedb88320):(t>>1);crc_byte=t;end
 endfunction
 wire [31:0] next_crc=crc_byte(crc,byte_data);
 // A case key selects one of the original exact tuples; default rejects.
 // Only 17 Galaxian-family control/profile keys admitted.
 reg geometry_match;
 always @* begin
   geometry_match=0;
   case({hp,hctl})
16'h0000, 16'h0007, 16'h0008, 16'h0009, 16'h000b, 16'h000c, 16'h000d, 16'h000e, 16'h000f, 16'h001f: geometry_match=(hflags==8'd0&&hlen1==32'd4096&&hlen2==32'd32&&hlen3==32'd0&&hlen4==32'd0&&htotal==32'd69728);
16'h0101, 16'h0112, 16'h0117, 16'h0018, 16'h0019, 16'h0020: geometry_match=(hflags==8'd0&&hlen1==32'd8192&&hlen2==32'd32&&hlen3==32'd0&&hlen4==32'd0&&htotal==32'd73824);

16'h011e: geometry_match=(hflags==8'd0&&hlen1==32'd16384&&hlen2==32'd32&&hlen3==32'd0&&hlen4==32'd0&&htotal==32'd82016);

     default: geometry_match=0;
   endcase
 end
 wire exact_geometry=(hlen0==32'd65536)&&geometry_match;
 // Full-width fields still reject malformed header values; no narrowing
 // before validation. The region logic may safely use the proven bounds.
 wire valid_hdr=exact_geometry&&!header_constant_bad&&hcrc==~crc;
 always @* begin
   current_length=0; current_crc=0;
   case(cur)
     3'd0:begin current_length=17'd65536; current_crc=hc0; end
     3'd1:begin current_length=hlen1[16:0]; current_crc=hc1; end
     3'd2:begin current_length=hlen2[16:0]; current_crc=hc2; end
     3'd3:begin current_length=hlen3[16:0]; current_crc=hc3; end
     3'd4:begin current_length=hlen4[16:0]; current_crc=hc4; end
     default: ;
   endcase
 end
 assign finish_ready=state==WAITFIN&&!failed; assign byte_ready=(state==HDR||state==REGION)&&!failed;
 assign execution_hold=!loaded;
 task fail;
 begin state<=ERROR;failed<=1;loaded<=0;end endtask
 always @(posedge clk)begin
   region_we<=0;
   if(reset)begin state<=IDLE;failed<=0;loaded<=0;count<=0;crc<=32'hffffffff;header_constant_bad<=0;idx<=0;cur<=0;profile<=0;controls<=0;flags<=0;region_id<=0;region_addr<=0;region_data<=0;gfx_bytes<=0;prom_bytes<=0;end
   else if(start)begin state<=HDR;failed<=0;loaded<=0;count<=0;crc<=32'hffffffff;header_constant_bad<=0;idx<=0;cur<=0;end
   else if(abort_load)fail();
   else if(finish&&state!=WAITFIN)fail();
   else case(state)
   HDR:if(byte_valid&&byte_ready)begin
     case(count[5:0])
       6'd0:if(byte_data!=8'h47)header_constant_bad<=1;
       6'd1:if(byte_data!=8'h58)header_constant_bad<=1;
       6'd2:if(byte_data!=8'h48)header_constant_bad<=1;
       6'd3:if(byte_data!=8'h57)header_constant_bad<=1;
       6'd4:if(byte_data!=8'd1)header_constant_bad<=1;
       6'd5:begin hp_packed[0]<=byte_data[0]; if((byte_data&8'hfe)!=8'h00)header_constant_bad<=1; end
       6'd6:begin hctl_packed[0]<=byte_data[0]; hctl_packed[1]<=byte_data[1]; hctl_packed[2]<=byte_data[2]; hctl_packed[3]<=byte_data[3]; hctl_packed[4]<=byte_data[4]; hctl_packed[5]<=byte_data[5]; if((byte_data&8'hc0)!=8'h00)header_constant_bad<=1; end
       6'd7:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd8:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd9:begin if((byte_data&8'hff)!=8'h01)header_constant_bad<=1; end
       6'd10:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd11:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd12:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd13:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd14:begin hlen1_packed[0]<=byte_data[4]; hlen1_packed[1]<=byte_data[5]; hlen1_packed[2]<=byte_data[6]; if((byte_data&8'h8f)!=8'h00)header_constant_bad<=1; end
       6'd15:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd16:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd17:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd18:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd19:begin if((byte_data&8'hff)!=8'h20)header_constant_bad<=1; end
       6'd20:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd21:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd22:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd23:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd24:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd25:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd26:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd27:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd48:begin if((byte_data&8'hff)!=8'h00)header_constant_bad<=1; end
       6'd49:begin if((byte_data&8'hff)!=8'h01)header_constant_bad<=1; end
       6'd50:begin htotal_packed[0]<=byte_data[4]; htotal_packed[1]<=byte_data[5]; htotal_packed[2]<=byte_data[6]; if((byte_data&8'h8f)!=8'h00)header_constant_bad<=1; end
       6'd51:begin if((byte_data&8'hff)!=8'h60)header_constant_bad<=1; end
       6'd28:hc0[31:24]<=byte_data;
       6'd29:hc0[23:16]<=byte_data;
       6'd30:hc0[15:8]<=byte_data;
       6'd31:hc0[7:0]<=byte_data;
       6'd32:hc1[31:24]<=byte_data;
       6'd33:hc1[23:16]<=byte_data;
       6'd34:hc1[15:8]<=byte_data;
       6'd35:hc1[7:0]<=byte_data;
       6'd36:hc2[31:24]<=byte_data;
       6'd37:hc2[23:16]<=byte_data;
       6'd38:hc2[15:8]<=byte_data;
       6'd39:hc2[7:0]<=byte_data;
       6'd40:hc3_bad<=(byte_data!=0);
       6'd41:hc3_bad<=hc3_bad||(byte_data!=0);
       6'd42:hc3_bad<=hc3_bad||(byte_data!=0);
       6'd43:hc3_bad<=hc3_bad||(byte_data!=0);
       6'd44:hc4_bad<=(byte_data!=0);
       6'd45:hc4_bad<=hc4_bad||(byte_data!=0);
       6'd46:hc4_bad<=hc4_bad||(byte_data!=0);
       6'd47:hc4_bad<=hc4_bad||(byte_data!=0);
       6'd52:hcrc[31:24]<=byte_data;
       6'd53:hcrc[23:16]<=byte_data;
       6'd54:hcrc[15:8]<=byte_data;
       6'd55:hcrc[7:0]<=byte_data;
       default:if(count>=17'd56&&byte_data!=0)header_constant_bad<=1;
     endcase
     if(count<17'd52)crc<=next_crc;
     count<=count+17'd1;
     if(count==17'd63)state<=CHECK;
   end
   CHECK:if(!valid_hdr)fail();else begin
     gfx_bytes<=hlen1[16:0];prom_bytes<=hlen2[10:0];profile<={2'b00,hp_packed[0]};controls<={2'b00,hctl_packed};flags<=3'd0;
     state<=NEXT;cur<=0;idx<=0;crc<=32'hffffffff;
   end
   NEXT:begin
     idx<=0;crc<=32'hffffffff;
     if(cur==5)begin if(count==htotal[16:0])state<=WAITFIN;else fail();end
     else if(current_length==0)begin if(current_crc!=0)fail();else cur<=cur+1;end
     else state<=REGION;
   end
   REGION:if(byte_valid&&byte_ready)begin
     region_we<=1;region_id<={1'b0,cur[1:0]};region_addr<=idx[15:0];region_data<=byte_data;
     count<=count+17'd1;idx<=idx+17'd1;crc<=next_crc;
     if(cur==0 && idx>=17'd24576 && byte_data!=0)fail();
     else if((idx+17'd1)==current_length)begin
       if(~next_crc!=current_crc)fail();else begin cur<=cur+1;state<=NEXT;end
     end
   end
   WAITFIN:begin
     if(byte_valid)fail();
     else if(finish)begin loaded<=1;state<=DONE;end
   end
   default:;
   endcase
 end
endmodule


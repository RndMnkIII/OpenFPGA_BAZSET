// Generated from candidate ROM metadata; a separate CRC/readback gate is mandatory.
module p025_rom_profile(input logic clk,rst,begin_valid,input logic [47:0] begin_size,input logic word_valid,input logic [2:0] word_index,input logic [31:0] word_data,output logic accept_size,header_ready,fault,output logic [2:0] title_id,output logic [1:0] profile,output logic [31:0] expected_size,expected_crc);
logic [5:0] mask,size_mask,match_mask;logic [2:0] next_index;logic loading,extended;
always_comb begin
 size_mask=0;match_mask=0;
 size_mask[0]=(begin_size==48'd46661664 || begin_size==48'd48758816);
 size_mask[1]=(begin_size==48'd46661664 || begin_size==48'd50855968);
 size_mask[2]=(begin_size==48'd55050272 || begin_size==48'd57147424);
 size_mask[3]=(begin_size==48'd67633184 || begin_size==48'd73924640);
 size_mask[4]=(begin_size==48'd67633184 || begin_size==48'd69730336);
 size_mask[5]=(begin_size==48'd84410400);
 case(word_index)
  3'd0: begin
   match_mask[0]=mask[0] && word_data==32'h00000100;
   match_mask[1]=mask[1] && word_data==32'h00000100;
   match_mask[2]=mask[2] && word_data==32'h00000100;
   match_mask[3]=mask[3] && word_data==32'h00000100;
   match_mask[4]=mask[4] && word_data==32'h00000100;
   match_mask[5]=mask[5] && word_data==32'h00000100;
  end
  3'd1: begin
   match_mask[0]=mask[0] && word_data==32'h11003100;
   match_mask[1]=mask[1] && word_data==32'h11003100;
   match_mask[2]=mask[2] && word_data==32'h21004100;
   match_mask[3]=mask[3] && word_data==32'h21004100;
   match_mask[4]=mask[4] && word_data==32'h21004100;
   match_mask[5]=mask[5] && word_data==32'h21004100;
  end
  3'd2: begin
   match_mask[0]=mask[0] && word_data==32'h51005900;
   match_mask[1]=mask[1] && word_data==32'h51005900;
   match_mask[2]=mask[2] && word_data==32'h61006900;
   match_mask[3]=mask[3] && word_data==32'h61008100;
   match_mask[4]=mask[4] && word_data==32'h61008100;
   match_mask[5]=mask[5] && word_data==32'h61008100;
  end
  3'd3: begin
   match_mask[0]=mask[0] && word_data==32'h59000000;
   match_mask[1]=mask[1] && word_data==32'h59000000;
   match_mask[2]=mask[2] && word_data==32'h69000000;
   match_mask[3]=mask[3] && word_data==32'h81000000;
   match_mask[4]=mask[4] && word_data==32'h81000000;
   match_mask[5]=mask[5] && word_data==32'ha1000000;
  end
  3'd4: begin
   match_mask[0]=mask[0] && word_data==32'hb5fe053e;
   match_mask[1]=mask[1] && word_data==32'h9e300ab1;
   match_mask[2]=mask[2] && word_data==32'h02203ee3;
   match_mask[3]=mask[3] && word_data==32'h00000000;
   match_mask[4]=mask[4] && word_data==32'h23323ee3;
   match_mask[5]=mask[5] && word_data==32'ha55432b4;
  end
  3'd5: begin
   match_mask[0]=mask[0] && word_data==32'hfc03925a;
   match_mask[1]=mask[1] && word_data==32'ha175b82c;
   match_mask[2]=mask[2] && word_data==32'h01301972;
   match_mask[3]=mask[3] && word_data==32'h00000000;
   match_mask[4]=mask[4] && word_data==32'h03021972;
   match_mask[5]=mask[5] && word_data==32'h0c129981;
  end
  3'd6: begin
   match_mask[0]=mask[0] && word_data==32'h01110000;
   match_mask[1]=mask[1] && word_data==32'h01110000;
   match_mask[2]=mask[2] && word_data==32'h01910000;
   match_mask[3]=mask[3] && word_data==32'h02970000;
   match_mask[4]=mask[4] && word_data==32'h01970000;
   match_mask[5]=mask[5] && word_data==32'h019f0000;
  end
  3'd7: begin
   match_mask[0]=mask[0] && word_data==32'h00000000;
   match_mask[1]=mask[1] && word_data==32'h00000000;
   match_mask[2]=mask[2] && word_data==32'h00000000;
   match_mask[3]=mask[3] && word_data==32'h00000000;
   match_mask[4]=mask[4] && word_data==32'h00000000;
   match_mask[5]=mask[5] && word_data==32'h00000000;
  end
 endcase
 accept_size=!rst&&!loading&&!header_ready&&!fault&&|size_mask;
end
// A valid word 4 is unique among all six title keys. The metadata
// can be decoded on any later loading edge, before final word validation.
// It is exposed only after the original final acceptance event and is
// held even on a subsequent protocol fault, matching the old outputs.
logic metadata_committed;
logic [2:0] pending_title;
logic [1:0] pending_profile;
logic [31:0] pending_size,pending_crc;
// Committed title output registered with original profile commit.
// P808: registered committed profile; remove live commit mux from runtime cone.
assign expected_size=metadata_committed?pending_size:32'd0;
assign expected_crc=metadata_committed?pending_crc:32'd0;
always_ff @(posedge clk) if(loading && next_index>=3'd5 && !fault && !rst) begin
 case(mask)
  6'b000001: begin pending_title<=3'd0;pending_profile<=2'd0;pending_size<=extended?32'd48758816:32'd46661664;pending_crc<=extended?32'hecdb7e7c:32'h840da600;end
  6'b000010: begin pending_title<=3'd1;pending_profile<=2'd0;pending_size<=extended?32'd50855968:32'd46661664;pending_crc<=extended?32'hc1d1ea0e:32'h970e65ce;end
  6'b000100: begin pending_title<=3'd2;pending_profile<=2'd1;pending_size<=extended?32'd57147424:32'd55050272;pending_crc<=extended?32'h4718db6b:32'hb9412cc3;end
  6'b001000: begin pending_title<=3'd3;pending_profile<=2'd2;pending_size<=extended?32'd73924640:32'd67633184;pending_crc<=extended?32'ha038eb28:32'he4ce6a10;end
  6'b010000: begin pending_title<=3'd4;pending_profile<=2'd2;pending_size<=extended?32'd69730336:32'd67633184;pending_crc<=extended?32'h8073466f:32'h9bd649ec;end
  6'b100000: begin pending_title<=3'd5;pending_profile<=2'd3;pending_size<=32'd84410400;pending_crc<=32'h882a5183;end
  default: begin end
 endcase
end
always_ff @(posedge clk) begin
 if(rst)begin mask<=0; extended<=0; next_index<=0; loading<=0; header_ready<=0;fault<=0;metadata_committed<=0;profile<=2'd3;title_id<=3'd0;end
 else if(!fault)begin
  if(begin_valid)begin
   if(!accept_size || word_valid)begin fault<=1;header_ready<=0;loading<=0;end
   else begin mask<=size_mask;extended<=(begin_size==48'd50855968 || begin_size==48'd48758816 || begin_size==48'd57147424 || begin_size==48'd69730336 || begin_size==48'd73924640);next_index<=0;loading<=1; end
  end else if(word_valid)begin
   if(!loading||word_index!=next_index||match_mask==0)begin fault<=1;loading<=0;header_ready<=0;end
   else begin mask<=match_mask;
    if(next_index==7)begin loading<=0;
     case(mask)
      6'b000001,6'b000010,6'b000100,6'b001000,6'b010000,6'b100000:
       begin header_ready<=1;metadata_committed<=1;profile<=pending_profile;title_id<=pending_title;end
      default: begin fault<=1;header_ready<=0;end
     endcase
    end else next_index<=next_index+1'b1;
   end
  end
 end
end
endmodule

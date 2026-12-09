// Generated from candidate ROM metadata; a separate CRC/readback gate is mandatory.
module p025_rom_profile(input logic clk,rst,begin_valid,input logic [47:0] begin_size,input logic word_valid,input logic [2:0] word_index,input logic [31:0] word_data,output logic accept_size,header_ready,fault,output logic [2:0] title_id,output logic [1:0] profile,output logic [31:0] expected_size,expected_crc);
logic [4:0] mask,size_mask,match_mask;logic [2:0] next_index;logic loading;
always_comb begin
 size_mask=0;match_mask=0;
 size_mask[0]=(begin_size==48'd46661664);
 size_mask[1]=(begin_size==48'd46661664);
 size_mask[2]=(begin_size==48'd55050272);
 size_mask[3]=(begin_size==48'd67633184);
 size_mask[4]=(begin_size==48'd67633184);
 case(word_index)
  3'd0: begin
   match_mask[0]=mask[0] && word_data==32'h00000100;
   match_mask[1]=mask[1] && word_data==32'h00000100;
   match_mask[2]=mask[2] && word_data==32'h00000100;
   match_mask[3]=mask[3] && word_data==32'h00000100;
   match_mask[4]=mask[4] && word_data==32'h00000100;
  end
  3'd1: begin
   match_mask[0]=mask[0] && word_data==32'h11003100;
   match_mask[1]=mask[1] && word_data==32'h11003100;
   match_mask[2]=mask[2] && word_data==32'h21004100;
   match_mask[3]=mask[3] && word_data==32'h21004100;
   match_mask[4]=mask[4] && word_data==32'h21004100;
  end
  3'd2: begin
   match_mask[0]=mask[0] && word_data==32'h51005900;
   match_mask[1]=mask[1] && word_data==32'h51005900;
   match_mask[2]=mask[2] && word_data==32'h61006900;
   match_mask[3]=mask[3] && word_data==32'h61008100;
   match_mask[4]=mask[4] && word_data==32'h61008100;
  end
  3'd3: begin
   match_mask[0]=mask[0] && word_data==32'h59000000;
   match_mask[1]=mask[1] && word_data==32'h59000000;
   match_mask[2]=mask[2] && word_data==32'h69000000;
   match_mask[3]=mask[3] && word_data==32'h81000000;
   match_mask[4]=mask[4] && word_data==32'h81000000;
  end
  3'd4: begin
   match_mask[0]=mask[0] && word_data==32'hb5fe053e;
   match_mask[1]=mask[1] && word_data==32'h9e300ab1;
   match_mask[2]=mask[2] && word_data==32'h02203ee3;
   match_mask[3]=mask[3] && word_data==32'h00000000;
   match_mask[4]=mask[4] && word_data==32'h23323ee3;
  end
  3'd5: begin
   match_mask[0]=mask[0] && word_data==32'hfc03925a;
   match_mask[1]=mask[1] && word_data==32'ha175b82c;
   match_mask[2]=mask[2] && word_data==32'h01301972;
   match_mask[3]=mask[3] && word_data==32'h00000000;
   match_mask[4]=mask[4] && word_data==32'h03021972;
  end
  3'd6: begin
   match_mask[0]=mask[0] && word_data==32'h01110000;
   match_mask[1]=mask[1] && word_data==32'h01110000;
   match_mask[2]=mask[2] && word_data==32'h01910000;
   match_mask[3]=mask[3] && word_data==32'h02970000;
   match_mask[4]=mask[4] && word_data==32'h01970000;
  end
  3'd7: begin
   match_mask[0]=mask[0] && word_data==32'h00000000;
   match_mask[1]=mask[1] && word_data==32'h00000000;
   match_mask[2]=mask[2] && word_data==32'h00000000;
   match_mask[3]=mask[3] && word_data==32'h00000000;
   match_mask[4]=mask[4] && word_data==32'h00000000;
  end
 endcase
 accept_size=!rst&&!loading&&!header_ready&&!fault&&|size_mask;
end
always_ff @(posedge clk) begin
 if(rst)begin mask<=0; next_index<=0; loading<=0; header_ready<=0;fault<=0;title_id<=0;profile<=3;expected_size<=0;expected_crc<=0;end
 else if(!fault)begin
  if(begin_valid)begin
   if(!accept_size || word_valid)begin fault<=1;header_ready<=0;loading<=0;end
   else begin mask<=size_mask;next_index<=0;loading<=1; end
  end else if(word_valid)begin
   if(!loading||word_index!=next_index||match_mask==0)begin fault<=1;loading<=0;header_ready<=0;end
   else begin mask<=match_mask;
    if(next_index==7)begin loading<=0;
     case(match_mask)
      5'b00001: begin header_ready<=1;title_id<=3'd0;profile<=2'd0;expected_size<=32'd46661664;expected_crc<=32'h840da600;end
      5'b00010: begin header_ready<=1;title_id<=3'd1;profile<=2'd0;expected_size<=32'd46661664;expected_crc<=32'h970e65ce;end
      5'b00100: begin header_ready<=1;title_id<=3'd2;profile<=2'd1;expected_size<=32'd55050272;expected_crc<=32'hb9412cc3;end
      5'b01000: begin header_ready<=1;title_id<=3'd3;profile<=2'd2;expected_size<=32'd67633184;expected_crc<=32'he4ce6a10;end
      5'b10000: begin header_ready<=1;title_id<=3'd4;profile<=2'd2;expected_size<=32'd67633184;expected_crc<=32'h9bd649ec;end
      default: begin fault<=1;header_ready<=0;end
     endcase
    end else next_index<=next_index+1'b1;
   end
  end
 end
end
endmodule

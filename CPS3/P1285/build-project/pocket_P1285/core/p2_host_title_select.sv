
// Isolated host selector proposal. System profile decoder remains authoritative.
// Host compares the same immutable header marker; setup must compare both title epochs.
module p2_host_title_select(
 input logic clk,rst,invalidate,boot_begin,input logic [47:0] begin_size,
 input logic word_valid,input logic [31:0] word_addr,word_data,
 output logic profile2,p2_si,title_ready,fault);
 logic pair_p0;
 always_ff @(posedge clk) begin
  if(rst||invalidate)begin pair_p0<=0;profile2<=0;p2_si<=0;title_ready<=0;fault<=0;end
  else if(boot_begin)begin
   pair_p0<=begin_size==48'd46661664||begin_size==48'd48758816||begin_size==48'd50855968;
   profile2<=begin_size==48'd67633184||begin_size==48'd69730336||begin_size==48'd73924640||begin_size==48'd46661664||begin_size==48'd48758816||begin_size==48'd50855968;
   p2_si<=0;title_ready<=0;fault<=0;
  end else if(profile2&&word_valid&&!fault)begin
   if(word_addr==32'd16)begin
    if(title_ready)fault<=1;
    else if(pair_p0)case(word_data)
      32'h9e300ab1:begin p2_si<=1;title_ready<=1;end
      32'hb5fe053e:begin p2_si<=0;title_ready<=1;end
      default:fault<=1;
    endcase
    else case(word_data)
      32'h00000000:begin p2_si<=1;title_ready<=1;end
      32'h23323ee3:begin p2_si<=0;title_ready<=1;end
      default:fault<=1;
    endcase
   end else if(!title_ready&&word_addr>=32'd32)fault<=1;
  end
 end
endmodule

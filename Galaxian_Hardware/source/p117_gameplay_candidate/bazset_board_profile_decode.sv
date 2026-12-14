// One physical Galaxian I/O map with a Moon Cresta address-bank select.
// Admitted profiles: 0 Galaxian, 1 Moon Cresta. Only Sky Base (30) and
// Victory (31) alter this address map; other admitted variants alter controls,
// graphics, or ROM payload. Derivative board selects are intentionally absent.
module bazset_board_profile_decode(
 input wire [2:0] profile,input wire [7:0] variant,
 input wire [15:0] addr,
 input wire mreq_n,iorq_n,rd_n,wr_n,
 output reg [11:0] read_select,
 output reg [23:0] write_select,
 output wire [11:0] work_offset,
 output wire [9:0] video_offset,
 output wire [9:0] object_offset,
 output reg [2:0] io_offset,
 output reg [1:0] ppi_index
);
 wire moon=profile==1;
 wire gal=profile==0;
 wire sky=variant==30;
 wire victory=variant==31;
 wire hiwork=victory&&addr[15];
 assign work_offset={hiwork,((sky||hiwork)?addr[10]:1'b0),addr[9:0]};
 assign video_offset=addr[9:0];
 assign object_offset={2'b00,addr[7:0]};
 wire base_region=(gal&&addr[15:14]==2'b01)||(moon&&addr[15:14]==2'b10);
 reg [11:0] r;
 reg [23:0] w;
 always @* begin
   r=0;w=0;io_offset=addr[2:0];ppi_index=0;
   if((gal||moon)&&addr<16'h4000)r[0]=1;
   if(sky&&addr<16'h6000)r[0]=1;
   if(base_region)case(addr[13:11])
     3'd0:begin r[1]=1;w[0]=1;end
     3'd2:begin r[2]=1;w[1]=1;end
     3'd3:begin r[3]=1;w[2]=1;end
     3'd4:begin
       r[4]=1;
       case(addr[2:0])
         3'd0,3'd1:if(moon)w[13]=1;else w[3]=1;
         3'd2:if(moon)w[13]=1;else w[4]=1;
         3'd3:w[5]=1;
         default:w[6]=1;
       endcase
     end
     3'd5:begin r[5]=1;w[7]=1;end
     3'd6:begin
       r[6]=1;
       case(addr[2:0])
         3'd0:if(moon)w[8]=1;
         3'd1:if(gal)w[8]=1;
         3'd4:if(!victory)w[9]=1;
         3'd6:w[10]=1;
         3'd7:w[11]=1;
         default:;
       endcase
     end
     3'd7:begin r[7]=1;w[12]=1;end
     default:;
   endcase
   if(victory&&addr[15:11]==5'b10000)begin r[1]=1;w[0]=1;end
   // Sky Base's 0x8400-0x87ff work decode is already included in base_region;
   // its extra capacity is selected by addr[10] in work_offset above.
   read_select=(!mreq_n&&iorq_n&&!rd_n)?r:12'd0;
   write_select=(!mreq_n&&iorq_n&&!wr_n)?w:24'd0;
 end
endmodule

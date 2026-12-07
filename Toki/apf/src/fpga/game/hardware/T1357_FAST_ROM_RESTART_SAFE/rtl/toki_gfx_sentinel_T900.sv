// V3-311 passive original World graphics ROM sentinel monitor.
// No ROM payload is embedded: only selected addresses and aggregate CRCs.
// Tracks accepted logical owner/address through the corresponding response.
// Does not request memory, stall game traffic, or modify returned data.
module toki_gfx_sentinel_T900(
 input wire clk,reset,accept,reply,
 input wire [2:0] owner,input wire [19:0] addr,input wire [15:0] word_in,
 output reg [47:0] seen=0,
 output reg [2:0] passed=0,output reg [2:0] failed=0,
 output reg protocol_error=0);
function automatic [5:0] index_of(input [22:0] key);
 begin case(key)
  23'h13b880: index_of=6'd0;
  23'h11d504: index_of=6'd1;
  23'h11d506: index_of=6'd2;
  23'h11d508: index_of=6'd3;
  23'h11d50a: index_of=6'd4;
  23'h11d50c: index_of=6'd5;
  23'h11d50e: index_of=6'd6;
  23'h11d510: index_of=6'd7;
  23'h11d512: index_of=6'd8;
  23'h11d514: index_of=6'd9;
  23'h11d516: index_of=6'd10;
  23'h11d518: index_of=6'd11;
  23'h11d51a: index_of=6'd12;
  23'h11d51c: index_of=6'd13;
  23'h11d51e: index_of=6'd14;
  23'h11d544: index_of=6'd15;
  23'h200102: index_of=6'd16;
  23'h200106: index_of=6'd17;
  23'h20010e: index_of=6'd18;
  23'h200112: index_of=6'd19;
  23'h200116: index_of=6'd20;
  23'h200122: index_of=6'd21;
  23'h20012a: index_of=6'd22;
  23'h200132: index_of=6'd23;
  23'h20013e: index_of=6'd24;
  23'h200182: index_of=6'd25;
  23'h20018a: index_of=6'd26;
  23'h200192: index_of=6'd27;
  23'h200196: index_of=6'd28;
  23'h20019a: index_of=6'd29;
  23'h200100: index_of=6'd30;
  23'h200104: index_of=6'd31;
  23'h30a424: index_of=6'd32;
  23'h30a426: index_of=6'd33;
  23'h30a464: index_of=6'd34;
  23'h30a466: index_of=6'd35;
  23'h30a5a4: index_of=6'd36;
  23'h30a5a6: index_of=6'd37;
  23'h30a5e4: index_of=6'd38;
  23'h30a5e6: index_of=6'd39;
  23'h30a6a4: index_of=6'd40;
  23'h342288: index_of=6'd41;
  23'h34228a: index_of=6'd42;
  23'h3422c8: index_of=6'd43;
  23'h3422ca: index_of=6'd44;
  23'h342408: index_of=6'd45;
  23'h34240a: index_of=6'd46;
  23'h34244a: index_of=6'd47;
 default:index_of=6'd63;
 endcase end
endfunction
function automatic [31:0] expected_crc(input [1:0] group_id);
 begin case(group_id)
  2'd0: expected_crc=32'h37d7e531;
  2'd1: expected_crc=32'he775ac96;
  2'd2: expected_crc=32'hb4bc2c4d;
 default:expected_crc=0;
 endcase end
endfunction
function automatic [31:0] crc_byte(input [31:0] c,input [7:0] b);
 integer j;reg [31:0] x;
 begin x=c^{24'b0,b};for(j=0;j<8;j=j+1)x=(x>>1)^(x[0]?32'hedb88320:32'b0);crc_byte=x;end
endfunction
reg pending=0;
reg [5:0] pending_index=63;
reg [15:0] words[0:47];
reg scanning=0;
reg [1:0] group_id=0;
reg [3:0] scan_idx=0;
reg [31:0] crc=32'hffffffff;
wire [5:0] scan_addr={group_id,scan_idx};
wire [31:0] crc_next=crc_byte(crc_byte(crc,words[scan_addr][15:8]),words[scan_addr][7:0]);
always @(posedge clk)begin
 if(reset)begin
  seen<=0;passed<=0;failed<=0;protocol_error<=0;pending<=0;pending_index<=63;
  scanning<=0;group_id<=0;scan_idx<=0;crc<=32'hffffffff;
 end else begin
  if(reply)begin
   if(!pending)protocol_error<=1;
   else if(pending_index<48 && !seen[pending_index])begin
    words[pending_index]<=word_in;seen[pending_index]<=1;
   end
  end
  if(accept)begin
   if(pending && !reply)protocol_error<=1;
   pending<=1;pending_index<=index_of({owner,addr});
  end else if(reply)pending<=0;
  if(!scanning)begin
   scan_idx<=0;crc<=32'hffffffff;
   if(&seen[15:0] && !passed[0] && !failed[0])begin group_id<=0;scanning<=1;end
   else if(&seen[31:16] && !passed[1] && !failed[1])begin group_id<=1;scanning<=1;end
   else if(&seen[47:32] && !passed[2] && !failed[2])begin group_id<=2;scanning<=1;end
  end else begin
   crc<=crc_next;
   if(scan_idx==15)begin
    if((~crc_next)==expected_crc(group_id))passed[group_id]<=1;
    else failed[group_id]<=1;
    scanning<=0;
   end else scan_idx<=scan_idx+1'b1;
  end
 end
end
endmodule

/*  This file is part of JT6295.
    JT6295 program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    JT6295 program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with JT6295.  If not, see <http://www.gnu.org/licenses/>.

    Author: Jose Tejada Gomez. Twitter: @topapate
    Version: 1.0
    Date: 6-1-2020 */


// Exploratory reservation contract -- review only, not a frozen source.
// Parser, logical reservations, playback ownership and descriptor lookup have
// independent lifetimes. A STOP after a first byte is still the second byte,
// as required by the OKI two-byte parser.
module jt6295_ctrl(
 input rst,clk,cen4,cen1,wrn,
 input [7:0] din,
 output reg [17:0] start_addr,stop_addr,
 output reg [3:0] att,
 output [9:0] rom_addr,
 input [7:0] rom_data,
 input rom_ok,
 output [3:0] start,stop,
 input [3:0] busy,ack,
 input zero,
 input [3:0] service,retire,
 output [3:0] status
);
 localparam IDLE=2'd0, FETCH=2'd1, DISPATCH=2'd2;
 reg [1:0] phase,rr;
 reg last_wrn,cmd;
 reg [6:0] parser_phrase;
 reg [3:0] pending,live,stop_wait,work_mask;
 reg [6:0] phrases [0:3];
 reg [3:0] atten [0:3];
 reg [6:0] work_phrase;
 reg [3:0] work_att;
 reg [2:0] byte_idx;
 reg [1:0] guard;
 reg [17:0] desc_start;
 reg [17:8] desc_end_hi;
 wire [17:0] desc_end={desc_end_hi,rom_data};
 wire write_edge=last_wrn&&!wrn&&!rst;
 wire [3:0] cpu_stop=(write_edge&&!cmd&&!din[7])?din[6:3]:4'b0;
 wire fetch_ok=(phase==FETCH)&&(guard==0)&&rom_ok;
 wire invalid=(phase==FETCH)&&fetch_ok&&(byte_idx==5)&&(desc_start>=desc_end);
 wire [3:0] invalid_mask=invalid?work_mask:4'b0;
 // Immediate stop wins if the CPU edge and service edge coincide; otherwise
 // retain it until that particular serial channel has actually shifted.
 assign stop=stop_wait|(cpu_stop&live);
 assign start=(phase==DISPATCH&&!rst)?(work_mask&~cpu_stop&~stop_wait):4'b0;
 wire [3:0] started=start&service;
 assign status=pending|live;
 wire [3:0] accept=(write_edge&&cmd)?(din[7:4]&~((pending&~invalid_mask)|(live&~retire))):4'b0;
 assign rom_addr={work_phrase,byte_idx};
 wire [3:0] available=pending&~stop_wait&~cpu_stop;
 reg [1:0] selected;
 reg found;
 reg [3:0] selected_mask;
 // Decode the rotating priority as independent one-hot grants. Compare
 // phrase/attenuation in parallel before applying the grant, rather than
 // selecting a dynamic phrase through the CPU-stop/priority mux.
 reg [3:0] grant;
 integer n;
 always @* begin
   case(rr)
     2'd0: grant={available[3]&~(|available[2:0]),available[2]&~(|available[1:0]),available[1]&~available[0],available[0]};
     2'd1: grant={available[3]&~(|available[2:1]),available[2]&~available[1],available[1],available[0]&~(|available[3:1])};
     2'd2: grant={available[3]&~available[2],available[2],available[1]&~(available[3]|available[2]|available[0]),available[0]&~(|available[3:2])};
     2'd3: grant={available[3],available[2]&~(available[3]|available[1]|available[0]),available[1]&~(available[3]|available[0]),available[0]&~available[3]};
   endcase
   found=|grant;
   selected=rr;
   case(grant)
     4'b0001:selected=2'd0;
     4'b0010:selected=2'd1;
     4'b0100:selected=2'd2;
     4'b1000:selected=2'd3;
     default:selected=rr;
   endcase
   for(n=0;n<4;n=n+1)begin
     selected_mask[n]=available[n]&&(
        (grant[0]&&(phrases[n]==phrases[0])&&(atten[n]==atten[0]))||
        (grant[1]&&(phrases[n]==phrases[1])&&(atten[n]==atten[1]))||
        (grant[2]&&(phrases[n]==phrases[2])&&(atten[n]==atten[2]))||
        (grant[3]&&(phrases[n]==phrases[3])&&(atten[n]==atten[3])));
   end
 end
 integer i;
 always @(posedge clk) begin
   if(rst)begin
     last_wrn<=1;cmd<=0;parser_phrase<=0;
     pending<=0;live<=0;stop_wait<=0;work_mask<=0;
     phase<=IDLE;rr<=0;work_phrase<=0;work_att<=0;
     byte_idx<=0;guard<=0;desc_start<=0;desc_end_hi<=0;
     start_addr<=0;stop_addr<=0;att<=0;
     for(i=0;i<4;i=i+1)begin phrases[i]<=0;atten[i]<=0;end
   end else begin
     last_wrn<=wrn;
     if(write_edge) begin
       if(cmd)cmd<=0;
       else if(din[7])begin cmd<=1;parser_phrase<=din[6:0];end
     end
     pending<=(pending&~(cpu_stop|started|invalid_mask))|accept;
     live<=(live&~(cpu_stop|retire))|started;
     stop_wait<=(stop_wait|(cpu_stop&live))&~service;
     for(i=0;i<4;i=i+1)if(accept[i])begin phrases[i]<=parser_phrase;atten[i]<=din[3:0];end
     case(phase)
       IDLE:if(found)begin
         work_mask<=selected_mask;work_phrase<=phrases[selected];work_att<=atten[selected];
         rr<=selected+2'd1;byte_idx<=0;guard<=2;phase<=FETCH;
       end
       FETCH:begin
         // Canceled work never reattaches to a replacement reservation.
         // Drain six descriptor bytes rather than abandoning a mux request.
         work_mask<=work_mask&~cpu_stop;
         if(guard!=0)guard<=guard-1'b1;
         else if(fetch_ok)begin
           case(byte_idx)
             0:desc_start[17:16]<=rom_data[1:0];
             1:desc_start[15:8]<=rom_data;
             2:desc_start[7:0]<=rom_data;
             3:desc_end_hi[17:16]<=rom_data[1:0];
             4:desc_end_hi[15:8]<=rom_data;
             5:begin
               if(invalid||((work_mask&~cpu_stop)==0))begin phase<=IDLE;work_mask<=0;end
               else begin
                 start_addr<=desc_start;stop_addr<=desc_end;att<=work_att;phase<=DISPATCH;
               end
             end
             default:begin phase<=IDLE;work_mask<=0;end
           endcase
           if(byte_idx!=5)begin byte_idx<=byte_idx+1'b1;guard<=2;end
         end
       end
       DISPATCH:begin
         work_mask<=work_mask&~(cpu_stop|started);
         if((work_mask&~(cpu_stop|started))==0)begin phase<=IDLE;work_mask<=0;end
       end
       default:begin phase<=IDLE;work_mask<=0;end
     endcase
   end
 end
endmodule

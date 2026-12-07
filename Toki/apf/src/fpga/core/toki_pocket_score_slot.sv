// P009 development: single-clock APF score envelope/transaction bank.
// No game integration yet. Host clock owns all memories and state.
// Future sys-clock bridge must hold snapshot generation until done/failed,
// and must not consume restore data unless restore_valid is asserted.
module toki_pocket_score_slot #(
 parameter [31:0] BASE=32'h12000000
)(
 input wire clk,cold_reset,host_running,region_known,japan,
 input wire load_req,input wire [31:0] load_size,output wire load_ok,
 input wire read_req,output wire read_ok,input wire allcomplete,
 input wire bridge_wr,input wire [31:0] bridge_addr,bridge_data,
 output wire [31:0] bridge_read,
 input wire snapshot_start,snapshot_valid,input wire [7:0] snapshot_byte,
 output wire [7:0] snapshot_index,output wire snapshot_ready,
 output reg snapshot_done=0,output reg snapshot_failed=0,
 input wire [7:0] restore_index,output wire [7:0] restore_byte,
 output wire restore_valid,output wire busy,output reg rejected=0
);
 localparam IDLE=0,LOAD=1,CHECK=2,BUILD=3;
 reg [1:0] state=IDLE;
 // Separate one-read-port mirrors allow flow-through MLAB inference.
 (* ramstyle="MLAB, no_rw_check" *) reg [31:0] bank0[0:48],bank1[0:48];
 (* ramstyle="MLAB, no_rw_check" *) reg [31:0] restore0[0:48],restore1[0:48];
 reg [31:0] header0a,header0b,header1a,header1b;
 reg [31:0] crc0,crc1;
 reg active_bank=0,committed=0,committed_japan=0,read_active=0;
 reg [5:0] word_count=0;
 reg old_complete=0,bad=0,nonzero=0,packet_japan=0;
 reg [7:0] pos=0,guard182=0,guard184=0;
 reg [31:0] crc=32'hffffffff,assem=0;
 wire complete_edge=allcomplete&&!old_complete;
 wire in_range=bridge_addr>=BASE&&bridge_addr<BASE+200;
 wire [31:0] bridge_offset=bridge_addr-BASE; wire [5:0] bridge_word=bridge_offset[7:2];
 wire [7:0] restore_pos=restore_index+8;
 function automatic [31:0] crc_byte(input [31:0] c,input [7:0] b);
  reg [7:0] mix;
  begin
   mix=c[7:0]^b;
   crc_byte[0]=(mix[2] ^ c[8]);
   crc_byte[1]=(mix[0] ^ (mix[3] ^ c[9]));
   crc_byte[2]=((mix[0] ^ mix[1]) ^ (mix[4] ^ c[10]));
   crc_byte[3]=((mix[1] ^ mix[2]) ^ (mix[5] ^ c[11]));
   crc_byte[4]=((mix[0] ^ mix[2]) ^ (mix[3] ^ (mix[6] ^ c[12])));
   crc_byte[5]=((mix[1] ^ mix[3]) ^ (mix[4] ^ (mix[7] ^ c[13])));
   crc_byte[6]=(mix[4] ^ (mix[5] ^ c[14]));
   crc_byte[7]=((mix[0] ^ mix[5]) ^ (mix[6] ^ c[15]));
   crc_byte[8]=((mix[1] ^ mix[6]) ^ (mix[7] ^ c[16]));
   crc_byte[9]=(mix[7] ^ c[17]);
   crc_byte[10]=(mix[2] ^ c[18]);
   crc_byte[11]=(mix[3] ^ c[19]);
   crc_byte[12]=(mix[0] ^ (mix[4] ^ c[20]));
   crc_byte[13]=((mix[0] ^ mix[1]) ^ (mix[5] ^ c[21]));
   crc_byte[14]=((mix[1] ^ mix[2]) ^ (mix[6] ^ c[22]));
   crc_byte[15]=((mix[2] ^ mix[3]) ^ (mix[7] ^ c[23]));
   crc_byte[16]=((mix[0] ^ mix[2]) ^ (mix[3] ^ (mix[4] ^ c[24])));
   crc_byte[17]=((mix[0] ^ (mix[1] ^ mix[3])) ^ (mix[4] ^ (mix[5] ^ c[25])));
   crc_byte[18]=((mix[0] ^ (mix[1] ^ mix[2])) ^ ((mix[4] ^ mix[5]) ^ (mix[6] ^ c[26])));
   crc_byte[19]=((mix[1] ^ (mix[2] ^ mix[3])) ^ ((mix[5] ^ mix[6]) ^ (mix[7] ^ c[27])));
   crc_byte[20]=((mix[3] ^ mix[4]) ^ (mix[6] ^ (mix[7] ^ c[28])));
   crc_byte[21]=((mix[2] ^ mix[4]) ^ (mix[5] ^ (mix[7] ^ c[29])));
   crc_byte[22]=((mix[2] ^ mix[3]) ^ (mix[5] ^ (mix[6] ^ c[30])));
   crc_byte[23]=((mix[3] ^ mix[4]) ^ (mix[6] ^ (mix[7] ^ c[31])));
   crc_byte[24]=((mix[0] ^ mix[2]) ^ (mix[4] ^ (mix[5] ^ mix[7])));
   crc_byte[25]=((mix[0] ^ (mix[1] ^ mix[2])) ^ (mix[3] ^ (mix[5] ^ mix[6])));
   crc_byte[26]=((mix[0] ^ (mix[1] ^ mix[2])) ^ ((mix[3] ^ mix[4]) ^ (mix[6] ^ mix[7])));
   crc_byte[27]=((mix[1] ^ mix[3]) ^ (mix[4] ^ (mix[5] ^ mix[7])));
   crc_byte[28]=((mix[0] ^ mix[4]) ^ (mix[5] ^ mix[6]));
   crc_byte[29]=((mix[0] ^ mix[1]) ^ (mix[5] ^ (mix[6] ^ mix[7])));
   crc_byte[30]=((mix[0] ^ mix[1]) ^ (mix[6] ^ mix[7]));
   crc_byte[31]=(mix[1] ^ mix[7]);
  end
 endfunction
 function automatic [7:0] lane(input [31:0] w,input [1:0] l);
  case(l)0:lane=w[31:24];1:lane=w[23:16];2:lane=w[15:8];default:lane=w[7:0];endcase
 endfunction
 // A shared read port per bank: inactive bank validates, active bank serves APF.
 wire [5:0] a0=active_bank?pos[7:2]:bridge_word;
 wire [5:0] a1=active_bank?bridge_word:pos[7:2];
 wire [31:0] port0=bank0[a0],port1=bank1[a1];
 wire [31:0] stage_word=active_bank?port0:port1;
 wire [31:0] stage_crc=active_bank?crc0:crc1;
 wire [31:0] h0=active_bank?header0a:header1a,h1=active_bank?header0b:header1b;
 wire stage_japan=h1[16];
 wire [7:0] payload_len=packet_japan?8'd184:8'd185;
 wire payload=pos>=8&&pos<8+payload_len;
 wire [7:0] read_byte=lane(stage_word,pos[1:0]);
 reg [7:0] build_byte;
 always @* begin
  case(pos)
   0:build_byte=8'h54;1:build_byte=8'h4f;2:build_byte=8'h4b;3:build_byte=8'h53;
   4:build_byte=1;5:build_byte={7'b0,packet_japan};6:build_byte=payload_len;7:build_byte=0;
   default:build_byte=payload?snapshot_byte:0;
  endcase
 end
 // P018: latch the RAM/byte mux before the CRC feedback network.
 // Hold the index through both phases, so source byte and bank write agree.
 reg byte_phase=0;
 reg [7:0] staged_byte;
 wire [7:0] current_byte=staged_byte;
 wire [31:0] crc_next=crc_byte(crc,current_byte);
 wire [31:0] assembled_next={assem[23:0],staged_byte};
 assign restore_valid=committed&&region_known&&committed_japan==japan;
 assign restore_byte=restore_valid&&restore_index<(japan?184:185)?
   lane(active_bank?restore1[restore_pos[7:2]]:restore0[restore_pos[7:2]],restore_pos[1:0]):0;
 assign bridge_read=read_active&&in_range&&bridge_addr[1:0]==0?
   (bridge_word==49?(active_bank?crc1:crc0):(active_bank?port1:port0)):0;
 assign busy=state!=IDLE||read_active;
 assign load_ok=load_req&&!read_req&&!host_running&&!busy&&load_size==200;
 assign read_ok=read_req&&!load_req&&!busy&&restore_valid;
 assign snapshot_ready=region_known&&!busy&&!read_req&&!load_req;
 assign snapshot_index=payload?pos-8:0;
 // Exactly one data write port and independent CRC word per staging bank.
 wire load_write=state==LOAD&&!host_running&&bridge_wr&&in_range&&word_count<50&&bridge_addr==BASE+({26'd0,word_count}<<2);
 wire build_valid=snapshot_valid&&region_known&&japan==packet_japan;
 wire build_write=state==BUILD&&build_valid&&byte_phase&&pos[1:0]==3;
 wire ram_write=(load_write&&word_count<49)||build_write;
 wire [5:0] ram_addr=load_write?word_count:pos[7:2];
 wire [31:0] ram_data=load_write?bridge_data:assembled_next;
 always @(posedge clk)if(!cold_reset&&ram_write)begin
  if(active_bank)begin
   bank0[ram_addr]<=ram_data;restore0[ram_addr]<=ram_data;
   if(ram_addr==0)header0a<=ram_data;if(ram_addr==1)header0b<=ram_data;
  end else begin
   bank1[ram_addr]<=ram_data;restore1[ram_addr]<=ram_data;
   if(ram_addr==0)header1a<=ram_data;if(ram_addr==1)header1b<=ram_data;
  end
 end
 always @(posedge clk)begin
  old_complete<=allcomplete;snapshot_done<=0;snapshot_failed<=0;
  if(cold_reset)begin byte_phase<=0;state<=IDLE;active_bank<=0;committed<=0;read_active<=0;rejected<=0;old_complete<=0;end
  else begin
   if(read_ok)read_active<=1;
   if(read_active&&complete_edge)read_active<=0;
   case(state)
    IDLE:begin
     if(load_ok)begin state<=LOAD;word_count<=0;bad<=0;rejected<=0;end
     else if(snapshot_start&&snapshot_ready)begin
      if(snapshot_valid)begin byte_phase<=0;state<=BUILD;pos<=0;crc<=32'hffffffff;nonzero<=0;guard182<=0;guard184<=0;packet_japan<=japan;assem<=0;end
      else snapshot_failed<=1;
     end
    end
    LOAD:begin
     if(host_running)begin state<=IDLE;rejected<=1;end
     else begin
      if(bridge_wr&&in_range)begin
       if(word_count>=50||bridge_addr!=BASE+({26'd0,word_count}<<2))bad<=1;
       else begin
        if(word_count==49)begin if(active_bank)crc0<=bridge_data;else crc1<=bridge_data;end
        word_count<=word_count+1;
       end
      end
      if(complete_edge)begin
       if(bad||word_count!=50||bridge_wr&&in_range)begin state<=IDLE;rejected<=1;end
       else begin byte_phase<=0;state<=CHECK;pos<=0;crc<=32'hffffffff;nonzero<=0;guard182<=0;guard184<=0;
        packet_japan<=stage_japan;
        bad<=h0!=32'h544f4b53||h1!=(stage_japan?32'h0101b800:32'h0100b900)||(region_known&&stage_japan!=japan);
       end
      end
     end
    end
    CHECK,BUILD:begin
     if((state==BUILD&&(!snapshot_valid||!region_known||japan!=packet_japan))||
        (state==CHECK&&region_known&&japan!=packet_japan))begin
      if(state==BUILD)snapshot_failed<=1;else rejected<=1;state<=IDLE;byte_phase<=0;
     end else if(!byte_phase)begin
      staged_byte<=state==BUILD?build_byte:read_byte;
      byte_phase<=1;
     end else begin
      byte_phase<=0;
      crc<=crc_next;pos<=pos+1;assem<=assembled_next;
      if(payload&&current_byte!=0)nonzero<=1;
      if(pos==190)guard182<=current_byte;
      if(pos==192)guard184<=current_byte;
      if(state==CHECK&&pos>=8+payload_len&&current_byte!=0)bad<=1;
      if(pos==195)begin
       state<=IDLE;
       if(!nonzero||(!packet_japan&&guard182!=guard184)||
          (state==CHECK&&(bad||current_byte!=0||stage_crc!=~crc_next)))begin
        if(state==BUILD)snapshot_failed<=1;else rejected<=1;
       end else begin
        if(state==BUILD)begin if(active_bank)crc0<=~crc_next;else crc1<=~crc_next;snapshot_done<=1;end
        committed<=1;committed_japan<=packet_japan;active_bank<=~active_bank;
       end
      end
     end
    end
    default:state<=IDLE;
   endcase
  end
 end
endmodule

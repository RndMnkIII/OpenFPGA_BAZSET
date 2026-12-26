// Local PR2 Pocket pull loader. No bulk buffering: uses shared block transport.
// Four deferloaded slots: 0 BIOS, 1 raw disk, 2 fixed ROM, 3 board metadata.
// Metadata is 5 sectors: 512-byte header + 2048-byte EEPROM.
// The PC builder attests full disk SHA256; four sample-sector CRCs are independently
// checked here. A mismatch leaves the cheat disabled, without modifying game data.
`default_nettype none
module pr2_pull_boot #(
 parameter integer BIOS_BYTES=524288,FIXED_BYTES=2097152,
 parameter integer WATCHDOG_HALF_BITS=14,
 parameter [31:0] CHECK_LBA0=1,CHECK_LBA1=4096,CHECK_LBA2=524288,CHECK_LBA3=1600000,
 parameter [31:0] CHECK_CRC0=32'h9bc3bc70,CHECK_CRC1=32'hebbc48d7,CHECK_CRC2=32'h4b64d603,CHECK_CRC3=32'h88c20c73
)(
 input wire clk,reset,input wire [3:0] mounted,
 input wire graphics_ready,core_release,boot_failed,block_busy,
 output wire boot_owns,output wire failed,
 output reg keys_ready,eeprom_ready,revision_verified,
 output reg [63:0] key_a,key_b,
 output wire ee_wr,output wire [8:0] ee_addr,output wire [31:0] ee_data,
 output wire [3:0] ee_be,
 output wire req_valid,input wire req_ready,output wire [31:0] req_encoded,
 input wire rsp_valid,rsp_last,rsp_error,input wire [31:0] rsp_data,output wire rsp_ready,
 output wire cmd_valid,input wire cmd_ready,output wire [1:0] cmd_op,
 output wire [15:0] cmd_slot,output wire [31:0] cmd_offset,cmd_data
);
 localparam WAIT=0,BEGIN_SLOT=1,REQUEST=2,STREAM=3,END_SLOT=4,LAUNCH=5,RUN=6,FAIL=7,LAUNCH_WAIT=8,CRC_WORD=9;
 localparam META=0,BIOS=1,FIXED=2,VERIFY=3;
 localparam [31:0] HEADER_MAGIC=32'h32415250,REV_TOKEN=32'h000036a1;
 reg [3:0] state;
 reg [1:0] phase,check_index;
 // Supported aligned nonzero slot geometry cannot increment beyond its last LBA.
 localparam integer BIOS_SECTORS=BIOS_BYTES/512,FIXED_SECTORS=FIXED_BYTES/512;
 localparam integer MAX_ROM_SECTORS=BIOS_SECTORS>FIXED_SECTORS?BIOS_SECTORS:FIXED_SECTORS;
 localparam integer MAX_SECTORS=MAX_ROM_SECTORS>5?MAX_ROM_SECTORS:5;
 localparam integer VALID_GEOMETRY=(BIOS_BYTES>=512&&FIXED_BYTES>=512&&BIOS_BYTES%512==0&&FIXED_BYTES%512==0&&MAX_SECTORS<=1048576);
 localparam integer LBA_BITS=VALID_GEOMETRY?$clog2(MAX_SECTORS):20;
 localparam [LBA_BITS-1:0] LAST_META=4,LAST_BIOS=BIOS_SECTORS-1,LAST_FIXED=FIXED_SECTORS-1;
 reg [LBA_BITS-1:0] lba;
 wire [19:0] lba_full={{(20-LBA_BITS){1'b0}},lba};
 reg [6:0] word_index;
 // Only a terminal failure before any word was consumed is replayable.
 // The read-only window discards a failed APF group before sending data.
 // Mailbox req_ready waits until the failed response and transfer drain.
 reg [1:0] read_retries;
 reg [31:0] crc;
 reg [4:0] crc_bits;
 reg revision_candidate;
 // Reflecting linear CRC: fold data into CRC at word admission. Each zero-input shift
 // equals the old serial CRC state XOR the remaining unprocessed payload.
 wire [31:0] crc_next=(crc>>1)^(crc[0]?32'hedb88320:32'b0);
 wire [31:0] expected_crc=check_index==0?CHECK_CRC0:check_index==1?CHECK_CRC1:check_index==2?CHECK_CRC2:CHECK_CRC3;
 wire [31:0] check_lba=check_index==0?CHECK_LBA0:check_index==1?CHECK_LBA1:check_index==2?CHECK_LBA2:CHECK_LBA3;
 wire [1:0] slot=phase==META?2'd3:phase==BIOS?2'd0:phase==FIXED?2'd2:2'd1;
 wire [31:0] sectors=phase==META?5:phase==BIOS?BIOS_BYTES/512:FIXED_BYTES/512;
 wire [LBA_BITS-1:0] last_sector=phase==META?LAST_META:phase==BIOS?LAST_BIOS:LAST_FIXED;
 wire final_lba=VALID_GEOMETRY?(lba==last_sector):(lba+1==sectors);
 wire rom_phase=phase==BIOS||phase==FIXED;
 wire bad_rsp=rsp_error||(rsp_last!=(word_index==127));
 wire accepted=rsp_valid&&rsp_ready;
 // Active boot has a bounded no-progress interval, not a wall-clock budget.
 // WAIT remains unbounded while firmware mounts and VRAM cold-clear operates.
 // 2^28 CPU cycles = ~7.93 s at 33.8688 MHz. Timeout never fabricates an ACK,
 // never launches a guest, and lets the existing transport cancel/drain path
 // dispose of accepted APF work. Carry chain is split into two short counters.
 reg [WATCHDOG_HALF_BITS-1:0] wait_lo,wait_hi;
 wire active_wait=state!=WAIT&&state!=RUN&&state!=FAIL;
 wire progress=(state==REQUEST&&req_valid&&req_ready)||
               (state==STREAM&&accepted)||
               ((state==BEGIN_SLOT||state==END_SLOT||state==LAUNCH)&&cmd_valid&&cmd_ready)||
               (state==LAUNCH_WAIT&&core_release)||state==CRC_WORD;
 wire watchdog_expired=(&wait_lo)&&(&wait_hi);
 always @(posedge clk) begin
  if(reset||!active_wait||progress)begin wait_lo<=0;wait_hi<=0;end
  else if(!watchdog_expired)begin
   wait_lo<=wait_lo+1'b1;
   if(&wait_lo)wait_hi<=wait_hi+1'b1;
  end
 end
 assign boot_owns=state!=RUN;
 assign failed=state==FAIL||boot_failed;
 assign req_valid=state==REQUEST&&!reset&&(&mounted);
 assign req_encoded={slot,phase==VERIFY?check_lba[29:0]:{10'b0,lba_full}};
 assign rsp_ready=state==STREAM&&!reset&&(&mounted)&&
                   (!rom_phase||bad_rsp||cmd_ready);
 assign ee_wr=state==STREAM&&phase==META&&lba!=0&&accepted&&!bad_rsp;
 assign ee_addr={lba[1:0]-2'd1,word_index};
 assign ee_data=rsp_data;
 assign ee_be=4'hf;
 assign cmd_valid=!reset&&(&mounted)&&!boot_failed&&
        (state==BEGIN_SLOT||state==END_SLOT||(state==LAUNCH&&!block_busy&&graphics_ready)||
         (state==STREAM&&rom_phase&&rsp_valid&&!bad_rsp));
 assign cmd_op=state==BEGIN_SLOT?2'd0:state==END_SLOT?2'd2:state==LAUNCH?2'd3:2'd1;
 assign cmd_slot={14'b0,slot};
 assign cmd_offset={3'b0,lba_full,word_index,2'b0};
 assign cmd_data=state==BEGIN_SLOT?(phase==BIOS?BIOS_BYTES:FIXED_BYTES):rsp_data;
 always @(posedge clk) begin
  if(reset)begin
   state<=WAIT;phase<=META;lba<=0;word_index<=0;check_index<=0;read_retries<=0;
   keys_ready<=0;eeprom_ready<=0;revision_verified<=0;key_a<=0;key_b<=0;
   crc<=32'hffffffff;crc_bits<=0;
   revision_candidate<=0;
  end else if(boot_failed||(active_wait&&!(&mounted))||(active_wait&&watchdog_expired&&!progress))begin
   state<=FAIL;revision_verified<=0;
  end
  else case(state)
   WAIT: if((&mounted)&&graphics_ready)begin phase<=META;lba<=0;state<=REQUEST;end
   BEGIN_SLOT: if(cmd_valid&&cmd_ready)begin lba<=0;word_index<=0;state<=REQUEST;end
   REQUEST: if(req_valid&&req_ready)begin word_index<=0;state<=STREAM;end
   STREAM: if(accepted)begin
    if(!bad_rsp&&word_index==0)read_retries<=0;
    if(bad_rsp)begin
     if(rsp_error&&rsp_last&&word_index==0&&read_retries<2'd2)begin
      read_retries<=read_retries+1'b1;
      state<=REQUEST;
     end else state<=FAIL;
    end
    else if(phase==VERIFY)begin
     crc<=crc^rsp_data;crc_bits<=31;state<=CRC_WORD;
    end else begin
     if(phase==META&&lba==0)begin
      case(word_index)
       0: if(rsp_data!=HEADER_MAGIC)state<=FAIL;
       1: if(rsp_data!=1)state<=FAIL;
       2: key_a[31:0]<=rsp_data;
       3: key_a[63:32]<=rsp_data;
       4: key_b[31:0]<=rsp_data;
       5: key_b[63:32]<=rsp_data;
       6: revision_candidate<=rsp_data==REV_TOKEN;
       default: ;
      endcase
     end
     if(word_index==127)begin
      if(final_lba)begin
       if(phase==META)begin keys_ready<=1;eeprom_ready<=1;phase<=BIOS;lba<=0;state<=BEGIN_SLOT;end
       else state<=END_SLOT;
      end else begin lba<=lba+1'b1;state<=REQUEST;end
     end else word_index<=word_index+1'b1;
    end
   end
   END_SLOT: if(cmd_valid&&cmd_ready)begin
    if(phase==BIOS)begin phase<=FIXED;state<=BEGIN_SLOT;end
    else begin phase<=VERIFY;check_index<=0;crc<=32'hffffffff;state<=REQUEST;end
   end
   CRC_WORD: begin
    crc<=crc_next;crc_bits<=crc_bits-1'b1;
    if(crc_bits==0)begin
     if(word_index==127)begin
      if(~crc_next!=expected_crc)revision_candidate<=0;
      if(check_index==3)begin
       revision_verified<=revision_candidate&&(~crc_next==expected_crc);
       state<=LAUNCH;
      end else begin check_index<=check_index+1'b1;crc<=32'hffffffff;state<=REQUEST;end
     end else begin word_index<=word_index+1'b1;state<=STREAM;end
    end
   end
   LAUNCH: if(!block_busy&&graphics_ready&&cmd_valid&&cmd_ready)state<=LAUNCH_WAIT;
   LAUNCH_WAIT: if(core_release)state<=RUN;
   RUN: if(!(&mounted))begin revision_verified<=0;state<=FAIL;end
   FAIL: revision_verified<=0;
   default: state<=FAIL;
  endcase
 end
endmodule
`default_nettype wire


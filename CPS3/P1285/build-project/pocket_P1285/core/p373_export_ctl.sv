// Host-domain controller. Snapshot payload must be held stable when valid_sync=1.
// Never alters game reset, arbitration, or ROM admission.
module p373_export_ctl(
 input logic clk,rst,wr,
 input logic [31:0] addr,wdata,
 input logic recording_sync,valid_sync,
 input logic archive_room,archive_full,archive_done,archive_failed,
 output wire archive_begin,
 input logic target_done,
 input logic [2:0] target_err,
 output logic enable,open_pulse,write_pulse,
 output logic [3:0] status
);
 localparam logic [31:0] START=32'hf7000000, STOP=32'hf7000004;
 localparam logic [3:0] IDLE=0,STARTING=1,RECORD=2,SEAL=3,OPEN=4,
 OPEN_LOW=5,OPEN_HIGH=6,WRITE=7,WRITE_LOW=8,WRITE_HIGH=9,SAVED=10,
 ARCHIVING=11,NOT_READY=13,FULL=14,FAILED=15;
 assign archive_begin=status==SEAL&&!recording_sync&&valid_sync&&archive_room;
 logic [27:0] timer;
 always_ff @(posedge clk) begin
  if(rst) begin status<=IDLE;enable<=0;open_pulse<=0;write_pulse<=0;timer<=0;end
  else begin
   open_pulse<=0;write_pulse<=0;
   if(status==IDLE||status==SAVED||status==RECORD||status==FAILED||status==FULL||status==NOT_READY) timer<=0;
   else if(!(&timer)) timer<=timer+1'b1;
   if((&timer)&&status!=FAILED) begin enable<=0;status<=FAILED;end
   else case(status)
    IDLE,SAVED,FULL,NOT_READY: if(wr&&addr==START&&wdata==1) begin
     if(archive_room)begin enable<=1;status<=STARTING;end
     else status<=archive_full?FULL:NOT_READY;
    end
    STARTING: if(recording_sync&&!valid_sync) status<=RECORD;
    RECORD: if(wr&&addr==STOP&&wdata==1) begin enable<=0;status<=SEAL;end
    SEAL: if(!recording_sync&&valid_sync)begin
     if(archive_room)status<=ARCHIVING;
     else status<=archive_full?FULL:NOT_READY;
    end
    ARCHIVING: if(archive_failed)status<=FAILED;else if(archive_done)status<=SAVED;
    OPEN: begin open_pulse<=1;status<=OPEN_LOW;end
    OPEN_LOW: if(!target_done) status<=OPEN_HIGH;
    OPEN_HIGH: if(target_done) begin
      if(target_err==0||target_err==1) status<=WRITE;else status<=FAILED;
    end
    WRITE: begin write_pulse<=1;status<=WRITE_LOW;end
    WRITE_LOW: if(!target_done) status<=WRITE_HIGH;
    WRITE_HIGH: if(target_done) begin
      if(target_err==0) status<=SAVED;else status<=FAILED;
    end
    default: begin end // fail closed until reset, no overlapping file transactions
   endcase
  end
 end
endmodule

// P379: low application-window alias, fixed signature and sealed counter readback.
module p379_compact_menu(
 input wire [31:0] addr,base_data,text_data,
 input wire [3:0] status,
 input wire [1:0] model,
 input wire valid_snapshot,
 input wire [15:0] archive_read_ready, input wire [3:0] archive_latest_page, input wire [3:0] archive_queued_count,
 input wire [2:0] target_err,
 output wire [31:0] canonical_addr,
 output reg [31:0] data
);
 wire archive_window=addr[31:16]==16'h2001;
 wire archive_page=archive_window&&archive_read_ready[addr[15:12]]&&addr[11:0]>=12'h400&&addr[11:0]<12'h440&&addr[1:0]==0;
 assign canonical_addr=addr[31:12]==20'h20000 ? {20'hf7000,addr[11:0]}:addr;
 wire selected=canonical_addr[31:12]==20'hf7000;
 wire control_page=canonical_addr[11:5]==0;
 wire signature=canonical_addr[4:0]==5'h10;
 // Latest capture has full-word alias 0x400..43f, then upper/lower
 // 16-bit aliases. Firmware persist can store these without signed clamp.
 wire split_alias=canonical_addr[11:0]>=12'h440&&canonical_addr[11:0]<12'h4c0&&canonical_addr[1:0]==0;
 wire alias_valid=archive_queued_count!=0&&archive_read_ready[archive_latest_page];
 wire [31:0] split_data=canonical_addr[6]?{16'b0,text_data[31:16]}:{16'b0,text_data[15:0]};
 reg [3:0] value;
 always @* begin
  case(canonical_addr[4:0])
   5'h08:value=status;
   5'h0c:value={2'b0,model};
   5'h10:value=4'h3;
   5'h14:value={(valid_snapshot&&archive_queued_count!=0),target_err};
   5'h18:value=archive_queued_count;
   default:value=0;
  endcase
  data=archive_window?(archive_page?text_data:32'b0):selected?(control_page?{(signature?28'h42415a5:28'b0),value}:alias_valid?(split_alias?split_data:((canonical_addr[11:0]>=12'h400&&canonical_addr[11:0]<12'h440&&canonical_addr[1:0]==0)?text_data:32'b0)):32'b0):base_data;
 end
endmodule

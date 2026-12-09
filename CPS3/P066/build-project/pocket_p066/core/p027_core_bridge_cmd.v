//
// bridge host/target command handler
// 2022 Analogue
//

// mapped to 0xF8xxxxxx on bridge
// the spec is loose enough to allow implementation with either
// block rams and a soft CPU, or simply hard logic with some case statements.
//
// the implementation spec is documented, and depending on your application you
// may want to completely replace this module. this is only one of many 
// possible ways to accomplish the host/target command system and data table.
//
// this module should always be clocked by a direct clock input and never a PLL, 
// because it should report PLL lock status
//

module p008_core_bridge_cmd #(parameter integer FINISH_WAIT_WIDTH=20) (

input   wire            clk,
input wire config_reset,
input wire [15:0] status_boot_diag,
input wire status_load_fault,
output  reg             reset_n,

input   wire            bridge_endian_little,
input   wire    [31:0]  bridge_addr,
input   wire            bridge_rd,
output  reg     [31:0]  bridge_rd_data,
input   wire            bridge_wr,
input   wire    [31:0]  bridge_wr_data,

// all these signals should be synchronous to clk
// add synchronizers if these need to be used in other clock domains
input   wire            status_boot_done,           // assert when PLLs lock and logic is ready
input   wire            status_setup_done,          // assert when core is happy with what's been loaded into it
input   wire [15:0]     runtime_diag,
input   wire [15:0]     runtime_progress_diag,
    input wire [15:0] pair_diag,wait_diag,qos_diag,bank_diag,extra_diag,cpu_diag,
    input wire map_diag_active,
    input wire [15:0] map_diag,
input   wire            status_running,             // assert when pocket's taken core out of reset and is running

output  reg             dataslot_requestread,
output  reg     [15:0]  dataslot_requestread_id,
input   wire            dataslot_requestread_ack,
input   wire            dataslot_requestread_ok,

output  reg             dataslot_requestwrite,
output  reg     [15:0]  dataslot_requestwrite_id,
output  reg     [47:0]  dataslot_requestwrite_size,
input   wire            dataslot_requestwrite_ack,
input   wire    [1:0]   dataslot_requestwrite_status,
output  reg             event_reset_enter,
output  reg             event_reset_exit,
output  reg             event_allcomplete,

output  reg             dataslot_update,
output  reg     [15:0]  dataslot_update_id,
output  reg     [31:0]  dataslot_update_size,

output  reg             dataslot_allcomplete,

output  reg     [31:0]  rtc_epoch_seconds,
output  reg     [31:0]  rtc_date_bcd,
output  reg     [31:0]  rtc_time_bcd,
output  reg             rtc_valid,

input   wire            savestate_supported,
input   wire    [31:0]  savestate_addr,
input   wire    [31:0]  savestate_size,
input   wire    [31:0]  savestate_maxloadsize,

output  reg             osnotify_inmenu,

output  reg             savestate_start,        // core should detect rising edge on this,
input   wire            savestate_start_ack,    // and then assert ack for at least 1 cycle
input   wire            savestate_start_busy,   // assert constantly while in progress after ack
input   wire            savestate_start_ok,     // assert continuously when done, and clear when new process is started
input   wire            savestate_start_err,    // assert continuously on error, and clear when new process is started

output  reg             savestate_load,
input   wire            savestate_load_ack,
input   wire            savestate_load_busy,
input   wire            savestate_load_ok,
input   wire            savestate_load_err,

input   wire            target_dataslot_read,       // rising edge triggered
input   wire            target_dataslot_write,
input   wire            target_dataslot_getfile,
input   wire            target_dataslot_openfile,

output  reg             target_dataslot_ack,        // asserted upon command start until completion
output  reg             target_dataslot_done,       // asserted upon command finish until next command is issued    
output  reg     [2:0]   target_dataslot_err,        // contains result of command execution. zero is OK

input   wire    [15:0]  target_dataslot_id,         // parameters for each of the read/reload/write commands
input   wire    [31:0]  target_dataslot_slotoffset,
input   wire    [31:0]  target_dataslot_bridgeaddr,
input   wire    [31:0]  target_dataslot_length,

input   wire    [31:0]  target_buffer_param_struct, // bus address of the memory region APF will fetch additional parameter struct from
input   wire    [31:0]  target_buffer_resp_struct,  // bus address of the memory region APF will write its response struct to
                                                    // this should be mapped by the developer, the buffer is not implemented in this file

input   wire    [9:0]   datatable_addr,
input   wire            datatable_wren,
input   wire    [31:0]  datatable_data,
output  wire    [31:0]  datatable_q

);

// handle endianness
    reg     [31:0]  bridge_wr_data_in;
    reg     [31:0]  bridge_rd_data_out;
    
    wire endian_little_s;
synch_3 s01(.i(bridge_endian_little),.o(endian_little_s),.clk(clk),.rise(),.fall());

always @(*) begin
    bridge_rd_data = endian_little_s ? {
        bridge_rd_data_out[7:0], 
        bridge_rd_data_out[15:8], 
        bridge_rd_data_out[23:16], 
        bridge_rd_data_out[31:24]
    } : bridge_rd_data_out;

    bridge_wr_data_in = endian_little_s ? {
        bridge_wr_data[7:0], 
        bridge_wr_data[15:8], 
        bridge_wr_data[23:16], 
        bridge_wr_data[31:24]
    } : bridge_wr_data;
end                             

    
// minimalistic approach here - 
// keep the commonly used registers in logic, but data table in BRAM.
// implementation could be changed quite a bit for a more advanced use case

// host

    reg     [31:0]  host_0;
    reg     [31:0]  host_4 = 'h20; // host cmd parameter data at 0x20 
    reg     [31:0]  host_8 = 'h40; // host cmd response data at 0x40 
    
    reg     [31:0]  host_20; // parameter data
    reg     [31:0]  host_24;
    reg     [31:0]  host_28;
    reg     [31:0]  host_2C;
    
    reg     [31:0]  host_40; // response data
    reg     [31:0]  host_44;
    reg [2:0] perf_page;
    reg     [31:0]  host_48;
    reg     [31:0]  host_4C;    
    
    reg             host_cmd_start;
    reg     [15:0]  host_cmd_startval;
    reg     [15:0]  host_cmd;
    reg     [15:0]  host_resultcode;
    reg [2:0] boot_poll_count;
    reg [FINISH_WAIT_WIDTH-1:0] finish_wait;
    reg [2:0] eof_fault_delay;
    
localparam  [3:0]   ST_IDLE         = 'd0;
localparam  [3:0]   ST_PARSE        = 'd1;
localparam  [3:0]   ST_WORK         = 'd2;
localparam  [3:0]   ST_DONE_OK      = 'd13;
localparam  [3:0]   ST_DONE_CODE    = 'd14;
localparam  [3:0]   ST_DONE_ERR     = 'd15;
    reg     [3:0]   hstate;
    
// target
    
    reg     [31:0]  target_0;
    reg     [31:0]  target_4; // target cmd parameter data at 0x20 
    reg     [31:0]  target_8; // target cmd response data at 0x40 
    
    reg     [31:0]  target_20; // parameter data
    reg     [31:0]  target_24;
    reg     [31:0]  target_28;
    reg     [31:0]  target_2C;
    
    reg     [31:0]  target_40; // response data
    reg     [31:0]  target_44;
    reg     [31:0]  target_48;
    reg     [31:0]  target_4C;  
    
localparam  [3:0]   TARG_ST_IDLE        = 'd0;
localparam  [3:0]   TARG_ST_READYTORUN  = 'd1;
localparam  [3:0]   TARG_ST_DATASLOTOP  = 'd2;
localparam  [3:0]   TARG_ST_WAITRESULT_RTR  = 'd14;
localparam  [3:0]   TARG_ST_WAITRESULT_DSO  = 'd15;
    reg     [3:0]   tstate;
    
    reg             status_setup_done_1, status_setup_done_queue;
    reg             target_dataslot_read_1, target_dataslot_read_queue;
    reg             target_dataslot_write_1, target_dataslot_write_queue;
    reg             target_dataslot_getfile_1, target_dataslot_getfile_queue;
    reg             target_dataslot_openfile_1, target_dataslot_openfile_queue;
    
    

    
always @* begin
    bridge_rd_data_out = 32'd0;
        casex(bridge_addr)
        32'hF8xx00xx: begin
            case(bridge_addr[7:0])
            8'h0: bridge_rd_data_out = host_0; // command/status
            8'h4: bridge_rd_data_out = host_4; // parameter data pointer
            8'h8: bridge_rd_data_out = host_8; // response data pointer
            8'h40: bridge_rd_data_out = host_40; // response data regs
            8'h44: bridge_rd_data_out = host_44;
            8'h48: bridge_rd_data_out = host_48;
            8'h4C: bridge_rd_data_out = host_4C;
            endcase
        end
        32'hF8xx10xx: begin
            case(bridge_addr[7:0])
            8'h0: bridge_rd_data_out = target_0;
            8'h4: bridge_rd_data_out = target_4;
            8'h8: bridge_rd_data_out = target_8;
            8'h20: bridge_rd_data_out = target_20; // parameter data regs
            8'h24: bridge_rd_data_out = target_24;
            8'h28: bridge_rd_data_out = target_28;
            8'h2C: bridge_rd_data_out = target_2C;
            endcase
        end
        32'hF8xx2xxx: begin
            bridge_rd_data_out = b_datatable_q;
        
        end
        endcase
end

always @(posedge clk) begin
  if(config_reset) begin
    hstate <= ST_IDLE; tstate <= TARG_ST_IDLE;
    host_0 <= 0; host_cmd_start <= 0; host_cmd_startval <= 0;
    host_cmd <= 0; host_resultcode <= 0; boot_poll_count <= 0;
    host_20 <= 0; host_24 <= 0; host_28 <= 0; host_2C <= 0;
    perf_page <= 0; host_40 <= 0; host_44 <= 0; host_48 <= 0; host_4C <= 0;
    target_0 <= 0; target_4 <= 'h20; target_8 <= 'h40;
    target_20 <= 0; target_24 <= 0; target_28 <= 0; target_2C <= 0;
    target_40 <= 0; target_44 <= 0; target_48 <= 0; target_4C <= 0;
    status_setup_done_1 <= 0; status_setup_done_queue <= 0;
    target_dataslot_read_1 <= 0; target_dataslot_read_queue <= 0;
    target_dataslot_write_1 <= 0; target_dataslot_write_queue <= 0;
    target_dataslot_getfile_1 <= 0; target_dataslot_getfile_queue <= 0;
    target_dataslot_openfile_1 <= 0; target_dataslot_openfile_queue <= 0;
    finish_wait <= 0; eof_fault_delay <= 0; reset_n <= 0; event_reset_enter <= 0; event_reset_exit <= 0; event_allcomplete <= 0;
    dataslot_requestread <= 0; dataslot_requestread_id <= 0;
    dataslot_requestwrite <= 0; dataslot_requestwrite_id <= 0; dataslot_requestwrite_size <= 0;
    dataslot_update <= 0; dataslot_update_id <= 0; dataslot_update_size <= 0;
    dataslot_allcomplete <= 0; rtc_valid <= 0; rtc_epoch_seconds <= 0; rtc_date_bcd <= 0; rtc_time_bcd <= 0;
    savestate_start <= 0; savestate_load <= 0; osnotify_inmenu <= 0;
    target_dataslot_ack <= 0; target_dataslot_done <= 0; target_dataslot_err <= 0;
    b_datatable_wren <= 0; b_datatable_addr <= 0;
  end else begin

    event_reset_enter <= 0;
    event_reset_exit <= 0;
    event_allcomplete <= 0;
    // detect a rising edge on the input signal
    // and flag a queue that will be cleared later
    status_setup_done_1 <= status_setup_done;
    target_dataslot_read_1 <= target_dataslot_read;
    target_dataslot_write_1 <= target_dataslot_write;
    target_dataslot_getfile_1 <= target_dataslot_getfile;
    target_dataslot_openfile_1 <= target_dataslot_openfile;
    
    if(!status_setup_done) status_setup_done_queue <= 0;
    else if(status_setup_done & ~status_setup_done_1) begin
        status_setup_done_queue <= 1;
    end
    if(target_dataslot_read & ~target_dataslot_read_1) begin
        target_dataslot_read_queue <= 1;
    end
    if(target_dataslot_write & ~target_dataslot_write_1) begin
        target_dataslot_write_queue <= 1;
    end
    if(target_dataslot_getfile & ~target_dataslot_getfile_1) begin
        target_dataslot_getfile_queue <= 1;
    end
    if(target_dataslot_openfile & ~target_dataslot_openfile_1) begin
        target_dataslot_openfile_queue <= 1;
    end
    
    
    b_datatable_wren <= 0;
    b_datatable_addr <= bridge_addr >> 2;
        
    if(bridge_wr) begin
        casex(bridge_addr)
        32'hF8xx00xx: begin
            case(bridge_addr[7:0])
            8'h0: begin
                host_0 <= bridge_wr_data_in; // command/status
                // check for command 
                if(bridge_wr_data_in[31:16] == 16'h434D) begin
                    // host wants us to do a command
                    host_cmd_startval <= bridge_wr_data_in[15:0];
                    host_cmd_start <= 1;
                end
            end
            8'h20: host_20 <= bridge_wr_data_in; // parameter data regs
            8'h24: host_24 <= bridge_wr_data_in;
            8'h28: host_28 <= bridge_wr_data_in;
            8'h2C: host_2C <= bridge_wr_data_in;
            endcase
        end
        32'hF8xx10xx: begin
            case(bridge_addr[7:0])
            8'h0: target_0 <= bridge_wr_data_in; // command/status
            8'h4: target_4 <= bridge_wr_data_in; // parameter data pointer
            8'h8: target_8 <= bridge_wr_data_in; // response data pointer
            8'h40: target_40 <= bridge_wr_data_in; // response data regs
            8'h44: target_44 <= bridge_wr_data_in;
            8'h48: target_48 <= bridge_wr_data_in;
            8'h4C: target_4C <= bridge_wr_data_in;
            endcase
        end
        32'hF8xx2xxx: begin
            b_datatable_wren <= 1;
        end
        endcase
    end 
    // host > target command executer
    case(hstate)
    ST_IDLE: begin
    
        dataslot_requestread <= 0;
        dataslot_requestwrite <= 0;
        dataslot_update <= 0;
        savestate_start <= 0;
        savestate_load <= 0;
        
        // there is no queueing. pocket will always make sure any outstanding host
        // commands are finished before starting another
        if(host_cmd_start) begin
            host_cmd_start <= 0;
            // save the command in case it gets clobbered later
            host_cmd <= host_cmd_startval;
            hstate <= ST_PARSE;
        end
    
    end
    ST_PARSE: begin
        // overwrite command semaphore with busy flag
        host_0 <= {16'h4255, host_cmd};
        
        case(host_cmd)
        16'h0000: begin
            // Request Status
            host_resultcode <= (boot_poll_count >= 3'd5 && status_boot_diag[15]) ? status_boot_diag : 16'd1;
            if (!status_boot_done && boot_poll_count != 3'd7) boot_poll_count <= boot_poll_count + 1'b1;
            if (status_boot_done) boot_poll_count <= 0;
            if(status_boot_done) begin
                host_resultcode <= 2; // setup
                if(status_running) begin
                    host_resultcode <= 4; // running
                end else if(status_setup_done) begin
                    host_resultcode <= 3; // idle
                end 
            end
            hstate <= ST_DONE_CODE;
        end
        16'h0010: begin
            // Reset Enter
            event_reset_enter <= 1;
            reset_n <= 0;
            hstate <= ST_DONE_OK;
        end
        16'h0011: begin
            // Reset Exit
            event_reset_exit <= 1;
            reset_n <= 1;
            finish_wait <= 0; eof_fault_delay <= 0;
            hstate <= ST_WORK;
        end
        16'h0080: begin
            // Data slot request read
            dataslot_allcomplete <= 0;
            dataslot_requestread <= 1;
            dataslot_requestread_id <= host_20[15:0];
            if(dataslot_requestread_ack) begin
                host_resultcode <= 0;
                if(!dataslot_requestread_ok) host_resultcode <= 1;
                hstate <= ST_DONE_CODE;
            end
        end
        16'h0082: begin
            // Data slot request write
            dataslot_allcomplete <= 0;
            dataslot_requestwrite <= 1;
            dataslot_requestwrite_id <= host_20[15:0];
            dataslot_requestwrite_size <= {host_20[31:16], host_24};
            if(dataslot_requestwrite_ack) begin
                host_resultcode <= dataslot_requestwrite_status==3 ? 16'd1 : {14'd0,dataslot_requestwrite_status};
                hstate <= ST_DONE_CODE;
            end
        end
        16'h008A: begin
            // Data slot update (sent on deferload marked slots only)
            dataslot_update <= 1;
            dataslot_update_id <= host_20[15:0];
            dataslot_update_size <= host_24;
            hstate <= ST_DONE_OK;
        end
        16'h008F: begin
            // Data slot access all complete
            event_allcomplete <= 1;
            dataslot_allcomplete <= 1;
            finish_wait <= 0; eof_fault_delay <= 0;
            hstate <= ST_WORK;
        end
        16'h0090: begin
            // Real-time Clock Data
            // user logic should detect rising edge, it is not continuously updated
            rtc_valid <= 1;
            rtc_epoch_seconds <= host_20;
            rtc_date_bcd <= host_24;
            rtc_time_bcd <= host_28;
            hstate <= ST_DONE_OK;
        end
        16'h00A0: begin
            // Savestate: Start/Query
            host_40 <= savestate_supported; 
            host_44 <= savestate_addr;
            host_48 <= savestate_size;
            
            host_resultcode <= 0;
            if(savestate_start_busy) host_resultcode <= 1;
            if(savestate_start_ok) host_resultcode <= 2;
            if(savestate_start_err) host_resultcode <= 3;
            
            if(host_20[0]) begin
                // Request Start!
                savestate_start <= 1;
                // stay in this state until ack'd
                if(savestate_start_ack) begin
                    hstate <= ST_DONE_CODE;
                end
            end else begin
                hstate <= ST_DONE_CODE;
            end
        end
        16'h00A4: begin
            // Savestate: Load/Query
            host_40 <= savestate_supported; 
            host_44 <= savestate_addr;
            host_48 <= savestate_maxloadsize;
            
            host_resultcode <= 0;
            if(savestate_load_busy) host_resultcode <= 1;
            if(savestate_load_ok) host_resultcode <= 2;
            if(savestate_load_err) host_resultcode <= 3;
            
            if(host_20[0]) begin
                // Request Load!
                savestate_load <= 1;
                // stay in this state until ack'd
                if(savestate_load_ack) begin
                    hstate <= ST_DONE_CODE;
                end
            end else begin
                hstate <= ST_DONE_CODE;
            end
        end
        16'h00B8: begin
            // The private diagnostic applies to modes which need no core support.
            // Continue to reject modes requiring the documented 444D response.
            host_40 <= host_20[0] ? 32'b0 : host_20[13] ? {16'hC042,runtime_progress_diag} :
                host_20[12] ? (map_diag_active ?
                (perf_page==0 || perf_page==2 ? {16'hC043,map_diag} :
                 perf_page==1 ? {16'hC044,pair_diag} :
                 perf_page==3 ? {16'hC045,wait_diag} :
                 perf_page==4 ? {16'hC046,qos_diag} :
                 perf_page==5 ? {16'hC047,bank_diag} :
                 perf_page==6 ? {16'hC048,extra_diag} : {16'hC049,cpu_diag}) :
                 {16'hC042,runtime_progress_diag}) : {16'hC041,runtime_diag};
            if(!host_20[0] && host_20[12] && !host_20[13] && map_diag_active) perf_page <= perf_page+1'b1;
             host_44 <= host_20[0] ? 32'b0 : host_20[12] ? {16'hC044,pair_diag} : host_20[13] ? {16'hC045,wait_diag} : {16'hC042,runtime_progress_diag};
            hstate <= host_20[0] ? ST_DONE_ERR : ST_DONE_OK;
        end
        16'h00B0: begin
            // OS Notify: Menu State
            osnotify_inmenu <= host_20[0];
            hstate <= ST_DONE_OK;
        end
        default: begin
            hstate <= ST_DONE_ERR;
        end
        endcase
    end
    ST_WORK: begin
        // P034 contingency: acknowledge allcomplete only once the validated
        // target READY TO RUN command is physically pending, or report fault.
        // One-shot event was issued in ST_PARSE; no repeat during wait.
        if(host_cmd == 16'h0011) begin
            // Acknowledge only when the game reset actually releases.
            // A terminal fault beats a stale synchronized running indication.
            if(status_load_fault || !status_boot_done) begin
                host_resultcode <= 16'hE003;
                hstate <= ST_DONE_CODE;
            end else if(status_running) begin
                host_resultcode <= 0;
                hstate <= ST_DONE_CODE;
            end else if(&finish_wait) begin
                host_resultcode <= 16'hE004;
                hstate <= ST_DONE_CODE;
            end else finish_wait <= finish_wait + 1'b1;
        end else if(status_load_fault || !status_boot_done || eof_fault_delay!=0) begin
            // Latch rejection while stable fault metadata crosses to host clock.
            if(&eof_fault_delay)begin
                host_resultcode <= 16'hE001;
                hstate <= ST_DONE_CODE;
            end else eof_fault_delay <= eof_fault_delay + 1'b1;
        end else if(status_setup_done && target_0 == 32'h636D0140) begin
            host_resultcode <= 0;
            hstate <= ST_DONE_CODE;
        end else if(&finish_wait) begin
            host_resultcode <= 16'hE002;
            hstate <= ST_DONE_CODE;
        end else finish_wait <= finish_wait + 1'b1;
    end
    ST_DONE_OK: begin
        host_0 <= 32'h4F4B0000; // result code 0
        hstate <= ST_IDLE;
    end
    ST_DONE_CODE: begin
        if(host_cmd==16'h008F && host_resultcode==16'hE001) begin
            if(runtime_progress_diag[15:8]==8'hF1 && runtime_diag[6])
                host_0 <= {16'h4F4B,8'hE5,runtime_progress_diag[7:0]};
            else if(runtime_progress_diag[15:8]==8'hF0 && runtime_diag[6])
                host_0 <= {16'h4F4B,8'hE4,runtime_progress_diag[7:0]};
            else if(|runtime_diag[9:2])
                host_0 <= {16'h4F4B,6'b111010,runtime_diag[9:0]};
            else host_0 <= {16'h4F4B,host_resultcode};
        end else host_0 <= {16'h4F4B,host_resultcode};
        hstate <= ST_IDLE;
    end
    ST_DONE_ERR: begin
        host_0 <= 32'h4F4BFFFF; // result code FFFF = unknown command
        hstate <= ST_IDLE;
    end
    endcase
    
    
    // target > host command executer
    case(tstate)
    TARG_ST_IDLE: begin
    
        target_dataslot_ack <= 0;
    
        if(status_setup_done_queue && status_setup_done) begin
            status_setup_done_queue <= 0;
            tstate <= TARG_ST_READYTORUN;
            
        end else if(target_dataslot_read_queue) begin
            target_dataslot_read_queue <= 0;
            target_0[15:0] <= 16'h0180;
            
            target_20 <= target_dataslot_id;
            target_24 <= target_dataslot_slotoffset;
            target_28 <= target_dataslot_bridgeaddr;
            target_2C <= target_dataslot_length;
            
            tstate <= TARG_ST_DATASLOTOP;
            
        end else if(target_dataslot_write_queue) begin
            target_dataslot_write_queue <= 0;
            target_0[15:0] <= 16'h0184;
            
            target_20 <= target_dataslot_id;
            target_24 <= target_dataslot_slotoffset;
            target_28 <= target_dataslot_bridgeaddr;
            target_2C <= target_dataslot_length;
            
            tstate <= TARG_ST_DATASLOTOP;
            
        end else if(target_dataslot_getfile_queue) begin
            target_dataslot_getfile_queue <= 0;
            target_0[15:0] <= 16'h0190;
            
            target_20 <= target_dataslot_id;
            target_24 <= target_buffer_resp_struct; // pointer to the bram that will hold the response struct
                                                    // which will contain the requested filename before command completion
            tstate <= TARG_ST_DATASLOTOP;
            
        end else if(target_dataslot_openfile_queue) begin
            target_dataslot_openfile_queue <= 0;
            target_0[15:0] <= 16'h0192;
            
            target_20 <= target_dataslot_id;
            target_24 <= target_buffer_param_struct; // pointer to the bram that will hold the parameter struct
                                                    // which must contain the desired filename and flag/size before command execution
            tstate <= TARG_ST_DATASLOTOP;
        end 
    end
    TARG_ST_READYTORUN: begin
        if(status_setup_done) begin
            target_0 <= 32'h636D_0140;
            tstate <= TARG_ST_WAITRESULT_RTR;
        end else tstate <= TARG_ST_IDLE;
    end
    TARG_ST_DATASLOTOP: begin
        target_0[31:16] <= 16'h636D;
        
        target_dataslot_done <= 0;
        target_dataslot_err <= 0;
        tstate <= TARG_ST_WAITRESULT_DSO;
    end
    TARG_ST_WAITRESULT_DSO: begin
        if(target_0[31:16] == 16'h6275) begin
            target_dataslot_ack <= 1;
        end
        if(target_0[31:16] == 16'h6F6B) begin
            // done
            // save result code
            target_dataslot_err <= target_0[2:0];
            // assert done
            target_dataslot_done <= 1;
            tstate <= TARG_ST_IDLE;
        end
    end
    TARG_ST_WAITRESULT_RTR: begin
        if(target_0[31:16] == 16'h6F6B) begin
            // done
            tstate <= TARG_ST_IDLE;
        end
    
    end
    endcase
    

  end
end

    wire    [31:0]  b_datatable_q;
    reg     [9:0]   b_datatable_addr;
    reg             b_datatable_wren;

mf_datatable idt (
    .address_a      ( datatable_addr ),
    .address_b      ( b_datatable_addr ),
    .clock_a        ( clk ),
    .clock_b        ( clk ),
    .data_a         ( datatable_data ),
    .data_b         ( bridge_wr_data_in ),
    .wren_a         ( datatable_wren ),
    .wren_b         ( b_datatable_wren && !config_reset ),
    .q_a            ( datatable_q ),
    .q_b            ( b_datatable_q )
);


endmodule



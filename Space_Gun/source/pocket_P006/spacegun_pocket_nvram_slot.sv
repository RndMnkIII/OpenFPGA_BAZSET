// APF nonvolatile 128-byte raw 93C46 image, big-endian APF word packing.
// Game-side EEPROM owns atomic image commit and on-wire byte convention.
module spacegun_pocket_nvram_slot #(
    parameter [31:0] BASE=32'h12000000
)(
    input wire host_clk, clk_sys, cold_reset, host_running, slot_ready,
    input wire load_req, input wire [31:0] load_size,
    output wire load_ack, load_ok,
    input wire read_req, output wire read_ack, read_ok,
    input wire allcomplete, bridge_wr, bridge_rd,
    input wire [31:0] bridge_addr, bridge_data,
    output wire [31:0] bridge_read,
    output wire busy, load_pending, dirty_host,
    output reg rejected,
    output wire nv_load, nv_read, nv_we,
    output wire [6:0] nv_addr,
    output reg [7:0] nv_data,
    input wire [7:0] nv_q,
    input wire nv_busy, nv_dirty
);
    localparam H_IDLE=3'd0,H_LOAD=3'd1,H_WAIT_LOAD=3'd2,
               H_WAIT_SNAP=3'd3,H_READ=3'd4,H_RELEASE=3'd5;
    localparam S_IDLE=4'd0,S_LOAD_START=4'd1,S_LOAD_FETCH=4'd2,
               S_LOAD_BYTES=4'd3,S_LOAD_DRAIN=4'd4,
               S_SNAP_WAIT=4'd5,S_SNAP_SCAN=4'd6,S_SNAP_CHECK=4'd7,
`ifdef SPACEGUN_POCKET_EEPROM_SYNC_HOST
               S_DISPATCH=4'd8;
    localparam S_SNAP_FETCH=4'd9;
`else
               S_DISPATCH=4'd8;
`endif
    localparam C_LOAD=2'd0,C_SNAP=2'd1,C_SAVED=2'd2,C_ABORT=2'd3;

    (* preserve, altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] host_run=0,sys_run=0;
    always @(posedge host_clk or posedge cold_reset)
      if(cold_reset) host_run<=0; else host_run<={host_run[0],1'b1};
    always @(posedge clk_sys or posedge cold_reset)
      if(cold_reset) sys_run<=0; else sys_run<={sys_run[0],1'b1};
    wire h_enable=host_run[1]&&!cold_reset;

    // One outstanding host->sys command, held until synchronized ACK.
    reg request=0,ack=0;
    (* syn_encoding = "user" *) reg [1:0] command=C_ABORT;
    (* syn_encoding = "user" *) reg [1:0] sys_command=C_ABORT;
    (* preserve, altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] req_sync=0,ack_sync=0;
    reg dirty=0, snapshot_unchanged=0;
    (* preserve, altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] dirty_sync=0;
    reg [2:0] hstate=H_IDLE;
    reg [3:0] sstate=S_IDLE;
    reg [5:0] word_count;
    reg bad,all_ff,all_zero,old_complete=0;
    reg [31:0] seen;
    wire complete_edge=allcomplete&&!old_complete;
    wire in_aperture=bridge_addr[31:24]==BASE[31:24];
    wire in_range=bridge_addr>=BASE && bridge_addr<BASE+32'd128;
    wire aligned=bridge_addr[1:0]==2'b00;
    wire [31:0] offset=bridge_addr-BASE;
    wire [4:0] bridge_word=offset[6:2];
    wire valid_host_read=hstate==H_READ&&bridge_rd&&in_range&&aligned;
    wire [31:0] seen_now=seen | (valid_host_read?(32'h1<<bridge_word):32'd0);
    assign busy=hstate!=H_IDLE;
    assign load_pending=hstate==H_LOAD||hstate==H_WAIT_LOAD;
    assign dirty_host=dirty_sync[1];
    assign load_ack=load_req;
    assign load_ok=h_enable&&slot_ready&&load_req&&!read_req&&!host_running
                  &&hstate==H_IDLE&&load_size==32'd128;
    // 0x0080 request remains asserted until ACK. Delay valid read ACK until
    // a complete coherent snapshot has crossed from sys and is immutable.
    assign read_ok=h_enable&&read_req&&hstate==H_READ;
    assign read_ack=read_req && (read_ok || !h_enable || !slot_ready ||
                    load_req || (hstate!=H_IDLE && hstate!=H_WAIT_SNAP && hstate!=H_READ));

    // The upload FIFO needs only 32 words, and is never modified while
    // sys consumes it. It has synchronous dual-clock RAM ports.
    reg [31:0] upload_words[0:31];
    wire upload_we=h_enable&&hstate==H_LOAD&&!host_running&&bridge_wr
                  &&in_aperture&&word_count<32
                  &&bridge_addr==BASE+({26'd0,word_count}<<2);
    always @(posedge host_clk)
        if(upload_we) upload_words[word_count[4:0]]<=bridge_data;
    reg [6:0] byte_index;
    reg [31:0] upload_word;
    always @(posedge clk_sys)
        if(sstate==S_LOAD_FETCH) upload_word<=upload_words[byte_index[6:2]];

    // A separate 32-word stable snapshot has async host readback, as in
    // Toki P024 score slot. Host never reads this bank during a sys scan.
    (* ramstyle="MLAB, no_rw_check" *) reg [31:0] snapshot_words[0:31];
    reg [23:0] assembled;
    always @(posedge clk_sys)
        if(sstate==S_SNAP_SCAN&&!nv_busy&&!nv_dirty&&byte_index[1:0]==3)
            snapshot_words[byte_index[6:2]]<={assembled,nv_q};
    assign bridge_read=hstate==H_READ&&in_range&&aligned ?
                       snapshot_words[bridge_word] : 32'd0;

    always @(posedge host_clk or posedge cold_reset) begin
        if(cold_reset) begin
            hstate<=H_IDLE;request<=0;command<=C_ABORT;ack_sync<=0;dirty_sync<=0;
            old_complete<=0;word_count<=0;bad<=0;all_ff<=1;all_zero<=1;
            seen<=0;rejected<=0;
        end else if(!host_run[1]) begin
            hstate<=H_IDLE;request<=0;command<=C_ABORT;ack_sync<=0;dirty_sync<=0;
            old_complete<=allcomplete;word_count<=0;bad<=0;all_ff<=1;all_zero<=1;
            seen<=0;rejected<=0;
        end else begin
            ack_sync<={ack_sync[0],ack};
            dirty_sync<={dirty_sync[0],dirty};
            old_complete<=allcomplete;
            case(hstate)
            H_IDLE: begin
                if(load_req) begin
                    rejected<=!load_ok;
                    if(load_ok) begin
                        hstate<=H_LOAD;word_count<=0;bad<=0;all_ff<=1;all_zero<=1;
                    end
                end else if(read_req&&slot_ready) begin
                    hstate<=H_WAIT_SNAP;
                    command<=C_SNAP;request<=~request;seen<=0;
                end
            end
            H_LOAD: begin
                if(host_running||!slot_ready) begin hstate<=H_IDLE;rejected<=1;end
                else begin
                    if(bridge_wr&&in_aperture) begin
                        if(!upload_we) bad<=1;
                        else begin
                            word_count<=word_count+1'b1;
                            all_ff<=all_ff&&(&bridge_data);
                            all_zero<=all_zero&&!(|bridge_data);
                        end
                    end
                    if(complete_edge) begin
                        if(bad||word_count!=32||(bridge_wr&&in_aperture)) begin
                            hstate<=H_IDLE;rejected<=1;
                        end else if(all_ff||all_zero) begin
                            // Optional zero/FF placeholder: preserve default/live.
                            hstate<=H_IDLE;rejected<=0;
                        end else begin
                            hstate<=H_WAIT_LOAD;command<=C_LOAD;request<=~request;
                        end
                    end
                end
            end
            H_WAIT_LOAD: if(ack_sync[1]==request) hstate<=H_IDLE;
            H_WAIT_SNAP: if(ack_sync[1]==request) begin
                if(read_req&&slot_ready) hstate<=H_READ;
                else begin
                    // Request dropped before ACK; discard snapshot, don't clear dirty.
                    hstate<=H_RELEASE;command<=C_ABORT;request<=~request;
                end
            end
            H_READ: begin
                if(valid_host_read) seen<=seen_now;
                if(complete_edge) begin
                    // Require every 32-bit word to have been observed, regardless
                    // of read ordering or repetitions. Completion alone != saved.
                    command<=(&seen_now)?C_SAVED:C_ABORT;
                    request<=~request;hstate<=H_RELEASE;
                end
            end
            H_RELEASE: if(ack_sync[1]==request) hstate<=H_IDLE;
            default:hstate<=H_IDLE;
            endcase
        end
    end

    assign nv_load=sstate==S_LOAD_START||sstate==S_LOAD_FETCH||sstate==S_LOAD_BYTES;
    assign nv_we=sstate==S_LOAD_BYTES;
`ifdef SPACEGUN_POCKET_EEPROM_SYNC_HOST
    assign nv_read=sstate==S_SNAP_FETCH||sstate==S_SNAP_SCAN||sstate==S_SNAP_CHECK;
`else
    assign nv_read=sstate==S_SNAP_SCAN||sstate==S_SNAP_CHECK;
`endif
    assign nv_addr=byte_index;
    always @* case(byte_index[1:0])
        2'd0:nv_data=upload_word[31:24];
        2'd1:nv_data=upload_word[23:16];
        2'd2:nv_data=upload_word[15:8];
        default:nv_data=upload_word[7:0];
    endcase

    always @(posedge clk_sys or posedge cold_reset) begin
        if(cold_reset) begin
            sstate<=S_IDLE;req_sync<=0;ack<=0;byte_index<=0;sys_command<=C_ABORT;
            assembled<=0;dirty<=0;snapshot_unchanged<=0;
        end else if(!sys_run[1]) begin
            sstate<=S_IDLE;req_sync<=0;ack<=0;byte_index<=0;sys_command<=C_ABORT;
            assembled<=0;dirty<=0;snapshot_unchanged<=0;
        end else begin
            req_sync<={req_sync[0],request};
            case(sstate)
            S_IDLE: if(req_sync[1]!=ack) begin
                // Bundled command captured after two request synchronizer stages;
                // subsequent decode is entirely within clk_sys.
                sys_command<=command;sstate<=S_DISPATCH;
            end
            S_DISPATCH: begin
                case(sys_command)
                C_LOAD:begin
                    snapshot_unchanged<=0;
                    if(!nv_busy)begin sstate<=S_LOAD_START;byte_index<=0;end
                end
                C_SNAP:begin
                    snapshot_unchanged<=0;byte_index<=0;assembled<=0;
                    sstate<=S_SNAP_WAIT;
                end
                C_SAVED:begin
                    if(snapshot_unchanged&&!nv_dirty)dirty<=0;
                    snapshot_unchanged<=0;ack<=req_sync[1];sstate<=S_IDLE;
                end
                default:begin snapshot_unchanged<=0;ack<=req_sync[1];sstate<=S_IDLE;end
                endcase
            end
            S_LOAD_START:sstate<=S_LOAD_FETCH;
            S_LOAD_FETCH:sstate<=S_LOAD_BYTES;
            S_LOAD_BYTES:begin
                byte_index<=byte_index+1'b1;
                if(byte_index==127)sstate<=S_LOAD_DRAIN;
                else if(byte_index[1:0]==3)sstate<=S_LOAD_FETCH;
            end
            S_LOAD_DRAIN:if(!nv_busy)begin
                dirty<=0;ack<=req_sync[1];sstate<=S_IDLE;
            end
`ifdef SPACEGUN_POCKET_EEPROM_SYNC_HOST
            S_SNAP_WAIT:if(!nv_busy&&!nv_dirty)begin
                byte_index<=0;assembled<=0;sstate<=S_SNAP_FETCH;
            end
            // Address is stable a complete sys clock before capture. Retry
            // if a game write occurred on the prime edge or earlier.
            S_SNAP_FETCH:begin
                if(nv_busy||nv_dirty)begin
                    byte_index<=0;assembled<=0;sstate<=S_SNAP_WAIT;
                end else sstate<=S_SNAP_SCAN;
            end
`else
            S_SNAP_WAIT:if(!nv_busy&&!nv_dirty)begin
                byte_index<=0;assembled<=0;sstate<=S_SNAP_SCAN;
            end
`endif
            S_SNAP_SCAN:begin
                if(nv_busy||nv_dirty)begin
                    byte_index<=0;assembled<=0;sstate<=S_SNAP_WAIT;
                end else begin
                    assembled<={assembled[15:0],nv_q};
                    if(byte_index==127)sstate<=S_SNAP_CHECK;
`ifdef SPACEGUN_POCKET_EEPROM_SYNC_HOST
                    else begin byte_index<=byte_index+1'b1;sstate<=S_SNAP_FETCH;end
`else
                    else byte_index<=byte_index+1'b1;
`endif
                end
            end
            S_SNAP_CHECK:begin
                // One extra cycle catches an nv_dirty pulse raised on final
                // byte capture edge, so no mixed image can become visible.
                if(nv_busy||nv_dirty)begin
                    byte_index<=0;assembled<=0;sstate<=S_SNAP_WAIT;
                end else begin
                    snapshot_unchanged<=1;ack<=req_sync[1];sstate<=S_IDLE;
                end
            end
            default:sstate<=S_IDLE;
            endcase
            // Dirty set wins over any simultaneous clear or snapshot seal.
            if(nv_dirty)begin dirty<=1;snapshot_unchanged<=0;end
        end
    end
endmodule

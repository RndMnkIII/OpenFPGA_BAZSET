// GPL-2.0-or-later
// Atari COH-1000W glue used by Primal Rage II.
// Address behavior follows MAME zn.cpp/vt83c461.cpp at 49e9a1f7.

module pr2_board #(
	parameter int unsigned ATA_RESET_CYCLES = 67_738
) (
	input  logic        clk,
	input  logic        reset,
	input  logic        pause,

	input  logic [28:0] bus_addr,
	input  logic [31:0] bus_data_write,
	input  logic  [3:0] bus_write_mask,
	input  logic  [1:0] bus_reqsize,
	input  logic        bus_read,
	input  logic        bus_write,
	output logic [31:0] bus_data_read,

	output logic        ata_irq,
	output logic        dma_request,
	input  logic        dma_read_enable,
	output logic [15:0] dma_read_data,
	output logic        watchdog_reset,
	output wire         diagnostic_watchdog_kick,

	input  logic        img_readonly,
	input  logic [63:0] img_size,
	output logic [31:0] sd_lba,
	output logic        sd_rd,
	output logic        sd_wr,
	input  logic        sd_ack,
	input  logic  [8:0] sd_buff_addr,
	input  logic [15:0] sd_buff_dout,
	output logic [15:0] sd_buff_din,
	input  logic        sd_buff_wr
);

	localparam logic [28:0] WATCHDOG_BASE = 29'h1f000000;
	localparam logic [28:0] VT16_BASE     = 29'h1f7e4000;
	localparam logic [28:0] IRQ_BASE      = 29'h1f7e8000;
	localparam logic [28:0] VT32_BASE     = 29'h1f7f4000;
	localparam logic [24:0] WATCHDOG_LIMIT = 25'd20_321_279;

	logic  [7:0] vt_unknown;
	logic  [7:0] vt_selector;
	// Port is synchronous: prefetch the selector that will exist after this edge.
    // A write-forward register makes mixed-port read/write independent of the
    // RAM's read-during-write implementation.  The old-data guest read
    // at a simultaneous read/write edge samples the already-prefetched value.
    (* ramstyle = "MLAB, no_rw_check" *) logic [7:0] vt_config [0:15];
    logic [7:0] vt_config_q, vt_config_forward_data;
    logic vt_config_forward;
    wire [7:0] vt_config_prefetched = vt_config_forward ? vt_config_forward_data : vt_config_q;
    logic [15:0] vt_config_valid;
	logic [15:0] irq_control;
	logic [15:0] data32_latch;
	logic [24:0] watchdog_count;

	logic  [2:0] ata_task_addr;
	logic        ata_task_read;
	logic        ata_task_write;
	logic [15:0] ata_task_wdata;
	wire  [15:0] ata_task_rdata;
	logic        ata_control_read;
	logic        ata_control_write;
	logic  [2:1] ata_control_wdata;
	logic  [7:0] ata_control_rdata;
	logic        ata_data32_read;
	logic [31:0] ata_data32_rdata;
	logic        ata_irq_raw;

	localparam [2:0] R_NONE=0,R_BYTE=1,R_HALF=2,R_REPEAT=3,R_FULL=4;
    logic [2:0] native_read_kind;
    logic [15:0] native_read_value;
    logic [2:0] read_kind;
    logic [15:0] read_value;
    logic [31:0] aligned_read;
	logic [11:0] vt16_offset;
	logic [11:0] vt16_access_offset;
	logic [11:0] vt32_offset;
	logic  [1:0] write_lane;
	logic  [7:0] write_byte;
	logic [15:0] write_half;
	logic  [7:0] vt_config_read;
	logic        watchdog_kick;
	assign diagnostic_watchdog_kick=watchdog_kick;

	function automatic [31:0] lane_byte(input logic [7:0] value,
	                                                input logic [1:0] lane);
		lane_byte = {24'h000000, value} << (lane * 8);
	endfunction

	function automatic [31:0] lane_half(input logic [15:0] value,
	                                                input logic lane);
		lane_half = lane ? {value, 16'h0000} : {16'h0000, value};
	endfunction

	// Use explicit sensitivity for broad simulator compatibility.  These
	// decode helpers are pure combinational logic; avoiding always_comb's
	// implicit sensitivity quirks also prevents a delta-cycle loop in Icarus
	// when a nested ATA task-file read is asserted.
	always @* begin
		write_lane = bus_addr[1:0];
		// The PSX CPU presents stores on an aligned word bus and uses the
		// byte-enable mask to select the addressed lane.  Direct board benches
		// may still present a byte-sized request with the exact byte address.
		if (bus_reqsize == 2'b10) begin
			case (bus_write_mask)
				4'b0010: write_lane = 2'd1;
				4'b0100: write_lane = 2'd2;
				4'b1000: write_lane = 2'd3;
				4'b1100: write_lane = 2'd2;
				default: write_lane = 2'd0;
			endcase
		end
		// Select the byte explicitly so the lane extraction is width-clean in
		// synthesis and cannot rely on an implicit 32-to-8 truncation.
		case (write_lane)
			2'd0: write_byte = bus_data_write[7:0];
			2'd1: write_byte = bus_data_write[15:8];
			2'd2: write_byte = bus_data_write[23:16];
			default: write_byte = bus_data_write[31:24];
		endcase
		write_half = write_lane[1] ? bus_data_write[31:16] : bus_data_write[15:0];
	end

	// A watchdog MMIO write is a heartbeat, independent of which byte lane
	// the CPU bridge used. The old lower-two-lane-only test ignored valid
	// upper-halfword/word stores and could reset a healthy guest at the timeout.
	always @* begin
		watchdog_kick = bus_write && bus_addr[28:2] == WATCHDOG_BASE[28:2] &&
		                ((bus_reqsize == 2'b10) || (|bus_write_mask));
	end

    wire vt_reg_write = !reset && bus_write && bus_addr[28:12] == VT16_BASE[28:12] &&
                        vt16_access_offset >= 12'h030 && vt16_access_offset < 12'h040;
    wire [7:0] vt_reg_wdata = vt16_access_offset[1:0] == 2'b00 ? write_byte : 8'h00;
    wire vt_selector_write = vt_reg_write && vt16_access_offset[3:2] == 2'd2;
    wire vt_config_write = vt_reg_write && vt16_access_offset[3:2] == 2'd3 && vt_selector < 8'd16;
    wire [7:0] vt_selector_next = reset ? 8'd0 : vt_selector_write ? vt_reg_wdata : vt_selector;

    always_ff @(posedge clk) begin
        if (vt_config_write)
            vt_config[vt_selector[3:0]] <= vt_reg_wdata;
        vt_config_q <= vt_config[vt_selector_next[3:0]];
        vt_config_forward <= vt_config_write;
        vt_config_forward_data <= vt_reg_wdata;
    end

	always @* begin
		vt16_offset = bus_addr[11:0] - VT16_BASE[11:0];
		vt16_access_offset = vt16_offset;
		if (bus_write && bus_reqsize == 2'b10)
			vt16_access_offset = vt16_offset + write_lane;
		vt32_offset = bus_addr[11:0] - VT32_BASE[11:0];
		case (vt16_access_offset[3:2])
			2'd1: vt_config_read = vt_unknown;
			2'd2: vt_config_read = vt_selector;
			2'd3: vt_config_read = vt_selector < 8'd16 && vt_config_valid[vt_selector[3:0]] ? vt_config_prefetched : 8'h00;
			default: vt_config_read = 8'h00;
		endcase
	end

	always @* begin
		ata_task_addr      = 3'd0;
		ata_task_read      = 1'b0;
		ata_task_write     = 1'b0;
		if (bus_reqsize == 2'b00 || bus_write_mask == 4'b0001 ||
			bus_write_mask == 4'b0010 || bus_write_mask == 4'b0100 ||
			bus_write_mask == 4'b1000)
			ata_task_wdata = {8'h00, write_byte};
		else
			ata_task_wdata = write_half;
		ata_control_read   = 1'b0;
		ata_control_write  = 1'b0;
		ata_control_wdata  = write_byte[2:1];
		ata_data32_read    = 1'b0;
		native_read_kind = R_NONE; native_read_value = 16'h0000;

		if (bus_addr[28:12] == VT16_BASE[28:12]) begin
			if (vt16_access_offset >= 12'h030 && vt16_access_offset < 12'h040) begin
				if (bus_read) begin
					if (vt16_access_offset[1:0] == 2'b00) begin
                    native_read_kind = R_BYTE;
                    native_read_value = {8'h00,vt_config_read};
                end
				end
			end else if (vt16_access_offset >= 12'h1f0 && vt16_access_offset < 12'h1f8) begin
				ata_task_addr  = vt16_access_offset[2:0];
				ata_task_read  = bus_read;
				ata_task_write = bus_write;
			end else if (vt16_access_offset >= 12'h3f0 && vt16_access_offset < 12'h3f8) begin
				if (vt16_access_offset[2:0] == 3'd6) begin
					ata_control_read  = bus_read;
					ata_control_write = bus_write;
				end else if (vt16_access_offset[2:0] == 3'd7 && bus_read) begin
					native_read_kind = R_BYTE; native_read_value = 16'h0001;
				end
			end
		end else if (bus_addr[28:2] == IRQ_BASE[28:2]) begin
			if (bus_read) begin
				case (bus_reqsize)
					2'b00: begin native_read_kind=R_BYTE; native_read_value={8'h00,bus_addr[0] ? irq_control[15:8] : irq_control[7:0]}; end
                    2'b01: begin native_read_kind=R_HALF; native_read_value=irq_control; end
                    default: begin native_read_kind=R_REPEAT; native_read_value=irq_control; end
				endcase
			end
		end else if (bus_addr[28:12] == VT32_BASE[28:12]) begin
			if (bus_read) begin
				if (vt32_offset == 12'h1f0) begin
					ata_data32_read = 1'b1;
				end else if (vt32_offset == 12'h1f2) begin
					native_read_kind = bus_reqsize == 2'b00 ? R_BYTE : R_HALF;
                    native_read_value = data32_latch;
				end
			end
		end
	end

    // Priority and lane semantics retained, but one physical lane aligner.
    always @* begin
        read_kind=native_read_kind;
        read_value=native_read_value;
        if (ata_task_read) begin
            read_kind=bus_reqsize == 2'b00 ? R_BYTE : R_HALF;
            read_value=ata_task_rdata;
        end else if (ata_control_read) begin
            read_kind=bus_reqsize == 2'b00 ? R_BYTE : R_HALF;
            read_value={8'h00,ata_control_rdata};
        end else if (ata_data32_read) begin
            case(bus_reqsize)
              2'b10: read_kind=R_FULL;
              2'b00: read_kind=R_BYTE;
              default: read_kind=R_HALF;
            endcase
            read_value=ata_data32_rdata[15:0];
        end
        case(read_kind)
            R_BYTE: aligned_read=lane_byte(read_value[7:0],bus_addr[1:0]);
            R_HALF: aligned_read=lane_half(read_value,bus_addr[1]);
            R_REPEAT: aligned_read={read_value,read_value};
            R_FULL: aligned_read=ata_data32_rdata;
            default: aligned_read=32'h00000000;
        endcase
    end
    assign ata_irq = ata_irq_raw && irq_control[0];

	pr2_ata #(.RESET_CYCLES(ATA_RESET_CYCLES)) ata (
		.clk(clk),
		.reset(reset),
		.task_addr(ata_task_addr),
		.task_read(ata_task_read),
		.task_write(ata_task_write),
		.task_wdata(ata_task_wdata),
		.task_rdata(ata_task_rdata),
		.control_read(ata_control_read),
		.control_write(ata_control_write),
		.control_wdata(ata_control_wdata),
		.control_rdata(ata_control_rdata),
		.data32_read(ata_data32_read),
		.data32_rdata(ata_data32_rdata),
		.irq(ata_irq_raw),
		.dma_request(dma_request),
		.dma_read_enable(dma_read_enable),
		.dma_read_data(dma_read_data),
		.img_readonly(img_readonly),
		.img_size(img_size),
		.sd_lba(sd_lba),
		.sd_rd(sd_rd),
		.sd_wr(sd_wr),
		.sd_ack(sd_ack),
		.sd_buff_addr(sd_buff_addr),
		.sd_buff_dout(sd_buff_dout),
		.sd_buff_din(sd_buff_din),
		.sd_buff_wr(sd_buff_wr)
	);

	always_ff @(posedge clk) begin
		bus_data_read  <= 32'h00000000;
		watchdog_reset <= 1'b0;

		if (reset) begin
			vt_unknown    <= 8'h00;
			vt_selector   <= 8'h00;
			irq_control   <= 16'h0000;
			data32_latch  <= 16'h0000;
			watchdog_count <= 25'd0;
			vt_config_valid <= 16'h0000;
		end else begin
			if (bus_read) bus_data_read <= aligned_read;

			if (ata_data32_read)
				data32_latch <= ata_data32_rdata[31:16];

			if (bus_write && bus_addr[28:12] == VT16_BASE[28:12] &&
			    vt16_access_offset >= 12'h030 && vt16_access_offset < 12'h040) begin
				case (vt16_access_offset[3:2])
					2'd1: vt_unknown  <= vt16_access_offset[1:0] == 2'b00 ? write_byte : 8'h00;
					2'd2: vt_selector <= vt16_access_offset[1:0] == 2'b00 ? write_byte : 8'h00;
					2'd3: if (vt_selector < 8'd16) begin
                    vt_config_valid[vt_selector[3:0]] <= 1'b1;
                end
					default: begin end
				endcase
			end

			if (bus_write && bus_addr[28:2] == IRQ_BASE[28:2]) begin
				if (bus_write_mask[0]) irq_control[7:0]  <= bus_data_write[7:0];
				if (bus_write_mask[1]) irq_control[15:8] <= bus_data_write[15:8];
				if (bus_write_mask[2]) irq_control[7:0]  <= bus_data_write[23:16];
				if (bus_write_mask[3]) irq_control[15:8] <= bus_data_write[31:24];
			end

			// P082: a sector arriving from the disk is a sign of life.  While a long load
			// holds the game's main loop, its interrupt handler stops kicking (after 200
			// frames) and the slower Pocket card made the first Start load reset the game.
			if (watchdog_kick || sd_ack) begin
				watchdog_count <= 25'd0;
			end else if (!pause && watchdog_count == WATCHDOG_LIMIT) begin
				watchdog_count <= 25'd0;
				watchdog_reset <= 1'b1;
			end else if (!pause) begin
				watchdog_count <= watchdog_count + 1'b1;
			end
		end
	end

endmodule

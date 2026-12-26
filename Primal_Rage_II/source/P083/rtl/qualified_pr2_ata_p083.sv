// GPL-2.0-or-later
// PR2 ATA HLE: MAME 49e9a1f7 task-file semantics with a MiSTer hps_io block bridge.
// The sector bridge follows System573_MiSTer 6b114d6b's request/stream contract.

module pr2_ata #(
	parameter int unsigned RESET_CYCLES = 67_738,
    // Fixed 0.36a production media contains 2,112,768 sectors; accepted
    // LBA and the one-step end-of-image error cannot exceed 22 bits.
    // Leave false in other integrations that mount arbitrary image sizes.
    parameter bit PR2_FIXED_PROFILE = 1'b1,
	// Keep a wedged HPS image request from holding the ATA state machine
	// forever. This is deliberately below the board watchdog interval so an
	// ordinary media error is reported to the guest before a global reset.
	parameter int unsigned IO_TIMEOUT_CYCLES = 16_934_400
) (
	input  logic        clk,
	input  logic        reset,

	input  logic  [2:0] task_addr,
	input  logic        task_read,
	input  logic        task_write,
	input  logic [15:0] task_wdata,
	output logic [15:0] task_rdata,

	input  logic        control_read,
	input  logic        control_write,
	input  logic  [2:1] control_wdata,
	output logic  [7:0] control_rdata,

	input  logic        data32_read,
	output logic [31:0] data32_rdata,

	output logic        irq,
	output logic        dma_request,
	input  logic        dma_read_enable,
	output logic [15:0] dma_read_data,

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

	localparam logic [7:0] ST_ERR  = 8'h01;
	localparam logic [7:0] ST_DRQ  = 8'h08;
	localparam logic [7:0] ST_DSC  = 8'h10;
	localparam logic [7:0] ST_DRDY = 8'h40;
	localparam logic [7:0] ST_BSY  = 8'h80;
	localparam logic [7:0] ST_READY = ST_DRDY | ST_DSC;
	localparam logic [7:0] ERR_ABRT = 8'h04;
	localparam logic [7:0] ERR_IDNF = 8'h10;

	typedef enum logic [4:0] {
		S_RESET_WAIT,
		S_SOFT_RESET,
		S_IDLE,
		S_READ_WAIT_ACK_LOW,
		S_READ_REQUEST,
		S_READ_STREAM,
		S_PRIME0,
		S_PRIME1,
		S_PRIME2,
		S_PRIME3,
		S_PRIME4,
		S_PRIME5,
		S_READ_DATA,
		S_IDENTIFY_BUILD,
		S_WRITE_DATA,
		S_WRITE_WAIT_ACK_LOW,
		S_WRITE_REQUEST,
		S_WRITE_COMPLETE
	} state_t;

	state_t state;
	logic [7:0] feature;
	logic [7:0] error_reg;
	logic [7:0] sector_count;
	logic [7:0] sector_number;
	logic [7:0] cylinder_low;
	logic [7:0] cylinder_high;
	logic [7:0] device_head;
	logic [7:0] status;
	logic [2:1] device_control;
	logic [7:0] block_count;
	logic       irq_pending;

	localparam integer LBA_BITS = PR2_FIXED_PROFILE ? 22 : 32;
    logic [LBA_BITS-1:0] current_lba;
    assign sd_lba = {{(32-LBA_BITS){1'b0}}, current_lba};
	// Sector count is already the guest-visible remaining count (zero=256).
    // IDENTIFY is always one sector independent of that task-file value.
    logic identify_transfer;
	// These two phases cannot overlap: read-stream validation and IDENTIFY.
    logic [7:0] transfer_index;
    wire [15:0] identify_data;
	// Reset delay and I/O watchdog never run concurrently. Share one
    // timer and its increment/decrement arithmetic between the states.
    logic [24:0] timer_count;
    // P083: the limit counts every 8th clock (4 s). The game takes a disk error as 'loaded' and
    // draws old memory, so a slow card must never end as an error before the board watchdog acts.
    reg [2:0] io_pre = 3'd0;
    always @(posedge clk) io_pre <= io_pre + 1'b1;
    wire [24:0] io_timeout_count = state==S_RESET_WAIT ? 25'd0 : timer_count;
    wire [24:0] timer_next = timer_count + (state==S_RESET_WAIT ? 25'h1ffffff : 25'd1);
	logic        stream_error;

	(* ramstyle = "M10K, no_rw_check" *) logic [15:0] sector_even [0:127];
	(* ramstyle = "M10K, no_rw_check" *) logic [15:0] sector_odd  [0:127];
	logic [6:0] ram_read_pair;
	logic [15:0] ram_q_even;
	logic [15:0] ram_q_odd;
	logic        host_addr_odd;
	logic        sector_even_we;
	logic        sector_odd_we;
	logic  [6:0] sector_even_waddr;
	logic  [6:0] sector_odd_waddr;
	logic [15:0] sector_even_wdata;
	logic [15:0] sector_odd_wdata;

	logic [6:0] fifo_read_pair;
	logic       fifo_refill_odd;
    // Hold the next RAM pair through an even single-word consume. Advance
    // the RAM address only when the front pair retires. The synchronous RAM
    // output is the lookahead; two fixed pair registers suffice.
    logic [31:0] fifo_front, fifo_next;
    wire [15:0] fifo_w0 = fifo_refill_odd ? fifo_front[31:16] : fifo_front[15:0];
    wire [15:0] fifo_w1 = fifo_refill_odd ? fifo_next[15:0] : fifo_front[31:16];

    wire consume_pair = data32_read && status[3] && state == S_READ_DATA;
    wire consume_one  = state == S_READ_DATA && status[3] &&
                       ((task_read && task_addr == 3'd0) ||
                        (dma_read_enable && dma_request));

    // Read-pair pointer is two positions beyond the front pair, modulo 128.
    // Last front pair (127) therefore has read pointer 1.  Odd flag marks
    // the final single halfword. No separate 9-bit down-counter is needed.
    wire fifo_last_pair = fifo_read_pair == 7'd1;
    wire fifo_finish = fifo_last_pair &&
                      (consume_pair || (!consume_pair && consume_one && fifo_refill_odd));
    wire fifo_step = !fifo_finish && (consume_pair || consume_one);
    wire fifo_advance = fifo_step && (consume_pair || fifo_refill_odd);

    always_ff @(posedge clk) begin
        if (reset) begin
            fifo_front <= 0;
            fifo_next <= 0;
        end else if (state == S_PRIME2) begin
            fifo_front <= {ram_q_odd,ram_q_even};
        end else if (state == S_PRIME4) begin
            fifo_next <= {ram_q_odd,ram_q_even};
        end else if (fifo_advance) begin
            fifo_front <= fifo_next;
            fifo_next <= {ram_q_odd,ram_q_even};
        end
    end

    always @* begin
        ram_read_pair = fifo_advance ? fifo_read_pair + 1'b1 : fifo_read_pair;
    end

    // The three writer states are disjoint. Select natural word/address once.
    logic sector_we, sector_bank;
    logic [6:0] sector_waddr;
    logic [15:0] sector_wdata;
    always @* begin
        sector_we=1'b0;
        sector_bank=1'b0;
        sector_waddr=7'd0;
        sector_wdata=16'd0;
        if (!reset && state == S_READ_STREAM && sd_buff_wr) begin
            sector_we=1'b1;
            sector_bank=sd_buff_addr[0];
            sector_waddr=sd_buff_addr[7:1];
            sector_wdata=sd_buff_dout;
        end
        if (state == S_IDENTIFY_BUILD) begin
            sector_we=1'b1;
            sector_bank=transfer_index[0];
            sector_waddr=transfer_index[7:1];
            sector_wdata=identify_data;
        end
        sector_even_we=sector_we&&!sector_bank;
        sector_odd_we =sector_we&&sector_bank;
        sector_even_waddr=sector_waddr;
        sector_odd_waddr=sector_waddr;
        sector_even_wdata=sector_wdata;
        sector_odd_wdata=sector_wdata;
    end

	always_ff @(posedge clk) begin
		if (sector_even_we)
			sector_even[sector_even_waddr] <= sector_even_wdata;
		ram_q_even <= sector_even[ram_read_pair];
	end

	always_ff @(posedge clk) begin
		if (sector_odd_we)
			sector_odd[sector_odd_waddr] <= sector_odd_wdata;
		ram_q_odd <= sector_odd[ram_read_pair];
	end

	always_ff @(posedge clk) begin
		host_addr_odd <= sd_buff_addr[0];
	end

	always @* begin
		sd_buff_din = host_addr_odd ? ram_q_odd : ram_q_even;
	end

	function automatic [31:0] task_lba;
        logic [25:0] chs_lba;
        logic [19:0] track;
        logic [21:0] chs_narrow;
		begin
			if (device_head[6]) begin
				task_lba = {4'b0000, device_head[3:0], cylinder_high,
				            cylinder_low, sector_number};
			end else begin
                track = {cylinder_high,cylinder_low,device_head[3:0]};
                if (PR2_FIXED_PROFILE) begin
                    // track >= 65536 cannot address the canonical 2,112,768 sectors.
                    // Return an invalid sentinel only for already impossible requests;
                    // the sole consumers are range-check and accepted LBA capture.
                    chs_narrow = {track[15:0],6'b0} - {6'b0,track[15:0]};
                    if (track[19:16] != 0 || (track == 0 && sector_number == 0))
                        task_lba = 32'hffffffff;
                    else task_lba = {10'b0,(chs_narrow + {14'b0,sector_number} - 22'd1)};
                end else begin
                    chs_lba = {track,6'b0} - {6'b0,track};
                    task_lba = {6'b0,chs_lba} + {24'h000000, sector_number} - 32'd1;
                end
			end
		end
	endfunction

	function automatic [15:0] identify_word(input logic [8:0] index);
		begin
			identify_word = 16'h0000;
			case (index)
				0:  identify_word = 16'h045a;
				1:  identify_word = 16'd2096;
				3:  identify_word = 16'd16;
				6:  identify_word = 16'd63;
				10,11,12,13,14,15,16,17,18,19: identify_word = 16'h3030;
				22: identify_word = 16'd4;
				23: identify_word = 16'h312e;
				24: identify_word = 16'h3020;
				25,26: identify_word = 16'h2020;
				27: identify_word = 16'h5155;
				28: identify_word = 16'h414e;
				29: identify_word = 16'h5455;
				30: identify_word = 16'h4d20;
				31: identify_word = 16'h4649;
				32: identify_word = 16'h5245;
				33: identify_word = 16'h4241;
				34: identify_word = 16'h4c4c;
				35: identify_word = 16'h2043;
				36: identify_word = 16'h5220;
				37: identify_word = 16'h342e;
				38: identify_word = 16'h3341;
				39: identify_word = 16'h5420;
				40,41,42,43,44,45,46: identify_word = 16'h2020;
				47: identify_word = 16'h8010;
				49: identify_word = 16'h0f03;
				51,52: identify_word = 16'd2;
				53: identify_word = 16'd3;
				54: identify_word = 16'd2096;
				55: identify_word = 16'd16;
				56: identify_word = 16'd63;
				57: identify_word = 16'h3d00;
				58: identify_word = 16'h0020;
				59: identify_word = 16'h0000;
				60: identify_word = 16'h3d00;
				61: identify_word = 16'h0020;
				62: identify_word = 16'h0007;
				63: identify_word = 16'h0407;
				64: identify_word = 16'h0003;
				65,66,68: identify_word = 16'h0078;
				67: identify_word = 16'h014d;
				default: identify_word = 16'h0000;
			endcase
		end
	endfunction
    (* ramstyle="M10K" *) logic [15:0] identify_rom [0:127];
    logic [15:0] identify_q;
    logic identify_hi;
    // ATA task-file writes while BSY or SRST must not replace an active transfer.
    // Otherwise a second READ/IDENTIFY can strand the old sd_rd request.
    wire task_write_allowed = task_write && !status[7] && !device_control[2] &&
                              !(control_write && control_wdata[2]);
    wire identify_begin = task_write_allowed && task_addr==3'd7 && task_wdata[7:0]==8'hec;
    wire [7:0] identify_prefetch = reset || identify_begin ? 8'd0 :
                 state==S_IDENTIFY_BUILD && transfer_index!=8'd255 ? transfer_index+1'b1 : transfer_index;
    initial begin : init_identify_rom
        integer j;
        for(j=0;j<128;j=j+1) identify_rom[j]=identify_word(j);
    end
    always_ff @(posedge clk) begin
        identify_q <= identify_rom[identify_prefetch[6:0]];
        identify_hi <= identify_prefetch[7];
    end
    assign identify_data = transfer_index==8'd59 ?
                 (block_count == 0 ? 16'h0000 : {8'h01,block_count}) :
                 identify_hi ? 16'h0000 : identify_q;


    function automatic [31:0] advanced_task_address;
        logic [7:0] next_sector;
        logic [15:0] next_cyl;
        logic [7:0] next_head;
        logic sector_wrap, advance_cyl, advance_head;
        begin
            sector_wrap = device_head[6] ? (sector_number == 8'hff) : (sector_number == 8'd63);
            next_sector = (!device_head[6] && sector_wrap) ? 8'd1 : sector_number + 1'b1;
            advance_cyl = sector_wrap && (device_head[6] || device_head[3:0] == 4'd15);
            advance_head = sector_wrap && (!device_head[6] || {cylinder_high,cylinder_low} == 16'hffff);
            next_cyl = {cylinder_high,cylinder_low} + {15'd0,advance_cyl};
            next_head = {device_head[7:4],device_head[3:0] + {3'd0,advance_head}};
            advanced_task_address = {next_head,next_cyl,next_sector};
        end
    endfunction

    // synthesis translate_off
    always @(posedge clk) begin
        if (!reset && img_readonly !== 1'b1)
            $fatal(1, "PR2 immutable media contract: img_readonly must be 1");
    end
    // synthesis translate_on
	wire [31:0] image_sectors = img_size[40:9];
	// The HPS contract supplies whole 512-byte sectors and the ATA address
	// path is 32-bit. Reject malformed metadata instead of presenting a
	// seemingly-ready disk whose sector count silently wrapped or truncated.
	wire image_size_valid = (img_size[63:41] == 23'd0) &&
	                        (img_size[8:0] == 9'd0) &&
	                        (image_sectors != 32'd0);
	// Widen before incrementing so an overflowing LBA cannot wrap into range.
	wire next_sector_in_image = ({1'b0, current_lba} + {{LBA_BITS{1'b0}},1'b1}) < {1'b0, image_sectors};

	always @* begin
		task_rdata = 16'h0000;
		if ((status & ST_BSY) != 8'h00 && task_addr != 3'd0) begin
			task_rdata = {8'h00, status};
		end else begin
			case (task_addr)
				3'd0: task_rdata = status[3] ? fifo_w0 : 16'h0000;
				3'd1: task_rdata = {8'h00, error_reg};
				3'd2: task_rdata = {8'h00, sector_count};
				3'd3: task_rdata = {8'h00, sector_number};
				3'd4: task_rdata = {8'h00, cylinder_low};
				3'd5: task_rdata = {8'h00, cylinder_high};
				3'd6: task_rdata = {8'h00, device_head};
				3'd7: task_rdata = {8'h00, status};
			endcase
		end

		control_rdata = control_read ? status : 8'h00;
		data32_rdata  = status[3] ? {fifo_w1, fifo_w0} : 32'h00000000;
		dma_read_data = status[3] ? fifo_w0 : 16'h0000;
		dma_request   = state == S_READ_DATA && status[3];
		irq           = irq_pending && !device_control[1];
	end

	always_ff @(posedge clk) begin
		if (reset) begin
			feature          <= 8'h00;
			error_reg        <= 8'h01;
			sector_count     <= 8'h01;
			sector_number    <= 8'h01;
			cylinder_low     <= 8'h00;
			cylinder_high    <= 8'h00;
			device_head      <= 8'h00;
			status           <= ST_BSY;
			device_control   <= 2'b00;
			block_count      <= 8'h00;
			irq_pending      <= 1'b0;
			timer_count      <= {8'd0,RESET_CYCLES[16:0]};
			current_lba      <= 32'h00000000;
			transfer_index <= 8'd0;
            identify_transfer <= 1'b0;

			stream_error     <= 1'b0;
			fifo_read_pair   <= 7'd0;
			fifo_refill_odd  <= 1'b0;

			sd_rd            <= 1'b0;
			sd_wr            <= 1'b0;
			state            <= S_RESET_WAIT;
		end else begin
			// A status read acknowledges the interrupt visible before this edge.
			// Preserve a new completion raised below on the same edge: the bus
			// read still returned the preceding status (for example, BUSY).
			if (task_read && task_addr == 3'd7)
				irq_pending <= 1'b0;

			case (state)
				S_RESET_WAIT: begin
					status <= ST_BSY;
					if (timer_count != 0) begin
						timer_count <= timer_next;
					end else begin
						status        <= ST_READY;
						error_reg     <= 8'h01;
						sector_count  <= 8'h01;
						sector_number <= 8'h01;
						cylinder_low  <= 8'h00;
						cylinder_high <= 8'h00;
						device_head   <= 8'h00;
						state         <= S_IDLE;
					end
				end

				S_SOFT_RESET: begin
					status <= ST_BSY;
					sd_rd  <= 1'b0;
					sd_wr  <= 1'b0;
				end

				S_READ_WAIT_ACK_LOW: begin
					if (!sd_ack) begin
						sd_rd <= 1'b1;
						state <= S_READ_REQUEST;
					end
				end

				S_READ_REQUEST: begin
					if (sd_ack) begin
						sd_rd <= 1'b0;
						transfer_index <= 8'd0;

						stream_error <= 1'b0;
						state <= S_READ_STREAM;
					end
				end

				S_READ_STREAM: begin
					if (sd_buff_wr) begin
						// hps_io writes the sector buffer in address order. Do not
						// expose a partially filled M10K merely because address 255
						// appeared after a dropped or duplicated host beat.
						if (sd_buff_addr != {1'b0,transfer_index})
							stream_error <= 1'b1;
						if (sd_buff_addr != 9'd255 && transfer_index != 8'd255)
							transfer_index <= transfer_index + 1'b1;

						if (sd_buff_addr == 9'd255) begin
							if (!stream_error && sd_buff_addr == {1'b0,transfer_index}) begin
								fifo_read_pair <= 7'd0;
								fifo_refill_odd <= 1'b0;
								state <= S_PRIME0;
							end else begin
								status <= ST_READY | ST_ERR;
								error_reg <= ERR_ABRT;
								irq_pending <= 1'b1;
								state <= S_IDLE;
							end
						end
					end
				end

				S_PRIME0: state <= S_PRIME1;
				S_PRIME1: state <= S_PRIME2;
				S_PRIME2: begin
					fifo_read_pair <= 7'd1;
					state <= S_PRIME3;
				end
				S_PRIME3: state <= S_PRIME4;
				S_PRIME4: begin
					fifo_read_pair <= 7'd2;
					state <= S_PRIME5;
				end
				S_PRIME5: begin
					fifo_refill_odd <= 1'b0;
					status          <= ST_READY | ST_DRQ;
					irq_pending     <= 1'b1;
					state           <= S_READ_DATA;
				end

				S_READ_DATA: begin
                    if (fifo_finish) begin
							status      <= ST_READY;
							sector_count <= 8'h00;
							if (!identify_transfer && sector_count != 8'd1) begin
								// End this sector's notification before preparing the next.
								// A late status read must not merge two ready events.
								irq_pending <= 1'b0;
								sector_count <= sector_count - 8'd1;
								current_lba  <= current_lba + 1'b1;

								{device_head, cylinder_high, cylinder_low, sector_number} <= advanced_task_address();
								status <= ST_READY | ST_BSY;
								state  <= S_READ_WAIT_ACK_LOW;
								if (!next_sector_in_image) begin
									status      <= ST_READY | ST_ERR;
									error_reg   <= ERR_IDNF;
									irq_pending <= 1'b1;
									state       <= S_IDLE;
								end
							end else begin
								state <= S_IDLE;
							end
                    end else if (consume_pair || consume_one) begin
                        if (fifo_advance)
                            fifo_read_pair <= fifo_read_pair + 1'b1;
                        if (!consume_pair) fifo_refill_odd <= !fifo_refill_odd;
                    end
                end

				S_IDENTIFY_BUILD: begin
					if (transfer_index == 8'd255) begin
						fifo_read_pair <= 7'd0;
						fifo_refill_odd <= 1'b0;
						state <= S_PRIME0;
					end else begin
						transfer_index <= transfer_index + 1'b1;
					end
				end

				// Read-only fixed board: all S_WRITE_* enum values are unreachable.

			default: state <= S_IDLE;
			endcase

			// A missing HPS acknowledgement or buffer stream must become a
			// guest-visible ATA error instead of an unbounded BUSY condition.
			// The board watchdog remains a last-resort reset, while this path
			// lets firmware recover the disk interface and keep video alive.
			if (state == S_READ_WAIT_ACK_LOW || state == S_READ_REQUEST ||
			    state == S_READ_STREAM) begin
				// A valid terminal halfword at the deadline is completion, not a
				// missing buffer stream. Never override its transition into PRIME0.
				if (state == S_READ_STREAM && sd_buff_wr && sd_buff_addr == 9'd255 &&
				    !stream_error && sd_buff_addr == {1'b0,transfer_index})
					timer_count <= 25'd0;
				else if (io_timeout_count < IO_TIMEOUT_CYCLES)
					begin if (&io_pre) timer_count <= timer_next; end
				else begin
					timer_count <= 25'd0;
					sd_rd <= 1'b0;
					sd_wr <= 1'b0;
					status <= ST_READY | ST_ERR;
					error_reg <= ERR_ABRT;
					irq_pending <= 1'b1;
					state <= S_IDLE;
				end
			end else if (state != S_RESET_WAIT) begin
				timer_count <= 25'd0;
			end

			if (control_write) begin
				device_control <= control_wdata;
				if (control_wdata[2]) begin
					status       <= ST_BSY;
					irq_pending  <= 1'b0;
					timer_count <= 25'd0;
					transfer_index <= 8'd0;

					stream_error <= 1'b0;
					sd_rd        <= 1'b0;
					sd_wr        <= 1'b0;
					state        <= S_SOFT_RESET;
				end else if (device_control[2]) begin
					timer_count <= {8'd0,RESET_CYCLES[16:0]};
					state       <= S_RESET_WAIT;
				end
			end

			if (task_write_allowed) begin
				if (status[3] && task_addr != 3'd0) begin
					status      <= ST_READY | ST_ERR;
					error_reg   <= ERR_ABRT;
					irq_pending <= 1'b0;
					// Cancellation takes precedence over a simultaneous final DMA
					// word, which otherwise starts another sector while ABRT is set.
					// A new accepted data command below may own these registers.
					state        <= S_IDLE;
				end

				case (task_addr)
					3'd0: begin end // no write-data phase on immutable media
					3'd1: feature       <= task_wdata[7:0];
					3'd2: sector_count  <= task_wdata[7:0];
					3'd3: sector_number <= task_wdata[7:0];
					3'd4: cylinder_low  <= task_wdata[7:0];
					3'd5: cylinder_high <= task_wdata[7:0];
					3'd6: device_head   <= task_wdata[7:0];
					3'd7: begin
						error_reg    <= 8'h00;
						irq_pending  <= 1'b0;
						case (task_wdata[7:0])
							8'h10,8'h11,8'h12,8'h13,8'h14,8'h15,8'h16,8'h17,
							8'h18,8'h19,8'h1a,8'h1b,8'h1c,8'h1d,8'h1e,8'h1f,
							8'h70,8'h90,8'h91,8'he0,8'he1,8'he2,8'he3,8'he7,
							8'hef: begin
								if (task_wdata[7:0] == 8'hef &&
								    !(feature == 8'h01 || feature == 8'h03 || feature == 8'h55 ||
								      feature == 8'h66 || feature == 8'h81 || feature == 8'haa ||
								      feature == 8'hbb || feature == 8'hcc)) begin
									status    <= ST_READY | ST_ERR;
									error_reg <= ERR_ABRT;
								end else begin
									status    <= ST_READY;
									error_reg <= task_wdata[7:0] == 8'h90 ? 8'h01 : 8'h00;
								end
								irq_pending <= 1'b1;
							end

							8'he5: begin
								sector_count <= 8'hff;
								status       <= ST_READY;
								irq_pending  <= 1'b1;
							end

							8'hc6: begin
								block_count <= sector_count;
								status      <= ST_READY;
								irq_pending <= 1'b1;
							end

							8'h40,8'h41: begin
				if (!image_size_valid || task_lba() >= image_sectors) begin
									status      <= ST_READY | ST_ERR;
									error_reg   <= ERR_IDNF;
								end else begin
									status       <= ST_READY;
									sector_count <= 8'h00;
								end
								irq_pending <= 1'b1;
							end

							8'h20,8'h21,8'hc4,8'hc8: begin
				if (!image_size_valid || task_lba() >= image_sectors) begin
									status      <= ST_READY | ST_ERR;
									error_reg   <= ERR_IDNF;
									irq_pending <= 1'b1;
								end else begin
									current_lba  <= task_lba();

									identify_transfer <= 1'b0;
									status        <= ST_READY | ST_BSY;
									state         <= S_READ_WAIT_ACK_LOW;
								end
							end

							8'h30,8'h31,8'hc5,8'hca: begin
                                // Actual board media_readonly is hardwired 1.
                                // This is the native write-command ABRT branch,
                                // regardless of malformed metadata or task LBA.
                                status      <= ST_READY | ST_ERR;
                                error_reg   <= ERR_ABRT;
                                irq_pending <= 1'b1;
                            end

							8'hec: begin
								// IDENTIFY owns one block, independent of a canceled command.
								identify_transfer <= 1'b1;
								transfer_index <= 8'd0;
								status         <= ST_READY | ST_BSY;
								state          <= S_IDENTIFY_BUILD;
							end

							default: begin
								status      <= ST_READY | ST_ERR;
								error_reg   <= ERR_ABRT;
								irq_pending <= 1'b1;
							end
						endcase
					end
				endcase
			end
		end

	end

    // synthesis translate_off
    always @(posedge clk) if (!reset && PR2_FIXED_PROFILE)
        assert(img_readonly && img_size == 64'd1081737216)
        else $fatal(1,"PR2 fixed ATA profile requires canonical read-only mount");
    // synthesis translate_on
endmodule

// Copyright (c) 2026 BAZSET. Independent Toki sprite frame snapshot.
// MAME toki.cpp: original TAD set uses buffered_spriteram16_device and
// vblank_copy_rising. The exact physical PCB transfer trigger is unproven.
// This source prototype captures 1024 words from CPU sprite RAM into an
// INACTIVE bank, then flips the display bank atomically after all 1024
// acknowledgements. Display reads NEVER see partial frame copies.
// 1 outstanding read request via request/grant plus response handshake.
// Public ROM/controller bus integration and physical DMA still unimplemented.
// 2 x 1024 x 16 bits = 32 Kib buffer plus valid/metadata.
module toki_sprite_vblank_snapshot_T360(
    input  wire        clk_sys,reset,
    input  wire        snapshot_start,
    output wire        copy_request,
    output wire [9:0]  copy_word_index,
    input  wire        copy_accept,
    input  wire        copy_response_valid,
    input  wire [15:0] copy_response_data,
    input  wire [9:0]  display_index,
    output wire [15:0] display_word,
    output reg         display_valid,
    output wire        busy,
    output reg         snapshot_done,
    output reg  [15:0] completed_copies,
    output reg  [15:0] rejected_starts,
    output reg  [15:0] unexpected_responses
);
    localparam [1:0] IDLE=2'd0,ISSUE=2'd1,WAIT=2'd2;
    reg [1:0] state;
    reg [9:0] write_index;
    reg display_bank;
    reg valid_bank;
    // T359 bank implementation genuinely MAPS into Cyclone V
    // dedicated native memory, proven standalone T359 MAP_PASS.
    // T360 isolates exact one-cycle registered read in RAM blocks.
    wire [15:0] bank0_data,bank1_data;
    wire write0=(state==WAIT) && copy_response_valid && display_bank;
    wire write1=(state==WAIT) && copy_response_valid && !display_bank;
    toki_world_oam_ram_bank_T359 bank0_bram (
      .clk_sys(clk_sys),.write_enable(write0),
      .write_index(write_index),.write_data(copy_response_data),
      .read_index(display_index),.read_data(bank0_data)
    );
    toki_world_oam_ram_bank_T359 bank1_bram (
      .clk_sys(clk_sys),.write_enable(write1),
      .write_index(write_index),.write_data(copy_response_data),
      .read_index(display_index),.read_data(bank1_data)
    );
    assign display_word=valid_bank ?
       (display_bank ? bank1_data : bank0_data) : 16'hffff;
    assign copy_request=(state==ISSUE);
    assign copy_word_index=write_index;
    assign busy=(state!=IDLE);
    always @(posedge clk_sys)begin
        if(reset)begin
            state<=IDLE;
            write_index<=10'd0;
            display_bank<=1'b0;
            valid_bank<=1'b0;

            display_valid<=1'b0;
            snapshot_done<=1'b0;
            completed_copies<=16'd0;
            rejected_starts<=16'd0;
            unexpected_responses<=16'd0;
        end else begin
            snapshot_done<=1'b0;
            // Registered display read, one cycle latency.
            display_valid<=valid_bank;

            if(snapshot_start && state!=IDLE)
                rejected_starts<=rejected_starts+16'd1;
            if(copy_response_valid && state!=WAIT)
                unexpected_responses<=unexpected_responses+16'd1;
            case(state)
              IDLE: if(snapshot_start)begin
                  write_index<=10'd0;
                  state<=ISSUE;
              end
              ISSUE: if(copy_accept)state<=WAIT;
              WAIT: if(copy_response_valid)begin
                  // T360 T359 dedicated synchronous M10K does physical write
                  // T360 T359 dedicated synchronous M10K does physical write
                  if(write_index==10'd1023)begin
                      state<=IDLE;
                      display_bank<=!display_bank;
                      valid_bank<=1'b1;
                      snapshot_done<=1'b1;
                      completed_copies<=completed_copies+16'd1;
                  end else begin
                      write_index<=write_index+10'd1;
                      state<=ISSUE;
                  end
              end
              default:state<=IDLE;
            endcase
        end
    end
endmodule

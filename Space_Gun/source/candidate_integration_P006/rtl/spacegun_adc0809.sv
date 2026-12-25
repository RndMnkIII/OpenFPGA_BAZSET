`timescale 1ns/1ps
// Space Gun ADC0809 model.
// MAME configures the ADC at 500 kHz. The device model completes a conversion
// after startup plus 64 ADC clocks; at 96 MHz system clock this is ~132 us.
// IRQ models MAME's EOC flip-flop: asserted at conversion complete and held
// until the CPU reads the ADC result.
module spacegun_adc0809 #(
    parameter integer CONVERSION_CYCLES = 12672
) (
    input  logic       clk,
    input  logic       reset,
    input  logic       cs,
    input  logic       we,
    input  logic       rd,
    input  logic [2:0] channel,
    input  logic [7:0] sample0,
    input  logic [7:0] sample1,
    input  logic [7:0] sample2,
    input  logic [7:0] sample3,
    output logic [7:0] data,
    output logic       busy,
    output logic       eoc,
    output logic       irq
);
    localparam integer CW = (CONVERSION_CYCLES < 2) ? 1 : $clog2(CONVERSION_CYCLES + 1);
    logic [CW-1:0] count;
    logic [2:0] selected;
    logic [7:0] result;
    logic [7:0] selected_sample;

    always_comb begin
        case (selected)
            3'd0: selected_sample = sample0;
            3'd1: selected_sample = sample1;
            3'd2: selected_sample = sample2;
            3'd3: selected_sample = sample3;
            default: selected_sample = 8'h80;
        endcase
        data = result;
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            count    <= '0;
            selected <= 3'd0;
            result   <= 8'h80;
            busy     <= 1'b0;
            eoc      <= 1'b1;
            irq      <= 1'b0;
        end else begin
            // MAME's data_r() clears the EOC flip-flop feeding IRQ5.
            if (cs && rd)
                irq <= 1'b0;

            // MAME address_offset_start_w() pulses START for every write.
            // A new START restarts an in-progress conversion and updates address.
            if (cs && we) begin
                selected <= channel;
                count    <= CONVERSION_CYCLES[CW-1:0];
                busy     <= 1'b1;
                eoc      <= 1'b0;
                irq      <= 1'b0;
            end else if (busy) begin
                if (count <= 1) begin
                    result <= selected_sample;
                    count  <= '0;
                    busy   <= 1'b0;
                    eoc    <= 1'b1;
                    irq    <= 1'b1;
                end else begin
                    count <= count - 1'b1;
                end
            end
        end
    end
endmodule

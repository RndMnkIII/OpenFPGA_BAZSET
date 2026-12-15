// Explicit stable sample ROM read request, one outstanding byte and
// one retained byte/address tag. No original ROM contents. This is
// a minimum service buffer, not a validated larger-cache optimization.
module mug_sample_rom_hold (
    input  logic        clk,rst,
    input  logic [17:0] chip_addr,
    input  logic        chip_adpcm,
    input  logic        chip_capture,
    output logic [7:0]  chip_data,
    output logic        chip_ok,
    output logic        late,
    output logic        req,
    output logic [17:0] req_addr,
    output logic        req_adpcm,
    input  logic        ready,
    input  logic [7:0]  rdata
);
    logic valid;
    logic [17:0] held_addr;
    logic [7:0] held_data;
    logic held_hit,reply_hit;
    assign held_hit = valid && held_addr==chip_addr;
    assign reply_hit = req && ready && req_addr==chip_addr;
    assign chip_ok = held_hit || reply_hit;
    assign chip_data = reply_hit ? rdata : held_hit ? held_data : 8'h00;
    // The OKI donor continues ADPCM decode at its native cadence; rom_ok
    // cannot stall an active ADPCM voice. A late byte is therefore an
    // observed underflow, never silently masked as verified correct.
    assign late = chip_capture && !chip_ok;
    always_ff @(posedge clk) begin
        if(rst) begin
            req <= 1'b0;
            req_addr <= '0;
            req_adpcm <= 1'b0;
            valid <= 1'b0;
            held_addr <= '0;
            held_data <= '0;
        end else if(req) begin
            if(ready) begin
                req <= 1'b0;
                held_addr <= req_addr;
                held_data <= rdata;
                valid <= 1'b1;
            end
        end else if(!held_hit) begin
            req <= 1'b1;
            req_addr <= chip_addr;
            req_adpcm <= chip_adpcm;
        end
    end
endmodule

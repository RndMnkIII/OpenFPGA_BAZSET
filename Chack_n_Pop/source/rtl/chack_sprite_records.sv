// SPDX-License-Identifier: GPL-3.0-or-later
// Isolated Pocket experiment: 48x32-bit sprite records in four byte lanes.
// Inferred M10K ports; explicit forwarding outside RAM read/write processes.
module chack_sprite_records(
 input logic clk_sys,
 input logic cpu_wr,
 input logic [7:0] cpu_byte_addr, // board's sprite offset 0..191
 input logic [7:0] cpu_wdata,
 output logic [7:0] cpu_rdata,
 input logic [5:0] scan_read_index, // scanner lookahead read request
 output logic [31:0] scan_record
);
 wire [5:0] cpu_record_index=cpu_byte_addr[7:2];
 wire [1:0] cpu_lane=cpu_byte_addr[1:0];
 logic [7:0] cpu_lane_q[0:3];
 logic [7:0] scan_lane_q[0:3];
 logic [3:0] forward_mask_q;
 logic [7:0] forward_data_q;
 always @(posedge clk_sys) begin
   forward_mask_q <= cpu_wr && cpu_record_index==scan_read_index
                     ? (4'b0001 << cpu_lane) : 4'b0000;
   forward_data_q <= cpu_wdata;
 end
 genvar n;
 generate
 for(n=0;n<4;n=n+1)begin: byte_lane
   localparam [1:0] LANE_INDEX=n;
   (* ramstyle="M10K" *) logic [7:0] mem[0:47];
   always @(posedge clk_sys) begin
     cpu_lane_q[n] <= mem[cpu_record_index];
     if(cpu_wr && cpu_lane==LANE_INDEX)mem[cpu_record_index]<=cpu_wdata;
   end
   always @(posedge clk_sys)scan_lane_q[n]<=mem[scan_read_index];
   assign scan_record[n*8+:8]=forward_mask_q[n]
                       ? forward_data_q : scan_lane_q[n];
 end
 endgenerate
 assign cpu_rdata=cpu_lane_q[cpu_lane];
endmodule

// SPDX-License-Identifier: GPL-3.0-or-later
// Candidate MiSTer MRA index-0 packed ROM writer: accepts exactly 0x13000
// sequential bytes and checks known game-set stream CRC32 F0A3A2DB.
// Supports stock ioctl_index/ioctl_download/ioctl_wr/ioctl_addr/ioctl_dout.
// Rejects torn, reordered or mutated downloads; ROM never embedded in RBF.
// Read port is registered; any Z80/multi-consumer integration MUST implement
// correct WAIT/cached arbitration; not directly wired to the production top.
module chack_rom0_loader #(
  parameter [31:0] EXPECTED_CRC32 = 32'hf0a3a2db,
  parameter integer TOTAL_BYTES = 77824,
  parameter integer STORE_BYTES = TOTAL_BYTES
)(
  input logic clk_sys,
  input logic reset,
  input logic ioctl_download,
  input logic [7:0] ioctl_index,
  input logic ioctl_wr,
  input logic [24:0] ioctl_addr,
  input logic [7:0] ioctl_dout,
  output logic rom0_ready,
  output logic rom0_reject,
  output logic [16:0] loaded_bytes,
  output logic [31:0] finished_crc32,
  input logic rd_req,
  input logic [16:0] rd_addr,
  output logic [7:0] rd_data,
  output logic rd_valid
);
  localparam [16:0] TOTAL_17=17'(TOTAL_BYTES);
  localparam [16:0] STORE_17=17'(STORE_BYTES);
  // All TOTAL_BYTES are counted and CRC checked; optionally omit duplicated
  // trailing PROM storage. Dummy reads return FF at the original cadence.
  (* ramstyle = "M10K" *) logic [7:0] rom[0:STORE_BYTES-1];
  logic [7:0] store_rd_data;
  logic dropped_rd_q;
  assign rd_data=dropped_rd_q ? 8'hff : store_rd_data;
  logic was_rom0, bad_transfer;
  logic [31:0] rolling_crc;
  wire active=ioctl_download && ioctl_index==8'd0;
  // Dedicated synchronous FPGA RAM ports, never write the ROM array in
  // the CRC/controller procedural block. This permits Quartus M10K inference.
  wire load_address_ok=(ioctl_addr==(was_rom0 ? {8'd0,loaded_bytes}:25'd0)) &&
                        (!was_rom0 || loaded_bytes<TOTAL_17);
  always_ff @(posedge clk_sys) begin
    if(active && ioctl_wr && load_address_ok && ioctl_addr<{8'd0,STORE_17})
      rom[ioctl_addr[16:0]]<=ioctl_dout;
  end
  always_ff @(posedge clk_sys) begin
    if(rd_req && rd_addr<STORE_17)
      store_rd_data<=rom[rd_addr];
    if(rd_req && rd_addr<TOTAL_17)
      dropped_rd_q<=(rd_addr>=STORE_17);
  end
  function automatic [31:0] crc32_step(input logic [31:0] state,input logic [7:0] value);
    logic [31:0] acc;
    acc=state ^ {24'd0,value};
    for(integer k=0;k<8;k++)
       acc = acc[0] ? (acc>>1) ^ 32'hedb88320 : (acc>>1);
    return acc;
  endfunction
  always_ff @(posedge clk_sys) begin
    if (reset) begin
      was_rom0<=0;
      rom0_ready<=0;
      rom0_reject<=0;
      loaded_bytes<=0;
      rolling_crc<=32'hffffffff;
      finished_crc32<=0;
      bad_transfer<=0;
      rd_valid<=0;
    end else begin
      was_rom0<=active;
      rd_valid<=0;
      if(rd_req && rom0_ready && !active && rd_addr<TOTAL_17)
        rd_valid<=1;
      if(active)begin
        if(!was_rom0)begin
          rom0_ready<=0;
          rom0_reject<=0;
          loaded_bytes<=0;
          rolling_crc<=32'hffffffff;
          bad_transfer<=0;
        end
        if(ioctl_wr)begin
          if (ioctl_addr != (was_rom0 ? {8'd0,loaded_bytes} : 25'd0) ||
              (was_rom0 && loaded_bytes>=TOTAL_17)) begin
            bad_transfer<=1;
          end else begin
            loaded_bytes<=was_rom0 ? loaded_bytes+17'd1 : 17'd1;
            rolling_crc<=crc32_step(was_rom0 ? rolling_crc : 32'hffffffff,ioctl_dout);
          end
        end
      end else if(was_rom0)begin
        finished_crc32<=~rolling_crc;
        if(!bad_transfer && loaded_bytes==TOTAL_17 && (~rolling_crc)==EXPECTED_CRC32)
           rom0_ready<=1;
        else rom0_reject<=1;
      end
    end
  end
endmodule
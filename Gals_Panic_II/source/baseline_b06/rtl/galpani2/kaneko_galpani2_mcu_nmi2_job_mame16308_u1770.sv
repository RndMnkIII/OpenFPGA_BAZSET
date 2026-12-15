// SPDX-License-Identifier: BSD-3-Clause
// Partial Gals Panic II MCU (CPU2 NMI2) MAME command 0x0c reply engine.
// MAME galpani2_mcu_nmi2:
//  img = sspace.read_word(descriptor);
//  image_address = imlist[img] (0 for out-of-range >=794);
//  sspace.write_dword(descriptor+2,image_address);
//  sspace.write_word(descriptor, 0xffff); // job complete
// CPU2's 0x101012 command queue parsing / clear / NMI edge detector
// belong to a separate integration layer. Each job has an external
// descriptor address and an extracted image id. Unknown nonzero commands
// write ONLY descriptor FFFF (as MAME process_sub_queue), no fake image offset.
module kaneko_galpani2_mcu_nmi2_job(
    input wire clk,
    input wire reset,
    input wire start,
    input wire special_profile,
    input wire quiz_profile,
    input wire [7:0] command,
    input wire [15:0] descriptor_addr,
    input wire [15:0] image_id,
    // RAM2 16-bit big-endian write port with ack and backpressure.
    output wire ram2_write_req,
    output wire [15:0] ram2_write_addr,
    output wire [15:0] ram2_write_data,
    input wire ram2_ack,
    output wire busy,
    output reg done,
    output reg unsupported_command,
    output reg image_id_out_of_range
);
    localparam [3:0] IDLE=0, LOOKUP_REQ=1, LOOKUP_WAIT=2,
        WRITE_ADDR_HI=3, ACK_GAP_HI=4, WRITE_ADDR_LO=5, ACK_GAP_LO=6,
        WRITE_STATUS=7, DONE=8;
    reg [3:0] state;
    reg [15:0] desc_latched, id_latched;
    reg [31:0] address_latched;
    wire lookup_ready,lookup_ok;
    wire [31:0] lookup_addr;

    kaneko_galpani2_mcu_image_lookup u_imlist(
        .clk(clk),.request(state==LOOKUP_REQ),.special_profile(special_profile),.quiz_profile(quiz_profile),
        .image_index(id_latched),
        .response_valid(lookup_ready),
        .index_in_range(lookup_ok),
        .image_rom_addr(lookup_addr));

    assign busy=(state!=IDLE && state!=DONE);
    assign ram2_write_req=(state==WRITE_ADDR_HI) ||
                          (state==WRITE_ADDR_LO) ||
                          (state==WRITE_STATUS);
    assign ram2_write_addr=state==WRITE_ADDR_HI ? desc_latched+16'd2 :
                           state==WRITE_ADDR_LO ? desc_latched+16'd4 : desc_latched;
    assign ram2_write_data=state==WRITE_ADDR_HI ? address_latched[31:16] :
                           state==WRITE_ADDR_LO ? address_latched[15:0] : 16'hffff;

    always @(posedge clk) begin
      if (reset) begin
        state<=IDLE;
        done<=0;
        unsupported_command<=0;
        image_id_out_of_range<=0;
        desc_latched<=0;
        id_latched<=0;
        address_latched<=0;
      end else begin
        done<=0;
        case (state)
           IDLE: if(start) begin
              desc_latched<=descriptor_addr;
              id_latched<=image_id;
              unsupported_command<=(command!=8'h0c);
              image_id_out_of_range<=0;
              state<=command==8'h0c ? LOOKUP_REQ : WRITE_STATUS;
           end
           LOOKUP_REQ: state<=LOOKUP_WAIT;
           LOOKUP_WAIT: if(lookup_ready) begin
              address_latched<=lookup_addr;
              image_id_out_of_range<=!lookup_ok;
              state<=WRITE_ADDR_HI;
           end
           WRITE_ADDR_HI: if(ram2_ack) state<=ACK_GAP_HI;
           ACK_GAP_HI: if(!ram2_ack) state<=WRITE_ADDR_LO;
           WRITE_ADDR_LO: if(ram2_ack) state<=ACK_GAP_LO;
           ACK_GAP_LO: if(!ram2_ack) state<=WRITE_STATUS;
           WRITE_STATUS: if(ram2_ack) state<=DONE;
           DONE: begin done<=1;state<=IDLE;end
           default:state<=IDLE;
        endcase
      end
    end
endmodule

module gp2_m1984_se_capture_epoch(
 input wire clk,reset,active,special,quiz,pending,new_picture,
 input wire lookup_start,lookup_done,lookup_valid,input wire[7:0]command,
 input wire[15:0]image_id,descriptor,
 output wire capture_allowed,output reg[23:0] expected_param=0
);
 localparam[169:0] ELIGIBLE=170'h3ffffffffffffff807fffff7fffffffffffffffff80;
 localparam[234:0] QUIZ_ELIGIBLE=235'h7ffffffffffffff00fffffeffffffffffffffffffffffffffffffffffff;
 wire strict_profile=special||quiz;
 wire eligible_lookup=(special&&!quiz&&image_id<16'd170&&ELIGIBLE[image_id[7:0]])||(quiz&&!special&&image_id<16'd235&&QUIZ_ELIGIBLE[image_id[7:0]]);
 reg armed=0;
 reg current_lookup=0;
 // A new picture revokes ownership of any previously launched lookup.
 // A launch on the new-picture edge belongs to the new epoch.
 always @(posedge clk)begin
  if(reset||!active||!pending||!strict_profile)current_lookup<=0;
  else if(new_picture)current_lookup<=lookup_start;
  else if(lookup_start)current_lookup<=1;
  else if(lookup_done)current_lookup<=0;
 end
 always @(posedge clk)begin
  if(reset||!active||!pending||new_picture)begin armed<=0;expected_param<=0;end
  else if(strict_profile&&!armed&&current_lookup&&lookup_done&&lookup_valid&&command==8'h0c&&eligible_lookup)begin
   armed<=1;expected_param<={8'h10,descriptor}+(quiz?24'd2:24'd0);
  end
 end
 assign capture_allowed=!strict_profile||(armed&&pending&&!new_picture&&active&&!reset);
endmodule

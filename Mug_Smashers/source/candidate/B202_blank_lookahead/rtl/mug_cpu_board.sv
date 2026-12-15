// B01 hardware subsystem: real 68000 adapter plus tested main-board fabric.
// External ROM/work-memory service and display scan readers remain explicit.
module mug_cpu_board #(parameter BANKED_SPRITES=0,parameter integer SYS_HZ=60000000)(
 input logic clk,rst,vblank,
 input logic [7:0] p1,p2,sw1_n,sw2_n,
 input logic [1:0] coin,
 output logic ext_req,ext_write,ext_is_rom,
 output logic [23:0] ext_addr,
 output logic [1:0] ext_we,
 output logic [15:0] ext_wdata,
 input logic ext_ready,
 input logic [15:0] ext_rdata,
 output logic cmd_commit,
 output logic [7:0] cmd_data,
 input logic scan0_en,scan1_en,sprite_en,pal_en,
 input logic [10:0] scan0_addr,scan1_addr,
 input logic [12:0] sprite_addr,
 input logic [9:0] pal_addr,
 output logic [15:0] scan0_data,scan1_data,sprite_data,pal_data,
 output logic [8:0] layer0_x,layer0_y,layer1_x,layer1_y,
 input logic sprite_record_en,
 input logic [9:0] sprite_record_addr,
 output logic [127:0] sprite_record_data,
 output wire diag_ext_commit,output wire [15:0] diag_ext_consumer,
 output wire [815:0] diag_native_page
);
 logic [15:0] rdata,wdata;
 logic [23:0] addr;
 logic as_n,uds_n,lds_n,rw,iack,dtack_n;
 logic [2:0] ipl_n,iack_level;
 wire diag_phi1,diag_phi2,diag_halted,diag_cpu_reset,diag_req,diag_commit;
 wire [2:0] diag_fc;wire [15:0] diag_endpoint_data;
 mug_fx68k_adapter #(.SYS_HZ(SYS_HZ)) cpu(.clk,.rst,.rdata,.fabric_dtack_n(dtack_n),.ipl_n,.addr,.wdata,.as_n,.uds_n,.lds_n,.rw,.iack,.iack_level,.diag_phi1,.diag_phi2,.diag_halted,.diag_cpu_reset,.diag_fc);
 mug_board_fabric #(.BANKED_SPRITES(BANKED_SPRITES)) board(.clk,.rst,.as_n,.uds_n,.lds_n,.rw,.iack,.vblank,.iack_level,.addr,.wdata,.rdata,.dtack_n,.ipl_n,
 .p1,.p2,.sw1_n,.sw2_n,.coin,.ext_req,.ext_write,.ext_is_rom,.ext_addr,.ext_we,.ext_wdata,.ext_ready,.ext_rdata,
 .cmd_commit,.cmd_data,.scan0_en,.scan1_en,.sprite_en,.pal_en,.scan0_addr,.scan1_addr,.sprite_addr,.pal_addr,
 .scan0_data,.scan1_data,.sprite_data,.pal_data,.layer0_x,.layer0_y,.layer1_x,.layer1_y,.sprite_record_en,.sprite_record_addr,.sprite_record_data,.diag_ext_commit,.diag_ext_consumer,.diag_req,.diag_commit,.diag_endpoint_data);
 diag_native_cpu_page native_diag(.clk,.rst,.phi1(diag_phi1),.phi2(diag_phi2),.halted(diag_halted),.cpu_reset_out(diag_cpu_reset),
 .req(diag_req),.commit(diag_commit),.ext_req,.as_n,.uds_n,.lds_n,.rw,.iack,.dtack_n,.ipl_n,.fc(diag_fc),
 .addr,.wdata,.accepted_rdata(diag_endpoint_data),.page_rows(diag_native_page));
endmodule

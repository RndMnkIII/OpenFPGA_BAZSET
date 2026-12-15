// Main-board hardware interconnect. CPU master and external ROM/work RAM
// controller connect at ports; video RAM read ports are available to scanner.
// Not a complete MiSTer top; physical timing and unimplemented devices remain open.
module mug_board_fabric #(parameter BANKED_SPRITES=0)(
 input logic clk,rst,as_n,uds_n,lds_n,rw,iack,vblank,
 input logic [2:0] iack_level,
 input logic [23:0] addr,
 input logic [15:0] wdata,
 output logic [15:0] rdata,
 output logic dtack_n,
 output logic [2:0] ipl_n,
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
 output wire diag_req,diag_commit,output wire [15:0] diag_endpoint_data
);
 logic rom_cs,vid_cs,pal_cs,ctrl_cs,input_cs,work_cs,spr_cs,mapped,cmd_wr;
 logic [1:0] tile_cs,we,reg_idx;
 logic req,commit,cycle,local_cs,local_issued,endpoint_ready,irq_pending;
 logic [15:0] d0,d1,dp,ds,dip,endpoint_data;
 mug_main_bus dec(addr,as_n,uds_n,lds_n,rw,iack,rom_cs,tile_cs,vid_cs,pal_cs,ctrl_cs,input_cs,work_cs,spr_cs,mapped,we,reg_idx,cmd_wr);
 assign cycle = !as_n && ((!uds_n || !lds_n) || iack);
 assign local_cs = (|tile_cs) || pal_cs || spr_cs;
 assign ext_req = req && (rom_cs || work_cs);
 assign ext_write = !rw && work_cs;
 assign ext_is_rom = rom_cs;
 assign ext_addr=addr;
 assign ext_we=we;
 assign ext_wdata=wdata;
 assign cmd_commit=commit && cmd_wr;
 assign diag_ext_commit=commit&&ext_req;
 assign diag_ext_consumer=rdata;
 assign diag_req=req; assign diag_commit=commit; assign diag_endpoint_data=endpoint_data;
 assign cmd_data=wdata[7:0];
 // Local synchronous reads issue once, then retire with returned data.
 always_ff @(posedge clk) begin
   if(rst || !cycle || commit) local_issued<=0;
   else if(req && local_cs) local_issued<=1;
 end
 wire local_read = req && local_cs && rw && !local_issued;
 wire local_write = commit && !rw;
 mug_local_ram #(.ADDR_WIDTH(11)) tile0(clk,(local_read||local_write)&&tile_cs[0],addr[11:1],local_write?we:2'b0,wdata,d0,scan0_en,scan0_addr,scan0_data);
 mug_local_ram #(.ADDR_WIDTH(11)) tile1(clk,(local_read||local_write)&&tile_cs[1],addr[11:1],local_write?we:2'b0,wdata,d1,scan1_en,scan1_addr,scan1_data);
 mug_local_ram #(.ADDR_WIDTH(10)) pal(clk,(local_read||local_write)&&pal_cs,addr[10:1],local_write?we:2'b0,wdata,dp,pal_en,pal_addr,pal_data);
 // Optional wide record port and legacy diagnostic word scan share the same capacity.
 // Caller must not request both scan modes in the same cycle; wide has priority.
 generate if (BANKED_SPRITES) begin: banked_sprite
   logic [2:0] read_word;
   always_ff @(posedge clk) if(sprite_en && !sprite_record_en) read_word<=sprite_addr[2:0];
   mug_sprite_record_ram sprites(.clk,.cpu_en((local_read||local_write)&&spr_cs),
    .cpu_addr(addr[13:1]),.cpu_we(local_write?we:2'b0),.cpu_wdata(wdata),.cpu_rdata(ds),
    .scan_en(sprite_record_en||sprite_en),
    .scan_record(sprite_record_en?sprite_record_addr:sprite_addr[12:3]),.scan_rdata(sprite_record_data));
   assign sprite_data=sprite_record_data[read_word*16+:16];
 end else begin: legacy_sprite
   mug_local_ram #(.ADDR_WIDTH(13)) sprites(clk,(local_read||local_write)&&spr_cs,addr[13:1],local_write?we:2'b0,wdata,ds,sprite_en,sprite_addr,sprite_data);
   assign sprite_record_data='0;
 end endgenerate
 mug_input_ports controls(reg_idx,p1,p2,coin,sw1_n,sw2_n,dip);
 mug_video_regs scroll(clk,rst,commit&&vid_cs,reg_idx,wdata,layer0_x,layer0_y,layer1_x,layer1_y);
 mug_irq_hold irq(clk,rst,vblank,commit&&iack,iack_level,irq_pending,ipl_n);
 always_comb begin
   endpoint_ready=1; endpoint_data=16'hffff;
   if(rom_cs || work_cs) begin endpoint_ready=ext_ready; endpoint_data=ext_rdata; end
   else if(local_cs) begin
     endpoint_ready=!rw || local_issued;
     if(tile_cs[0]) endpoint_data=d0;
     else if(tile_cs[1]) endpoint_data=d1;
     else if(pal_cs) endpoint_data=dp;
     else if(spr_cs) endpoint_data=ds;
   end else if(input_cs) endpoint_data=dip;
 end
 // Unmapped accesses presently return FFFF; actual open bus behavior unverified.
 baz_bus_accept accept(clk,rst,cycle,rw,endpoint_data,endpoint_ready,req,commit,dtack_n,rdata);
endmodule

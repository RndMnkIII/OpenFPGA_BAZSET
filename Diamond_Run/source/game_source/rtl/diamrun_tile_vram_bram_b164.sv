// B177 SELECTED Diamond Run native VRAM, actual QIP module.
// Four independent 1024x8 banks with one display read and one CPU/read-write
// port per M10K. Old B164 grouped CPU read case over all four banks; Quartus
// 17 MAP explicitly reported all four memories UNINFERRED due asynchronous
// read logic. Put each registered read in the same always as its own write.
// 1024-clock clear remains and original 6809 is reset while clear_busy=1.
module diamrun_tile_vram_bram_b164 (
 input wire clk, reset,
 input wire fg_write_accepted,bg_write_accepted,
 input wire scrollx_write_accepted,scrolly_write_accepted,
 input wire [15:0] cpu_addr,
 input wire [7:0] cpu_write_data,
 output wire [7:0] cpu_read_data,
 input wire [7:0] screen_x,screen_y,
 output reg [7:0] fg_code,fg_attr,bg_code,bg_attr,
 output wire [9:0] fg_slot,bg_slot,
 output wire [2:0] fg_x,fg_y,
 output wire [3:0] bg_x,bg_y,
 output wire [15:0] scrollx,scrolly,
 output reg clear_busy,
 output reg [31:0] fg_writes,bg_writes,scrollx_writes,scrolly_writes
);
(* ramstyle="M10K" *) reg [7:0] fgc [0:1023];
(* ramstyle="M10K" *) reg [7:0] fga [0:1023];
(* ramstyle="M10K" *) reg [7:0] bgc [0:1023];
(* ramstyle="M10K" *) reg [7:0] bga [0:1023];
reg [7:0] cpu_fgc, cpu_fga, cpu_bgc, cpu_bga;
reg [1:0] cpu_bank_sel;
reg [9:0] clear_index;
reg [7:0] xs_low,xs_high,ys_low,ys_high;
wire [10:0] fg_code_offset,fg_attr_offset,bg_code_offset,bg_attr_offset;
assign scrollx={xs_high,xs_low};
assign scrolly={ys_high,ys_low};
diamrun_video_tile_addresses scan(
 .screen_x(screen_x),.screen_y(screen_y),
 .scroll_x(scrollx),.scroll_y(scrolly),
 .fg_tile_slot(fg_slot),.bg_tile_slot(bg_slot),
 .fg_code_offset(fg_code_offset),.fg_attr_offset(fg_attr_offset),
 .bg_code_offset(bg_code_offset),.bg_attr_offset(bg_attr_offset),
 .fg_pixel_x(fg_x),.fg_pixel_y(fg_y),
 .bg_pixel_x(bg_x),.bg_pixel_y(bg_y),
 .bg_world_x(),.bg_world_y()
);
// B177 each CPU M10K port uses the same address for the read and write.
// During reset clear, CPU remains in reset and the port walks all 1024
// locations; otherwise it accesses the original game's 6809 word address.
wire [9:0] cpu_port_addr=clear_busy ? clear_index : cpu_addr[9:0];
wire clear_write=!reset && clear_busy;
wire fg_code_write=!reset && !clear_busy && fg_write_accepted && !cpu_addr[10];
wire fg_attr_write=!reset && !clear_busy && fg_write_accepted && cpu_addr[10];
wire bg_code_write=!reset && !clear_busy && bg_write_accepted && !cpu_addr[10];
wire bg_attr_write=!reset && !clear_busy && bg_write_accepted && cpu_addr[10];
always @(posedge clk) begin
 fg_code<=fgc[fg_slot];
 cpu_fgc<=fgc[cpu_port_addr];
 if(clear_write || fg_code_write)
   fgc[cpu_port_addr]<=clear_write?8'h00:cpu_write_data;
end
always @(posedge clk) begin
 fg_attr<=fga[fg_slot];
 cpu_fga<=fga[cpu_port_addr];
 if(clear_write || fg_attr_write)
   fga[cpu_port_addr]<=clear_write?8'h00:cpu_write_data;
end
always @(posedge clk) begin
 bg_code<=bgc[bg_slot];
 cpu_bgc<=bgc[cpu_port_addr];
 if(clear_write || bg_code_write)
   bgc[cpu_port_addr]<=clear_write?8'h00:cpu_write_data;
end
always @(posedge clk) begin
 bg_attr<=bga[bg_slot];
 cpu_bga<=bga[cpu_port_addr];
 if(clear_write || bg_attr_write)
   bga[cpu_port_addr]<=clear_write?8'h00:cpu_write_data;
end
assign cpu_read_data=clear_busy ? 8'h00 :
  cpu_bank_sel==2'b00 ? cpu_fgc :
  cpu_bank_sel==2'b01 ? cpu_fga :
  cpu_bank_sel==2'b10 ? cpu_bgc : cpu_bga;
always @(posedge clk) begin
 if(reset) begin
    clear_index<=0;clear_busy<=1;
    xs_low<=0;xs_high<=0;ys_low<=0;ys_high<=0;
    fg_writes<=0;bg_writes<=0;
    scrollx_writes<=0;scrolly_writes<=0;
    cpu_bank_sel<=0;
 end else begin
    cpu_bank_sel<=cpu_addr[11:10];
    if(clear_busy) begin
       if(clear_index==10'd1023)clear_busy<=0;
       else clear_index<=clear_index+1'd1;
    end else begin
       if(fg_write_accepted)fg_writes<=fg_writes+1'd1;
       if(bg_write_accepted)bg_writes<=bg_writes+1'd1;
       if(scrollx_write_accepted)begin
          if(cpu_addr[0])xs_high<=cpu_write_data;
          else xs_low<=cpu_write_data;
          scrollx_writes<=scrollx_writes+1'd1;
       end
       if(scrolly_write_accepted)begin
          if(cpu_addr[0])ys_high<=cpu_write_data;
          else ys_low<=cpu_write_data;
          scrolly_writes<=scrolly_writes+1'd1;
       end
    end
 end
end
endmodule

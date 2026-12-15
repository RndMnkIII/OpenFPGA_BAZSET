// Generic two-layer tile video subsystem: local tilemaps and palette are
// external synchronous scan ports; graphics storage is external ROM.
// Original RTL; no game ROM/artwork/data. Sprites merge into the same two ping-pong buffers.
module mug_full_video #(
    parameter bit PAIRED_ROWS=1'b0,
    parameter integer SPRITE_RECORDS=1024,
    parameter bit PROFILE=1'b0
)(
    input logic clk,rst,
    // prepare_frame must be sufficiently before FIRST_LINE. line_begin
    // precedes first visible pixel; x is visible-pixel-relative 0..319.
    input logic prepare_frame,line_begin,
    input logic [8:0] raster_y,
    input logic pixel_ce,pixel_active,pixel_hsync,pixel_vsync,
    input logic [8:0] pixel_x,
    input logic [8:0] layer0_x,layer0_y,layer1_x,layer1_y,
    output logic scan0_en,scan1_en,
    output logic [10:0] scan0_addr,scan1_addr,
    input logic [15:0] scan0_rdata,scan1_rdata,

    output logic bg_rom_req,
    output logic [20:0] bg_rom_addr,
    input logic bg_rom_ack,
    input logic [15:0] bg_rom_data,

    output logic pal_scan_en,
    output logic [9:0] pal_scan_addr,
    input logic [15:0] pal_scan_rdata,

    output logic desc_req,
    output logic [9:0] desc_record,
    input logic [127:0] desc_rdata,
    output logic sprite_rom_req,
    output logic [21:0] sprite_rom_addr,
    input logic sprite_rom_ack,
    input logic [15:0] sprite_rom_data,
    output logic [31:0] sprite_cycles,sprite_records,sprite_candidates,sprite_rom_words,sprite_writes,
    
    // Final merged pen index, synchronous to common raster token.
    output logic compose_valid,compose_active,compose_bg_valid,
    output logic [8:0] compose_x,compose_y,
    output logic [9:0] compose_bg_palette,
    output logic video_valid,video_active,video_hsync,video_vsync,
    output logic [23:0] video_rgb,
    output logic display_valid,
    output logic underflow,
    output logic [31:0] underflow_count,
    output logic protocol_error,
    output logic invalid_index
);
    logic line_start_i,line_busy,line_done_i,line_bank,done_bank;
    logic [8:0] line_y,done_y;
    logic line_aborted,coord_error,sched_error;
    logic tile_start,tile_busy,tile_done,tile_bank;
    logic [8:0] tile_y;
    logic sprite_start,sprite_cancel,sprite_ready,sprite_busy,sprite_done,sprite_aborted,sprite_bank;
    logic [8:0] sprite_y;
    logic job_bank;
    logic [8:0] job_y;
    logic ov_valid,ov_ready,ov_bank;
    logic clear_active,clear_bank;
    logic [8:0] clear_x;
    logic [9:0] sprite_linebuf[0:639];
    logic [9:0] sprite_palette;
    logic [8:0] ov_x;
    logic [9:0] ov_palette;
    assign protocol_error=sched_error||coord_error;
    logic read_en,read_bank,read_valid;
    logic [8:0] read_x;
    logic [9:0] bg_palette;
    logic gfx_req,gfx_ready,gfx_rsp_valid;
    logic [13:0] gfx_code;
    logic [3:0] gfx_row;
    logic [63:0] gfx_pixels;
    logic comp_hsync,comp_vsync;
    logic [9:0] final_palette;
    logic colour_active,palette_active_unused;
    logic de_delay,de_valid_delay;

    mug_line_scheduler_abort scheduler(
        .clk(clk),.rst(rst),.prepare_frame(prepare_frame),
        .line_begin(line_begin),.active_y(raster_y),
        .render_start(line_start_i),.render_y(line_y),.render_bank(line_bank),
        .render_busy(line_busy),.render_done(line_done_i),.render_aborted(line_aborted),
        .completed_y(done_y),.completed_bank(done_bank),
        .pixel_request(pixel_ce&&pixel_active),.pixel_x(pixel_x),
        .render_read_en(read_en),.render_read_bank(read_bank),.render_read_x(read_x),
        .display_valid(display_valid),.underflow(underflow),
        .underflow_count(underflow_count),.protocol_error(sched_error)
    );

    mug_render_coordinator coordinator(
        .clk(clk),.rst(rst),.prepare_frame(prepare_frame),.line_begin(line_begin),.raster_y(raster_y),
        .start(line_start_i),.start_y(line_y),.start_bank(line_bank),
        .busy(line_busy),.done(line_done_i),.aborted(line_aborted),.done_y(done_y),.done_bank(done_bank),
        .tile_start(tile_start),.tile_done(tile_done),.tile_done_y(tile_y),.tile_done_bank(tile_bank),
        .sprite_start(sprite_start),.sprite_cancel(sprite_cancel),.sprite_ready(sprite_ready),
        .sprite_done(sprite_done),.sprite_aborted(sprite_aborted),.sprite_done_y(sprite_y),.sprite_done_bank(sprite_bank),
        .job_y(job_y),.job_bank(job_bank),.protocol_error(coord_error)
    );
    // Independent sprite plane. Clear the next write bank while tile
    // rendering begins; sprite fetch/paint then overlaps the tile painter.
    // The scheduler still owns both paired line banks and only publishes
    // after both independent stages complete.
    always_ff @(posedge clk)begin
      if(rst)begin clear_active<=0;clear_bank<=0;clear_x<=0;end
      else if(tile_start)begin clear_active<=1;clear_bank<=line_bank;clear_x<=0;end
      else if(clear_active)begin
        if(clear_x==319)begin clear_active<=0;clear_x<=0;end
        else clear_x<=clear_x+1'b1;
      end
    end
    assign ov_ready=!rst&&!clear_active&&ov_bank==job_bank;
    wire [9:0] sprite_clear_idx=(clear_bank?10'd320:10'd0)+clear_x;
    wire [9:0] sprite_write_idx=(ov_bank?10'd320:10'd0)+ov_x;
    wire [9:0] sprite_read_idx=(read_bank?10'd320:10'd0)+read_x;
    always_ff @(posedge clk)begin
      if(!rst)begin
        if(clear_active)sprite_linebuf[sprite_clear_idx]<=10'd0;
        else if(ov_valid&&ov_ready&&ov_x<320) sprite_linebuf[sprite_write_idx]<=ov_palette;
        if(read_en)sprite_palette<=sprite_linebuf[sprite_read_idx];
      end
    end
    mug_sprite_line #(.RECORDS(SPRITE_RECORDS),.PROFILE(PROFILE)) sprites(
        .clk(clk),.reset(rst),.line_start(sprite_start),.line_cancel(sprite_cancel),.line_y(job_y),.line_bank(job_bank),
        .line_ready(sprite_ready),.busy(sprite_busy),.line_done(sprite_done),.line_aborted(sprite_aborted),
        .done_y(sprite_y),.done_bank(sprite_bank),
        .desc_req(desc_req),.desc_record(desc_record),.desc_rdata(desc_rdata),
        .rom_req(sprite_rom_req),.rom_addr(sprite_rom_addr),.rom_ack(sprite_rom_ack),.rom_rdata(sprite_rom_data),
        .write_valid(ov_valid),.write_ready(ov_ready),.write_x(ov_x),.write_palette(ov_palette),
        .write_index(),.write_bank(ov_bank),.profile_cycles(sprite_cycles),.profile_records(sprite_records),
        .profile_candidates(sprite_candidates),.profile_candidate_stalls(),.profile_rom_words(sprite_rom_words),
        .profile_writes(sprite_writes),.profile_write_stalls()
    );
    mug_tile_line_shared #(.ENABLE_OVERLAY_WRITE(1'b0)) tile_line(
        .clk(clk),.rst(rst),.line_start(tile_start),.line_y(line_y),
        .write_bank(line_bank),.layer0_x(layer0_x),.layer0_y(layer0_y),
        .layer1_x(layer1_x),.layer1_y(layer1_y),.busy(tile_busy),
        .line_done(tile_done),.done_bank(tile_bank),.done_y(tile_y),
        .scan0_en(scan0_en),.scan1_en(scan1_en),.scan0_addr(scan0_addr),
        .scan1_addr(scan1_addr),.scan0_rdata(scan0_rdata),.scan1_rdata(scan1_rdata),
        .gfx_req(gfx_req),.gfx_ready(gfx_ready),.gfx_code(gfx_code),.gfx_row(gfx_row),
        .gfx_rsp_valid(gfx_rsp_valid),.gfx_pixels(gfx_pixels),
        .read_en(read_en),.read_bank(read_bank),.read_x(read_x),
        .read_valid(read_valid),.read_palette(bg_palette),
        .overlay_wr_en(1'b0),.overlay_wr_bank(ov_bank),.overlay_wr_x(ov_x),
        .overlay_wr_palette(ov_palette),.overlay_wr_ready()
    );

    wire d_gfx_req,d_gfx_ready,d_gfx_rsp;
    wire [17:0] d_gfx_tag;
    wire [63:0] d_gfx_data;
    b28_immutable_row_cache4 #(.TAG_W(18)) row_cache(
        .clk(clk),.rst(rst),.flush(1'b0),
        .u_req_valid(gfx_req),.u_req_tag({gfx_code,gfx_row}),.u_req_ready(gfx_ready),
        .u_rsp_valid(gfx_rsp_valid),.u_rsp_data(gfx_pixels),.u_rsp_ready(1'b1),
        .d_req_valid(d_gfx_req),.d_req_tag(d_gfx_tag),.d_req_ready(d_gfx_ready),
        .d_rsp_valid(d_gfx_rsp),.d_rsp_data(d_gfx_data),.d_rsp_ready());
    mug_bg_fetch #(.PAIRED_ROWS(PAIRED_ROWS)) fetcher(
        .clk(clk),.rst(rst),.gfx_req(d_gfx_req),.gfx_ready(d_gfx_ready),
        .gfx_code(d_gfx_tag[17:4]),.gfx_row(d_gfx_tag[3:0]),.gfx_rsp_valid(d_gfx_rsp),
        .gfx_pixels(d_gfx_data),.rom_req(bg_rom_req),.rom_addr(bg_rom_addr),
        .rom_ack(bg_rom_ack),.rom_rdata(bg_rom_data)
    );

    // BG line buffer is synchronous. Latch raster flags at the same edge
    // to align them with the registered pen index. Preserve the original
    // raster's active/DE signal independently of whether a line is available.
    // A missed line is black, not a shorter active raster.
    always_ff @(posedge clk) begin
        if(rst) begin
            compose_valid<=0; compose_active<=0; compose_x<=0; compose_y<=0;
            comp_hsync<=0; comp_vsync<=0;
            de_delay<=0; de_valid_delay<=0; video_active<=0;
        end else begin
            compose_valid<=pixel_ce;
            if(pixel_ce)begin
                compose_active<=pixel_active;
                compose_x<=pixel_x; compose_y<=raster_y;
                comp_hsync<=pixel_hsync; comp_vsync<=pixel_vsync;
            end
            de_valid_delay<=compose_valid;
            de_delay<=compose_active;
            if(de_valid_delay)
                video_active<=de_delay;
        end
    end

    always_comb begin
        compose_bg_valid=read_valid;
        final_palette=(sprite_palette[3:0]!=0)?sprite_palette:bg_palette;
        compose_bg_palette=final_palette;
        // On underflow suppress memory lookup and RGB (but not raster DE).
        colour_active=compose_active&&compose_bg_valid;
    end

    mug_palette_pipeline palette(
        .clk(clk),.rst(rst),.in_valid(compose_valid),.in_active(colour_active),
        .in_hsync(comp_hsync),.in_vsync(comp_vsync),.in_index(final_palette),
        .pal_scan_en(pal_scan_en),.pal_scan_addr(pal_scan_addr),
        .pal_scan_rdata(pal_scan_rdata),.out_valid(video_valid),
        .out_active(palette_active_unused),.out_hsync(video_hsync),
        .out_vsync(video_vsync),.out_rgb(video_rgb),.invalid_index(invalid_index)
    );
endmodule

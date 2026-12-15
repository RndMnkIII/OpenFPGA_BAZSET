// One job owns a write bank until both tile and sprite stages finish.
// Cancellation drains accepted fetches; aborted banks never publish.
module mug_render_coordinator(
    input logic clk,rst,prepare_frame,line_begin,
    input logic [8:0] raster_y,
    input logic start,
    input logic [8:0] start_y,
    input logic start_bank,
    output logic busy,done,aborted,
    output logic [8:0] done_y,
    output logic done_bank,
    output logic tile_start,
    input logic tile_done,
    input logic [8:0] tile_done_y,
    input logic tile_done_bank,
    output logic sprite_start,sprite_cancel,
    input logic sprite_ready,sprite_done,sprite_aborted,
    input logic [8:0] sprite_done_y,
    input logic sprite_done_bank,
    output logic [8:0] job_y,
    output logic job_bank,
    output logic protocol_error
);
    // Start descriptor scan while the tile renderer owns the line bank.
    // The sprite painter must be explicitly gated until the tile pass ends.
    logic active,cancelled,tile_seen,sprite_seen,sprite_started,failed;
    logic deadline,tile_mismatch,sprite_mismatch,finished_tile,finished_sprite;
    always_comb begin
        busy=active;
        deadline=prepare_frame||(line_begin&&raster_y==job_y);
        tile_mismatch=tile_done&&(tile_done_y!=job_y||tile_done_bank!=job_bank);
        sprite_mismatch=sprite_done&&(sprite_done_y!=job_y||sprite_done_bank!=job_bank);
        tile_start=!active&&start&&!rst;
        sprite_start=active&&!sprite_started&&!cancelled&&!deadline&&sprite_ready&&!rst;
        sprite_cancel=active&&sprite_started&&!sprite_seen&&!sprite_done&&(cancelled||deadline||failed);
        finished_tile=tile_seen||tile_done;
        finished_sprite=sprite_seen||sprite_done||(!sprite_started&&(cancelled||deadline||failed));
        done=active&&finished_tile&&finished_sprite;
        aborted=done&&(cancelled||failed||tile_mismatch||sprite_mismatch||
                       (sprite_done&&sprite_aborted)||prepare_frame||
                       (deadline&&!(finished_tile&&sprite_started&&(sprite_seen||sprite_done))));
        done_y=job_y;done_bank=job_bank;
    end
    always_ff @(posedge clk)begin
        if(rst)begin
            active<=0;cancelled<=0;tile_seen<=0;sprite_seen<=0;sprite_started<=0;failed<=0;
            job_y<=0;job_bank<=0;protocol_error<=0;
        end else begin
            if(tile_start)begin
                active<=1;cancelled<=0;tile_seen<=0;sprite_seen<=0;sprite_started<=0;failed<=0;
                job_y<=start_y;job_bank<=start_bank;
            end else if(active)begin
                if(deadline)cancelled<=1;
                if(tile_done)tile_seen<=1;
                if(sprite_start)sprite_started<=1;
                if(sprite_done)sprite_seen<=1;
                if(tile_mismatch||sprite_mismatch)begin failed<=1;protocol_error<=1;end
                if(sprite_done&&sprite_aborted)failed<=1;
                if(done)active<=0;
            end
        end
    end
endmodule

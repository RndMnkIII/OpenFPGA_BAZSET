// Mutually exclusive load/runtime owner. P004 asset mapper emits 4-byte words.
module p005_memory_owner #(parameter bit ENABLE_STREAM=0)(
 input logic clk,rst,load_mode,
 input logic asset_req,
 input logic [1:0] asset_bank,
 input logic [25:0] asset_addr,
 input logic [31:0] asset_data,
 output logic asset_done,
 input logic game_req,game_wr,game_stream,
 input logic [1:0] game_bank,
 input logic [25:0] game_addr,
 input logic [127:0] game_din,
 output logic game_done,
 output logic [127:0] game_dout,
 output logic req,wr,stream,
 output logic [1:0] bank,
 output logic [25:0] addr,
 output logic [127:0] din,
 output logic [15:0] dsn,
 input logic done,backend_fault,
 input logic [127:0] dout,
 output logic idle,fault
);
 typedef enum logic [1:0] {IDLE,ACTIVE,DROP,FAILED} state_t;
 state_t state;
 logic owner;
 wire game_stream_eff=ENABLE_STREAM&&game_stream;
 wire invalid_owner=(load_mode&&game_req)||(!load_mode&&asset_req);
 wire selected_req=owner?asset_req:game_req;
 wire [3:0] asset_lane={asset_addr[3:2]==2'd3,asset_addr[3:2]==2'd2,
                        asset_addr[3:2]==2'd1,asset_addr[3:2]==2'd0};
 wire [127:0] asset_lane_data={{32{asset_lane[3]}}&asset_data,
                              {32{asset_lane[2]}}&asset_data,
                              {32{asset_lane[1]}}&asset_data,
                              {32{asset_lane[0]}}&asset_data};
 wire [15:0] asset_lane_dsn={{4{!asset_lane[3]}},{4{!asset_lane[2]}},
                             {4{!asset_lane[1]}},{4{!asset_lane[0]}}};
 assign idle=state==IDLE&&!asset_req&&!game_req&&!fault;
 assign req=state==ACTIVE;
 // A05: Admission and terminal faults exclusively govern req, state, and done.
 // Payload may pre-sample while idle; physical CDC observes only an admitted
 // req. Once ACTIVE or DROP, retain exactly the selected request payload.
 always_ff @(posedge clk) begin
   if(rst)begin wr<=0;stream<=0;bank<=0;addr<=0;din<=0;dsn<=0;end
   else if(state==IDLE)begin
     stream<=!load_mode&&game_stream_eff;
     if(load_mode)begin bank<=asset_bank;addr<={asset_addr[25:4],4'b0};wr<=1;din<=asset_lane_data;dsn<=asset_lane_dsn;end
     else begin bank<=game_bank;addr<=game_addr;wr<=game_wr;din<=game_din;dsn<=0;end
   end
 end
 always_ff @(posedge clk)begin
   if(rst)begin state<=IDLE;owner<=0;
     asset_done<=0;game_done<=0;game_dout<=0;fault<=0;end
   else begin
     asset_done<=0;game_done<=0;
     if(backend_fault||invalid_owner||(done&&state!=ACTIVE))begin state<=FAILED;fault<=1;end
     else case(state)
       IDLE:if(asset_req||game_req)begin
         owner<=load_mode;
         if(load_mode&&asset_addr[1:0]!=0)begin state<=FAILED;fault<=1;end
         else state<=ACTIVE;
       end
       ACTIVE:if(load_mode!=owner||!selected_req||(!owner&&game_stream_eff!=stream))begin state<=FAILED;fault<=1;end
         else if(done)begin if(owner)asset_done<=1;else begin game_done<=1;game_dout<=dout;end state<=DROP;end
       DROP:if(load_mode!=owner)begin state<=FAILED;fault<=1;end
            else if(!selected_req)state<=IDLE;
       FAILED:state<=FAILED;
       default:begin state<=FAILED;fault<=1;end
     endcase
   end
 end
endmodule

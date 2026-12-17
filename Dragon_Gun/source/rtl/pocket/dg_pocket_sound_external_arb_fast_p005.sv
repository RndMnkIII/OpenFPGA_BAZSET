// P005 candidate: preserve original selected sample path combinationally
// whenever idle/owned by samples. Fairness and mandatory low request gap at
// owner changes remain. HuC word is two byte operations as before.
module dg_pocket_sound_external_arb_fast_p005 #(
 // Production HuC cache holds its word address until huc_done and only
 // consumes huc_data on a completed, successful response.
 parameter integer HELD_HUC_CLIENT=0
)(
 input wire clk,reset,
 input wire sample_req,input wire [1:0] sample_region,input wire[18:0] sample_addr,
 output wire sample_done,sample_fault,output wire[7:0] sample_data,
 input wire huc_req,input wire[14:0] huc_addr,
 output reg huc_done,huc_fault,output reg[15:0] huc_data,
 output wire mem_req,output wire[1:0] mem_region,output wire[18:0] mem_addr,
 input wire mem_done,mem_fault,input wire[7:0] mem_data,output wire idle
);
 localparam IDLE=0,SAMPLE=1,HUC=2,GAP=3;
 reg [1:0] state;
 reg phase_hi;
 reg [14:0] held_word_addr;
 reg [7:0] held_low;
 reg [2:0] sample_run;
 wire pending_huc=huc_req&&!huc_done;
 wire choose_huc=pending_huc&&(!sample_req||sample_run>=4);
 wire route_huc=!reset&&(state==HUC||(state==IDLE&&choose_huc));
 wire route_sample=!reset&&(state==SAMPLE||(state==IDLE&&!choose_huc&&sample_req));
 assign mem_req=route_huc||route_sample;
 assign mem_region=route_huc?2'd0:sample_region;
 assign mem_addr=route_huc?{3'b0,((HELD_HUC_CLIENT!=0)?huc_addr:(state==HUC||phase_hi?held_word_addr:huc_addr)),phase_hi}:sample_addr;
 assign sample_done=route_sample&&mem_done;
 assign sample_fault=sample_done&&mem_fault;
 assign sample_data=sample_done&&!mem_fault?mem_data:8'd0;
 assign idle=state==IDLE&&!huc_req&&!sample_req&&!phase_hi&&!huc_done;
 always @(posedge clk)begin
  if(reset)begin state<=IDLE;phase_hi<=0;held_word_addr<=0;held_low<=0;sample_run<=0;huc_done<=0;huc_fault<=0;huc_data<=0;end
  else begin
   huc_done<=0;huc_fault<=0;
   if(route_sample)begin
    if(mem_done)begin state<=GAP;if(sample_run<4)sample_run<=sample_run+1'b1;end
    else state<=SAMPLE;
   end else if(route_huc)begin
    if(HELD_HUC_CLIENT==0&&state==IDLE&&!phase_hi)held_word_addr<=huc_addr;
    if(mem_done)begin
     state<=GAP;sample_run<=0;
     if(mem_fault)begin huc_done<=1;huc_fault<=1;huc_data<=0;phase_hi<=0;end
     else if(phase_hi)begin
      huc_done<=1;phase_hi<=0;
      if(HELD_HUC_CLIENT!=0) huc_data[15:8]<=mem_data;
      else huc_data<={mem_data,held_low};
     end
     else begin
      if(HELD_HUC_CLIENT!=0) huc_data[7:0]<=mem_data;
      else held_low<=mem_data;
      phase_hi<=1;
     end
    end else state<=HUC;
   end else if(state==GAP)state<=IDLE;
  end
 end
endmodule

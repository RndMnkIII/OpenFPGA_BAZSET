// Isolated feasibility experiment; NOT installed. No game ROM contents.
// Adaptation of Toki P024 pocket_oki_sram pin sequencer for byte writes and
// deterministic two-client word cache at Asuka-family 48 MHz.
// AS6C2016-55BIN donor assumption: read 83.33 ns nominal (4 cycles).
// No target pin/STA sign-off implied.
module pocket_sound_sram #(
 parameter bit WITH_MSM=0
)(
 input logic clk, reset, download,
 input logic load_valid, input logic [16:0] load_byte_addr,
 input logic [7:0] load_byte,
 output logic load_ready, load_busy, loaded, error,
 input logic z_req, input logic [15:0] z_addr,
 output logic [7:0] z_data, output logic z_valid,
 input logic m_req, input logic [15:0] m_addr,
 output logic [7:0] m_data, output logic m_valid,
 output logic [16:0] sram_a, inout wire [15:0] sram_dq,
 output logic sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
 localparam logic [17:0] BYTES=WITH_MSM?18'd131072:18'd65536;
 typedef enum logic [2:0] {IDLE,WSET,WRITE,WHOLD,READ} state_t;
 state_t state;
 logic [1:0] ticks;
 logic [17:0] accepted,written;
 logic download_d, lane_odd;
 logic [15:0] wd,z_word,m_word;
 logic [14:0] z_tag,m_tag,read_tag;
 logic z_cached,m_cached,read_msm;
 // Async assert pin disable, release only after two live edges.
 // First live edge clears controller state before pins can be enabled.
 (* async_reg="true" *) reg [1:0] pin_reset_pipe=2'b11;
 always_ff @(posedge clk or posedge reset)
  if(reset) pin_reset_pipe<=2'b11;
  else pin_reset_pipe<={pin_reset_pipe[0],1'b0};
 wire pin_reset=reset||pin_reset_pipe[1];
 wire runtime_ok=loaded&&!download&&!error;
 wire writing=state==WSET || state==WRITE || state==WHOLD;
 wire reading=state==READ;
 assign load_busy=!pin_reset&&writing;
 assign loaded=!pin_reset&&accepted==BYTES&&written==BYTES&&!writing&&!error;
 assign load_ready=!pin_reset&&download&&state==IDLE&&accepted<BYTES&&!error;
 assign z_valid=runtime_ok&&z_cached&&z_tag==z_addr[15:1];
 assign m_valid=runtime_ok&&WITH_MSM&&m_cached&&m_tag==m_addr[15:1];
 assign z_data=z_valid?(z_addr[0]?z_word[7:0]:z_word[15:8]):8'hff;
 assign m_data=m_valid?(m_addr[0]?m_word[7:0]:m_word[15:8]):8'hff;
 // Even byte upper lane, odd byte lower lane; no program ROM byte swap.
 assign sram_ub_n=pin_reset||!(reading||(writing&&!lane_odd));
 assign sram_lb_n=pin_reset||!(reading||(writing&&lane_odd));
 assign sram_we_n=pin_reset||(state!=WRITE);
 assign sram_oe_n=pin_reset||!reading;
 assign sram_dq=(!pin_reset&&writing)?wd:16'hzzzz;
 always_ff @(posedge clk) begin
  if(pin_reset) begin
   state<=IDLE;ticks<=0;accepted<=0;written<=0;
   error<=0;download_d<=0;lane_odd<=0;sram_a<=0;wd<=0;
   z_cached<=0;m_cached<=0;read_msm<=0;read_tag<=0;
   z_word<=0;m_word<=0;z_tag<=0;m_tag<=0;
  end else begin
   download_d<=download;
   if(download || !runtime_ok) begin z_cached<=0;m_cached<=0;end
   // The external ingress must guarantee single session, exact stream order
   // and backpressure. A premature drop cannot silently enable bad ROMs.
   if(download_d&&!download&&!loaded)error<=1;
   if(load_valid&&(!load_ready||{1'b0,load_byte_addr}!=accepted))error<=1;
   case(state)
    IDLE:begin
     ticks<=0;
     if(load_valid&&load_ready&&{1'b0,load_byte_addr}==accepted)begin
      sram_a<={1'b0,load_byte_addr[16:1]};
      wd<={load_byte,load_byte};lane_odd<=load_byte_addr[0];
      accepted<=accepted+1'b1;state<=WSET;
     end else if(runtime_ok&&z_req&&!z_valid)begin
      sram_a<={2'b00,z_addr[15:1]};read_tag<=z_addr[15:1];read_msm<=0;state<=READ;
     end else if(runtime_ok&&WITH_MSM&&m_req&&!m_valid)begin
      sram_a<={2'b01,m_addr[15:1]};read_tag<=m_addr[15:1];read_msm<=1;state<=READ;
     end
    end
    WSET: begin ticks<=0;state<=WRITE;end // setup 20.833ns
    WRITE: if(ticks==2)begin ticks<=0;state<=WHOLD;end else ticks<=ticks+1'b1; // WE low 62.5ns
    WHOLD: begin written<=written+1'b1;state<=IDLE;end // hold 20.833ns
    READ: if(ticks==3)begin
     if(runtime_ok)begin
      if(read_msm)begin m_word<=sram_dq;m_tag<=read_tag;m_cached<=1;end
      else begin z_word<=sram_dq;z_tag<=read_tag;z_cached<=1;end
     end
     state<=IDLE;
    end else ticks<=ticks+1'b1;
    default:begin state<=IDLE;error<=1;end
   endcase
  end
 end
endmodule

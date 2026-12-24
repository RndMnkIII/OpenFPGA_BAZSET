// Independent candidate: immutable 64KiB Z80 ROM on dedicated 16-bit SRAM.
// Load only while runtime disabled. CPU sampling contract: no inserted WAIT.
module p001_z80_rom_sram #(
  parameter [16:0] BASE_WORD=17'h00000,
  parameter integer READ_CYCLES=8, WRITE_SETUP=2, WRITE_CYCLES=6, WRITE_HOLD=1
)(
  input wire clk,rst_n,run,cpu_ce,z80_req,
  input wire [17:0] rom_addr,
  output wire [7:0] rom_data,
  output wire rom_ready,
  output reg deadline_miss,
  input wire load_valid,
  output wire load_ready,
  input wire [15:0] load_addr,
  input wire [7:0] load_data,
  output reg load_done,
  output reg handoff_fault,
  output wire busy,
  output reg [16:0] sram_a,
  input wire [15:0] sram_dq_in,
  output reg [15:0] sram_dq_out,
  output wire sram_dq_oe,sram_oe_n,sram_we_n,sram_lb_n,sram_ub_n
);
  localparam [2:0] IDLE=0,READ=1,WSET=2,WRITE=3,WHOLD=4;
  reg [2:0] state;
  reg [7:0] elapsed;
  reg cache_valid;
  reg [14:0] cache_word,read_word;
  reg [15:0] cache_data;
  reg write_lane; reg [1:0] read_release_guard;
  wire [14:0] req_word=rom_addr[15:1];
  wire write_active=state==WSET||state==WRITE||state==WHOLD;
  assign busy=state!=IDLE;
  assign rom_ready=run&&z80_req&&cache_valid&&cache_word==req_word;
  assign rom_data=rom_ready?(rom_addr[0]?cache_data[15:8]:cache_data[7:0]):8'd0;
  assign load_ready=rst_n&&!run&&state==IDLE&&read_release_guard==0;
  assign sram_dq_oe=rst_n&&write_active;
  assign sram_oe_n=!(rst_n&&state==READ);
  assign sram_we_n=!(rst_n&&state==WRITE);
  assign sram_lb_n=!(rst_n&&(state==READ||(write_active&&!write_lane)));
  assign sram_ub_n=!(rst_n&&(state==READ||(write_active&&write_lane)));
  always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
      state<=IDLE; elapsed<=0; sram_a<=BASE_WORD; sram_dq_out<=0; read_release_guard<=3;
      cache_valid<=0; cache_word<=0; read_word<=0; cache_data<=0;
      write_lane<=0; load_done<=0; deadline_miss<=0; handoff_fault<=0;
    end else begin
      load_done<=0;
      // Allow the SRAM output drivers to release before any write drive.
      if(state==READ) read_release_guard<=3;
      else if(read_release_guard!=0) read_release_guard<=read_release_guard-1'b1;
      if(!run) cache_valid<=0;
      if(run&&cpu_ce&&z80_req&&!rom_ready) deadline_miss<=1;
      if(run&&write_active) handoff_fault<=1;
      case(state)
        IDLE: begin
          elapsed<=0;
          if(load_valid&&load_ready) begin
            sram_a<=BASE_WORD+{2'd0,load_addr[15:1]};
            sram_dq_out<={load_data,load_data}; write_lane<=load_addr[0];
            state<=WSET; cache_valid<=0;
          end else if(run&&z80_req&&!rom_ready) begin
            sram_a<=BASE_WORD+{2'd0,req_word};read_word<=req_word;
            state<=READ;
          end
        end
        READ: if(!run) begin state<=IDLE;cache_valid<=0;end
          else if(elapsed==READ_CYCLES-1) begin
            cache_word<=read_word;cache_data<=sram_dq_in;cache_valid<=1;
            state<=IDLE;elapsed<=0;
          end else elapsed<=elapsed+1'b1;
        WSET: if(elapsed==WRITE_SETUP-1) begin state<=WRITE;elapsed<=0;end
          else elapsed<=elapsed+1'b1;
        WRITE: if(elapsed==WRITE_CYCLES-1) begin state<=WHOLD;elapsed<=0;end
          else elapsed<=elapsed+1'b1;
        WHOLD: if(elapsed==WRITE_HOLD-1) begin state<=IDLE;load_done<=1;elapsed<=0;end
          else elapsed<=elapsed+1'b1;
        default:state<=IDLE;
      endcase
    end
  end
endmodule

module baz_expro02_porta_owner(
  input logic clk, power_reset, load_selected, load_busy, clear_busy, transport_idle, sd_ack,
  input logic [22:0] game_addr, load_addr, clear_addr,
  input logic game_we, game_req, game_new,
  input logic [1:0] game_be,
  input logic [15:0] game_din, load_din,
  input logic load_req, load_new, clear_req, clear_new,
  output logic [22:0] pa_addr,
  output logic pa_we, pa_req, pa_new,
  output logic [1:0] pa_be,
  output logic [15:0] pa_din,
  output wire game_ack, load_ack, clear_ack, sprite_allow
);
  localparam logic [1:0] GAME=2'd0, LOAD=2'd1, CLEAR=2'd2;
  logic [1:0] owner;
  wire [1:0] wanted = (load_selected || load_busy) ? LOAD : clear_busy ? CLEAR : GAME;
  wire enabled = (owner == wanted) && !power_reset;
  always_ff @(posedge clk) begin
    if (power_reset) owner <= GAME;
    else if (owner != wanted && transport_idle && !sd_ack) owner <= wanted;
  end
  assign game_ack = sd_ack && enabled && owner == GAME;
  assign load_ack = sd_ack && enabled && owner == LOAD;
  assign clear_ack = sd_ack && enabled && owner == CLEAR;
  assign sprite_allow = enabled && owner == GAME;
  always_comb begin
    pa_addr=game_addr; pa_we=game_we; pa_be=game_be; pa_din=game_din;
    pa_req=game_req; pa_new=game_new;
    case(owner)
      LOAD: begin
        pa_addr=load_addr; pa_we=1'b1; pa_be=2'b11; pa_din=load_din;
        pa_req=load_req; pa_new=load_new;
      end
      CLEAR: begin
        pa_addr=clear_addr; pa_we=1'b1; pa_be=2'b11; pa_din=16'h0000;
        pa_req=clear_req; pa_new=clear_new;
      end
      default: begin end
    endcase
    pa_req=pa_req && enabled;
    pa_new=pa_new && enabled;
  end
endmodule

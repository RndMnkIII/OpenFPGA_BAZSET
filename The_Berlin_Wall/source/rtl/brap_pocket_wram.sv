// Pocket-only AS6C2016-55 asynchronous SRAM at 49.21875 MHz.
// Official Pocket RAM: https://www.analogue.co/developer/docs/openfpga/external-hardware
// AS6C2016-55 requires >=45 ns WE pulse; tAA/tBA <=55 ns and tOE <=30 ns.
// One setup + four access clocks give 101.587 ns address-to-capture/end,
// 81.270 ns WE/OE assertion, then one hold clock. Physical STA still required.
// If reset arrives during an admitted access, complete the memory cycle safely;
// new CPU transactions can only enter the SRAM state when ready is asserted.
module brap_pocket_wram(
 input wire clk,rst,req,wr,
 input wire [14:0] addr,
 input wire [15:0] din,
 input wire [1:0] be,
 output wire ready,
 output wire done,
 output logic [15:0] dout,
 output logic [16:0] sram_a,
 input wire [15:0] sram_dq_in,
 output logic [15:0] sram_dq_out,
 output logic sram_dq_oe,sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
 typedef enum logic [2:0] {IDLE,SETUP,ACCESS1,ACCESS2,ACCESS3,ACCESS4,HOLD,FINISH} state_t;
 state_t state;
 logic writing;
 assign ready=(state==IDLE)&&!rst;
 // Completion-edge qualifier: the bus samples this at the very edge that
 // captures the read data and ends WE/OE. DTACK is itself registered there.
 // Do not treat done as an asynchronous read-valid or bypass bus DTACK.
 assign done=(state==ACCESS4);
 always_ff @(posedge clk) begin
  if(rst && state==IDLE) begin
   state<=IDLE; dout<=0; sram_a<=0; sram_dq_out<=0;
   sram_dq_oe<=0; sram_oe_n<=1; sram_we_n<=1;
   sram_ub_n<=1; sram_lb_n<=1; writing<=0;
  end else begin
   case(state)
    IDLE: if(req) begin
     sram_a<={2'b00,addr}; sram_dq_out<=din; writing<=wr;
     sram_dq_oe<=wr; sram_oe_n<=1; sram_we_n<=1;
     sram_ub_n<=wr?~be[1]:1'b0; sram_lb_n<=wr?~be[0]:1'b0;
     state<=SETUP;
    end
    SETUP: begin
     sram_we_n<=!writing; sram_oe_n<=writing; state<=ACCESS1;
    end
    ACCESS1: state<=ACCESS2;
    ACCESS2: state<=ACCESS3;
    ACCESS3: state<=ACCESS4;
     ACCESS4: begin
     if(!writing) dout<=sram_dq_in;
     sram_we_n<=1; sram_oe_n<=1; state<=HOLD;
    end
    HOLD: begin
     sram_dq_oe<=0; sram_ub_n<=1; sram_lb_n<=1;
     state<=FINISH;
    end
    FINISH: state<=IDLE;
    default: begin
     state<=IDLE; dout<=0; sram_a<=0; sram_dq_out<=0;
     sram_dq_oe<=0; sram_oe_n<=1; sram_we_n<=1;
     sram_ub_n<=1; sram_lb_n<=1; writing<=0;
    end
   endcase
  end
 end
endmodule

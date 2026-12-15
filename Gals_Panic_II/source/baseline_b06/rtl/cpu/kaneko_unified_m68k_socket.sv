// SPDX-License-Identifier: GPL-3.0-only
// Common 48MHz-domain MC68000 shared by Tier1, CALC3, BW002, TOYBOX, RALLY.
// Important: Gals Panic II has two concurrent 13.5MHz MC68000 CPUs, to be
// instantiated separately in a real 54MHz domain. This socket intentionally
// HOLDS the shared 48MHz CPU in reset in GP2 mode.
// Bus return mux prevents inactive board logic from influencing CPU DTACK/data.
// The 48MHz domain provides /4=12MHz or /3=16MHz clock phase enables.
// Resets on change in game profile; does not alter V3 pixel cadence.
// Source integration building block. NOT yet the completed MiSTer sys_top.
module kaneko_unified_m68k_socket(
    input wire clk48,
    input wire reset,
    input wire pause,
    input wire [7:0] game_id,
    // Each backend independently computes data, ack, level and auto-vector.
    // backend[0]=Tier1, [1]=CALC3, [2]=BW002,
    // backend[3]=shared TOYBOX / RALLY bus.
    input wire [63:0] backend_read_data,
    input wire [3:0] backend_dtack_n,
    input wire [11:0] backend_ipl_n,
    input wire [3:0] backend_vpa_n,
    output wire [3:0] backend_as_n,
    output wire [3:0] backend_uds_n,
    output wire [3:0] backend_lds_n,
    output wire [23:1] cpu_word_address,
    output wire [15:0] cpu_write_data,
    output wire cpu_read_n,
    output wire [2:0] cpu_function_code,
    output wire active,
    output wire [1:0] cpu_target,
    output wire cpu_phi1,
    output wire cpu_phi2,
    output wire cpu_paused_safe
);
    wire valid,vert,dual,protection;
    wire [2:0] cls;
    wire [3:0] variant;
    wire [1:0] rate;
    kaneko_unified_profile u_profile(.game_id(game_id),.valid(valid),
        .board_class(cls),.board_variant(variant),.vertical(vert),
        .dual_m68k(dual),.main_cpu_rate(rate),
        .requires_protection(protection));
    // Board class 5 is GP2: BOTH processors reside on 54MHz domain;
    // fail closed instead of playing GP2 at the wrong 12/16MHz speed.
    assign active=valid && (cls<=3'd4) && !dual;
    assign cpu_target=(cls==3'd0) ? 2'd0 :
                      (cls==3'd1) ? 2'd1 :
                      (cls==3'd2) ? 2'd2 : 2'd3;
    reg [7:0] last_game_id;
    reg first_cycle=1'b1;
    always @(posedge clk48) begin
       if (reset) begin
          last_game_id<=8'hff;
          first_cycle<=1'b1;
       end else begin
          last_game_id<=game_id;
          first_cycle<=1'b0;
       end
    end
    wire mode_change=first_cycle || last_game_id!=game_id;
    wire cpu_reset=reset || !active || mode_change;
    reg [1:0] phase;
    reg cpu_paused;
    // Original standalone kaneko_cpu16_ce.paused safe bus-idle output.
    // Re-export exact existing socket pause ACK for high-score RAM arbitration.
    assign cpu_paused_safe=cpu_paused;
    wire as_n,lds_n,uds_n,rw_n;
    wire [2:0] fc;
    wire [23:1] eab;
    wire [15:0] oEdb;
    wire [15:0] iEdb=cpu_target==2'd0 ? backend_read_data[15:0] :
                       cpu_target==2'd1 ? backend_read_data[31:16] :
                       cpu_target==2'd2 ? backend_read_data[47:32] :
                                          backend_read_data[63:48];
    wire dtack_n=cpu_target==2'd0 ? backend_dtack_n[0] :
                  cpu_target==2'd1 ? backend_dtack_n[1] :
                  cpu_target==2'd2 ? backend_dtack_n[2] : backend_dtack_n[3];
    wire [2:0] ipl_n=cpu_target==2'd0 ? backend_ipl_n[2:0] :
                       cpu_target==2'd1 ? backend_ipl_n[5:3] :
                       cpu_target==2'd2 ? backend_ipl_n[8:6] :
                                          backend_ipl_n[11:9];
    wire vpa_n=cpu_target==2'd0 ? backend_vpa_n[0] :
                 cpu_target==2'd1 ? backend_vpa_n[1] :
                 cpu_target==2'd2 ? backend_vpa_n[2] : backend_vpa_n[3];
    wire [1:0] phase_end=(rate==2'd1) ? 2'd2 : 2'd3;
    always @(posedge clk48) begin
       if(cpu_reset)begin
         phase<=2'd0;
         cpu_paused<=1'b0;
       end else begin
         if(!pause)cpu_paused<=1'b0;
         else if(as_n && phase==phase_end)cpu_paused<=1'b1;
         if(!cpu_paused)
            phase <= (phase==phase_end) ? 2'd0 : phase+2'd1;
       end
    end
    assign cpu_phi1 = active && !cpu_reset && !cpu_paused && phase==2'd0;
    assign cpu_phi2 = active && !cpu_reset && !cpu_paused &&
                      ((rate==2'd1) ? phase==2'd1 : phase==2'd2);

    fx68k u_only_shared_48mhz_cpu(
      .clk(clk48),.HALTn(1'b1),.extReset(cpu_reset),.pwrUp(cpu_reset),
      .enPhi1(cpu_phi1),.enPhi2(cpu_phi2),
      .eRWn(rw_n),.ASn(as_n),.LDSn(lds_n),.UDSn(uds_n),
      .E(),.VMAn(),.FC0(fc[0]),.FC1(fc[1]),.FC2(fc[2]),
      .BGn(),.oRESETn(),.oHALTEDn(),.DTACKn(dtack_n),.VPAn(vpa_n),
      .BERRn(1'b1),.BRn(1'b1),.BGACKn(1'b1),
      .IPL0n(ipl_n[0]),.IPL1n(ipl_n[1]),.IPL2n(ipl_n[2]),
      .iEdb(iEdb),.oEdb(oEdb),.eab(eab)
    );
    wire [3:0] select_active;
    assign select_active[0]=active && cpu_target==2'd0;
    assign select_active[1]=active && cpu_target==2'd1;
    assign select_active[2]=active && cpu_target==2'd2;
    assign select_active[3]=active && cpu_target==2'd3;
    assign backend_as_n=~({4{!as_n}} & select_active);
    assign backend_uds_n=~({4{!uds_n}} & select_active);
    assign backend_lds_n=~({4{!lds_n}} & select_active);
    assign cpu_word_address=eab;
    assign cpu_write_data=oEdb;
    assign cpu_read_n=rw_n;
    assign cpu_function_code=fc;
endmodule

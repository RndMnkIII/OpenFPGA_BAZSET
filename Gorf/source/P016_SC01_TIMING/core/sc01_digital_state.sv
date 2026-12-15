// SPDX-License-Identifier: BSD-3-Clause
// Copyright (c) 2026 BAZSET.
// Digital behavior derived from MAME votrax.cpp, Copyright Olivier Galibert.
// See SC01_DIGITAL_LICENSE.txt. No phoneme ROM contents are embedded.
// Generic SC-01 digital controller; clock-enable rate = master clock / 36.
// Caller supplies a decoded phoneme row and a qualified commit pulse.
// Both reset and chip_ce are synchronous to clk.
module sc01_digital_state (
    input wire clk, reset, chip_ce, phone_commit,
    input wire [1:0] inflection,
    input wire [3:0] p_f1,p_f2,p_f2q,p_f3,p_va,p_fa,p_fc,p_vd,p_cld,
    input wire [6:0] p_duration,
    input wire p_closure,p_pause,
    output reg [3:0] f1,f2q,f3,va,fa,fc,
    output reg [4:0] f2,
    output reg [7:0] pitch,
    output reg noise_bit,
    output wire [2:0] closure,
    output reg filter_commit
);
    // Unquantized interpolation registers. Parameter latches are
    // refreshed on commit; caller may change its input row at other times.
    reg [3:0] t_f1,t_f2,t_f2q,t_f3,t_va,t_fa,t_fc,t_vd,t_cld;
    reg [6:0] t_duration;
    reg t_closure,t_pause;
    reg [7:0] s_f1,s_f2,s_f2q,s_f3,s_va,s_fa,s_fc;
    reg [8:0] phone_count;
    reg [4:0] elapsed;
    reg [5:0] step_count;
    reg [4:0] closure_count;
    reg current_closure;
    reg [14:0] noise_shift;
    assign closure = closure_count[4:2];

    // 8-bit interpolation accumulator, 4-bit target.
    // Parallel shift/add yields one-eighth movement toward target.
    function automatic [7:0] advance(input [7:0] prev,input [3:0] target);
        begin advance = prev - (prev >> 3) + {3'b0,target,1'b0}; end
    endfunction

    // Local temporaries encode the explicitly ordered behavior used by
    // the reference model. This avoids differing nonblocking ordering.
    reg [3:0] af1,af2,af2q,af3,ava,afa,afc,avd,acld;
    reg [6:0] adur;
    reg acl,apa;
    reg [8:0] nphone;
    reg [4:0] nelapsed,nclosure;
    reg [5:0] nstep;
    reg ncur_cl;
    reg [7:0] nsf1,nsf2,nsf2q,nsf3,nsva,nsfa,nsfc,npitch;
    reg [14:0] nnoise;
    reg nnoisebit;
    reg copy_filters;

    always @* begin
        af1=t_f1; af2=t_f2; af2q=t_f2q; af3=t_f3;
        ava=t_va; afa=t_fa; afc=t_fc; avd=t_vd; acld=t_cld;
        adur=t_duration; acl=t_closure; apa=t_pause;
        nphone=phone_count; nelapsed=elapsed; nstep=step_count;
        nclosure=closure_count; ncur_cl=current_closure;
        nsf1=s_f1; nsf2=s_f2; nsf2q=s_f2q; nsf3=s_f3;
        nsva=s_va; nsfa=s_fa; nsfc=s_fc; npitch=pitch;
        nnoise=noise_shift; nnoisebit=noise_bit; copy_filters=1'b0;

        if (phone_commit) begin
            af1=p_f1; af2=p_f2; af2q=p_f2q; af3=p_f3;
            ava=p_va; afa=p_fa; afc=p_fc; avd=p_vd; acld=p_cld;
            adur=p_duration; acl=p_closure; apa=p_pause;
            nphone=0; nelapsed=0;
            if (p_vd==0) ncur_cl=p_closure;
        end

        if (chip_ce) begin
            // Coincident commit defines the new phoneme boundary; the
            // independent free-running counters still advance.
            if (!phone_commit && nelapsed != 16) begin
                nphone=nphone+1'b1;
                if (nphone=={adur,2'b01}) begin
                    nphone=0;
                    nelapsed=nelapsed+1'b1;
                    if (nelapsed=={1'b0,avd}) ncur_cl=acl;
                end
            end

            nstep=(nstep==47)?6'd0:nstep+1'b1;
            if ((nstep==40) && (!apa || ((fa==0)&&(va==0)))) begin
                nsf1=advance(nsf1,af1); nsf2=advance(nsf2,af2);
                nsf2q=advance(nsf2q,af2q); nsf3=advance(nsf3,af3);
            end
            if (nstep[3:0]==0) begin
                if (nelapsed >= {1'b0,avd}) begin
                    nsfa=advance(nsfa,afa); nsfc=advance(nsfc,afc);
                end
                if (nelapsed >= {1'b0,acld}) nsva=advance(nsva,ava);
            end

            if (!ncur_cl && ((fa!=0)||(va!=0))) nclosure=0;
            else if (nclosure<28) nclosure=nclosure+1'b1;

            npitch=npitch+1'b1;
            if (npitch == ((8'he0 ^ {1'b0,inflection,5'b0}
                                       ^ {3'b0,f1,1'b0})+8'd2))
                npitch=0;
            if ((npitch & 8'hf9)==8'h08) copy_filters=1'b1;

            // 15-stage XNOR-feedback source with all-ones escape.
            nnoise={noise_shift[13:0],noise_bit && (noise_shift!=15'h7fff)};
            nnoisebit=~(nnoise[14]^nnoise[13]);
        end
    end

    always @(posedge clk) begin
        if (reset) begin
            t_f1<=0;t_f2<=0;t_f2q<=0;t_f3<=0;t_va<=0;t_fa<=0;t_fc<=0;
            t_vd<=0;t_cld<=0;t_duration<=0;t_closure<=1;t_pause<=1;
            s_f1<=0;s_f2<=0;s_f2q<=0;s_f3<=0;s_va<=0;s_fa<=0;s_fc<=0;
            phone_count<=0;elapsed<=16;step_count<=0;closure_count<=0;
            current_closure<=1;
            f1<=0;f2<=0;f2q<=0;f3<=0;va<=0;fa<=0;fc<=0;
            pitch<=0;noise_shift<=0;noise_bit<=0;filter_commit<=0;
        end else begin
            t_f1<=af1;t_f2<=af2;t_f2q<=af2q;t_f3<=af3;
            t_va<=ava;t_fa<=afa;t_fc<=afc;t_vd<=avd;t_cld<=acld;
            t_duration<=adur;t_closure<=acl;t_pause<=apa;
            phone_count<=nphone;elapsed<=nelapsed;step_count<=nstep;
            closure_count<=nclosure;current_closure<=ncur_cl;
            s_f1<=nsf1;s_f2<=nsf2;s_f2q<=nsf2q;s_f3<=nsf3;
            s_va<=nsva;s_fa<=nsfa;s_fc<=nsfc;
            pitch<=npitch;noise_shift<=nnoise;noise_bit<=nnoisebit;
            filter_commit<=copy_filters;
            if (copy_filters) begin
                f1<=nsf1[7:4]; f2<=nsf2[7:3]; f2q<=nsf2q[7:4];
                f3<=nsf3[7:4]; va<=nsva[7:4]; fa<=nsfa[7:4]; fc<=nsfc[7:4];
            end
        end
    end
endmodule

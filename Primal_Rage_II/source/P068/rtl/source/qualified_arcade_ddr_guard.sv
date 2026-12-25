`timescale 1ns/1ps
`default_nettype none
// Native GPU/SPU DDR byte-address guard. Preserve linear source overfetch;
// never silently alias high address bits into the smaller paired-PSRAM map.
// Held RD/WE command accepts on !busy. COUNT 0 represents 256 beats.
module arcade_ddr_guard #(parameter bit ALLOW_FRAMES=0)(
    input wire clk,reset,
    input wire rd,we,input wire [27:0] addr,input wire [7:0] count,be,input wire [63:0] din,
    output wire busy,ready,output wire [63:0] dout,output reg fault, output reg [2:0] fault_class,
    output wire m_rd,m_we,output wire [24:0] m_addr,output wire [7:0] m_count,m_be,
    output wire [63:0] m_din,input wire m_busy,m_ready,input wire [63:0] m_dout
);
    wire [8:0] beats=count==0 ? 9'd256:{1'b0,count};
    // 2048-byte groups; a legal command advances at most one group.
    // Carry out of the last group's 8-bit word index is the only crossing
    // relevant to an aligned command. The read VRAM lookahead is a complete group.
    // For a nonzero burst, index+count = 16*high_sum + low_sum.
    // Both 4-bit sums are computed independently: avoid the decoded
    // nine-bit beat count through a single wide carry chain + comparator.
    wire [4:0] low_sum={1'b0,addr[6:3]}+{1'b0,count[3:0]};
    wire [4:0] high_sum={1'b0,addr[10:7]}+{1'b0,count[7:4]};
    wire count_zero=count==0;
    wire tail_le256=count_zero ? addr[10:3]==0 :
        (high_sum<=5'd14 || (high_sum==5'd15 && low_sum<=5'd16) ||
                            (high_sum==5'd16 && low_sum==5'd0));
    wire tail_le264=count_zero ? addr[10:3]<=8'd8 :
        (high_sum<=5'd14 || (high_sum==5'd15 && low_sum<=5'd24) ||
                            (high_sum==5'd16 && low_sum<=5'd8));
    wire [16:0] grp=addr[27:11];
    // GPU has 1024x1024x16 main VRAM. A final row read may overfetch up to
    // one 2-KiB scanline before the source issues its separate wrap read.
    wire vram=grp<17'h00400 && (!we || grp!=17'h003ff || tail_le256);
    // SPU native DDR window: 512 KiB, allow a 64-byte READ lookahead tail.
    wire spu=grp>=17'h00600 && grp<17'h00700 &&
        (grp!=17'h006ff || (we ? tail_le256 : tail_le264));
    wire frames=ALLOW_FRAMES && grp>=17'h00800 && grp<17'h01000 && (grp!=17'h00fff || tail_le256);
    wire legal=!(rd && we) && addr[2:0]==0 && (vram || spu || frames);
    // Real reads and synthetic invalid reads cannot coexist: invalid
    // commands wait behind real reads; all commands wait behind synthetic
    // reads. One count register drives either response stream.
    reg [8:0] pending;
    reg bad_read;
    wire real_pending=pending!=0 && !bad_read;
    wire bad_pending=pending!=0 && bad_read;
    wire offered=rd || we;
    // No second read until previous read returns. Invalid commands wait
    // behind any real read, then return ordered zero beats without memory access.
    wire blocked=reset || bad_pending || (real_pending && (rd || !legal));
    assign busy=blocked || m_busy;
    assign m_rd=rd && legal && !blocked;
    assign m_we=we && legal && !blocked;
    assign m_addr=addr[27:3];
    assign m_count=count;assign m_be=be;assign m_din=din;
    // An unsolicited backend beat is faulted below, but must never reach the guest.
    assign ready=!reset && (bad_pending || (m_ready && real_pending));
    assign dout=bad_pending ? 64'b0:m_dout;
    wire accept=offered && !busy;
    always @(posedge clk) begin
        if(reset) begin pending<=0;bad_read<=0;fault<=0;fault_class<=0;end
        else begin
            if(m_ready) begin
                if(!real_pending) begin fault<=1;fault_class[2]<=1;end
                // The mutually exclusive decrement is shared with bad-read below.
            end
            if((m_ready&&real_pending)||bad_pending) pending<=pending-1'b1;
            if(accept) begin
                if(legal) begin if(rd) begin pending<=beats;bad_read<=0;end end
                else begin fault<=1; if(rd)fault_class[0]<=1;if(we)fault_class[1]<=1; if(rd) begin pending<=beats;bad_read<=1;end end
            end
        end
    end
endmodule
`default_nettype wire

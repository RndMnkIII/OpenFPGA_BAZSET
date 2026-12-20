from pathlib import Path
p=Path.cwd()
f=p/'rtl/expro02_pocket_board.sv'
s=f.read_text(encoding='utf-8')
s=s.replace('input logic ps1_ready,ps1_rsp,input logic [15:0] ps1_rdata\n','input logic ps1_ready,ps1_rsp,input logic [15:0] ps1_rdata,\n output logic [4:0] ps1_count,output logic [63:0] ps1_burst_wdata\n')
s=s.replace('.transport_fault(transport_fault));','.transport_fault(transport_fault),.ps1_count(ps1_count),.ps1_burst_wdata(ps1_burst_wdata));')
f.write_text(s,encoding='utf-8')
f=p/'tools/p002_top_wiring.txt'
s=f.read_text(encoding='utf-8')
s=s.replace('wire [4:0] ps0_count;','wire [4:0] ps0_count,ps1_count;wire [63:0] ps1_burst_wdata;')
s=s.replace('.ps1_rsp(ps1_rsp),.ps1_rdata(ps1_rdata));','.ps1_rsp(ps1_rsp),.ps1_rdata(ps1_rdata),.ps1_count(ps1_count),.ps1_burst_wdata(ps1_burst_wdata));')
s=s.replace(".cram_lb_n(cram0_lb_n));",".cram_lb_n(cram0_lb_n),.burst_wdata(64'd0));")
s=s.replace(".count(5'd1),.wdata(ps1_wdata)",".count(ps1_count),.wdata(ps1_wdata)")
s=s.replace(".cram_lb_n(cram1_lb_n));",".cram_lb_n(cram1_lb_n),.burst_wdata(ps1_burst_wdata));")
f.write_text(s,encoding='utf-8')
for name in ['logical_board_p002_files.f','board_protocol_files.f']:
 f=p/'verification'/name
 s=f.read_text(encoding='utf-8-sig').replace('rtl/expro02_pocket_history_bridge.sv','rtl/expro02_pocket_psram_history_bridge.sv')
 f.write_text(s,encoding='utf-8')
print('P002 board and core_top updated for history burst PHY')

# builds fpga_a: Irem M72 V30 boards (M72 / M81 / M82 / M85) for 5CEBA4F23C8
import os, shutil, re, sys
half = sys.argv[1] if len(sys.argv) > 1 else 'a'   # a = V30 boards, b = V35 boards
p = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(p)
ref = os.path.join(root, '..', 'PACMAN_POCKET_BAZFRAME_P001', 'out', 'outfoxies_p001', 'rel', 'repo', 'Chack_n_Pop', 'apf', 'src', 'fpga')
prj = os.path.join(p, 'fpga_' + half); core = os.path.join(prj, 'core'); os.makedirs(core, exist_ok=True)
shutil.copytree(os.path.join(ref, 'apf'), os.path.join(prj, 'apf'), dirs_exist_ok=True)
shutil.copy(os.path.join(ref, 'core', 'core_bridge_cmd.v'), core)
shutil.copy(os.path.join(ref, 'ap_core.qpf'), prj)
top = open(os.path.join(ref, 'core', 'core_top.v')).read()
head = top[:top.index('wire reset_n,boot_done')]
head = re.sub(r'(?m)^assign (bridge_endian_little|user1|dram_).*\n', '', head)
open(os.path.join(core, 'core_top.sv'), 'w').write(head + open(os.path.join(p, 'pocket_body.sv')).read())
for f in ('sdram_bank.sv', 'core_constraints.sdc'): shutil.copy(os.path.join(p, f), core)
qsf = open(os.path.join(ref, 'ap_core.qsf')).read().splitlines()
qsf = [l for l in qsf if not re.search(r'(_FILE|SEARCH_PATH)\s', l) or 'apf/apf.qip' in l]
for l in open(os.path.join(root, 'upstream', 'files.qip')):
    m = re.match(r'set_global_assignment -name (\S+_FILE) (rtl/\S+)', l.strip())
    if m and not re.search(r'(pause\.v|hiscore\.v|artwork|art_resample|png_decode|inflate|ddr_arb|pll)', m[2]):
        f = '../../upstream/' + m[2]
        if m[2].endswith('iremm72_dispatcher.sv'): f = 'core/iremm72_dispatcher.sv'
        if m[2].endswith('m72_video.sv'): f = 'core/m72_video.sv'
        qsf.append(f'set_global_assignment -name {m[1]} {f}')
qsf += ['set_global_assignment -name VHDL_INPUT_VERSION VHDL_2008',
        'set_global_assignment -name SYSTEMVERILOG_FILE core/core_top.sv',
        'set_global_assignment -name VERILOG_FILE core/core_bridge_cmd.v',
        'set_global_assignment -name SYSTEMVERILOG_FILE core/sdram_bank.sv',
        'set_global_assignment -name SDC_FILE core/core_constraints.sdc',
        'set_global_assignment -name SEARCH_PATH ../../upstream', 'set_global_assignment -name GENERATE_RBF_FILE ON']
open(os.path.join(prj, 'ap_core.qsf'), 'w').write('\n'.join(qsf) + '\n')
t = open(os.path.join(root, 'upstream', 'rtl', 'iremm72_dispatcher.sv')).read()
off = [(r'x86sv_v35 v35_0 ', 'v35_0_o')] if half == 'a' else [(r'x86sv_v30 #\(.NEC8080\(1.b0\)\) v30_0 ', 'v30_0_o'), (r'mcs51sv_fleet mcs51_0 ', 'mcs51_0_o')]
for pat, o in off:
    t, n = re.subn(pat + r'[^;]*;', "assign %s = '0;   // in the other bitstream" % o, t); assert n == 1, o
open(os.path.join(core, 'iremm72_dispatcher.sv'), 'w').write(t)
print('project ready')

# BAZFRAME rule 12: register sprite RAM reads before the position maths
v = open(os.path.join(root, 'upstream', 'rtl', 'boards', 'm72', 'm72_video.sv')).read()
def sub(a, b):
    global v
    assert v.count(a) == 1, a
    v = v.replace(a, b)
a = v.index("3'd2: begin : b_8"); z = v.index("3'd3: begin ewd[1] <= bq;", a)
blk = v[a:z].replace('bq[', 'ewd[2][').replace("ewd[2] <= bq;\n", "")
blk = blk.replace("3'd2: begin : b_8", "3'd2: if (!sq_v) begin ewd[2] <= bq; sq_v <= 1'b1; end\n                               else begin : b_8", 1)
blk = blk.replace("logic [3:0] h, w;", "logic [3:0] h, w;\n                            sq_v <= 1'b0;", 1)
v = v[:a] + blk + v[z:]
a = v.index("default: begin                      // word 3 (x) q"); z = v.index("pst <= P_STRIP;", a)
blk = v[a:z].replace('bq[9:0]', 'sx_q[9:0]')
blk = blk.replace("default: begin                      // word 3 (x) q", "default: if (!sq_v) begin sx_q <= bq; sq_v <= 1'b1; end\n                                 else begin // word 3 (x), registered\n                            sq_v <= 1'b0;", 1)
v = v[:a] + blk + v[z:]
sub("logic  [1:0] ln_half_s;", "logic        sq_v;                                   // sprite word registered\nlogic [15:0] sx_q;\nlogic  [1:0] ln_half_s;")
sub("P_EB: if (e_stall) ew <= 3'd0;", "P_EB: if (e_stall) begin ew <= 3'd0; sq_v <= 1'b0; end")
sub("end else begin ew <= 3'd0; pst <= P_EB; end", "end else begin ew <= 3'd0; sq_v <= 1'b0; pst <= P_EB; end")
open(os.path.join(core, 'm72_video.sv'), 'w').write(v)
print('video patched')

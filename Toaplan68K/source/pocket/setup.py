# assembles the two Quartus projects: a = toaplan1 + twincobr (70 MHz), b = snowbros + SemiCom (48 MHz)
import os, shutil, re, sys
p = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(p)
ref = os.path.join(root, '..', 'PACMAN_POCKET_BAZFRAME_P001', 'out', 'outfoxies_p001', 'rel', 'repo', 'Chack_n_Pop', 'apf', 'src', 'fpga')
half = sys.argv[1]
off, sub = {'a': (('snow',), {'HALF': 'toaplan', 'SYS': '70.000000', 'PIX': '7.000000', 'PH': '35714', 'INIT': '14100', 'SLOW': '1'}),
            'b': (('t1', 'cobr'), {'HALF': 'snowbros', 'SYS': '48.000000', 'PIX': '6.000000', 'PH': '41667', 'INIT': '12000', 'SLOW': '0'})}[half]
prj = os.path.join(p, 'fpga_' + half); core = os.path.join(prj, 'core'); os.makedirs(core, exist_ok=True)
shutil.copytree(os.path.join(ref, 'apf'), os.path.join(prj, 'apf'), dirs_exist_ok=True)
shutil.copy(os.path.join(ref, 'core', 'core_bridge_cmd.v'), core)
shutil.copy(os.path.join(ref, 'ap_core.qpf'), prj)
top = open(os.path.join(ref, 'core', 'core_top.v')).read()
head = top[:top.index('wire reset_n,boot_done')]
head = re.sub(r'(?m)^assign (bridge_endian_little|user1|dram_).*\n', '', head)
body = open(os.path.join(p, 'pocket_body.sv')).read()
for k, v in sub.items(): body = body.replace('__%s__' % k, v)
assert not re.search(r'__[A-Z]+__', body)
open(os.path.join(core, 'core_top.sv'), 'w').write(head + body)
for f in ('ddram_sdram.sv', 'core_constraints.sdc'): shutil.copy(os.path.join(p, f), core)
qsf = open(os.path.join(ref, 'ap_core.qsf')).read().splitlines()
drop = re.compile(r'(_FILE|SEARCH_PATH)\s')
qsf = [l for l in qsf if not drop.search(l) or 'apf/apf.qip' in l]
for l in open(os.path.join(root, 'src', 'files.qip')):
    m = re.match(r'set_global_assignment -name (\S+_FILE) (rtl/\S+)', l.strip())
    if m and not re.search(r'(pause\.v|hiscore\.v|artwork|art_resample|png_decode|inflate|ddr_arb|pll_switch)', m[2]):
        f = '../../src/' + m[2]
        if m[2].endswith('toaplan68k_dispatcher.sv'): f = 'core/toaplan68k_dispatcher.sv'
        if m[2].endswith('ym3526sv/ym3526sv.sv'): f = '../ym3526sv.sv'   # timing-patched copy
        if m[2].endswith('fmsv/fmsv_eg.sv'): f = '../fmsv_eg.sv'
        if m[2].endswith('okim6295/okim6295.sv'): f = '../okim6295.sv'
        qsf.append(f'set_global_assignment -name {m[1]} {f}')
qsf += ['set_global_assignment -name VHDL_INPUT_VERSION VHDL_2008',
        'set_global_assignment -name SYSTEMVERILOG_FILE core/core_top.sv',
        'set_global_assignment -name VERILOG_FILE core/core_bridge_cmd.v',
        'set_global_assignment -name SYSTEMVERILOG_FILE core/ddram_sdram.sv',
        'set_global_assignment -name SDC_FILE core/core_constraints.sdc',
        'set_global_assignment -name SEARCH_PATH ../../src', 'set_global_assignment -name GENERATE_RBF_FILE ON']
# SDRAM pins: registers in the I/O cells so the pin timing is fixed and short
qsf += [f'set_instance_assignment -name {k} ON -to {s}' for k, pins in (
    ('FAST_INPUT_REGISTER', ['dram_dq[*]']),
    ('FAST_OUTPUT_REGISTER', ['dram_dq[*]', 'dram_a[*]', 'dram_ba[*]', 'dram_dqm[*]', 'dram_ras_n', 'dram_cas_n', 'dram_we_n']),
    ('FAST_OUTPUT_ENABLE_REGISTER', ['dram_dq[*]'])) for s in pins]
open(os.path.join(prj, 'ap_core.qsf'), 'w').write('\n'.join(qsf) + '\n')
t = open(os.path.join(root, 'src', 'rtl', 'toaplan68k_dispatcher.sv')).read()
for b in off:
    t, n = re.subn(rf'(wire is_{b}\s*= )[^;]*;', r"\g<1>1'b0;", t); assert n == 1, b
if half == 'a':
    # 70 MHz only: one register on the Z80 -> YM3812 write bus (the strobe lasts tens of clocks)
    old = 'assign ym3526_0_i = is_t1 ?'
    assert t.count(old) == 1
    t = t.replace(old, 'chip_pool_pkg::ym3526_i_t ym_raw;\nassign ym_raw = is_t1 ?')
    old = 'ym3526sv_fleet #(.TYPE(2)) ym3526_0'
    assert t.count(old) == 1
    t = t.replace(old, """logic ym_cs_q, ym_we_q, ym_a0_q;
logic [7:0] ym_din_q;
always_ff @(posedge clk) begin
    ym_cs_q  <= ym_raw.cs_n;
    ym_we_q  <= ym_raw.we_n;
    ym_a0_q  <= ym_raw.a0;
    ym_din_q <= ym_raw.din;
end
always_comb begin
    ym3526_0_i      = ym_raw;
    ym3526_0_i.cs_n = ym_cs_q;
    ym3526_0_i.we_n = ym_we_q;
    ym3526_0_i.a0   = ym_a0_q;
    ym3526_0_i.din  = ym_din_q;
end
""" + old)
    # T80 state only advances on its clock enable (12 or 20 clocks apart); NMI edge detectors run every clock
    open(os.path.join(core, 'core_constraints.sdc'), 'a').write("""
set t80 [remove_from_collection [get_registers {*t80sv_core:u0|*}] [get_registers {*t80sv_core:u0|*NMI* *t80sv_core:u0|*RST75* *t80sv_core:u0|*TRAP*}]]
set_multicycle_path -setup -end -from $t80 -to $t80 2
set_multicycle_path -hold -end -from $t80 -to $t80 1
""")
open(os.path.join(core, 'toaplan68k_dispatcher.sv'), 'w').write(t)
print('project ready', half)

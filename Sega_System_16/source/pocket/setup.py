# setup.py a|b : assemble the Quartus project for System 16A (a) or 16B (b)
import os, shutil, re, sys
p = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(p); src = os.path.join(root, 'src')
ref = os.path.join(root, '..', 'PACMAN_POCKET_BAZFRAME_P001', 'out', 'outfoxies_p001', 'rel', 'repo', 'Chack_n_Pop', 'apf', 'src', 'fpga')
half = sys.argv[1]
name, off = {'a': ('System 16A', 'is_s16b'), 'b': ('System 16B', 'is_s16a')}[half]
prj = os.path.join(p, 'fpga_' + half); core = os.path.join(prj, 'core'); os.makedirs(core, exist_ok=True)
shutil.copytree(os.path.join(ref, 'apf'), os.path.join(prj, 'apf'), dirs_exist_ok=True)
shutil.copy(os.path.join(ref, 'core', 'core_bridge_cmd.v'), core)
shutil.copy(os.path.join(ref, 'ap_core.qpf'), prj)
up = open(os.path.join(src, 'Arcade-SegaSystem16.sv')).read().replace('\r\n', '\n')
def cut(a, b):
    i = up.index(a); return up[i:up.index(b, i)]
config = cut('reg [7:0] game_var ', 'wire game_vert')
controls = cut('wire [3:0] dir1_raw', 'wire [23:0] rgb_out;')
n = controls.count('.dip_bytes(dip_bytes_flat)'); assert n == 1
controls = controls.replace('.dip_bytes(dip_bytes_flat)', ".dip_bytes(dip_bytes_flat ^ {48'd0, dips})")
controls = re.sub(r'\bvblank\b(?!\()', 'bvbl', controls).replace('.bvbl(', '.vblank(')
top = open(os.path.join(ref, 'core', 'core_top.v')).read()
head = top[:top.index('wire reset_n,boot_done')]
head = re.sub(r'(?m)^assign (bridge_endian_little|user1|dram_).*\n', '', head)
body = open(os.path.join(p, 'pocket_body.sv')).read().replace('__HALF__', name).replace('__CONFIG__', config).replace('__CONTROLS__', controls)
open(os.path.join(core, 'core_top.sv'), 'w').write(head + body)
for f in ('ddram_sdram.sv', 'core_constraints.sdc'): shutil.copy(os.path.join(p, f), core)
qsf = open(os.path.join(ref, 'ap_core.qsf')).read().splitlines()
drop = re.compile(r'(_FILE|SEARCH_PATH)\s')
qsf = [l for l in qsf if not drop.search(l) or 'apf/apf.qip' in l]
for l in open(os.path.join(src, 'files.qip')):
    m = re.match(r'set_global_assignment -name (\S+_FILE) (rtl/\S+)', l.strip())
    if m and not re.search(r'(pause\.v|nvram\.v|rtl/art/|ddr_arb)', m[2]):
        f = '../../src/' + m[2]
        if m[2].endswith('segasystem16_dispatcher.sv'): f = 'core/segasystem16_dispatcher.sv'
        qsf.append(f'set_global_assignment -name {m[1]} {f}')
qsf += ['set_global_assignment -name VHDL_INPUT_VERSION VHDL_2008',
        'set_global_assignment -name SYSTEMVERILOG_FILE core/core_top.sv',
        'set_global_assignment -name VERILOG_FILE core/core_bridge_cmd.v',
        'set_global_assignment -name SYSTEMVERILOG_FILE core/ddram_sdram.sv',
        'set_global_assignment -name SDC_FILE core/core_constraints.sdc',
        'set_global_assignment -name SEARCH_PATH ../../src', 'set_global_assignment -name GENERATE_RBF_FILE ON',
        'set_instance_assignment -name FAST_INPUT_REGISTER ON -to dram_dq[*]',
        'set_instance_assignment -name FAST_OUTPUT_ENABLE_REGISTER ON -to dram_dq[*]']
qsf += [f'set_instance_assignment -name FAST_OUTPUT_REGISTER ON -to {n}' for n in
        ('dram_dq[*]', 'dram_a[*]', 'dram_ba[*]', 'dram_dqm[*]', 'dram_ras_n', 'dram_cas_n', 'dram_we_n')]
if half == 'b': qsf.append('set_global_assignment -name SEED 2')   # timing closes with SEED 2
open(os.path.join(prj, 'ap_core.qsf'), 'w').write('\n'.join(qsf) + '\n')
t = open(os.path.join(src, 'rtl', 'segasystem16_dispatcher.sv')).read()
t, n = re.subn(rf'(wire {off}\s*= )[^;]*;', r"\g<1>1'b0;", t); assert n == 1
open(os.path.join(core, 'segasystem16_dispatcher.sv'), 'w').write(t)
print('project ready', half)

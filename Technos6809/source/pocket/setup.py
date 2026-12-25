# run from TECHNOS6809_POCKET\pocket with Windows or VM python: assembles the Quartus project
import os, shutil, re, glob, sys
root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
ref = os.path.join(root, '..', 'PACMAN_POCKET_BAZFRAME_P001', 'out', 'outfoxies_p001', 'rel', 'repo', 'Chack_n_Pop', 'apf', 'src', 'fpga')
# usage: setup.py a|b  (a = dd, d2, cg boards; b = xs, bl)
half = sys.argv[1]; boards = {'a': ('dd',), 'b': ('xs', 'bl'), 'c': ('d2', 'cg')}[half]
prj = os.path.join(root, 'pocket', 'fpga_' + half); core = os.path.join(prj, 'core'); os.makedirs(core, exist_ok=True)
shutil.copytree(os.path.join(ref, 'apf'), os.path.join(prj, 'apf'), dirs_exist_ok=True)
shutil.copy(os.path.join(ref, 'core', 'core_bridge_cmd.v'), core)
shutil.copy(os.path.join(ref, 'ap_core.qpf'), prj)
p = os.path.join(root, 'pocket')
top = open(os.path.join(ref, 'core', 'core_top.v')).read()
head = top[:top.index('wire reset_n,boot_done')]
head = re.sub(r'(?m)^assign (bridge_endian_little|user1|dram_).*\n', '', head)
open(os.path.join(core, 'core_top.sv'), 'w').write(head + open(os.path.join(p, 'pocket_body.sv')).read())
for f in ('ddram_sdram.sv', 'core_constraints.sdc'): shutil.copy(os.path.join(p, f), core)
qsf = open(os.path.join(ref, 'ap_core.qsf')).read().splitlines()
drop = re.compile(r'(_FILE|SEARCH_PATH)\s')
qsf = [l for l in qsf if not drop.search(l) or 'apf/apf.qip' in l]
for l in open(os.path.join(root, 'src', 'files.qip')):
    m = re.match(r'set_global_assignment -name (\S+_FILE) (rtl/\S+)', l.strip())
    if m and not re.search(r'(pause\.v|hiscore\.v|artwork|art_resample|png_decode|inflate|ddr_arb)', m[2]):
        f = '../../src/' + m[2]
        if m[2].endswith('technos6809_dispatcher.sv'): f = 'core/technos6809_dispatcher.sv'
        if m[2].endswith('okim6295.sv'): f = '../okim6295.sv'   # timing-patched copy
        qsf.append(f'set_global_assignment -name {m[1]} {f}')
qsf += ['set_global_assignment -name VHDL_INPUT_VERSION VHDL_2008',
        'set_global_assignment -name SYSTEMVERILOG_FILE core/core_top.sv',
        'set_global_assignment -name VERILOG_FILE core/core_bridge_cmd.v',
        'set_global_assignment -name SYSTEMVERILOG_FILE core/ddram_sdram.sv',
        'set_global_assignment -name SDC_FILE core/core_constraints.sdc',
        'set_global_assignment -name SEARCH_PATH ../../src', 'set_global_assignment -name GENERATE_RBF_FILE ON']
open(os.path.join(prj, 'ap_core.qsf'), 'w').write('\n'.join(qsf) + '\n')
t = open(os.path.join(root, 'src', 'rtl', 'technos6809_dispatcher.sv')).read()
for b in ('tc', 'dd', 'd2', 'cg', 'xs', 'bl'):
    if b not in boards:
        t, n = re.subn(rf'(wire is_{b} = )[^;]*;', r"\g<1>1'b0;", t); assert n == 1, b
open(os.path.join(core, 'technos6809_dispatcher.sv'), 'w').write(t)
print('project ready', half, boards)

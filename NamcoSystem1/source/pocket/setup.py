# run from NAMCOS1_POCKET\pocket: setup.py ns1|ns86  (assembles that bitstream's Quartus project)
import os, shutil, re, sys
root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
ref = os.path.join(root, '..', 'PACMAN_POCKET_BAZFRAME_P001', 'out', 'outfoxies_p001', 'rel', 'repo', 'Chack_n_Pop', 'apf', 'src', 'fpga')
half = sys.argv[1]; off = {'ns1': ('tc', 'ns86'), 'ns86': ('tc', 'ns1')}[half]
prj = os.path.join(root, 'pocket', 'fpga_' + half); core = os.path.join(prj, 'core'); os.makedirs(core, exist_ok=True)
shutil.copytree(os.path.join(ref, 'apf'), os.path.join(prj, 'apf'), dirs_exist_ok=True)
shutil.copy(os.path.join(ref, 'core', 'core_bridge_cmd.v'), core)
shutil.copy(os.path.join(ref, 'ap_core.qpf'), prj)
p = os.path.join(root, 'pocket')
top = open(os.path.join(ref, 'core', 'core_top.v')).read()
head = top[:top.index('wire reset_n,boot_done')]
head = re.sub(r'(?m)^assign (bridge_endian_little|user1|dram_).*\n', '', head)
open(os.path.join(core, 'core_top.sv'), 'w').write(head + open(os.path.join(p, 'pocket_body.sv')).read())
for f in ('sdram_bank.sv', 'pocket_vout.sv', 'core_constraints.sdc'): shutil.copy(os.path.join(p, f), core)
qsf = open(os.path.join(ref, 'ap_core.qsf')).read().splitlines()
drop = re.compile(r'(_FILE|SEARCH_PATH)\s')
qsf = [l for l in qsf if not drop.search(l) or 'apf/apf.qip' in l]
for l in open(os.path.join(root, 'upstream', 'files.qip')):
    m = re.match(r'set_global_assignment -name (\S+_FILE) (rtl/\S+)', l.strip())
    if m and not re.search(r'(pause\.v|hiscore\.v|nvram\.v|artwork|art_resample|png_decode|inflate|ddr_arb)', m[2]):
        f = '../../upstream/' + m[2]
        if m[2].endswith('namcosystem1_dispatcher.sv'): f = 'core/namcosystem1_dispatcher.sv'
        if m[2].endswith('namcos1_sprite.sv'): f = 'core/namcos1_sprite.sv'   # timing-patched copy
        qsf.append(f'set_global_assignment -name {m[1]} {f}')
qsf += ['set_global_assignment -name VHDL_INPUT_VERSION VHDL_2008',
        'set_global_assignment -name SYSTEMVERILOG_FILE core/core_top.sv',
        'set_global_assignment -name VERILOG_FILE core/core_bridge_cmd.v',
        'set_global_assignment -name SYSTEMVERILOG_FILE core/sdram_bank.sv',
        'set_global_assignment -name SYSTEMVERILOG_FILE core/pocket_vout.sv',
        'set_global_assignment -name SDC_FILE core/core_constraints.sdc',
        'set_global_assignment -name SEARCH_PATH ../../upstream', 'set_global_assignment -name GENERATE_RBF_FILE ON']
for a, pin in [('FAST_INPUT_REGISTER', 'dram_dq[*]'), ('FAST_OUTPUT_REGISTER', 'dram_dq[*]'), ('FAST_OUTPUT_ENABLE_REGISTER', 'dram_dq[*]'),
               ('FAST_OUTPUT_REGISTER', 'dram_a[*]'), ('FAST_OUTPUT_REGISTER', 'dram_ba[*]'), ('FAST_OUTPUT_REGISTER', 'dram_dqm[*]'),
               ('FAST_OUTPUT_REGISTER', 'dram_ras_n'), ('FAST_OUTPUT_REGISTER', 'dram_cas_n'), ('FAST_OUTPUT_REGISTER', 'dram_we_n')]:
    qsf.append(f'set_instance_assignment -name {a} ON -to {pin}')
if half == 'ns1': qsf.append('set_global_assignment -name SEED 2')   # closes timing
open(os.path.join(prj, 'ap_core.qsf'), 'w').write('\n'.join(qsf) + '\n')
t = open(os.path.join(root, 'upstream', 'rtl', 'namcosystem1_dispatcher.sv')).read()
for b in off:
    t, n = re.subn(rf'(wire is_{b} +=)[^;]*;', r"\g<1> 1'b0;", t); assert n == 1, b
t, n = re.subn(rf'(wire is_{half} +=)[^;]*;', r"\g<1> 1'b1;", t); assert n == 1, half
open(os.path.join(core, 'namcosystem1_dispatcher.sv'), 'w').write(t)
import subprocess
subprocess.run([sys.executable, os.path.join(p, 'patch_sprite.py'), os.path.join(root, 'upstream', 'rtl', 'rodimus', 'namcos1_sprite', 'namcos1_sprite.sv'), os.path.join(core, 'namcos1_sprite.sv')], check=True)
print('project ready', half)

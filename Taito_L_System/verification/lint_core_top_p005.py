from pathlib import Path
import re, subprocess, os, sys
p=Path(__file__).parent;c=p/'candidate_P005';u=p/'upstream'
v=p/'verification';v.mkdir(exist_ok=True)
stub=v/'pll_stub.sv'
stub.write_text('''module altera_pll #(parameter fractional_vco_multiplier="", reference_clock_frequency="", operation_mode="", number_of_clocks=1, output_clock_frequency0="", phase_shift0="", duty_cycle0=50,output_clock_frequency1="",phase_shift1="",duty_cycle1=50,pll_type="",pll_subtype="")(input refclk,rst,fbclk,output [number_of_clocks-1:0] outclk,output locked,fboutclk); assign outclk={number_of_clocks{refclk}};assign locked=!rst;assign fboutclk=0;endmodule
''')
files=[]
for line in (c/'game_files.qip').read_text().splitlines():
    parts=line.split();f=(c/parts[-1]).resolve()
    if f.suffix=='.qip':
        for l in f.read_text().splitlines():
            m=re.search(r'quartus\(qip_path\)\s+(\S+)\s*\]',l)
            if m:
                candidate=f.parent/m[1].strip('"')
                if candidate.suffix in ('.v','.sv'):files.append(candidate)
    else:files.append(f)
for name in ['m62_apf_stream.sv','m62_apf_util.sv','taitol_pocket_glue.sv','taitol_pause.sv']:files.append(c/'core'/name)
files.append(stub)
files.extend([c/'core/core_top.v',c/'core/core_bridge_cmd.v',v/'mf_datatable_sim.v',c/'apf/common.v'])
for f in files:assert f.is_file(),f
args=['C:/msys64/mingw64/bin/verilator_bin.exe','--lint-only','--top-module','core_top','-Wno-fatal','-I'+str(u/'modules/jt680x'),'-I'+str(u/'modules/jt12'),'-I'+str(u/'modules/jt12/adpcm')]+[str(f) for f in files]
env=dict(os.environ);env['PATH']='C:/msys64/mingw64/bin;C:/msys64/usr/bin;'+env['PATH'];env['VERILATOR_ROOT']='C:/msys64/mingw64/share/verilator'
with (v/'lint_core_top_P005.log').open('w') as log:
    r=subprocess.run(args,cwd=c,env=env,stdout=log,stderr=subprocess.STDOUT)
print('Files',len(files),'lint exit',r.returncode)
sys.exit(r.returncode)




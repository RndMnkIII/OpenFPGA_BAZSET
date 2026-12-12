from pathlib import Path
import subprocess,os,sys,re,json,tempfile
p=Path(__file__).parent;c=p/'candidate_P005';u=p/'upstream';v=p/'verification'
sys.path.insert(0,str(u/'tools'));from mra_build import build
r=p.parent.parent/'Shared Resources'/'roms'
env=dict(os.environ);env['PATH']='C:/msys64/mingw64/bin;C:/msys64/usr/bin;'+env['PATH'];env['VERILATOR_ROOT']='C:/msys64/mingw64/share/verilator'
tb=v/'tb_system_memory_p005.sv'
tb.write_text((u/'sim/tb_system_top.sv').read_text().replace(".rd_late(1'b0)",".rd_late(1'b1)").replace('.PHASE_LAG(0)','.PHASE_LAG(1)').replace('.rst(rst), .vid_rst(vid_rst)',".rst(rst), .pause(1'b0), .vid_rst(vid_rst)"))
t=tb.read_text()
t=t.replace('u_core.u_board.u_sub.u_rom.mem[idx[15:0]] = val[7:0];','// Sub Z80 ROM is now in the physical SDRAM image already preloaded above.')
t=t.replace("return {24'd0, u_core.u_vcore.u_vmem.u_vram.mem[i[15:0]]};",'''case (i[15:14])
  2'd1:return {24'd0,u_core.u_vcore.u_vmem.vram_bank[1].bank_ram.mem[i[13:0]]};
  2'd2:return {24'd0,u_core.u_vcore.u_vmem.vram_bank[2].bank_ram.mem[i[13:0]]};
  2'd3:return {24'd0,u_core.u_vcore.u_vmem.vram_bank[3].bank_ram.mem[i[13:0]]};
  default:return 0;
endcase''')
tb.write_text(t)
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
cpp=v/'tb_system_memory_p005.cpp'
cpp.write_text('#define DPI_DLLISPEC\n'+(u/'sim/tb_system.cpp').read_text()+'\ndouble sc_time_stamp(){return 0;}\n')
obj=v/'obj_boot_p005'
cmd=['C:/msys64/mingw64/bin/verilator_bin.exe','--cc','--exe','--build','-j','2','-O3','--x-assign','fast','--x-initial','fast','-CFLAGS','-O2 -D_GLIBCXX_USE_CXX11_ABI=0','--top-module','tb_system_top','--Mdir',str(obj),'-Wno-fatal','-Wno-BLKANDNBLK','-I'+str(u/'modules/jt680x')]+list(map(str,files))+[str(u/'sim/sdram_model.sv'),str(tb),str(cpp)]
with (v/'boot_build_P005.log').open('w') as f:q=subprocess.run(cmd,env=env,cwd=u,stdout=f,stderr=subprocess.STDOUT)
print('boot build exit',q.returncode,flush=True)
if q.returncode:print((v/'boot_build_P005.log').read_text()[-3000:]);sys.exit(q.returncode)
exe=obj/'Vtb_system_top.exe'
for game in ['kurikint','evilston','tubeit','raimais']:
    path=next(x for x in (u/'mra').glob('*.mra') if __import__('xml.etree.ElementTree',fromlist=['parse']).parse(x).getroot().findtext('setname')==game)
    g=__import__('xml.etree.ElementTree',fromlist=['parse']).parse(path).getroot()
    names=g.find("rom[@index='0']").get('zip').split('|')
    image,_=build(str(path),'|'.join(str(r/x) for x in names if (r/x).exists()))
    a,b=g.find('switches').get('default').split(',')[:2]
    with tempfile.TemporaryDirectory(prefix='taitol_boot_') as t:
        f=Path(t)/'game.rom';f.write_bytes(image)
        log=v/('boot_'+game+'_P005.log')
        args=[str(exe),str(f),'8',str(Path(t)/game),'+every=8','+dswa='+a,'+dswb='+b]
        with log.open('w') as out:q=subprocess.run(args,env=env,cwd=u,stdout=out,stderr=subprocess.STDOUT,timeout=240)
        print(game,q.returncode,'|',log.read_text()[-350:].replace('\n',' | '),flush=True)
        if q.returncode:sys.exit(q.returncode)




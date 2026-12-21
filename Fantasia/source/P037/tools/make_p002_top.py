from pathlib import Path
import re
p=Path.cwd()
q=p.parent.parent/'Qix_Pocket/P036_OWNER_TEST_BUILD/core/core_top.sv'
decl=q.read_text(encoding='utf-8-sig').split('module core_top (',1)[1].split(');',1)[0]
ports=[re.sub(r'\s+',' ',x.split('//',1)[0].strip()) for x in decl.splitlines() if re.match(r'\s*(input|output|inout)\s',x)]
actual=(p/'reference/APF_QIX_P036/apf_top.v').read_text(encoding='utf-8-sig').split('core_top ic (',1)[1].split(');',1)[0]
a=set(re.findall(r'\.\s*(\w+)\s*\(',actual))
b={re.search(r'(\w+)\s*,?$',x)[1] for x in ports}
assert a==b,(a-b,b-a)
(p/'core').mkdir(exist_ok=True)
suffix=(p/'tools/p002_top_wiring.txt').read_text(encoding='utf-8')
(p/'core/core_top.sv').write_text('// SPDX-License-Identifier: GPL-3.0-only\n// Independent EXPRO02 wiring. APF generic port names and directions checked\n// against locally provided vendor APF top-level instantiation; no Qix game logic.\n`default_nettype none\nmodule core_top (\n'+'\n'.join(' '+x for x in ports)+'\n);\n'+suffix,encoding='utf-8')
print(len(ports),'APF ports matched exact instantiation')

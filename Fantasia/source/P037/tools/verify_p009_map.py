"""Read-only P009 map guard. Actual phase candidate names still unproven."""
from pathlib import Path
import sys
from p009_common import *
root=Path.cwd().resolve()
require(root.name=='P009' and root.parent.name=='EXPRO02_Pocket' and len(sys.argv)==4 and sys.argv[3] in ('pre','post'),'Wrong P009 guard invocation')
checksha(existing(root,APPROVAL),sys.argv[2]);m=verify(root,sys.argv[1])
require(m['approval_sha256']==sys.argv[2],'Approval digest mismatch')
if sys.argv[3]=='pre':require(not any((root/d).exists() for d in ('db','incremental_db','output_files')),'No stale MAP DB or retry')
print('P009 exact PHASE_AWARE_MAP_ONLY guard PASS',sys.argv[3])

from p010_common import *
import sys
root=Path.cwd().resolve()
req(root.name=='P010' and root.parent.name=='EXPRO02_Pocket' and len(sys.argv)==4 and sys.argv[3] in ('pre','post'),'Wrong guard invocation')
checksha(existing(root,APPROVAL),sys.argv[2]);m=verify(root,sys.argv[1])
req(m['approval_sha256']==sys.argv[2],'Approval mismatch')
if sys.argv[3]=='pre':req(not any((root/d).exists() for d in ('db','incremental_db','output_files')),'Clean MAP DB required, no automatic retry')
print('P010 exact source/evidence MAP-only guard PASS',sys.argv[3])

from p011_common import *
import sys
root=Path.cwd().resolve()
req(root.name=='P011' and root.parent.name=='EXPRO02_Pocket' and len(sys.argv)==4 and sys.argv[3] in ('pre','post'),'Wrong guard invocation')
checksha(existing(root,APPROVAL),sys.argv[2]);m=verify(root,sys.argv[1]);req(m['approval_sha256']==sys.argv[2],'Wrong proof digest')
if sys.argv[3]=='pre':req(not any((root/d).exists() for d in ('db','incremental_db','output_files','verification/map_once','verification/fit_once','verification/mapped_base_active_once')),'Clean MAP DB/receipts required')
print('P011 exact history drain reviewed source, MAP-only guard PASS',sys.argv[3])

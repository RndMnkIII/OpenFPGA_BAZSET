"""P008 MAP guard — source/evidence integrity only. No vendor execution."""
from pathlib import Path
import sys
from p008_lock_common import *
def main():
    require(len(sys.argv)==4 and sys.argv[3] in ('pre','post'),'Usage: source-lock-sha binding-approval-sha pre|post')
    root=Path.cwd().resolve()
    require(root.name=='P008' and root.parent.name=='EXPRO02_Pocket','Wrong candidate; draft cannot run in scratch')
    checksha(existing(root,APPROVAL),sys.argv[2])
    lock=verify_candidate(root,sys.argv[1])
    require(lock['binding_approval_sha256']==sys.argv[2],'Approval digest mismatch')
    if sys.argv[3]=='pre':
        require(not any((root/d).exists() for d in ('db','incremental_db','output_files')),'Unclean predecessor or partial MAP database; never retry automatically')
    print('P008 MAP guard PASS '+sys.argv[3]+'; no FIT/STA/ASM authority')
if __name__=='__main__':main()

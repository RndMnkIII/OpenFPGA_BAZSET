import sqlite3
from pathlib import Path
p=Path.home()/'Desktop/MisterCores/BAZSET/_BAZSET_STANDARDS/evidence/stage_resource_history_v1.sqlite3'
c=sqlite3.connect(f'{p.as_uri()}?mode=ro',uri=True)
for n,ddl in c.execute("select name,sql from sqlite_master where type='table'"):
 print(n,ddl[:1600])

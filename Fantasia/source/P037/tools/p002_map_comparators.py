import sqlite3,json
from pathlib import Path
p=Path.home()/'Desktop/MisterCores/BAZSET/_BAZSET_STANDARDS/evidence/stage_resource_history_v1.sqlite3'
c=sqlite3.connect(f'{p.as_uri()}?mode=ro',uri=True);c.row_factory=sqlite3.Row
rows=[dict(x) for x in c.execute("SELECT project,stage,family,source,flags,tool,evidence,rss,private,elapsed,samples,profile_path,terminal_path,profile_hash FROM stage WHERE upper(stage)='MAP' ORDER BY recorded_utc DESC LIMIT 35")]
print(json.dumps(rows,indent=2))

"""Run from godot after streets.py. Resolve building associations once, outside the mobile game."""
import json
from pathlib import Path
from scipy.spatial import cKDTree
nodes,_,chunks,_=json.loads(Path('atlas.json').read_text())
names,ids,*_=json.loads(Path('streets.json').read_text())
photos=json.loads(Path('streets_photo.json').read_text())
index=cKDTree(nodes)
out={}
for key,(_,houses) in chunks.items():
 if not houses:continue
 distances,nearest=index.query([h[:2] for h in houses])
 out[key]=[photos.get(names[ids[i]],[""])[0] if d<32 and ids[i]>=0 else "" for d,i in zip(distances,nearest)]
Path('frontages.json').write_text(json.dumps(out,separators=(',',':')))

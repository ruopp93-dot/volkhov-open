import json,collections
from pathlib import Path
p=Path('V2/game/index.json')
d=json.loads(p.read_text(encoding='utf8'))
track=d['tracks'];cnt=collections.Counter(tuple(v) for _,points,_ in track for v in points)
out=[]
for wid,pts,el in track:
 begin=0
 for i in range(1,len(pts)):
  if cnt[tuple(pts[i])]>1 or i==len(pts)-1:
   out.append([wid,pts[begin:i+1],el]);begin=i
d['tracks']=out
p.write_text(json.dumps(d,ensure_ascii=False,separators=(',',':')),encoding='utf8')

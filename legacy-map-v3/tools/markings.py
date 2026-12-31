import json,numpy as np,struct
from pathlib import Path
terrain=json.loads(Path('V2/game/index.json').read_text(encoding="utf-8"))
z=np.array(terrain['terrain'])
exec('def H'+Path('city.py').read_text().split('def H')[1].split('def tri')[0])
p=Path('V3/Urban.glb')
raw=bytearray(p.read_bytes());n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n])
m=next(obj for obj in d['meshes'] if obj['name']=='Stripe')
a=d['accessors'][m['primitives'][0]['attributes']['POSITION']]
start=d['bufferViews'][a['bufferView']]['byteOffset']+28+n
v=np.frombuffer(raw,'<f4',a['count']*3,start).reshape(-1,3)
g=H(v[:,[0,2]]*[1,-1]);dh=v[:,1]-g;ok=dh<.6
v[ok,1]=g[ok]+.194
a['min']=v.min(0).tolist();a['max']=v.max(0).tolist()
j=json.dumps(d).encode();j+=b' '*(-len(j)%4)
p.write_bytes(struct.pack('<4sIII4s',b'glTF',2,len(raw)-n+len(j),len(j),b'JSON')+j+raw[20+n:])

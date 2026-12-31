import os,json,struct,math,collections,glob,csv
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree
g=Path('V2/game')
with open(g/'Novgorod.glb','rb') as f:
 magic,ver,n,size,tag=struct.unpack('<4sIII4s',f.read(20));assert n==(g/'Novgorod.glb').stat().st_size
 d=json.loads(f.read(size));f.read(8);raw=f.read()
def read(a):
 a=d['accessors'][a];b=d['bufferViews'][a['bufferView']]
 return np.frombuffer(raw,'<f4' if a['componentType']==5126 else '<u4',b['byteLength']//4,b['byteOffset'])
count=0
for mesh in d['meshes']:
 p=mesh['primitives'][0];v=read(p['attributes']['POSITION']).reshape(-1,3);ids=read(p['indices'])
 assert np.isfinite(v).all() and ids.max()<len(v)
 count+=len(ids)//3
print('Triangles',count,'meshes',len(d['meshes']),'embedded maps',len(d['images']))
j=json.loads((g/'index.json').read_text(encoding='utf8'))
for i,k in j['cells']:assert (g/('cells/%d_%d.json'%(i,k))).exists()
print('cells',len(j['cells']),'address and name records',len(j['addresses']))
t=j['tracks'];ends=[];length=0;bad=0;points=[];types=collections.Counter()
for _,line,elec in t:
 a=np.array(line);ends.extend([a[0],a[-1]]);points.extend(a);types[elec]+=1
 lengths=np.linalg.norm(np.diff(a,axis=0),axis=1);length+=sum(lengths);bad+=int((lengths<.001).sum())
print('Path3D',len(t),'length_m',round(length,1),'zero length',bad,'electrification',types)
print('Ends without another end in 0.4m',sum(cKDTree(ends).query(ends,k=2)[0][:,1]>.4),'of',len(ends))
print('Ends with no other point in 0.4m',sum(cKDTree(points).query(ends,k=2)[0][:,1]>.4))
print('Components may terminate at yards, boundaries or internal switches.')
with open('V2/places.csv','w',encoding='utf-8-sig',newline='') as f:
 w=csv.writer(f);w.writerow(['Объект','Широта','Долгота','Восток, м','Север, м','Отметка сцены, м','Статус'])
 for name,x,y,h in j['places']:w.writerow([name,round(58.521+y/111320,7),round(31.275+x/(111320*math.cos(math.radians(58.521))),7),x,y,h,'Условная реконструкция / OSM'])

"""Generate view cells and protect the complete road graph, including junctions."""
import json, math
from pathlib import Path
from collections import defaultdict
import shapely as sh
import numpy as np
def read(n):return json.loads(Path(n+'.json').read_text())
nodes,edges,tiles,places=read('atlas')
labels,ids,kinds,_=read('streets')
styles=read('streets_photo')
fronts=read('frontages')
points=np.asarray(nodes)
roads=points[np.array(edges)]
tree=sh.STRtree(sh.linestrings(roads))
cells=defaultdict(lambda:[[],[],[],0])
def cell(p):
 return cells[f'{math.floor(p[0]/16)},{math.floor(p[1]/16)}']
def serial(p):return [round(float(x),4) for x in p]
def extents(o,ax,w,d):
 k=np.floor(o/16)*16+8
 r=np.abs(o-k)+np.abs(ax)*w*.5+np.abs(ax[::-1])*d*.5
 c=cell(o)
 c[3]=max(c[3],math.ceil(max(r)+.5))
def poly(o,u,w,d):
 v=np.array([u[1],-u[0]])
 return sh.Polygon([o+u*w*x+v*d*y for x,y in [(-.5,-.5),(-.5,.5),(.5,.5),(.5,-.5)]])
def safe(geom):
 return not len(tree.query(geom,predicate='dwithin',distance=1.18))
delta=roads[:,1]-roads[:,0]
length=np.linalg.norm(delta,axis=1)
u=delta/length[:,None]
v=np.stack((u[:,1],-u[:,0]),axis=1)
mid=roads.mean(axis=1)
curb=np.array([2.28 if i>=0 and styles.get(labels[i],[''])[0]=='wide' else 1.64 for i in [ids[a] for a,b in edges]])
flags=np.zeros(len(edges),dtype=int)
def allow(bit,geom,padding):
 blocked=tree.query(geom,predicate='dwithin',distance=1.18+padding)[0]
 ok=np.ones(len(edges),dtype=bool)
 ok[blocked]=False
 flags[ok]+=bit
allow(1,sh.points(mid+v*(curb+.53)[:,None]),.16)
allow(2,sh.linestrings(roads-v[:,None,:]*1.58),.12)
allow(4,sh.points(roads[:,0]+v*1.5),.09)
allow(8,sh.linestrings(roads+v[:,None,:]*1.59),.12)
allow(16,sh.linestrings(roads-v[:,None,:]*1.59),.12)
base=mid+v*curb[:,None]
allow(32,sh.points(base),.16)
allow(64,sh.linestrings(np.stack((base-u*.94,base+u*.94),axis=1)),.27)
for i,p in enumerate(mid):
 cell(p)[0].append([i,int(flags[i])])
 cell(p)[3]=max(9,cell(p)[3],math.ceil(max(abs(p%16-8)+abs(delta[i])*.5)+3.6))
skipped=scaled=0
for k,(_,houses) in tiles.items():
 for j,h in enumerate(houses):
  x,z,w,d,height,angle=h
  o=np.array([x,z]);axis=np.array([math.cos(angle),math.sin(angle)])
  for factor in [1,.92,.82,.7,.5]:
   if safe(poly(o,axis,w*factor+1.04,d*factor+1.04)):break
  else:
   skipped+=1
   continue
  scaled+=factor<1
  h[2]=w*factor;h[3]=d*factor
  cell(o)[1].append(h+[fronts[k][j]])
  extents(o,axis,h[2]+2,h[3]+2)
connected=defaultdict(list)
for a,b in edges:
 connected[a].append(b);connected[b].append(a)
shops=[]
for i,row in enumerate(places):
 n=row[2];a=points[n]
 for b in connected[n]:
  ax=points[b]-a;ax=ax/np.linalg.norm(ax)
  for sign in [1,-1]:
   side=np.array([ax[1],-ax[0]])*sign
   p=a+side*2.35
   if not safe(poly(p-side*.2,ax,3.,1.16)):continue
   if any(np.linalg.norm(p-q)<3.1 for q in shops):continue
   cell(p)[2].append([i,*serial(p),*serial(ax*sign)])
   extents(p,ax,3.3,1.8)
   shops.append(p)
   break
  else:continue
  break
quay=[]
for x in range(-23,25):
 if safe(sh.box(x-.18,-4.88,x+1.18,-4.5)):quay.append(x)
print('quay',quay,'scaled',scaled,'removed',skipped,'shops',len(shops),'cells',len(cells),'max',max(c[3] for c in cells.values()))
print('truck',safe(sh.box(5.65,-4.3,9.78,-2.14)))
Path('viewcells.json').write_text(json.dumps([cells,quay],separators=(',',':'),ensure_ascii=False,allow_nan=False))

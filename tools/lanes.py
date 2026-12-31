"""Bake foot paths, crossing links, driving lanes and V3 door approaches. Run from godot/ with city.zip."""
import json,sys,zlib,zipfile,struct
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
import shapely as sh
from v3_coords import project
def read(n):return json.loads(Path(n+'.json').read_text())
nodes,edges,_,places=read('atlas')
nodes=np.array(nodes)
cells,_,redirects=read('viewcells')
rows=np.array([r for c in cells.values() for r in c[0]],int)
labels,ids,kinds,_=read('streets')
styles=read('streets_photo')
pairs=np.array(edges)[rows[:,0]]
car=rows[:,2]==2
road=pairs[car]
wide=np.array([ids[i]>=0 and styles.get(labels[ids[i]],[''])[0]=='wide' for i in road[:,0]])
width=np.where(wide,2.1,1.46)
def largest(xy,links):
 _,cc=connected_components(coo_matrix((np.ones(len(links)),links.T),shape=(len(xy),len(xy))),directed=False)
 sizes=np.bincount(cc)
 print('components',len(links),sorted(sizes)[-6:])
 keep=cc==sizes.argmax()
 return xy[keep],(np.cumsum(keep)-1)[links[keep[links[:,0]]]]
cp,ce=largest(nodes,road)
city=json.loads(zipfile.ZipFile(sys.argv[1]).read('source/city.json'))
def ring(coords):
 x,y=np.array(coords).T
 return np.stack(project(x,-y),1)
buildings=[sh.Polygon(ring(b['footprint']),[ring(h) for h in b['holes']]) for b in city['buildings'] if b['base']<1 and not b['part']]
print('houses',len(buildings),'areas',str(city['areas'][:1])[:160])
houses=sh.STRtree(buildings)
axis=sh.linestrings(nodes[road])
roads=sh.STRtree(sh.buffer(axis,width,quad_segs=3))
# Merge road envelopes before outlining, so corners meet across tile boundaries.
border=sh.boundary(sh.simplify(sh.union_all(sh.buffer(axis,width+.81,quad_segs=3)),.19))
a,b=nodes[road].transpose(1,0,2)
length=np.linalg.norm(b-a,axis=1)
u=(b-a)/length[:,None]
v=np.stack([u[:,1],-u[:,0]],1)
cross=[]
degree=np.bincount(road.ravel())
for i in range(len(road)):
 if length[i]<4:continue
 for j in [0,1]:
  if degree[road[i,j]]==2 and (j==1 or i%4):continue
  if j==1 and length[i]<9:continue
  m=(a[i]+u[i]*min(length[i]/2,3.8)) if not j else (b[i]-u[i]*3.8)
  cross.append([m-v[i]*(width[i]+.95),m+v[i]*(width[i]+.95)])
lines=sh.node(sh.GeometryCollection([border,sh.multilinestrings(nodes[pairs[~car]]),sh.multilinestrings(cross)]))
coords,idx=sh.get_coordinates(lines,return_index=True)
segments=np.stack([coords[:-1],coords[1:]],1)[np.diff(idx)==0]
segments=segments[np.linalg.norm(np.diff(segments,axis=1)[:,0],axis=1)>.02]
# Remove any stretches running along asphalt, keep only transverse crossings.
lines=sh.linestrings(segments)
d=segments[:,1]-segments[:,0]
d/=np.linalg.norm(d,axis=1)[:,None]
i,j=roads.query(lines,predicate='intersects')
blocked=np.zeros(len(lines),bool)
blocked[i[np.abs(np.sum(d[i]*u[j],1))>.72]]=True
blocked[houses.query(lines,predicate='dwithin',distance=.14)[0]]=True
segments=segments[~blocked]
pts,index=np.unique(segments.reshape(-1,2).round(2),axis=0,return_inverse=True)
links=index.reshape(-1,2)
wp,we=largest(pts,links)
print('distance to walk',np.percentile(cKDTree(wp).query(nodes[np.unique(pairs)])[0],[50,95,99,100]))
# Remove short overshoots from cutting crossing bars against the sidewalk perimeter.
for _ in range(2):
 degree=np.bincount(we.ravel(),minlength=len(wp))
 we=we[~((degree[we].min(1)==1)&(np.linalg.norm(wp[we[:,0]]-wp[we[:,1]],axis=1)<.45))]
wp,we=largest(wp,we)
walk=cKDTree(wp)
# Use exactly the outward basis and position of the authored V3 door mesh.
doors=[]
with open('facades.v3bin','rb') as f:
 for pos,n,windows,count,*rest in read('facades').values():
  if count:
   f.seek(pos)
   doors.extend(np.frombuffer(zlib.decompress(f.read(n)),'<f4').reshape(-1,12)[windows:windows+count])
doors=np.array(doors)
doors=doors[(doors[:,7]>.24)&(doors[:,7]<1.05)]
p=doors[:,[3,11]]
normal=doors[:,[2,10]]
guest=p+normal*.44
stop=p+normal*1.12
ok=np.ones(len(p),bool)
# The moored ship Flagman has a building mesh but no accessible land entrance.
ok[(p[:,0]>-6)&(p[:,0]<20)&(p[:,1]<-5)&(p[:,1]>-17)]=False
porch=sh.linestrings(np.stack((guest,stop),1))
for tree,dist in [(houses,.19),(roads,.40)]:
 ok[tree.query(porch,predicate='dwithin',distance=dist)[0]]=False
attached=np.full(len(p),-1)
near=walk.query(stop,k=18)[1]
for j in range(18):
 ids0=np.flatnonzero(ok&(attached<0))
 ids0=ids0[np.linalg.norm(stop[ids0]-wp[near[ids0,j]],axis=1)<32]
 dest=near[ids0,j]
 test=sh.linestrings(np.stack((stop[ids0],wp[dest]),1))
 good=sh.length(test)<32
 for tree,dist in [(houses,.18),(roads,.14)]:
  good[tree.query(test,predicate='dwithin',distance=dist)[0]]=False
 attached[ids0[good]]=dest[good]
valid=attached>=0
D=np.column_stack([p[valid],normal[valid],attached[valid]])
print('accessible doors',len(D))
door_tree=cKDTree(D[:,:2])
orig=np.unique(pairs)
nearest=cKDTree(nodes[orig])
def addresses(points):return orig[nearest.query(points)[1]]
mapping=door_tree.query(nodes)[1]
shops=[]
used=set()
for idx,row in enumerate(places+[['Кофе 53','Кафе',38798,6.08,-.36]]):
 if idx>=165 and idx<len(places) and not any(w in (row[0]+' '+row[1]).lower() for w in ['магазин','пятёрочка','магнит','аптек','продукт','перекрёсток','дикси','супермаркет','цветы','лента']):continue
 xy=row[3:5] if idx<len(places) else [6.,12.]
 ds,keys=door_tree.query(xy,k=24)
 k=next((k for k in keys if k not in used),keys[0])
 used.add(k)
 shops.append([idx,k])
print('shops',len(shops),'shop distances',np.percentile([np.linalg.norm(D[k,:2]-places[i][3:5]) for i,k in shops[:-1]],[50,95,100]))
# Route the opposite end to a residential door rather than a shop counter.
residential=np.setdiff1d(np.arange(len(D)),list(used))
mapping=residential[cKDTree(D[residential,:2]).query(nodes)[1]]
# Mark every graph crossing. Walk surface is drawn below asphalt.
seg=wp[we]
inside=np.zeros(len(we),int)
inside[roads.query(sh.linestrings(seg),predicate='intersects')[0]]=1
print('zebras',inside.sum())
# Play spaces on clear courtyard lawns surrounded by homes.
lawns=np.array([item[:2] for cell in cells.values() for item in cell[4] if item[3]==0])
good=np.ones(len(lawns),bool)
for tree,r in [(houses,3.8),(roads,4.2),(sh.STRtree(sh.linestrings(seg)),3.45)]:
 good[tree.query(sh.points(lawns),predicate='dwithin',distance=r)[0]]=False
yards=[]
for x,y in lawns[good]:
 if len(houses.query(sh.Point(x,y),predicate='dwithin',distance=22))<3:continue
 if all((x-i)**2+(y-j)**2>35**2 for i,j in yards):yards.append((x,y))
print('playgrounds',len(yards))
# Portable packed arrays, no Python or GIS runtime needed on Android.
buffers=[]
def put(a,dtype='i'):
 buf=np.asarray(a,dtype='<'+dtype).tobytes()
 buffers.append(struct.pack('<I',len(buf))+buf)
for pts,links in [(wp,we),(cp,ce)]:
 put(pts,'f');put(links);put(addresses(pts))
put(inside);put(D,'f');put(mapping);put(shops);put(yards,'f')
# Only park where a clear short transfer to the sidewalk exists.
distance,foot=walk.query(cp,k=8)
park=np.full(len(cp),-1)
for j in range(8):
 valid=np.flatnonzero((distance[:,j]<4.6)&(park<0))
 tests=sh.linestrings(np.stack([cp[valid],wp[foot[valid,j]]],1))
 valid=np.delete(valid,np.unique(houses.query(tests,predicate='dwithin',distance=.15)[0]))
 park[valid]=foot[valid,j]
slots=np.flatnonzero(park>=0)
print("curb transfers",len(slots))
put(park);put(slots[cKDTree(wp[park[slots]]).query(wp)[1]])
put(walk.query(nodes)[1])
data=b''.join(buffers)
Path('lanes.bin').write_bytes(struct.pack('<I',len(data))+zlib.compress(data,9))
print('packed',Path('lanes.bin').stat().st_size)

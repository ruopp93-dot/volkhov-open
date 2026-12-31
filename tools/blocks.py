"""After visibility.py, add road widths and green areas from cached OSM tiles."""
import math,sys,random,json
from pathlib import Path
from collections import defaultdict, Counter
import mapbox_vector_tile as m
import shapely as sh
import numpy as np
rng=random.Random(107)
def read(n):return json.loads(Path(n+'.json').read_text())
nodes,edges,_,places=read('atlas')
cells,posts=read('viewcells')
assert all(len(c)==4 for c in cells.values()),"Run visibility.py first"
for c in cells.values():c.append([])
def cell(p):
 return cells.setdefault(f'{math.floor(p[0]/16)},{math.floor(p[1]/16)}',[[],[],[],10,[]])
def footprint(o,u,w,d):
 v=np.array([u[1],-u[0]])
 return sh.Polygon([o+u*w*x+v*d*y for x,y in [(-.5,-.5),(-.5,.5),(.5,.5),(.5,-.5)]])
land=defaultdict(list)
routes=[]; widths=[]
for i in range(9611,9619):
 for j in range(4884,4893):
  d=m.decode((Path(sys.argv[1])/f'{i}-{j}').read_bytes(),default_options={'y_coord_down':True})
  def at(p):
   x=(i-9614)*1024+p[0]/4-1749;y=(j-4888)*1024+p[1]/4-1709
   return ((.315*x-.949*y)*.42,(.949*x+.315*y)*.42)
  for layer in ['landuse','water','landcover','transportation']:
   for a in d.get(layer,{}).get('features',[]):
    g=a['geometry'];c=g['coordinates'];kind=a['properties'].get('class','')
    for v in (c if g['type'].startswith('Multi') else [c]):
     if layer=='transportation' and g['type'].endswith('LineString') and len(v)>1:
      if kind not in ['minor','service','track','path','tertiary','secondary','primary','trunk','motorway','pedestrian','unclassified']:continue
      routes.append(sh.LineString([at(x) for x in v]))
      widths.append(0 if kind in ['path','track','pedestrian'] else 1 if kind=='service' else 2)
     elif g['type'].endswith('Polygon') and len(v[0])>=4:
      poly=sh.Polygon([at(x) for x in v[0]],[[at(x) for x in hole] for hole in v[1:] if len(hole)>=4])
      if not poly.is_valid:poly=poly.buffer(0)
      land['water' if layer=='water' else kind].append(poly)
print({k:len(v) for k,v in land.items()},flush=True)
def index(types):
 return sh.STRtree([p for t in types.split() for p in land[t]])
water=index('water')
residential=index('residential commercial retail')
exclude=index('water wood forest grass park cemetery pitch school hospital industrial railway playground farmland wetland')
roads=np.array(nodes)[np.array(edges)]
street=sh.STRtree(sh.linestrings(roads))
mid=roads.mean(axis=1)
classes=np.array(widths)[sh.STRtree(routes).nearest(sh.points(mid))]
degree=Counter(k for pair in edges for k in pair)
boxes=[]; shops=[]
for c in cells.values():
 for entry in c[0]:
  i=entry[0];entry.extend([int(classes[i]),int(degree[edges[i][0]]>2)+2*int(degree[edges[i][1]]>2)])
 for x,z,w,d,h,angle,style in c[1]:
  boxes.append(footprint(np.array([x,z]),np.array([math.cos(angle),math.sin(angle)]),w,d))
 for _,x,z,ux,uz in c[2]:
  shops.append(footprint(np.array([x,z]),np.array([ux,uz]),3,1.5))
existing=sh.STRtree(boxes+shops)
added=defaultdict(list)
def key(p):return math.floor(p[0]/12),math.floor(p[1]/12)
def free(p,b):
 if len(existing.query(b,predicate='dwithin',distance=.9)):return False
 x,y=key(p)
 return not any(b.distance(q)<1.15 for i in range(x-1,x+2) for j in range(y-1,y+2) for q in added.get((i,j),[]))
def clear(p,b):
 return free(p,b) and not len(street.query(b,predicate='dwithin',distance=2.9))
count=Counter()
order=list(range(len(mid)));rng.shuffle(order)
# Planted verges and parked cars outside the travel corridors.
for i in order:
 a,b=roads[i];ax=b-a;length=np.linalg.norm(ax)
 if length<3.2:continue
 ax/=length
 side=np.array([ax[1],-ax[0]])
 for sign in [-1,1]:
  p=mid[i]+side*sign*rng.uniform(3.6,7.2)
  if abs(p[0])<31 and -90<p[1]<7:continue
  if p[1]<-2600 or len(water.query(sh.Point(p),predicate='dwithin',distance=1.3)):continue
  kind=rng.choice([0,0,0,1,1,2]) if classes[i]!=0 else rng.choice([0,0,1])
  w,d=[(1.7,1.7),(2.8,.85),(3.8,1.65)][kind]
  rect=footprint(p,ax,w,d)
  if not free(p,rect) or len(street.query(rect,predicate='dwithin',distance=2.35)):continue
  if kind==2 and not len(residential.query(sh.Point(p),predicate='within')):kind=1
  added[key(p)].append(rect)
  cell(p)[4].append([*np.round(p,2),round(math.atan2(ax[1],ax[0]),4),kind]);cell(p)[3]=max(cell(p)[3],11)
  count[kind]+=1
print(count,flush=True)
Path('viewcells.json').write_text(json.dumps([cells,posts],separators=(',',':'),ensure_ascii=False))

"""Generate city resources from cached OpenFreeMap z14 MVT tiles, filenames X-Y."""
import math,json,collections,sys,random
from pathlib import Path
import networkx as nx, mapbox_vector_tile as m
from shapely import LineString,Polygon,Point,STRtree,union_all,box
from PIL import Image,ImageDraw
random.seed(53)
tags=dict(zip('bank school hospital clinic museum theatre hotel university college supermarket library pharmacy florist government post_office arts_centre sports_centre books'.split(),'Банк Школа Больница Клиника Музей Театр Гостиница Университет Колледж Супермаркет Библиотека Аптека Цветы Учреждение Почта Культура Спорт Книжный'.split()))
venues=json.loads(Path('venues.gd').read_text().split('const DATA = ')[1].split('const REACHABLE')[0])
poi=[v[:4] for v in venues]
layers=collections.defaultdict(list)
for i in range(9611,9619):
 for j in range(4884,4893):
  d=m.decode((Path(sys.argv[1])/f'{i}-{j}').read_bytes(),default_options={'y_coord_down':True})
  def at(u,v):return ((i-9614)*1024+u/4,(j-4888)*1024+v/4)
  for layer,typ in [('poi','Point'),('building','Polygon'),('water','Polygon'),('landcover','Polygon'),('transportation','LineString')]:
   for a in d.get(layer,{}).get('features',[]):
    p=a['properties'];g=a['geometry'];c=g['coordinates']
    if not g['type'].endswith(typ):continue
    for v in (c if g['type'].startswith('Multi') else [c]):
     if layer=='poi':
      name=p.get('name:ru') or p.get('name')
      if name and p.get('subclass') in tags and all(0<=x<4096 for x in v):poi.append([name,tags[p['subclass']],*at(*v)])
     else:
      pts=[at(*q) for q in (v[0] if typ=='Polygon' else v)]
      layers[layer].append((pts,p))
roads=[]
for pts,p in layers['transportation']:
 if p.get('class') in ['minor','service','track','path','tertiary','secondary','primary','trunk','motorway','pedestrian','unclassified'] and len(pts)>1:
  roads.append(LineString(pts))
print('roads',len(roads),flush=True)
lines=union_all(roads,grid_size=.5)
G=nx.Graph()
for l in lines.geoms:
 co=list(l.simplify(.55).coords)
 for a,b in zip(co,co[1:]):
  if a!=b:G.add_edge(a,b)
G=G.subgraph(max(nx.connected_components(G),key=len))
print('graph',len(G),len(G.edges),flush=True)
def loc(p):
 x,y=p[0]-1749,p[1]-1709
 return [round((.315*x-.949*y)*.42,2),round((.949*x+.315*y)*.42,2)]
def key(x,y):return str(math.floor(x/64))+','+str(math.floor(y/64))
nodes=[];edges=[];index={}
def node(p):
 if p not in index:index[p]=len(nodes);nodes.append(loc(p))
 return index[p]
chunks=collections.defaultdict(lambda:[[],[]])
for a,b in G.edges:
 n=math.ceil(math.dist(a,b)/26)
 last=node(a)
 for k in range(1,n+1):
  end=node(b if k==n else (a[0]+(b[0]-a[0])*k/n,a[1]+(b[1]-a[1])*k/n))
  x,y=nodes[last];u,v=nodes[end]
  chunks[key((x+u)/2,(y+v)/2)][0].append(len(edges))
  edges.append([last,end]);last=end
tree=STRtree([Point(*p) for p in nodes])
dists=[]
for item in poi:
 p=loc(item[2:]);idx=int(tree.nearest(Point(*p)));dists.append(math.dist(nodes[idx],p));item[2:]=[idx,*p]
print('points',len(poi),'distances',sorted(dists)[-12:],flush=True)
street_tree=STRtree([LineString([nodes[a],nodes[b]]) for a,b in edges])
houses=set()
for pts,p in layers['building']:
 if len(pts)<4:continue
 poly=Polygon([loc(q) for q in pts])
 if poly.area<5:continue
 r=poly.minimum_rotated_rectangle
 if r.geom_type!='Polygon':continue
 a,b,c,*_=r.exterior.coords
 x,y=map(lambda f:round(f,1),r.centroid.coords[0])
 if (x,y) in houses:continue
 houses.add((x,y))
 w,d=math.dist(a,b),math.dist(b,c)
 from shapely.affinity import scale
 for factor in [.9,.74,.55,.36]:
  if not len(street_tree.query(scale(r,factor,factor),predicate='dwithin',distance=.92)):break
 else:continue
 w*=factor;d*=factor
 if max(w,d)>95 or min(w,d)<1:continue
 h=min(18,max(2.7,float(p.get('render_height',6))*.53))
 if poly.area>70 and h<4:h=random.choice([5,7,9])
 chunks[key(x,y)][1].append([x,y,round(w*.85,1),round(d*.85,1),round(h,1),round(math.atan2(b[1]-a[1],b[0]-a[0]),3)])
print(len(houses),'houses',len(nodes),'nodes',len(chunks),'tiles')
im=Image.new('RGB',(4096,4096),'#293e38');dr=ImageDraw.Draw(im)
def pixel(p):
 x,y=loc(p);return (round((x-300)/1.5+2048),round((y+650)/1.5+2048))
for layer,col in [('landcover','#1d4739'),('water','#164366'),('building','#3d454c')]:
 for pts,p in layers[layer]:
  if len(pts)>=3:dr.polygon([pixel(q) for q in pts],col)
for a,b in edges:
 x,y=nodes[a];u,v=nodes[b];dr.line((2048+(x-300)/1.5,2048+(y+650)/1.5,2048+(u-300)/1.5,2048+(v+650)/1.5),'#626374',1)
im.save('terrain.png')
Path('atlas.json').write_text(json.dumps([nodes,edges,dict(chunks),poi],ensure_ascii=False,separators=(',',':')))

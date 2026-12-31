"""One map and scene from the same z14 OpenFreeMap tile set as atlas.py."""
import math,sys,json
from collections import defaultdict, Counter
from pathlib import Path
import networkx as nx, mapbox_vector_tile as m, shapely as sh
from PIL import Image,ImageDraw
def read(n):return json.loads(Path(n+'.json').read_text())
def save(n,d):Path(n+'.json').write_text(json.dumps(d,separators=(',',':'),ensure_ascii=False))
nodes,edges,tiles,places=read('atlas')
cells,posts=read('viewcells')[:2]
def cell(p):
 return cells.setdefault(f'{math.floor(p[0]/16)},{math.floor(p[1]/16)}',[[],[],[],10,[]])
def loc(p):
 x,y=p
 return (round((.315*x-.949*y)*.42,3),round((.949*x+.315*y)*.42,3))
def pixel(p):return (round((p[0]-300)/1.5+2048),round((p[1]+650)/1.5+2048))
im=Image.new('RGB',(4096,4096),'#293e38');dr=ImageDraw.Draw(im)
parts=defaultdict(list);props={};background=defaultdict(list)
for i in range(9611,9619):
 for j in range(4884,4893):
  d=m.decode((Path(sys.argv[1])/f'{i}-{j}').read_bytes(),default_options={'y_coord_down':True})
  x=(i-9614)*1024-1749;y=(j-4888)*1024-1709
  clip=sh.box(x,y,x+1024,y+1024)
  def at(p):return x+p[0]/4,y+p[1]/4
  for layer in (['landcover','water'] if len(sys.argv)>2 else ['building','landcover','water']):
   for a in d.get(layer,{}).get('features',[]):
    g=a['geometry'];c=g['coordinates']
    if not g['type'].endswith('Polygon'):continue
    for v in (c if g['type'].startswith('Multi') else [c]):
     if len(v[0])<4:continue
     if layer!='building':
      background[layer].append([pixel(loc(at(q))) for q in v[0]])
      continue
     poly=sh.Polygon(list(map(at,v[0])),[list(map(at,h)) for h in v[1:] if len(h)>=4])
     if not poly.is_valid:poly=poly.buffer(0)
     poly=poly.intersection(clip)
     if poly.area>0:
      idx=a['id'];parts[idx].append(poly);props[idx]=a['properties']
for layer,color in [('landcover','#1d4739'),('water','#164366')]:
 for p in background[layer]:dr.polygon(p,color)
print('features',len(parts),flush=True)
def polys(p):
 if p.geom_type=='Polygon':yield p
 elif hasattr(p,'geoms'):
  for q in p.geoms:yield from polys(q)
buildings=[]
for idx,group in parts.items():
 for f in polys(sh.union_all(group)):
  p=sh.Polygon(list(map(loc,f.exterior.coords)),[list(map(loc,h.coords)) for h in f.interiors])
  for part in polys(p if p.is_valid else p.buffer(0)):
   if part.area>0:buildings.append((sh.orient_polygons(part),idx))
if len(sys.argv)>2:
 import zipfile,numpy as np
 from v3_coords import project
 def ring(coords):
  x,y=np.array(coords).T
  return np.stack(project(x,-y),axis=1).round(3)
 with zipfile.ZipFile(sys.argv[2]) as archive:
  data=json.loads(archive.read("source/city.json"))
 for idx,b in enumerate(data["buildings"]):
  p=sh.Polygon(ring(b['footprint']),[ring(q) for q in b['holes']])
  # The V3 solid wall outlines include the two arched through-passages.
  if b['id']==252586720:p=p.difference(sh.box(-17.2,-112,-12.6,-95))
  if b['id']==252586718:p=p.difference(sh.box(-5.4,-191,-.5,-174))
  props[idx]={'render_height':b['height'],'render_min_height':b['base']}
  for part in polys(p if p.is_valid else p.buffer(0)):
   if part.area>.001:buildings.append((sh.orient_polygons(part),idx))
 print("V3",len(buildings),flush=True)
tree=sh.STRtree([p for p,i in buildings])
im.save("land.png")
# Keep the original edge IDs for street metadata and old saves. A route
# must have clearance along the complete segment, even inside a footprint.
solid=sh.STRtree([p for p,i in buildings if float(props[i].get('render_min_height',0))*.53<2.35])
segments=sh.linestrings([[nodes[a],nodes[b]] for a,b in edges])
blocked=set(solid.query(segments,predicate="dwithin",distance=.69)[0])
G=nx.Graph(edges)
safe=nx.Graph(pair for i,pair in enumerate(edges) if i not in blocked)
core=nx.k_core(safe.subgraph(max(nx.connected_components(safe),key=len)),2)
print("unsafe edges",len(blocked),flush=True)
print("start",[(i,i in core) for i in [38798,38799,38808]],flush=True)
assert nx.is_connected(core) and all(i in core for i in [38798,38799,38808])
# Follow original roads back to their junction, never across rivers or fences.
paths=nx.multi_source_dijkstra_path(G,core.nodes)
redirect={i:path[0] for i,path in paths.items() if i not in core}
for row in places:row[2]=redirect.get(row[2],row[2])
def keep(e):return core.has_edge(*edges[e])
for c in tiles.values():
 c[0]=[e for e in c[0] if keep(e)]
 c[1]=[]
for c in cells.values():
 c[0]=[e for e in c[0] if keep(e[0])]
 c[1]=[]
 c[2]=[s for s in c[2] if math.dist(nodes[places[s[0]][2]],s[1:3])<3 and not len(tree.query(sh.Point(s[1:3]),predicate='dwithin',distance=1.5))]
 c[4]=[a for a in c[4] if not len(tree.query(sh.Point(a[:2]),predicate='dwithin',distance=2 if a[3]==2 else .6))]
lines=[]
for a,b in core.edges:
 lines.append(sh.LineString([nodes[a],nodes[b]]))
 dr.line([pixel(nodes[a]),pixel(nodes[b])],'#626374',1)
roads=sh.STRtree(lines)
assert not len(solid.query(lines,predicate='dwithin',distance=.685)[0])
assert sum(len(c[0]) for c in cells.values())==len(core.edges)
print('core',len(core),len(core.edges),'removed',len(redirect),flush=True)
mask=Image.new('1',im.size);draw=ImageDraw.Draw(mask)
total=0
for p,idx in buildings:
 rings=[p.exterior,*p.interiors]
 for n,r in enumerate(rings):draw.polygon(list(map(pixel,r.coords)),int(n==0))
 o=p.centroid.coords[0];c=cell(o)
 size=max(abs(a-(math.floor(o[k%2]/16)*16+8)) for k,a in enumerate(p.bounds))
 c[3]=max(c[3],math.ceil(size+1))
 meta=props[idx]
 h=round(min(19,max(2.65,float(meta.get('render_height',5))*.53)),2)
 low=round(min(h-.2,float(meta.get('render_min_height',0))*.53),2)
 color=meta.get('colour','')
 if not (isinstance(color,str) and color.startswith('#') and len(color)==7):color=''
 verts={};faces=[];walls=[];arches=[]
 def vertex(pt):
  if pt not in verts:verts[pt]=len(verts)
  return verts[pt]
 for t in sh.constrained_delaunay_triangles(p).geoms:
  q=list(t.exterior.coords)[:3]
  if not t.exterior.is_ccw:q.reverse()
  faces.extend(map(vertex,q))
 assert faces
 for ring in rings:
  co=list(ring.coords)
  for a,b in zip(co,co[1:]):
   if a==b:continue
   line=sh.LineString([a,b])
   near=roads.query(line,predicate='dwithin',distance=.77)
   if len(near) and low<2.35:
    opening=sh.union_all([lines[i].buffer(.67,quad_segs=3) for i in near])
    for gap in sh.get_parts(line.intersection(opening)):
     if gap.length>.001:arches.extend([vertex(gap.coords[0]),vertex(gap.coords[-1])])
    line=line.difference(opening)
   for piece in sh.get_parts(line):
    if piece.length>.001:walls.extend([vertex(piece.coords[0]),vertex(piece.coords[-1])])
 c[1].append([h,low,color,[round(t,3) for v in verts for t in v],faces,walls,arches])
 total+=1
im.paste('#59616b',mask=mask);im.save('terrain.png')
print('buildings',total,'max radius',max(c[3] for c in cells.values()),'unique',len(set(i for p,i in buildings)))
save('atlas',[nodes,edges,tiles,places])
save('viewcells',[cells,posts,redirect])

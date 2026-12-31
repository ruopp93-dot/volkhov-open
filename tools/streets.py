"""Run from godot after atlas.py with the same tile directory."""
import sys,json,math
from pathlib import Path
import mapbox_vector_tile as m
from shapely import Point,LineString,STRtree
nodes,edges,chunks,places=json.load(open("atlas.json"))
roads=[]; names=[]; types=[]; areas={}; bridges=[]
for i in range(9611,9619):
 for j in range(4884,4893):
  d=m.decode((Path(sys.argv[1])/f'{i}-{j}').read_bytes(),default_options={'y_coord_down':True})
  def at(p):
   x=(i-9614)*1024+p[0]/4-1749;y=(j-4888)*1024+p[1]/4-1709
   return [round((.315*x-.949*y)*.42,2),round((.949*x+.315*y)*.42,2)]
  for layer in ['transportation_name','place','transportation']:
   for a in d.get(layer,{}).get('features',[]):
    p=a['properties'];g=a['geometry'];c=g['coordinates'];name=p.get('name:ru') or p.get('name')
    if layer=='place':
     if name and p.get('class') in ['suburb','neighbourhood','quarter','village'] and g['type']=='Point':areas[name]=at(c)
    elif g['type'].endswith('LineString'):
     for line in (c if g['type'].startswith('Multi') else [c]):
      if layer=='transportation':
       if p.get('brunnel')=='bridge':bridges.append(LineString(list(map(at,line))))
      elif name and p.get('class') not in ['rail','ferry']:
       roads.append(LineString(list(map(at,line))));names.append(name);types.append(p.get('class'))
r=STRtree(roads);b=STRtree(bridges)
labels=sorted(set(names));ids={v:i for i,v in enumerate(labels)}
streets=[]
for n in nodes:
 pt=Point(n);idx=r.nearest(pt)
 streets.append(ids[names[idx]] if roads[idx].distance(pt)<23 else -1)
flags=[]
for u,v in edges:
 pt=LineString([nodes[u],nodes[v]]).centroid
 idx=r.nearest(pt)
 flags.append(2 if len(bridges) and bridges[b.nearest(pt)].distance(pt)<.65 else int(types[idx] in ['primary','secondary','trunk','tertiary','motorway'] and roads[idx].distance(pt)<1.2))
print(len(labels),flags.count(2),flags.count(1),areas)
Path('streets.json').write_text(json.dumps([labels,streets,flags,areas],ensure_ascii=False,separators=(',',':')))

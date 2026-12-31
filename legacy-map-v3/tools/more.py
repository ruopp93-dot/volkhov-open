import osmium as o, shapely as s,pickle,math
from shapely.geometry import box,LineString
f=o.geom.WKBFactory()
a=[];r=[];kx=111320*math.cos(math.radians(58.521))
B=box(31.275-8000/kx,58.521-6000/111320,31.275+10000/kx,58.521+16000/111320)
def local(g):return s.transform(g,lambda p:(p-[31.275,58.521])*[kx,111320])
for x in o.FileProcessor('region.pbf').with_areas().with_filter(o.filter.EntityFilter(o.osm.WAY|o.osm.AREA)):
 t=x.tags
 if x.is_way():
  continue
  if not ('highway' in t or t.get('railway')=='rail' or t.get('barrier')=='city_wall'):continue
  if len(x.nodes)<2 or not x.nodes[0].location.valid() or not 30.95<x.nodes[0].lon<31.6:continue
  try:g=s.from_wkb(f.create_linestring(x))
  except:continue
  if g.intersects(B):r.append((x.id,dict(t),local(g.intersection(B))))
 elif x.is_area() and x.num_rings()[0]:
  if not any(k in t for k in ('amenity','place','highway','area:highway','railway','public_transport')):continue
  n=next(iter(next(x.outer_rings())))
  if not (30.7<n.lon<31.8 and 58.1<n.lat<58.9):continue
  g=s.from_wkb(f.create_multipolygon(x))
  if g.intersects(B):a.append((x.id,dict(t),local(g)))
pickle.dump((a,r),open('moregeo','wb'));print(len(a),len(r))

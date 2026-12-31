import osm2city as m, pickle,json,shapely as sh, numpy as np,sys,math
from scipy.ndimage import gaussian_filter,map_coordinates,percentile_filter
A,R=pickle.load(open('geo','rb'))
lat,lon=58.521,31.275
kx=111320*math.cos(math.radians(lat))
nodes={};ways=[];holes={}
def ring(r):
 refs=[]
 for x,y in list(r.coords)[:-1]:
  k=len(nodes);nodes[k]=(lat+y/111320,lon+x/kx);refs.append(k)
 return refs+refs[:1]
for i,t,g in A:
 if 'building' in t or 'building:part' in t:
  for j,p in enumerate(g.geoms):
   wid=i//2 if i%2==0 else -(i//2*100+j)
   ways.append((wid,ring(p.exterior),t))
   if p.interiors:holes[i//2]=[ring(r) for r in p.interiors]
for i,t,g in R:
 if 'highway' in t:
  for p in sh.get_parts(g):
   if p.geom_type!='LineString':continue
   refs=ring(p)[:-1];k=len(nodes);x,y=p.coords[-1];nodes[k]=(lat+y/111320,lon+x/kx);ways.append((i,refs+[k],t))
d=np.fromfile('dem.raw','<f4').reshape(3600,2400)
Y,X=np.mgrid[-6000:16001:40,-8000:10001:40]
z=map_coordinates(d,[(59-lat-Y/111320)*3600,(lon-31+X/kx)*2400],order=1)
z=gaussian_filter(percentile_filter(z,25,size=3),1.6)
print(z.min(),z.max(),flush=True)
json.dump(dict(cell_m=40,min_x=-8000,min_y=-6000,rows=len(z),cols=len(z[0]),z_min=float(z.min()),z_max=float(z.max()),elevations=z.round(2).tolist()),open('terrain.json','w'))
m.load=lambda path:(nodes,ways,[],holes)
sys.argv=['city','geo','--radius','0','--origin','58.521,31.275','--lat','58.521','--lon','31.275','--name','Великий Новгород','--lang','ru','--terrain','terrain.json']
m.main()

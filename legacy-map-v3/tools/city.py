import numpy as np,json,struct,pickle,shapely as s,mapbox_earcut as ear,collections,math
from PIL import Image,ImageDraw
from osm2city import ROAD_WIDTH
a,r=pickle.load(open('geo','rb'))
c=json.load(open('out/city.json'));z=np.array(c['terrain']['elevations'])
D=dict(asset=dict(version="2.0",generator="City3D + Novgorod terrain export",copyright="© OpenStreetMap contributors (ODbL) | Copernicus DEM GLO-30 © DLR/Airbus ESA"),scene=0,scenes=[dict(nodes=[])],nodes=[],meshes=[],accessors=[],bufferViews=[],materials=[])
buf=bytearray()
exec(open('writer.py').read())
def H(p):
 x,y=((p+[8000,6000])/40).T;x=np.clip(x,0,449.9999);y=np.clip(y,0,549.9999);i=x.astype(int);j=y.astype(int);u=x-i;v=y-j
 return z[j,i]*(1-np.maximum(u,v))+z[j+1,i+1]*np.minimum(u,v)+z[j,i+1]*np.maximum(0,u-v)+z[j+1,i]*np.maximum(0,v-u)
def tri(p):
 rings=[np.array(q.coords)[:-1] for q in [p.exterior,*p.interiors]];v=np.vstack(rings)
 return v[ear.triangulate_float64(v,np.cumsum(list(map(len,rings))).astype('uint32'))].reshape(-1,3,2)
B=s.box(-8000,-6000,10000,16000)
im=Image.new('L',(450,550));draw=ImageDraw.Draw(im);wat=[]
for i,t,g in a:
 if t.get('natural')=='water' or t.get('waterway')=='riverbank':
  for p in s.get_parts(g.buffer(0).intersection(B)):
   if p.geom_type!='Polygon' or p.is_empty:continue
   x,y,X,Y=p.bounds
   u,v=np.mgrid[math.floor(x/40)*40:X:40,math.floor(y/40)*40:Y:40]
   pts=np.column_stack((u.ravel(),v.ravel()))[:,None,:]+np.array([[0,0],[40,0],[40,40],[0,40]])
   cells=s.polygons(np.vstack([pts[:,[0,1,2]],pts[:,[0,2,3]]]))
   s.prepare(p)
   cells=cells[s.intersects(p,cells)]
   pieces=s.get_parts(s.intersection(p,cells))
   for q in pieces:
    if q.geom_type=='Polygon' and q.area>.1:wat.append(tri(q))
  continue
 k=1 if t.get('landuse') in ['residential','industrial','commercial','retail'] else 2 if t.get('natural')=='wood' or t.get('landuse')=='forest' else 3 if t.get('leisure') in ['park','garden','pitch'] or t.get('landuse') in ['grass','meadow'] else 0
 if k:
  for p in g.geoms:draw.polygon([((x+8000)/40,(y+6000)/40) for x,y in p.exterior.coords],fill=k)
Y,X=np.mgrid[-6000:16001:40,-8000:10001:40];V=np.stack([X,Y,z],2).reshape(-1,3)
for k,(name,col) in enumerate([('Ground','abb58a'),('Urban','c5bfae'),('Forest','557e60'),('Parks','83ab71')]):
 j,i=np.where(np.asarray(im)==k);export(name,col,V[(451*j+i)[:,None]+[0,1,452,0,452,451]])
p=np.vstack(wat).reshape(-1,2);export('Water','418caa',np.c_[p,H(p)+.21])
groups=collections.defaultdict(list)
def quad(m,a,b,c,d):groups[m].extend((a,b,c,a,c,d))
exec(open("architecture.py").read())
exec(open('network.py').read())
cnt=collections.Counter()
for i,t,g in r:
 rail=t.get('railway')=='rail';bridge=t.get('bridge','no')!='no';wall=t.get('barrier')=='city_wall';hw=t.get('highway')
 if not (rail or wall or hw in ROAD_WIDTH or hw in ['steps','track','primary_link','secondary_link','trunk_link']):continue
 if bridge:cnt['bridge']+=1
 if rail:cnt['rail']+=1
 for l in s.get_parts(g):
  if l.geom_type!='LineString' or l.length<.05:continue
  p=np.array(l.segmentize(8 if rail or bridge else 12).coords);d=np.diff(p,axis=0);ds=np.linalg.norm(d,axis=1);d/=np.maximum(ds[:,None],1e-8)
  a1=np.vstack([d[0],d]);a2=np.vstack([d,d[-1]]);n=(a1+a2)[:,::-1]*[-1,1]/np.maximum(.8,1+(a1*a2).sum(1))[:,None]
  h=H(p)+(.38 if rail else .23 if hw in ['path','footway','steps'] else .29)
  if bridge:
   f=np.r_[0,ds.cumsum()]/l.length;h=np.maximum(h,h[0]*(1-f)+h[-1]*f+min(l.length*.04,6)*np.minimum(1,5*np.minimum(f,1-f)))
  def strip(m,w,off=0,up=0,depth=0):
   u=np.c_[p+n*(off-w/2),h+up];v=np.c_[p+n*(off+w/2),h+up]
   for j in range(len(p)-1):
    quad(m,u[j],u[j+1],v[j+1],v[j])
    if depth:
     for e in [u,v]:quad(m,e[j],e[j+1],e[j+1]-[0,0,depth],e[j]-[0,0,depth])
  exec_road(i,t,l,p,n,h,ds,wall,rail,bridge,hw,strip)
exec(open("finish.py").read())
D['buffers']=[dict(byteLength=len(buf))]
j=json.dumps(D).encode();j+=b' '*(-len(j)%4)
with open('V2/game/Novgorod.glb','wb') as f:
 f.write(struct.pack('<4sIII4s',b'glTF',2,len(j)+len(buf)+28,len(j),b'JSON'));f.write(j);f.write(struct.pack('<I4s',len(buf),b'BIN\0'));f.write(buf)

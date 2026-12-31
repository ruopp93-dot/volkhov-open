"""Bake the supplied V3 GLBs and facade cells to independently compressed Android sectors.
Run after footprints.py with the archive path as first argument, output in cwd.
"""
import json,zipfile,sys,struct,zlib,io,math
from pathlib import Path
from collections import defaultdict
import numpy as np
import shapely as sh

from scipy.ndimage import map_coordinates
from PIL import Image
from v3_coords import project
archive=zipfile.ZipFile(sys.argv[1])
def read(k):return json.loads(archive.read(k))
dem=np.array(read('game/index.json')['terrain'])
textures='brick_wall_001 grey_plaster concrete_floor wood_plank_wall rusty_corrugated_iron clay_roof_tiles castle_brick_02_red white_plaster_02 asphalt_02 cobblestone_floor_02 grass_ground sandy_gravel'.split()
atlas=Image.new('RGB',(1024,1024),'#ffffff')
for i,name in enumerate(textures):
 im=Image.open(io.BytesIO(archive.read('game/pbr/'+name+'_color.jpg')))
 atlas.paste(im.resize((256,256),Image.Resampling.LANCZOS),(i%4*256,i//4*256))
atlas.save('v3_atlas.jpg',quality=92)
Path('V3-CREDITS.txt').write_bytes(archive.read('Credits.txt')+b'\n'+archive.read('tools/LICENSE-City3D.txt')+b'\n'+archive.read('PBR.csv'))
def ground(x,z):return map_coordinates(dem,[(6000-z)/40,(8000+x)/40],order=1,mode='nearest')
def coords(p):
 x,y,z=p.T
 return np.stack((project(x,z)[0],(y-ground(x,z))*.53,project(x,z)[1]),axis=1)
mesh=defaultdict(list);props=defaultdict(list)
def split(db,p,values):
 k=np.floor(p[:,[0,2]]/48).astype(int);key=k[:,0]*10000+k[:,1]
 order=np.argsort(key,kind='stable')
 bounds=np.r_[0,np.flatnonzero(np.diff(key[order]))+1,len(order)]
 for i,j in zip(bounds,bounds[1:]):db[tuple(k[order[i]])].append(values[order[i:j]])
styles={'Brick':(0,'de8961'),'Stone':(1,'eed6b4'),'Panel':(2,'d4cdd3'),'Houses':(3,'e2ad7b'),'Roof':(4,'52607a'),'RedRoof':(5,'a3543d'),'Tower':(6,'cc6343'),'Church':(7,'ffedd6'),'Gold':(12,'ffc244'),'Dome':(12,'527796'),'Timber':(3,'674034'),'Bronze':(12,'437169'),'Walls':(6,'c04f35'),'Granite':(2,'807979'),'Limestone':(7,'fff0d4'),'Recess':(12,'203448'),'Copper':(12,'5f9987')}
areas={'Lot':(8,'686979'),'Plaza':(9,'c4baa7'),'Platform':(2,'918884'),'Grass':(10,'486332'),'Beach':(11,'e6c691'),'Factory':(2,'877977'),'Soil':(11,'99775d'),'Crop':(10,'9b944a'),'Marsh':(10,'37564c'),'Play':(12,'ca7041'),'Pitch':(12,'3f925b')}
styles.update(areas)
styles.update({'Wood':(3,'ad6c42'),'Amber':(12,'ff9c31'),'CarRed':(12,'cb4832'),'CarBlue':(12,'4370ae'),'Stripe':(12,'f5edcd')})
walls=sh.union_all([sh.Polygon(b['footprint']).buffer(1.7) for b in read('source/city.json')['buildings'] if b['id'] in [252586718,252586720]])
sh.prepare(walls)

for name in ['Novgorod','Urban']:
 f=archive.open('game/'+name+'.glb')
 magic,ver,size,n,typ=struct.unpack('<5I',f.read(20));assert magic==0x46546c67 and ver==2
 d=json.loads(f.read(n));f.read(8);raw=f.read()
 def arr(i):
  a=d['accessors'][i];v=d['bufferViews'][a['bufferView']]
  return np.frombuffer(raw,'<f4' if a['componentType']==5126 else '<u4',offset=v.get('byteOffset',0),count=v['byteLength']//4)
 for obj in d['meshes']:
  mat=obj['name']
  if mat not in styles:continue
  t,color=styles[mat];prim=obj['primitives'][0]
  q=arr(prim['attributes']['POSITION']).reshape(-1,3).astype(float)
  p=coords(q)
  if mat in areas:p[:,1]=-.039+list(areas).index(mat)*.003
  elif mat in ('Brick','Stone','Panel','Houses','Church','Tower','Walls'):
   p[p[:,1]<.28,1]=-.09
  tri=p[arr(prim['indices']).reshape(-1,3)[:,::-1]]
  # Each V3 prism has ten triangles. Identify playground posts and
  # slide steps by dimensions, avoiding partial cars and parking stripes.
  if mat in ['CarRed','CarBlue','Stripe']:
   boxes=q[arr(prim['indices']).reshape(-1,30)]
   height=np.ptp(boxes[:,:,1],axis=1)
   if mat=='CarRed':keep=np.isclose(height,.13,atol=.002)
   elif mat=='CarBlue':keep=np.isclose(height,2.55,atol=.002)
   else:keep=(height>.035)|(np.ptp(boxes[:,:,0],axis=1)**2+np.ptp(boxes[:,:,2],axis=1)**2<18.)
   tri=tri.reshape(-1,10,3,3)[keep].reshape(-1,3,3)
  a,b,c=tri.transpose(1,0,2)
  normal=np.cross(c-a,b-a);normal/=np.maximum(1e-8,np.linalg.norm(normal,axis=1)[:,None])
  data=np.empty((len(tri),3,8),'<f4');data[:,:,:3]=tri
  data[:,:,3:6]=normal[:,None,:];data[:,:,6]=t;data[:,:,7]=int(color,16)
  split(mesh,tri.mean(axis=1),data)
 print(name,sum(len(x) for m in mesh.values() for x in m),flush=True)
colors={'pane':'283753','warm':'ffbd61','door':'512e26','balcony':'878784','canopy':'717883'}
for fn in archive.namelist():
 if not fn.startswith('game/cells/') or not fn.endswith('.json'):continue
 cell=read(fn)
 for k,col in colors.items():
  if not cell.get(k):continue
  values=np.array(cell[k])
  if abs(values[0,0])<800 and abs(values[0,2])<800:
   values=values[~sh.contains_xy(walls,values[:,0],-values[:,2])]
   if not len(values):continue
  p=coords(values[:,:3]);x,y,z=p.T
  angle=values[:,3]-math.atan2(.949,.315)
  u=np.cos(angle);v=np.sin(angle)
  w,h,l=values[:,4:].T*np.array([.337,.53,.337])[:,None]
  if k in ['pane','warm']:l+=.048
  if k=='door':y[:]=np.maximum(y,h*.5)
  out=np.zeros((len(p),16),'<f4')
  out[:,[0,2,3,5,7,8,10,11]]=np.stack([u*w,v*l,x,h,y,-v*w,u*l,z],axis=1)
  out[:,12:15]=np.array(list(bytes.fromhex(col)))/255.
  out[:,15]=.78 if k in ['pane','warm'] else 1.
  split(props,p,out)
index={}
with open('novgorod.v3bin','wb') as f:
 for k in sorted(mesh.keys()|props.keys()):
  a=np.concatenate(mesh[k]).reshape(-1,8) if mesh[k] else np.empty((0,8),'<f4')
  b=np.concatenate(props[k]) if props[k] else np.empty((0,16),'<f4')
  payload=b''.join([a[:,:3].tobytes(),a[:,3:6].tobytes(),a[:,6:].tobytes(),b.tobytes()])
  compressed=zlib.compress(payload,5)
  r=max(26,math.ceil(np.max(np.abs(a[:,[0,2]]-np.array(k)*48-24))) if len(a) else 26)
  index['%d,%d'%k]=[f.tell(),len(compressed),len(a),len(b),r]
  f.write(compressed)
print(len(index),sum(a[3] for a in index.values()),max(a[4] for a in index.values()))
Path('novgorod.json').write_text(json.dumps(index,separators=(',',':')))
def marks():
 yield ["Новгородский кремль",-6.39,-131.22]
 for name,x,y,h in read('game/index.json')['places']:
  if not name or name=="Храм":continue
  px,pz=project(x,-y)
  yield [name,round(px,3),round(pz,3)]
Path('landmarks.json').write_text(json.dumps(list(marks()),ensure_ascii=False))

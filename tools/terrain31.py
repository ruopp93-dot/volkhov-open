"""From godot/: python ../tools/terrain31.py /path/02_elevation /path/city.zip"""
from pathlib import Path
import hashlib,json,sys,zipfile,zlib,struct
import numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as nd
from v3_coords import project
source=Path(sys.argv[1])
files=[next(source.glob('*'+s+'*.tif')) for s in ['GLO','water']]
dem,wbm=[np.array(Image.open(f)) for f in files]
assert dem.shape==wbm.shape==(1260,1392) and np.isfinite(dem).all() and 10<dem.min()<dem.max()<90
for f in files:
 tag=Image.open(f).tag_v2
 assert np.allclose(tag[33550][:2],[1/2400,1/3600]) and np.allclose(tag[33922][3:5],[31,58.7])
# 4 world units per grid interval. Invert the exact non-unit rotation of atlas.py.
N=1537
z,x=np.mgrid[:N,:N].astype(float)*4
x-=2772;z-=3722
den=.42*(.315**2+.949**2)
lon=((.315*x+.949*z)/den+9614*1024+1749)*360/2**24-180
lat=np.rad2deg(np.arctan(np.sinh(np.pi*(1-2*((-.949*x+.315*z)/den+4888*1024+1709)/2**24))))
uv=np.stack([(58.7-lat)*3600,(lon-31)*2400])
assert uv.min()>=0 and uv[0].max()<1259 and uv[1].max()<1391
def sample(a,order=1):return nd.map_coordinates(a,uv,order=order)
raw=sample(dem)
osm=np.asarray(Image.open('land.png').resize((N,N),Image.Resampling.NEAREST))
water=osm[:,:,2]>90
river=sample(wbm,0)==3
# Exclude buildings and water from land estimates. Morphological opening suppresses
# canopy/roof spikes in a DSM. Retain the detailed OSM shoreline at WBM boundaries.
mask=Image.new('1',(N,N));pen=ImageDraw.Draw(mask)
city=json.loads(zipfile.ZipFile(sys.argv[2]).read('source/city.json'))
def grid(a,b):return list(zip((a+2772)/4,(b+3722)/4))
for b in city['buildings']:
 if b['part'] or len(b['footprint'])<3:continue
 a,c=np.array(b['footprint']).T
 pen.polygon(grid(*project(a,-c)),fill=1)
exclude=np.array(mask)|water|(sample(wbm,0)>0)
base=raw[tuple(nd.distance_transform_edt(exclude,return_distances=False,return_indices=True))]
opened=nd.grey_opening(base,size=9)
base=nd.gaussian_filter(np.minimum(base,opened+.8),3)
water_level=float(np.median(raw[river&water]))
# Regional river plane only. Keep remote lakes at their own measured levels.
lake=np.where(river,water_level,raw)
shore=np.where(nd.distance_transform_edt(~river)<6,water_level,lake)
shore=nd.gaussian_filter(shore,1.3)
land=base.copy()
land[water]=shore[water]
land=nd.gaussian_filter(land,1.4)
# Bridges: use existing OSM spans, interpolate bank envelope above channel.
nodes,edges,*_=json.load(open('atlas.json'))
kinds=json.load(open('streets.json'))[2]
spans=Image.new('1',(N,N));pen=ImageDraw.Draw(spans)
for (i,j),k in zip(edges,kinds):
 a,b=nodes[i],nodes[j]
 if k==2 or (-21<(a[0]+b[0])/2<-15 and -76<(a[1]+b[1])/2<-5):
  pen.line(grid(*np.array([a,b]).T),1,width=3)
bridge=nd.distance_transform_edt(~np.array(spans))
deck=land+np.clip((4-bridge)/2,0,1)*np.maximum(0,base-land)
def smooth_limit(a):
 # Erode only peaks above a maximum physical slope. Preserve water level.
 for i in range(32):
  prev=a
  a=np.minimum(a,nd.minimum_filter(a,3)+.86)
  if np.array_equal(prev,a):break
 return nd.gaussian_filter(a,1)
land=smooth_limit(land);deck=smooth_limit(deck)
# Decimetres would stair-step. Store physical centimetres and compress losslessly.
data=np.stack([land,deck]).__mul__(100).round().astype('<u2')
buf=data.tobytes()
Path('terrain31.bin').write_bytes(b'VHG1'+struct.pack('<II',len(buf),zlib.crc32(buf))+zlib.compress(buf,9))
manifest=dict(source={p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in files},crs='EPSG:4326 / EGM2008',origin=[-2772,-3722],step=4,size=N,reference_m=water_level,units_per_m=.42*2**24/(360*111320*np.cos(np.deg2rad(58.521))),bbox=[lon.min(),lat.min(),lon.max(),lat.max()],raw_m=[float(raw.min()),float(raw.max())],ground_m=[float(land.min()),float(land.max())],bridge_max_m=float((deck-land).max()),wbm_osm_overlap=int((water&river).sum()),controls=[])
for a,b in [(0,0),(-18,-45),(0,-140),(500,-600),(-500,100)]:
 i,j=round((b+3722)/4),round((a+2772)/4)
 manifest['controls'].append([int(x[i,j]),int(z[i,j]),*[round(float(t[i,j]),2) for t in (raw,land,deck)]])
Path('../tools/terrain31.json').write_text(json.dumps(manifest,indent=2)+'\n')
print(manifest)

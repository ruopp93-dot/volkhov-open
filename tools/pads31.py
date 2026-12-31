"""Bake constant foundation levels into static sectors. Keep originals for --flat."""
import numpy as np,sys,json,zlib,zipfile
from pathlib import Path
from PIL import Image,ImageDraw
from scipy import ndimage as nd
from v3_coords import project
scale=.33671948356573417
field=(np.frombuffer(zlib.decompress(Path('terrain31.bin').read_bytes()[12:]),'<u2').reshape(2,1537,1537)[0].astype('f')*.01-17)*scale
def height(x,z):
 return nd.map_coordinates(field,[(z+3722)/4,(x+2772)/4],order=1,mode='nearest')
city=json.loads(zipfile.ZipFile(sys.argv[1]).read('source/city.json'))
pads=Image.new('I',(6145,6145))
pen=ImageDraw.Draw(pads)
levels=[0.]
for b in city['buildings']:
 if b['part'] or len(b['footprint'])<3:continue
 a,c=np.array(b['footprint']).T
 x,z=project(a,-c)
 pts=list(zip(x+2772,z+3722))
 pen.polygon(pts,len(levels))
 pen.line(pts+[pts[0]],len(levels),3)
 levels.append(float(np.median(height(x,z))))
table=np.array(levels)
pads=np.asarray(pads)
def lift(x,z):
 i=pads[np.clip(np.rint(z+3722).astype(int),0,6144),np.clip(np.rint(x+2772).astype(int),0,6144)]
 return np.where(i,table[i],height(x,z))
def rows(a):a[:,7]+=lift(a[:,3],a[:,11])
out=Path('relief31');out.mkdir(exist_ok=True)
def write(name,d): (out/(name+'.json')).write_text(json.dumps(d,separators=(',',':'),ensure_ascii=False))
for name in ['novgorod','facades']:
 file=name+'.v3bin'
 records=json.load(open(name+'.json'))
 with open(file,'rb') as src,(out/file).open('wb') as dst:
  for rec in records.values():
   src.seek(rec[0])
   a=np.frombuffer(zlib.decompress(src.read(rec[1])),'<f4').copy()
   if name=='novgorod':
    n,c=rec[2:4]
    if n:
     v=a[:3*n].reshape(-1,3)
     y=lift(v[:,0],v[:,2])
     foot=v[:,1]<-.07
     ground=height(v[:,0],v[:,2])
     y[foot]=np.minimum(y[foot],ground[foot]-.1)
     v[:,1]+=y
    rows(a[8*n:8*n+16*c].reshape(-1,16))
    bins=a[8*n+16*c:].reshape(-1,7)
    bins[:,1]+=height(bins[:,0],bins[:,2])
   else:
    rows(a.reshape(-1,12))
    for label in rec[9]:
     label[1]+=float(lift(np.array([label[0]]),np.array([label[2]]))[0])
   blob=zlib.compress(a.tobytes(),5)
   rec[:2]=[dst.tell(),len(blob)]
   dst.write(blob)
 write(name,records)
 print(name,len(records),flush=True)
roofs=json.load(open('rooflines.json'))
for groups in roofs.values():
 for index,group in enumerate(groups):
  if group:
   a=np.array(group).reshape(-1,12)
   rows(a)
   groups[index]=a.flatten().round(5).tolist()
write('rooflines',roofs)

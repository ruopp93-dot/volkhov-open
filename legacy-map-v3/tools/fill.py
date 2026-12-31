from pathlib import Path
import math,random,os,csv
from math import cos,sin,atan2
random.seed(725); rng=np.random.default_rng(42) if 'np' in globals() else None
src=Path('city.py').read_text()
exec(src.split('im=Image.new')[0])
rng=np.random.default_rng(42)
extra=pickle.load(open('moregeo','rb'))[0]
stuff=collections.defaultdict(list);info=collections.Counter();records=[]
groups=collections.defaultdict(list)
exec('def quad'+src.split('def quad')[1].split('exec(')[0])
exec('def prism'+open('architecture.py').read().split('def prism')[1].split('def dome')[0])
def H1(x,y):return float(H(np.array([[x,y]]))[0])
def bar(m,x,y,h,u,v,z,ang=0):
 prism(m,x,y,h,u,v,z,ang)
def area(k,g,h):
 for p in s.get_parts(g):
  if p.geom_type!='Polygon' or p.area<.4:continue
  x,y,X,Y=p.bounds
  if p.area>300000:
   # Intersect only the enclosing grid inside the city box.
   pass
  u,v=np.mgrid[math.floor(x/40)*40:X:40,math.floor(y/40)*40:Y:40]
  pts=np.column_stack((u.ravel(),v.ravel()))[:,None,:]+np.array([[0,0],[40,0],[40,40],[0,40]])
  grid=s.polygons(np.vstack([pts[:,[0,1,2]],pts[:,[0,2,3]]]))
  s.prepare(p)
  pieces=s.get_parts(s.intersection(p,grid[s.intersects(p,grid)]))
  for q in pieces:
   if q.geom_type=='Polygon' and q.area>.01:
    pts=tri(q).reshape(-1,2);stuff[k].append(np.c_[pts,H(pts)+h])
def coord(g):
 q=np.array(g.minimum_rotated_rectangle.exterior.coords[:4])
 if np.linalg.norm(q[1]-q[0])<np.linalg.norm(q[2]-q[1]):q=np.roll(q,1,axis=0)
 dx,dy=q[1]-q[0];ang=atan2(dy,dx)
 return q.mean(0),math.hypot(dx,dy),np.linalg.norm(q[2]-q[1]),ang
buildings=[g for _,t,g in a if 'building' in t or 'building:part' in t or t.get('natural')=='water' or t.get('waterway')=='riverbank']
obstacles=s.STRtree(buildings);streets=s.STRtree([g for _,t,g in r if t.get('highway') not in ('path','footway','steps')])
protect=s.STRtree([g for _,t,g in a if t.get('leisure') in ('playground','pitch','track')]+[g for _,t,g in extra if t.get('amenity')=='parking' or t.get('place')=='square' or t.get('railway')=='platform'])
occupied=set();added=collections.defaultdict(lambda:collections.defaultdict(list))
def prop(k,x,y,h,w,d,t,ang=0):
 added[int(x//300),int(y//300)][k].append([round(float(f),3) for f in (x,h,-y,ang,w,t,d)])
def grow(g,density,shrub=False):
 for p in s.get_parts(g):
  if p.geom_type!='Polygon' or p.area<30:continue
  x,y,X,Y=p.bounds
  xy=rng.uniform([x,y],[X,Y],(min(30000,int((X-x)*(Y-y)/density)),2))
  xy=xy[s.contains_xy(p,xy[:,0],xy[:,1])]
  if not len(xy):continue
  pts=s.points(xy);good=np.ones(len(xy),bool)
  for tr,dist in [(obstacles,3.8),(streets,5.3),(protect,2.1),(walks,1.9)]:
   good[tr.query(pts,predicate='dwithin',distance=dist)[0]]=False
  xy=xy[good]
  for (x,y),h in zip(xy,H(xy)):
   key=(round(x/4),round(y/4))
   if key in occupied:continue
   occupied.add(key)
   if shrub or random.random()<.36:
    u=random.uniform(1,2.9)
    prop('oak',x,y,h+.46*u,u*1.35,u*1.25,u)
    info['shrubs']+=1
   else:
    u=random.uniform(5.2,10.5)
    prop('trunk',x,y,h+u*.205,.25,.25,.5*u)
    prop(random.choice(['oak','birch']),x,y,h+u*.64,u*.52,u*.52,u*.78)
    info['trees']+=1
walks=s.STRtree([g for _,t,g in r if t.get('highway') in ('path','footway','steps')])
def make_car(x,y,h,ang):
 base=random.choice(['Ivory','CarBlue','CarRed','Graphite','SteelGrey'])
 bar(base,x,y,h+.23,4.14,1.79,.66,ang)
 bar('Tint',x,y,h+.89,2.37,1.58,.51,ang)
 bar(base,x,y,h+1.4,2.4,1.61,.07,ang)
 for end in (-1,1):
  for side in (-1,1):
   u=x+cos(ang)*end*1.34-sin(ang)*side*.85;v=y+sin(ang)*end*1.34+cos(ang)*side*.85
   bar('Rubber',u,v,h,.62,.22,.52,ang)
   bar('Ivory' if end==1 else 'CarRed',x+cos(ang)*end*2.08-sin(ang)*side*.59,y+sin(ang)*end*2.08+cos(ang)*side*.59,h+.59,.04,.45,.17,ang)
 info['cars']+=1
def park(g):
 xy,L,W,ang=coord(g)
 if W<5:return
 u=np.array([cos(ang),sin(ang)]);v=np.array([-u[1],u[0]])
 for y0 in np.arange(-W*.5+2.7,W*.5-2.2,10.8):
  for x0 in np.arange(-L*.5+1.55,L*.5-1.3,2.95):
   point=xy+x0*u+y0*v;x,y=point
   if not s.contains_xy(g,x,y) or not all(s.contains_xy(g,*(point+d*u+e*v)) for d in (-1.28,1.28) for e in (-2.32,2.32)):continue
   if len(obstacles.query(s.Point(x,y),predicate='dwithin',distance=2.7)) or len(streets.query(s.Point(x,y),predicate='dwithin',distance=3.65)):continue
   h=H1(x,y)+.125
   bar('Stripe',x+1.4*u[0],y+1.4*u[1],h,.09,4.45,.02,ang)
   if random.random()<.34:make_car(x,y,h,ang+math.pi*.5)
def play(g):
 xy,L,W,ang=coord(g);x,y=g.representative_point().coords[0]
 if W<5 or g.area<44 or len(obstacles.query(s.Point(x,y),predicate='dwithin',distance=3)):return
 h=H1(x,y)+.19
 for dx in [-.84,.84]:
  for dy in [-.84,.84]:bar('CarBlue',x+dx,y+dy,h,.15,.15,2.55)
 bar('Wood',x,y,h+1.22,2,2,.19);bar('Amber',x,y,h+2.54,2.35,2.35,.2)
 for j in range(10):bar('CarRed',x,y-1-j*.21,h+1.26-j*.12,1,.28,.13)
 info['climbers']+=1
def pitch(g):
 xy,L,W,ang=coord(g)
 if W<6 or L>130:return
 u=np.array([cos(ang),sin(ang)]);v=np.array([-u[1],u[0]])
 if not all(s.contains_xy(g,*(xy+u*dx*L+v*dy*W)) for dx in [-.43,.43] for dy in [-.43,.43]):return
 for a0,b0,w,d in [(0,.421,L*.84,.14),(0,-.421,L*.84,.14),(.42,0,.14,W*.84),(-.42,0,.14,W*.84),(0,0,.15,W*.84)]:
  x,y=xy+u*a0*L+v*b0*W
  for j in range(12):
   pt=np.array([x,y])+(u*w if w>d else v*d)*((j+.5)/12-.5)
   bar('Stripe',*pt,H1(*pt)+.172,w/12 if w>d else w,d/12 if d>w else d,.02,ang)
 for sign in [-1,1]:
  center=xy+u*L*.42*sign;span=min(3,W*.25);h=H1(*center)+.17
  for q in [-1,1]:bar('Stripe',*(center+v*span*q),h,.11,.11,2.13)
  bar('Stripe',*center,h+2.1,.12,span*2,.12,ang)
 info['sports']+=1
for source,arr in [('other',extra),('original',a)]:
 for i,t,g in arr:
  lu=t.get('landuse');nat=t.get('natural');le=t.get('leisure');am=t.get('amenity')
  if 'building' in t or 'building:part' in t:continue
  g=g.buffer(0).intersection(B)
  if g.area<1:continue
  k=None
  if source=='other':
   if am=='parking' and t.get('parking') not in ('underground','multi-storey','rooftop') and t.get('location')!='underground':
    k='Lot';area(k,g,.115)
    for p in s.get_parts(g):
     if p.geom_type=='Polygon' and p.area>55:park(p)
   elif t.get('railway')=='platform':k='Platform';area(k,g,.47)
   elif t.get('place')=='square' or t.get('area:highway') in ('footway','pedestrian') or t.get('area')=='yes' and t.get('highway') in ('pedestrian','footway'):k='Plaza';area(k,g,.148)
  elif le=='playground':
   k='Play';area(k,g,.181);play(g)
  elif le=='pitch':
   k='Pitch';area(k,g,.16);pitch(g)
  elif nat=='beach':k='Beach';area(k,g,.082)
  elif lu in ('grass','meadow','village_green','orchard','recreation_ground') or nat in ('grassland','scrub','wetland'):
   k='Marsh' if nat=='wetland' else 'Grass';area(k,g,.057 if k=='Marsh' else .073)
   if lu in ('grass','village_green','orchard','recreation_ground') or nat=='scrub':grow(g,68 if nat!='scrub' else 117,nat=='scrub')
  elif lu in ('residential','commercial','retail','education','industrial'):
   grow(g,235 if lu=='residential' else 545)
   if lu=='industrial':k='Factory';area(k,g,.032)
  elif lu in ('allotments','farmland','farmyard','construction','quarry'):
   k='Soil' if lu in ['quarry','construction','farmyard'] else 'Crop';area(k,g,.042 if k=='Crop' else .048)
  if k:
   info[k]+=1;records.append([i//2,'relation' if i%2 else 'way',k,round(g.area,2),t.get('name','')])
print(info,flush=True)
tex.update(Lot='asphalt_02',Plaza='cobblestone_floor_02',Platform='concrete_floor',Grass='grass_ground',Beach='sandy_gravel',Factory='concrete_floor',Soil='sandy_gravel',Crop='grass_ground')
for k,col in dict(Lot='b5b5bc',Plaza='efebdc',Platform='eeeadd',Grass='a9d686',Beach='f5da99',Factory='c8c0bb',Soil='b89665',Crop='dac779',Marsh='768856',Play='ce835a',Pitch='468850').items():
 if stuff[k]:export(k,col,np.vstack(stuff[k]))
for k,col in dict(CarRed='b63f32',CarBlue='436fa5',Graphite='444951',SteelGrey='84919a',Ivory='fff9e6',Rubber='1f2126',Wood='b3764d',Stripe='fbf4df',Amber='ffa327',Tint='1b3544').items():export(k,col,groups[k])
exec("D['buffers']"+src.split("D['buffers']")[1].replace('V2/game/Novgorod.glb','V3/Urban.glb'))
json.dump(info,open('V3/fill.json','w'),indent=2)
with open('V3/areas.csv','w',encoding='utf-8-sig',newline='') as f:
 w=csv.writer(f);w.writerow(['OSM_ID','type','layer','area_m2','name']);w.writerows(records)
index=json.load(open('V2/game/index.json'))
for (i,j),data in added.items():
 path=Path(f'cells/{i}_{j}.json')
 cell=json.load(open(Path('V2/game')/path)) if (Path('V2/game')/path).exists() else {}
 for k,v in data.items():cell.setdefault(k,[]).extend(v)
 if [i,j] not in index['cells']:index['cells'].append([i,j])
 json.dump(cell,open(Path('V3')/path,'w'),separators=(',',':'))
json.dump(index,open('V3/index.json','w'),ensure_ascii=False,separators=(',',':'))
print('cells',len(added),len(index['cells']))

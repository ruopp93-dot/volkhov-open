"""Bake V3 attachments in small independently streamable groups. Run in godot/."""
import sys,json,zlib,zipfile,re
from collections import defaultdict, Counter
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree
import shapely as sh
from v3_coords import project

def read(name):return json.loads(Path(name).read_text())
with zipfile.ZipFile(sys.argv[1]) as archive:
    buildings=json.loads(archive.read("source/city.json"))["buildings"]
def ring(points):
    x,y=np.array(points).T
    return np.stack(project(x,-y),1)
polys=[sh.Polygon(ring(b['footprint']),[ring(h) for h in b['holes']]) for b in buildings]
tree=sh.STRtree(polys)
parts=[]
walls=[]
roofs=[]
with open("novgorod.v3bin","rb") as f:
    for p,l,n,c,r,*_ in read('novgorod.json').values():
        f.seek(p)
        d=zlib.decompress(f.read(l))
        if c:parts.append(np.frombuffer(d,'<f4',c*16,offset=n*32).reshape(-1,16).copy())
        if not n:continue
        v=np.frombuffer(d,'<f4',n*3).reshape(-1,3,3)
        tile=np.frombuffer(d,'<f4',n*2,offset=24*n).reshape(-1,3,2)[:,0,0]
        walls.append(v[(tile<4)&(v[:,0,1]>2.5)&(v[:,1,1]>2.5)&(v[:,2,1]<.3),:2])
        roofs.append(v[(tile==4)&(np.ptp(v[:,:,1],axis=1)<.12)])
props=np.vstack(parts)
del parts
codes=np.rint(props[:,12]*255).astype(int)
cells=defaultdict(dict)
signs=defaultdict(list)
stats=Counter()

def store(kind,buf):
    assert np.isfinite(buf).all()
    coords=np.floor(buf[:,[3,11]]/16).astype(int)
    order=np.lexsort(coords.T)
    cuts=np.r_[0,np.flatnonzero(np.any(np.diff(coords[order],axis=0),axis=1))+1,len(buf)]
    for i,j in zip(cuts,cuts[1:]):
        if i==j:continue
        key='%d,%d'%tuple(coords[order[i]])
        cells[key][kind]=buf[order[i:j]].astype('<f4').tobytes()
    stats[kind]+=len(buf)

def pose(x,y,z,u,v,w=1,h=1,slope=0):
    out=np.zeros((len(x),12),'<f4')
    out[:,0]=u*w
    out[:,8]=v*w
    out[:,4]=slope
    out[:,2]=-v
    out[:,10]=u
    out[:,5]=h
    out[:,3]=x
    out[:,7]=y
    out[:,11]=z
    return out

def mounts(a):
    w=np.hypot(a[:,0],a[:,8])
    return pose(a[:,3],a[:,7],a[:,11],a[:,0]/w,a[:,8]/w)

# V3 places all window panes with local +Z facing outside the wall.
win=mounts(props[(codes==40)|(codes==255)])
store(0,win)
doors=mounts(props[codes==81])
store(1,doors)
balc=mounts(props[codes==135])
store(2,balc)
ids=tree.nearest(sh.points(doors[:,[3,11]]-doors[:,[2,10]]*.12))
for row,i in zip(doors,ids):
    address=buildings[i]['address']
    match=re.search(r'(?:^|\s)(\d{1,4}[а-яА-Яa-zA-Z]?(?:/\d+)?)$',address or '')
    if not match:continue
    x,z=row[3],row[11]
    key='%d,%d'%(np.floor(x/16),np.floor(z/16))
    signs[key].append([round(float(v),4) for v in row[[3,7,11,0,8]]]+[match.group(1)])
# AC sits on a clear spandrel between floors, below a selected upper window.
w=win[(win[:,7]>3.6)&(win[:,7]<11.)][::13].copy()
w[:,7]-=.822
clear=cKDTree(balc[:,[3,7,11]]).query(w[:,[3,7,11]],distance_upper_bound=1.15)[0]
store(3,w[np.isinf(clear)])
# Follow actual top edges, even when the DEM correction slightly slopes a wall.
a,b=np.vstack(walls).transpose(1,0,2)
dx,dy,dz=(b-a).T
length=np.hypot(dx,dz)
ok=length>.42
u=dx[ok]/length[ok];v=dz[ok]/length[ok]
x,y,z=((a[ok]+b[ok])*.5).T
store(4,pose(x,y,z,u,v,length[ok]+.04,1,dy[ok]))
# Avoid covering windows, entrances, or the navigable street centreline.
a=a[ok];b=b[ok]
idx=length[ok]>4.
x,y,z=a[idx].T
u=u[idx];v=v[idx]
x=x+u*.16;z=z+v*.16
inside=sh.points(x-v*.15,z+u*.15)
flip=np.unique(tree.query(inside,predicate='within')[0])
u[flip]*=-1;v[flip]*=-1
x=x-v*.067;z=z+u*.067
pts=np.stack((x,z),1)
clear=cKDTree(props[:,[3,11]]).query(pts,distance_upper_bound=.46)[0]
road,edges,*_=read("atlas.json")
segments=[edges[e[0]] for c in read('viewcells.json')[0].values() for e in c[0]]
roads=sh.STRtree(sh.linestrings(np.array(road)[segments]))
keep=np.isinf(clear)
keep[roads.query(sh.points(pts),predicate='dwithin',distance=.61)[0]]=False
store(5,pose(x,y*.5,z,u,v,1,y)[keep])
# Vents only on broad nearly flat roof triangles, with room on all sides.
r=np.vstack(roofs)
p=r.mean(axis=1)
d=np.roll(r,-1,axis=1)-r
size=np.linalg.norm(np.cross(d[:,0],d[:,1]),axis=1)
mask=(size>23)&(p[:,1]>3.8)&(size/(3*np.max(np.linalg.norm(d,axis=2),axis=1))>.44)
p=p[mask][::2]
axis=d[mask,0][::2]
axis/=np.linalg.norm(axis,axis=1)[:,None]
store(6,pose(*p.T,axis[:,0],axis[:,2]))
# V3 has a mostly flat cap layer, even for small freestanding houses.
# Use an oriented rectangle only on simple residential footprints. Match
# actual cap elevations rather than adding the nominal height twice.
tops=np.vstack(roofs)
centers=sh.points(tops.mean(axis=1)[:,[0,2]])
cap_tree=sh.STRtree(centers)
gables=[[],[]]
for i,b in enumerate(buildings):
    if b['type'] not in ['house','detached','residential','apartments','yes']:continue
    if b['type'] not in ['house','detached'] and b['roof'] not in ['gabled','hipped']:continue
    if b['part'] or b['has_parts'] or b['base'] or b['holes'] or b['levels']>5:continue
    poly=polys[i]
    rect=poly.minimum_rotated_rectangle
    if rect.area<4 or poly.area<.966*rect.area:continue
    choices=cap_tree.query(poly,predicate='contains')
    if not len(choices):continue
    sel=tops[choices]
    # Reject partial or overlapping caps before fitting a pitched roof.
    cap=sh.union_all(sh.polygons(sel[:,:,[0,2]]))
    if cap.intersection(rect).area < .95*rect.area:continue
    height=sel[:,:,1].mean()
    if np.ptp(sel[:,:,1])>.19 or abs(b['height']*.53-height)>.42:continue
    dirs=np.diff(np.asarray(rect.exterior.coords),axis=0)
    lengths=np.linalg.norm(dirs,axis=1)
    if lengths.max()>32 or lengths.min()<1.45:continue
    u,v=dirs[lengths.argmax()]/lengths.max()
    x,z=rect.centroid.coords[0]
    depth=lengths.min()+.16
    rise=min(1.63,depth*.29)
    span=lengths.max()+.16
    gables[int(b['roof']=='hipped')].append([span*u,0,-depth*v,x,0,rise,0,height-.1,span*v,0,depth*u,z])
roof_cells=defaultdict(lambda:[[],[]])
for i,rows in enumerate(gables):
    for row in rows:
        key='%d,%d'%(np.floor(row[3]/48),np.floor(row[11]/48))
        roof_cells[key][i].extend(round(float(value),5) for value in row)
Path('rooflines.json').write_text(json.dumps(roof_cells,separators=(',',':')))
print('roofs',list(map(len,gables)))
# Store one deflated record per cell. Table contains counts in mesh order.
index={}
with open("facades.v3bin","wb") as target:
    for key,items in cells.items():
        raw=[items.get(i,b'') for i in range(7)]
        data=zlib.compress(b''.join(raw),6)
        index[key]=[target.tell(),len(data),*[len(block)//48 for block in raw],signs.get(key,[])]
        target.write(data)
Path("facades.json").write_text(json.dumps(index,ensure_ascii=False,separators=(',',':')))
print(stats,'numbers',sum(map(len,signs.values())),'cells',len(index))

"""Run in godot/ after footprints.py. Preclip sidewalk runs to other streets."""
import json
from pathlib import Path
import numpy as np
import shapely as sh

def read(name):
    return json.loads(Path(name+'.json').read_text())

nodes,edges,*_=read('atlas')
labels,ids,kinds,_=read('streets')
styles=read('streets_photo')
rows=np.array([row for cell in read('viewcells')[0].values() for row in cell[0]])
ids_edge,allowed,track,junctions=rows.T
pairs=np.array(edges)[ids_edge]
roads=np.array(nodes)[pairs]
a,b=roads[:,0],roads[:,1]
length=np.linalg.norm(b-a,axis=1)
u=(b-a)/length[:,None]
v=np.stack((u[:,1],-u[:,0]),axis=1)
wide=np.array([ids[i]>=0 and styles.get(labels[ids[i]],[''])[0]=='wide' for i in pairs[:,0]])
width=np.where(track==0,.68,np.where(track==1,1.07,np.where(wide,2.1,1.46)))
# Include the overlap added to the rendered ends of the road boxes.
axis=sh.linestrings(np.stack((a-u*.344,b+u*.344),axis=1))
tree=sh.STRtree(sh.buffer(axis,width,cap_style='flat'))
posts=sh.points(a+v*np.where(track==2,width+.18,1.5)[:,None])
blocked=set(tree.query(posts,predicate='dwithin',distance=.105)[0])
out={}
clipped=0
for i in np.flatnonzero(track==2):
    key=int(ids_edge[i])
    runs=[]
    for side in (-1,1):
        offset=side*v[i]*(width[i]+.165)
        line=sh.LineString(roads[i]+offset)
        others=tree.query(line,predicate='dwithin',distance=.22)
        other=others[others!=i]
        # Join continuations instead of cutting a notch at every map node.
        shares=(pairs[other,:,None]==pairs[i]).any(axis=(1,2))
        continuation=shares & (np.abs(u[other]@u[i])>.995) & (width[other]==width[i])
        other=other[~continuation]
        free=line
        if len(other):
            free=line.difference(sh.union_all(sh.buffer(tree.geometries[other],.22,quad_segs=3)))
        for piece in sh.get_parts(free):
            if piece.length<.55:continue
            start,end=sorted((np.array(piece.coords)[[0,-1]]-a[i]-offset)@u[i])
            runs.extend([side,round(start,3),round(end,3)])
    if len(runs)!=6 or sum(runs[j+2]-runs[j+1] for j in range(0,len(runs),3))<length[i]*2-.01:
        clipped+=1
    out[key]=[int(i not in blocked),runs]
Path('road_edges.json').write_text(json.dumps(out,separators=(',',':')))
print(len(out),'roads',clipped,'trimmed',sum(1 for ok,_ in out.values() if not ok),'excluded posts')

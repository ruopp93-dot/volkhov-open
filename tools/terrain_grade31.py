"""Audit the actual 0.31 baked travel surface, without authoring fake terrain.
Run from repo root: python tools/terrain_grade31.py [godot]
The 10% grade is an internal gameplay target, not a road standard or survey.
"""
from pathlib import Path
import json, struct, sys, zlib
import numpy as np

root = Path(sys.argv[1] if len(sys.argv)>1 else 'godot')
terrain = (root/'terrain31.bin').read_bytes()
assert terrain[:4]==b'VHG1'
size,crc=struct.unpack_from('<II',terrain,4)
raw=zlib.decompress(terrain[12:]); assert len(raw)==size==4*1537**2 and zlib.crc32(raw)==crc
heights=np.frombuffer(raw,'<u2').reshape(2,1537,1537).astype(np.float64)
heights=(np.clip(heights,1500,6800)-1700)*(.01*.33671948356573417)

def sample(p,layer=1):
    p=np.asarray(p,dtype=float)
    u=np.clip((p[:,0]+2772)/4,0,1536); v=np.clip((p[:,1]+3722)/4,0,1536)
    i=np.minimum(u.astype(int),1535); j=np.minimum(v.astype(int),1535); u-=i; v-=j
    g=heights[layer]
    # Same diagonal and interpolation as terrain31.gd.
    return np.where(u+v<=1,g[j,i]*(1-u-v)+g[j,i+1]*u+g[j+1,i]*v,g[j+1,i+1]*(u+v-1)+g[j,i+1]*(1-v)+g[j+1,i]*(1-u))

lanes=(root/'lanes.bin').read_bytes(); expected=struct.unpack_from('<I',lanes)[0]
data=zlib.decompress(lanes[4:]); assert len(data)==expected
cursor=0

def chunk(dtype):
    global cursor
    size=struct.unpack_from('<I',data,cursor)[0]; cursor+=4
    assert cursor+size<=len(data)
    values=np.frombuffer(data[cursor:cursor+size],dtype); cursor+=size
    return values

out={"terrain_crc32":f"{crc:08x}","sample_spacing_world_units_max":1.0,"grade_threshold_gameplay":0.1,"networks":{}}
for name in ['walk','car']:
    nodes=chunk('<f4').reshape(-1,2); edges=chunk('<i4').reshape(-1,2); original=chunk('<i4')
    assert np.isfinite(nodes).all() and (edges>=0).all() and (edges<len(nodes)).all()
    v=nodes[edges[:,0]].astype(float);w=nodes[edges[:,1]].astype(float)
    length=np.linalg.norm(w-v,axis=1); steps=np.maximum(1,np.ceil(length).astype(int));mx=np.zeros(len(edges))
    for n in np.unique(steps):
        ids=np.flatnonzero(steps==n)
        q=v[ids,None,:]+(w[ids]-v[ids])[:,None,:]*np.linspace(0,1,n+1)[None,:,None]
        h=sample(q.reshape(-1,2)).reshape(len(ids),n+1)
        mx[ids]=np.max(abs(np.diff(h,axis=1)),axis=1)/np.maximum(length[ids]/n,1e-4)
    assert np.isfinite(mx).all()
    pair=int(np.argmax(mx))
    out['networks'][name]={"nodes":len(nodes),"stored_edges":len(edges),"sampled_intervals":int(steps.sum()),"grade_p50_p95_p99_max_percent":[round(float(x)*100,4) for x in np.percentile(mx,[50,95,99,100])],"edges_above_10_percent":int((mx>.1).sum()),"worst":{"a":v[pair].tolist(),"b":w[pair].tolist(),"grade_percent":round(float(mx[pair])*100,4)}}

nodes,edges,*_=json.loads((root/'atlas.json').read_text()); kinds=json.loads((root/'streets.json').read_text())[2]
assert len(edges)==len(kinds)
bridge_edges=np.array([edge for edge,kind in zip(edges,kinds) if kind==2],dtype=int)
b=np.asarray(nodes,dtype=float)[bridge_edges].mean(axis=1)
clearance=sample(b)-sample(b,0)
out['bridge_tagged_atlas_edges']={"count":len(bridge_edges),"midpoint_deck_minus_ground_world_units_min_p50_max":[round(float(v),4) for v in np.percentile(clearance,[0,50,100])],"note":"Computed surface difference, not engineering clearance. Rail geometry is not included in this road graph."}
p=Path(__file__).with_name('terrain_grade31_report.json');p.write_text(json.dumps(out,indent=2,ensure_ascii=False)+'\n')
print(json.dumps(out,ensure_ascii=False,indent=2)); assert all(x['edges_above_10_percent']==0 for x in out['networks'].values()),'grade envelope exceeded'

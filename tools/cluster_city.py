"""Run after v3_pack.py in godot/. Group dense facade instances into 8 m game-space bins."""
import json, zlib
from pathlib import Path
import numpy as np

def cluster(raw, n, count):
    if count < 48:
        return raw, 0
    boxes = np.frombuffer(raw, '<f4', count*16, offset=n*32).reshape(count,16)
    grid = np.floor(boxes[:,[3,11]]/8)
    order = np.lexsort(grid.T)
    cuts = np.flatnonzero(np.any(np.diff(grid[order],axis=0),axis=1))+1
    if not len(cuts):
        return raw, 0
    rows = boxes[order]
    transforms = rows[:,:12].reshape(-1,3,4)
    center = transforms[:,:,3]
    extent = np.abs(transforms[:,:,:3]).sum(axis=2)*.5
    starts = np.r_[0,cuts]
    lo = np.minimum.reduceat(center-extent,starts,axis=0)-.12
    hi = np.maximum.reduceat(center+extent,starts,axis=0)+.12
    bounds = np.column_stack(((lo+hi)*.5,(hi-lo)*.5,np.diff(np.r_[starts,count]))).astype('<f4')
    assert len(bounds)<=63 and np.array_equal(rows[np.argsort(order)],boxes)
    return raw[:n*32]+rows.tobytes()+bounds.tobytes(),len(bounds)

if __name__=='__main__':
    data=Path('novgorod.v3bin')
    index=Path('novgorod.json')
    records=json.loads(index.read_text())
    tmp=data.with_suffix('.tmp')
    with data.open('rb') as src, tmp.open('wb') as dst:
        for key,(p,l,n,c,r) in records.items():
            src.seek(p)
            piece=src.read(l)
            raw=zlib.decompress(piece)
            assert len(raw)==n*32+c*64
            grouped,bins=cluster(raw,n,c)
            if bins:
                piece=zlib.compress(grouped,5)
            records[key]=[dst.tell(),len(piece),n,c,r,bins]
            dst.write(piece)
    print(sum(rec[5] for rec in records.values()),'groups')
    tmp.replace(data)
    index.write_text(json.dumps(records,separators=(',',':')))

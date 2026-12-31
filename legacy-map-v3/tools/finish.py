for m,col in dict(Walls='da906f',Tower='e89075',Ballast='c4bcb6',Rails='dfe3eb',Bridges='adaaaa',Paths='f4ece1',Streets='dadde2',Paint='fffadf',Piers='b2aea8',Steel='70757d',Curb='dddddd').items():export(m,col,groups.pop(m,[]))
tree=s.STRtree(roadlines)
for x,y,t in props:
 h=ground(x,y);hw=t.get('highway');rw=t.get('railway');am=t.get('amenity')
 if hw in ['traffic_signals','crossing']:
  l=roadlines[tree.nearest(s.Point(x,y))];d=l.project(s.Point(x,y));u,v=l.interpolate(max(0,d-.5)).coords[0];u1,v1=l.interpolate(d+.5).coords[0];ang=atan2(v1-v,u1-u)
  if l.distance(s.Point(x,y))>7:continue
  if hw=='crossing':
   for j in range(-3,4):prop('paint',x+cos(ang)*j*.82,y+sin(ang)*j*.82,h+.34,ang,.4,6,.035)
  else:
   xx=x-4*sin(ang);yy=y+4*cos(ang);prop('pole',xx,yy,h+1.8,ang,.12,.12,4);prop('box',xx,yy,h+3.5,ang,.43,.48,1.16);prop('red',xx,yy,h+3.83,ang,.46,.49,.21)
 if hw=='bus_stop':
  prop('canopy',x,y,h+2.7,0,4,1.8,.14)
  for j in [-1,1]:prop('pole',x+j*1.85,y,h+1.24,0,.13,.13,2.85)
 if am=='bench' or hw=='bus_stop':
  prop('wood',x,y,h+.58,0,1.8,.52,.15)
  for j in [-1,1]:prop('pole',x+j*.7,y,h+.23,0,.12,.34,.62)
 if am=='waste_basket':prop('box',x,y,h+.46,0,.54,.54,.96)
 if rw in ['crossing','level_crossing']:prop('red',x+3,y,h+1,0,.26,.26,2)
 if rw=='switch':prop('box',x+1.6,y,h+.45,0,.5,.5,.37)
blocks=[g for i,t,g in a if 'building' in t or 'building:part' in t or t.get('natural')=='water' or t.get('waterway')=='riverbank']
avoid=s.STRtree(blocks);avoid2=s.STRtree([g for i,t,g in r]);forest=[]
for i,t,g in a:
 if t.get('natural')=='wood' or t.get('landuse')=='forest' or t.get('leisure') in ['park','garden']:
  q=g.buffer(0).intersection(B)
  if q.is_empty:continue
  x,y,u,v=q.bounds;nn=int(min(35000,(u-x)*(v-y)/(95 if t.get('leisure') else 370)))
  rng=np.random.default_rng(i);p=rng.uniform([x,y],[u,v],(nn,2));p=p[s.contains_xy(q,p[:,0],p[:,1])]
  if len(p):forest.append(p)
p=np.vstack(forest);valid=np.ones(len(p),bool);pts=s.points(p)
for tr,dist in [(avoid,3.6),(avoid2,6.8)]:valid[tr.query(pts,predicate='dwithin',distance=dist)[0]]=False
p=p[valid];used=set()
for (x,y),h in zip(p,H(p)):
 tile=(int(x//5),int(y//5))
 if tile in used:continue
 used.add(tile);size=random.uniform(5,14);rad=size*random.uniform(.32,.54)
 prop('trunk',x,y,h+.22*size,0,.34,.34,.49*size)
 prop(random.choice(['oak','pine','birch']),x,y,h+.64*size,random.random()*6,rad,rad,.79*size)
print('Trees',len(used),'cells',len(cells),'tracks',len(tracks),'network',cnt)
def save(n,o):json.dump(o,open('V2/game/'+n+'.json','w'),separators=(',',':'),ensure_ascii=False)
for (x,y),data in cells.items():save('cells/%d_%d'%(x,y),data)
save('index',dict(places=landmarks,addresses=addresses,streets=streets,tracks=tracks,cells=list(cells),terrain=c['terrain']['elevations']))
json.dump(dict(objects=dict(sum((collections.Counter({k:len(v) for k,v in cell.items()}) for cell in cells.values()),collections.Counter())),landmarks=landmarks),open('V2/stats.json','w'),ensure_ascii=False,indent=2)

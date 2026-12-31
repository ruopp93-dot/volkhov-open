a,r=pickle.load(open('geo','rb'))
tracks=[];streets=[];roadlines=[];props=json.load(open('points.json'))
def exec_road(i,t,l,p,n,h,ds,wall,rail,bridge,hw,strip):
 w=ROAD_WIDTH.get(hw,4)
 if str(t.get('lanes','')).isdigit() and hw not in ['path','footway']:w=max(3.4,min(28,3.35*int(t['lanes'])))
 if wall:strip('Walls',4,0,9,11)
 elif rail:
  strip('Ballast',3.65,0,0,.85 if bridge else 0)
  for off in [-.795,.795]:strip('Rails',.07,off,.24,.17)
  tracks.append([i,np.round(np.c_[p[:,0],h+.24,-p[:,1]],3).tolist(),t.get('electrified','unknown')])
 else:
  if hw in ['path','footway','steps','cycleway']:w=2.2
  strip('Bridges' if bridge else 'Paths' if w<4 else 'Streets',w,0,0,1 if bridge else .29)
  if t.get('name'):streets.append([t['name'],np.round(p,2).tolist()])
  if w>4.5:roadlines.append(l)
  if w>=6 and not bridge:
   for side in (-1,1):strip('Curb',.16,side*(w/2+.06),.11,.34)
  if w>=6.5:
   for side in [-1,1]:strip('Paint',.12,side*(w/2-.28),.018)
 if bridge:
  for side in (-1,1):
   strip('Steel',.12,side*(w*.5-.1),1.08,.14);strip('Steel',.09,side*(w*.5-.1),.59,.08)
  if t.get('name') and l.length>120:register(t['name'],*l.interpolate(.5,normalized=True).coords[0])
 cum=np.r_[0,ds.cumsum()]
 def samples(spacing,offset=.5):
  for d in np.arange(offset,l.length,spacing):
   j=min(len(ds)-1,np.searchsorted(cum,d,side='right')-1);f=(d-cum[j])/max(ds[j],1e-8)
   x,y=p[j]*(1-f)+p[j+1]*f;zz=h[j]*(1-f)+h[j+1]*f
   dx,dy=(p[j+1]-p[j])/max(.001,ds[j])
   yield x,y,zz,atan2(dy,dx),-dy,dx
 if rail:
  for x,y,z0,ang,nx,ny in samples(.66,.32):prop('tie' if i%4 else 'wood',x,y,z0+.05,ang,.22,2.7,.12)
  if t.get('electrified')=='contact_line':
   strip('Steel',.047,0,5.9,.05)
   for x,y,z0,ang,nx,ny in samples(48):prop('pole',x+nx*3,y+ny*3,z0+3.4,ang,.18,.18,7.4);prop('pole',x+nx*1.5,y+ny*1.5,z0+6,ang,.13,3.3,.12)
 elif wall:
  for x,y,z0,ang,nx,ny in samples(2.7):
   for j in [-1,1]:prism('Walls',x+nx*j*1.55,y+ny*j*1.55,z0+8.9,1.35,.8,1.37,ang)
 elif w>=6.5:
  for x,y,z0,ang,nx,ny in samples(7,2):prop('paint',x,y,z0+.03,ang,3,.13,.025)
  for x,y,z0,ang,nx,ny in samples(35,12):
   k=w*.5+(.7 if not bridge else -.22);x+=nx*k;y+=ny*k
   prop('pole',x,y,z0+3.15,ang,.14,.14,7.1);prop('light',x,y,z0+6.78,ang,.48,1.08,.16)
 if bridge:
  for x,y,z0,ang,nx,ny in samples(3.5):
   for j in [-1,1]:prop('pole',x+j*nx*(w*.5-.1),y+j*ny*(w*.5-.1),z0+.5,ang,.09,.09,1.13)
  if l.length>30:
   for x,y,z0,ang,nx,ny in samples(37,18):prism('Piers',x,y,z0-13,2.4,w*.7,12.42,ang)

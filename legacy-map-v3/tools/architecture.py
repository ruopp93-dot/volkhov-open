import random,os
random.seed(77)
from math import sin,cos,pi,hypot,atan2
os.makedirs('V2/game/cells',exist_ok=True)
cells=collections.defaultdict(lambda:collections.defaultdict(list))
def prop(k,x,y,h,angle=0,w=1,d=1,t=1):
 cells[int(x//300),int(y//300)][k].append([round(float(f),3) for f in (x,h,-y,angle,w,t,d)])
def prism(m,x,y,h,w,d,t,angle=0):
 u,v=cos(angle),sin(angle)
 pts=[(x+u*i-v*j,y+v*i+u*j,h) for i,j in [(-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2)]]
 roof=[(a,b,h+t) for a,b,_ in pts]
 for j in range(4):quad(m,pts[j-1],pts[j],roof[j],roof[j-1])
 quad(m,*roof)
def lathe(m,x,y,h,profile,N=14,ang=0):
 for (z0,r0),(z1,r1) in zip(profile,profile[1:]):
  def at(i,r,z):return (x+r*cos(ang+i*2*pi/N),y+r*sin(ang+i*2*pi/N),h+z)
  for i in range(N):quad(m,at(i,r0,z0),at(i+1,r0,z0),at(i+1,r1,z1),at(i,r1,z1))
def dome(x,y,h,r,mat):
 lathe('Church',x,y,h,[(0,.79*r),(1.65*r,.79*r),(1.7*r,0)])
 for j in range(10):
  a=j*pi/5;prism('Glass',x+.775*r*cos(a),y+.775*r*sin(a),h+.34*r,.07*r,.22*r,.98*r,a)
 lathe(mat,x,y,h,[(r*t,r*w) for t,w in [(1.52,.83),(1.73,1),(2.05,.96),(2.45,.64),(2.88,.16),(3,.02)]],20)
 prism('Gold',x,y,h+2.9*r,.18,.18,.82*r);prism('Gold',x,y,h+3.46*r,.54*r,.15,.15)
def arch(x,y,h,w,a):
 for sign in (-1,1):
  prism('Church',x+cos(a)*sign*w*.46,y+sin(a)*sign*w*.46,h-.8,w*.115,1.3,4.1,a)
 for j in range(12):
  u=(j-5.5)/12;v=math.sqrt(max(0,.25-u*u))
  prism('Church',x+cos(a)*u*w,y+sin(a)*u*w,h+3+v*w*.67,w/12+.006,1.36,2.7-v*w*.67,a)
 prism('Dome',x,y,h+5.7,w,1.7,.28,a)
def ground(x,y):return float(H(np.array([[x,y]]))[0])
landmarks=[];addresses=[];counts=collections.Counter()
def register(name,x,y):landmarks.append([name,round(x,2),round(y,2),round(ground(x,y),2)])
overrides=json.load(open('overrides.json',encoding='utf-8')) if os.path.isfile('overrides.json') else {}
custom=[]
for b in c['buildings']:
 if b['has_parts']:continue
 p=s.Polygon(b['footprint'],b['holes']);i=b['id'];name=b['name'];kind=b['type'];h=b['ground_z'];x,y=p.centroid.coords[0]
 if b['address'] or name:addresses.append([b['address']+' '+name,x,y])
 if str(i) in overrides:
  o=overrides[str(i)]
  custom.append(dict(file=o["file"],x=x,y=h,z=-y,yaw=o.get("yaw",0),scale=o.get("scale",1)))
  continue
 tower=i in (27676490,27676491,27676492,27676493,27676494,27676495,27676496,27676498,27676499,41172915,363008885)
 church=kind in ['cathedral','church','chapel'] or name.lower().startswith(('церковь ','собор ','храм ','николо-дворищенский'))
 if tower or church or i in [831983299,28258527,26744211,28258195,-16175400,-1028994500]:register(name or b['address'] or 'Храм',x,y)
 if i==28258527:
  for (x1,y1),(x2,y2) in [((457,-362),(435,-354)),((435,-354),(452,-222)),((452,-222),(477,-226))]:
   L=hypot(x2-x1,y2-y1);nn=max(1,round(L/5))
   for j in range(nn):
    a0=x1+(x2-x1)*(j+.5)/nn;b0=y1+(y2-y1)*(j+.5)/nn;arch(a0,b0,ground(a0,b0),L/nn,atan2(y2-y1,x2-x1))
  continue
 height=b['height']
 if tower:height=23 if i==27676493 else 14.5
 if church and not b['levels_known']:height=20 if i==27275126 else 15 if p.area>300 else 10
 if i==28258195:height=16
 if i==831983299:height=13
 top=height+h
 base=h+b['base'] if b['base'] else min(h,min(H(np.array(b['footprint']))))-.7
 k='Tower' if tower else 'Church' if church or i in [831983299,26744211,28258195,-16175400] else 'Brick' if b['material']=='brick' or kind=='industrial' else 'Panel' if kind=='apartments' and i%2 else 'Stone' if b['levels']>=3 else 'Houses'
 counts[k]+=1
 for q in [p.exterior,*p.interiors]:
  for (x1,y1),(u,v) in zip(q.coords,list(q.coords)[1:]):
   quad(k,(x1,y1,base),(u,v,base),(u,v,top),(x1,y1,top))
   L=hypot(u-x1,v-y1)
   if L<3.1 or kind in ['garage','garages','roof','shed','service'] or b['part']:continue
   dx,dy=(u-x1)/L,(v-y1)/L;angle=atan2(dy,dx)
   floors=1 if church or tower else max(1,min(26,b['levels']))
   step=height/floors;cols=max(1,int(L/(4.8 if church or tower else 3.2)))
   for j in range(cols):
    off=L*(j+.5)/cols;xx=x1+dx*off+dy*.069;yy=y1+dy*off-dx*.069
    if not church and not tower and j==cols//2 and L>11:
     prop('door',xx,yy,h+1.12,angle,1.6,.24,2.24);prop('canopy',xx+dy*.68,yy-dx*.68,h+2.37,angle,2.5,1.5,.16)
    for f in range(floors):
     if f==0 and j==cols//2 and L>11 and not (tower or church):continue
     z1=h+(f+.51)*step
     w=.61 if tower else .96 if church else 1.65
     hh=1.1 if tower else 3.8 if church else min(step*.56,1.74)
     key='pane' if (i+j*7+f*3)%5 else 'warm'
     prop(key,xx,yy,z1,angle,w,.13,hh)
     if kind=='apartments' and f>0 and j%4==1:
      prop('canopy',xx+dy*.56,yy-dx*.56,z1-step*.48,angle,2.76,1.22,.16)
      prop('balcony',xx+dy*1.12,yy-dx*1.12,z1-step*.48+.58,angle,2.76,.11,1.02)
     if abs(xx)<1900 and abs(yy)<1600:
      for sign in [-1,1]:
       a1=xx+sign*dx*w*.5;b1=yy+sign*dy*w*.5
       if sign==-1:A=(a1,b1,z1-hh*.5);D1=(a1,b1,z1+hh*.5)
       else:quad('Glass',A,(a1,b1,z1-hh*.5),(a1,b1,z1+hh*.5),D1)
 for xx,yy in tri(p).reshape(-1,2):groups['RedRoof' if i%5==1 else 'Roof'].append((xx,yy,top))
 if tower:
  rad=max(3,math.sqrt(p.area)*.74);lathe('Timber',x,y,top,[(0,rad),(rad*1.4,.23),(rad*1.43,0)],8)
  prism('Gold',x,y,top+rad*1.36,.16,.16,2.4)
 elif church:
  radius=min(4.5,max(1.25,math.sqrt(p.area)*.14))
  dome(x,y,top,radius,'Gold' if i in (27275126,88178137) else 'Dome')
  if i in [27275126,88178137,46781440,-1733629400]:
   for ax,ay in ([(1,1),(-1,1)] if i==46781440 else [(1,1),(-1,1),(1,-1),(-1,-1)]):
    dome(x+(ax*.81+ay*.59)*radius*1.85,y+(-ax*.59+ay*.81)*radius*1.85,top,radius*.7,'Dome')
   if i==27275126:dome(x-13,y-4,top,2.35,'Dome')
 elif i==831983299:
  for j in range(-2,3):
   arch(x+j*2,y+j*3.86,top,4.35,1.09)
   lathe('Gold',x+j*2,y+j*3.86,top+1,[(0,1.1),(1,.7),(2,.4)])
 elif i==26744211:
  prism('Church',x,y,top,10,10,9,-.36);lathe('Dome',x,y,top+9,[(0,7),(8,.16)],4,.42);prism('Gold',x,y,top+17,.2,.2,4)
 elif i==28258195:
  prism('Church',x,y,top,23,26,10,.4)
  for j in range(-4,5):prism('Church',x+3*j,y-13,top,1,7,5+abs(j),.25)
 elif kind in ['house','detached','hut'] and p.area>22 and p.area<340:
  v1=np.array(p.minimum_rotated_rectangle.exterior.coords[:4])
  if np.linalg.norm(v1[1]-v1[0])>np.linalg.norm(v1[2]-v1[1]):v1=np.roll(v1,1,0)
  mid=(v1[0]+v1[1])/2;end=(v1[2]+v1[3])/2
  for j in (0,2):quad('RedRoof',(*v1[j],top),(*mid,top+2.1),(*end,top+2.1),(*v1[(j+3)%4],top)) if j==0 else quad('RedRoof',(*v1[1],top),(*mid,top+2.1),(*end,top+2.1),(*v1[2],top))
x,y=16.7,14.99;h=ground(x,y);register('Тысячелетие России',x,y)
lathe('Piers',x,y,h,[(-.5,7),(1,7),(1.4,5.1),(4,4.9),(5,5.2),(5.4,0)],32)
lathe('Bronze',x,y,h,[(5,4.6),(6,4.3),(8,3),(8.2,0)],28)
lathe('Bronze',x,y,h,[(10+2.6*sin(j*pi/16),2.6*cos(j*pi/16)) for j in range(-8,9)],28)
prism('Gold',x,y,h+12,.22,.22,3.8);prism('Gold',x,y,h+14.9,1.8,.22,.2)
for j in range(24):
 a0=j*pi/12;lathe('Bronze',x+3.9*cos(a0),y+3.9*sin(a0),h+5,[(0,.41),(1.6,.25),(2,.35),(2.4,0)],7)
for m,col in dict(Brick='e8b59c',Stone='ffeedd',Panel='fff6ea',Houses='eac190',Roof='9ca8af',RedRoof='de997c',Glass='33495c',Tower='eb8564',Church='fff9ed',Gold='efb939',Dome='738693',Timber='9c7854',Bronze='476257').items():export(m,col,groups.pop(m,[]))
print(counts)

json.dump(custom,open('V2/game/overrides.json','w'))

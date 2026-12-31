import os,json,struct,math,numpy as np,shapely as s,collections
from math import *
path='V2/game/Novgorod.glb'
with open(path,'rb') as f:
 f.seek(12);size=struct.unpack('<I',f.read(4))[0];f.read(4);D=json.loads(f.read(size));f.read(8);buf=bytearray(f.read())
if any(q['name']=='Limestone' for q in D['nodes']):raise SystemExit('Already detailed')
exec(open('writer.py').read().split("D.update")[0])
exec(open('writer.py').read().split('assets={}')[1].split('def texture')[0])
exec("def export"+open('writer.py').read().split('def export')[1])
tex={}
exec('def quad'+open('city.py').read().split('def quad')[1].split('exec(')[0])
exec('def prism'+open('architecture.py').read().split('def prism')[1].split('def dome')[0])
groups=collections.defaultdict(list)
def facade(x,y,ang,z,L,count,church):
 u,v=cos(ang),sin(ang);w=L/count
 def local(m,a,b,h,ww,dd,hh):prism(m,x+u*a+v*b,y+v*a-u*b,z+h,ww,dd,hh,ang)
 def arc(m,a,h,r,thick,depth):
  for j in range(24):
   def pt(k,rad,b):
    ca=a+cos(k*pi/24)*rad
    return (x+u*ca+v*b,y+v*ca-u*b,z+h+sin(k*pi/24)*rad)
   for r0,d0,r1,d1 in [(r,depth,r+thick,depth),(r+thick,0,r+thick,depth),(r,depth,r,0)]:
    quad(m,pt(j,r0,d0),pt(j+1,r0,d0),pt(j+1,r1,d1),pt(j,r1,d1))
 H=20 if church else 10
 local('Granite',L/2,.27,-1,L+.4,.67,2)
 local('Limestone',L/2,.26,H-.38,L+.55,.84,.48)
 for j in range(count+1):
  a=w*j
  for off in [0,.29]:local('Limestone',a,.18+off,0,.98-off,.6,H)
  local('Granite',a,.35,.08,1.42,.97,1.2)
  local('Limestone',a,.4,H-.95,1.23,1,.46)
  if j==count:continue
  a+=w/2
  if church:
   arc('Copper',a,H,w*.49,.22,.93)
   arc('Limestone',a,H,.015,w*.49,.47)
   arc('Limestone',a,H-.07,w*.4,.26,.7)
   arc('Limestone',a,H-.12,w*.34,.13,.61)
   for off in [-.85,.85]:
    local('Recess',a+off,.16,10,.64,.34,4.6)
    arc('Recess',a+off,14.6,.01,.32,.33)
    arc('Limestone',a+off,14.6,.34,.21,.53)
    local('Limestone',a+off,.33,9.78,1.26,.78,.26)
  if j==count//2 or not church:
   hh=3.45 if church else 4.3
   local('Recess',a,.35,0,3.35,.8,hh)
   arc('Recess',a,hh,.01,1.66,.75)
   for l in range(3):
    dep=1.22-l*.14
    arc('Limestone',a,hh,1.68+l*.32,.29,dep)
    for sign in [-1,1]:local('Limestone',a+sign*(1.82+l*.32),dep/2,0,.3,dep,hh)
   local('Copper',a,.81,.01,.065,.09,hh)
   for l in range(3):local('Granite',a,1+l*.42,-.45,5.45,.9,1.1-.22*l)
for b in json.load(open('out/city.json'))['buildings']:
 if b['id']==27275126:
  p=s.Polygon(b['footprint']).minimum_rotated_rectangle
  q=list(s.orient_polygons(p).exterior.coords)
  for (x,y),(u,v) in zip(q,q[1:]):facade(x,y,atan2(v-y,u-x),b['ground_z'],hypot(v-y,u-x),5,True)
 if b['id']==26744211:
  facade(-1384.3,608,atan2(24.24,9.19),b['ground_z'],48,7,False)
  for j in range(4):
   a=-.36+pi/2*j;u,v=cos(a),sin(a);x,y=s.Polygon(b['footprint']).centroid.coords[0];h=b['ground_z']+15
   for k in range(36):
    t=k*pi/18
    prism('Recess',x+5.14*u+1.86*cos(t)*v,y+5.14*v-1.86*cos(t)*u,h+1.86*sin(t),.27,.28,.26,a)
   prism('Recess',x+5.12*u,y+5.12*v,h,.23,.17,1.5,a)
   prism('Recess',x+5.12*u+.58*v,y+5.12*v-.58*u,h,.23,1.22,.15,a)
for m,col in dict(Granite='938372',Limestone='fff7e6',Recess='372f29',Copper='57726a').items():export(m,col,groups[m])
exec("D['buffers']"+open('city.py').read().split("D['buffers']")[1])

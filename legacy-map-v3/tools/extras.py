import collections
verts=collections.defaultdict(list);faces=collections.defaultdict(list)
palette=dict(tie='85827d',wood='78482f',trunk='60462e',oak='527436',pine='22513a',birch='86a447',pole='52555a',paint='faf9ed',door='473525',balcony='abb2be',canopy='bcb6a8',light='fff8ce')
for file in os.listdir('V2/game/cells'):
 i,j=map(int,file[:-5].split('_'))
 if not (-6<=i<=2 and -2<=j<=3):continue
 for k,items in json.load(open('V2/game/cells/'+file)).items():
  if k not in palette:continue
  for x,h,mz,ang,w,t,d in items:
   y=-mz
   if min(math.hypot(x-50,y),math.hypot(x+1400,y-640)*4)>720:continue
   n=len(verts[k]);u,v=math.cos(ang),math.sin(ang)
   if k in ['oak','birch','pine']:
    for level,rad in [(-.5,.04),(-.28,.47),(.14,.41 if k!='pine' else .23),(.5,.015)]:
     for l in range(7):
      a=l*math.pi*2/7+ang
      verts[k].append((x+w*math.cos(a)*rad,y+d*math.sin(a)*rad,h+t*level))
    for l in range(3):
     for q in range(7):
      ix=n+l*7;f=ix+q;g=ix+(q+1)%7;faces[k].append((f,g,g+7,f+7))
   else:
    for height in [-.5,.5]:
     for a,b in [(-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2)]:verts[k].append((x+a*u-b*v,y+a*v+b*u,h+t*height))
    for q in range(4):f=n+q;g=n+(q+1)%4;faces[k].append((f,g,g+4,f+4))
    faces[k].append((n+4,n+5,n+6,n+7))
for k,vs in verts.items():
 mesh=bpy.data.meshes.new(k);mesh.from_pydata(vs,[],faces[k]);obj=bpy.data.objects.new('Preview_'+k,mesh);sc.collection.objects.link(obj)
 mat=bpy.data.materials.new(k);mat.diffuse_color=[(h/255)**2.2 for h in bytes.fromhex(palette[k])]+[1];mesh.materials.append(mat)

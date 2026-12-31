extends Node3D
# Two shared meshes, movement follows the same edges as the visible streets.
var fleets=[[],[]]
var meshes=[]
var links=[{},{}]
var pool=[[],[]]
var last=Vector2.INF
var rng=RandomNumberGenerator.new()
var builder=SurfaceTool.new()
var cube=BoxMesh.new().get_mesh_arrays()
var vehicle=ShaderMaterial.new()
var paint=ShaderMaterial.new()
const COLORS=["e9d8b5","c34430","318582","3566a0","ca8427","7f4757","444957","afb7c1"]
func part(x,y,z,w,h,d,color,tag=1.):
 var c=Color(color)
 c.a=tag
 for i in cube[Mesh.ARRAY_INDEX]:
  builder.set_color(c)
  builder.set_normal(cube[Mesh.ARRAY_NORMAL][i])
  builder.add_vertex(Vector3(x,y,z)+cube[Mesh.ARRAY_VERTEX][i]*Vector3(w,h,d))

# Sections are height, longitudinal radius, lateral radius, longitudinal offset.
func loft(origin,sections,color,tag=1.,sides=12,power=1.,wheel=false):
 var c=Color(color)
 c.a=tag
 builder.set_color(c)
 for i in range(1,sections.size()):
  var lo=sections[i-1]
  var hi=sections[i]
  for j in sides:
   for idx in [0,1,2,2,1,3]:
    var row=hi if idx>=2 else lo
    var a=TAU*(j+idx%2)/sides
    var x=signf(cos(a))*pow(absf(cos(a)),power)
    var z=signf(sin(a))*pow(absf(sin(a)),power)
    var pt=Vector3(x*row[1]+row[3],row[0],z*row[2])
    var up=Vector3(x*(hi[1]-lo[1])+hi[3]-lo[3],hi[0]-lo[0],z*(hi[2]-lo[2]))
    var tangent=Vector3(-sin(a)*pow(absf(cos(a))+.001,power-1.)*(hi[1]+lo[1]),0.,cos(a)*pow(absf(sin(a))+.001,power-1.)*(hi[2]+lo[2]))
    var normal=up.cross(tangent).normalized()
    builder.set_normal(Vector3(normal.x,-normal.z,normal.y) if wheel else normal)
    builder.add_vertex(origin+(Vector3(pt.x,-pt.z,pt.y) if wheel else pt))

func oval(x,y,z,w,h,d,color,tag=1.,sides=10):
 loft(Vector3(x,y,z),[[-h,.001,.001,0.],[-h*.65,w*.8,d*.8,0.],[0.,w,d,0.],[h*.65,w*.8,d*.8,0.],[h,.001,.001,0.]],color,tag,sides)

func sedan():
 # Separate lower sill, shoulder and hood contours.
 loft(Vector3.ZERO,[[.146,.01,.01,0.],[.155,1.14,.493,0.],[.207,1.24,.54,0.],[.268,1.28,.558,0.],[.345,1.26,.548,0.],[.445,1.246,.561,0.],[.497,1.177,.546,-.034],[.538,1.11,.516,-.062],[.566,.945,.495,-.09],[.57,.01,.01,0.]],"ffffff",.55,28,.32)
 loft(Vector3.ZERO,[[.535,.96,.512,-.09],[.64,.77,.48,-.11],[.825,.51,.405,-.14],[.84,.01,.01,-.14]],"293d52",.68,24,.46)
 loft(Vector3.ZERO,[[.803,.56,.42,-.14],[.84,.512,.41,-.14],[.867,.42,.366,-.14],[.88,.01,.01,-.14]],"ffffff",.55,20,.47)
 for end in [-1,1]:
  part(end*1.257,.309,0,.043,.163,.59,"151c23")
  if end>0:
   for i in 4:part(1.28,.247+i*.041,0,.007,.007,.57,"65717d")
  else:
   part(-1.273,.405,0,.016,.018,.65,"a51a12",.8)
   part(-1.236,.486,0,.048,.032,.88,"ffffff",.55)
   part(-1.253,.186,.351,.072,.041,.117,"383f49")
  part(end*1.281,.313,0,.014,.078,.326,"dfdfd6")
  for i in 7:part(end*1.29,.315,(i-3)*.035,.005,.037,.014,"313844")
  part(end*1.239,.209,0,.04,.027,.884,"222c33")
  for s in [-1,1]:
   var p=Vector3(end*.81,.216,s*.513)
   loft(p,[[-.096,.01,.01,0.],[-.086,.199,.199,0.],[-.057,.215,.215,0.],[.057,.215,.215,0.],[.086,.199,.199,0.],[.096,.01,.01,0.]],"171921",.2,20,1.,true)
   for rim in [[.153,.097,"9ca2ad",.2],[.136,.101,"303542",.25],[.038,.104,"c5c6c8",.2]]:
    loft(p+Vector3(0,0,s*rim[1]),[[-.002,.01,.01,0.],[0.,rim[0],rim[0],0.],[.002,.01,.01,0.]],rim[2],rim[3],20,1.,true)
   # Lens recess, running light, projector and turn repeater.
   oval(1.181*end,.432,s*.382,.077,.058,.143,"192631")
   part(1.247*end,.454,s*.359,.014,.016,.174,"ffeac1" if end>0 else "ff2416",.75 if end>0 else .8)
   oval(1.247*end,.426,s*.338,.016,.024,.048 if end>0 else .081,"fff1cf" if end>0 else "ef2112",.75 if end>0 else .8)
   oval(1.221*end,.432,s*.468,.029,.026,.043,"ffa331",.85)
   part(1.221*end,.26,s*.408,.029,.056,.127,"202730")
   part(1.239*end,.27,s*.408,.012,.014,.088,"dddfe9" if end>0 else "b31812")
 part(-.806,.675,0,.038,.018,.225,"fc2912",.8)
 oval(-.45,.875,0,.074,.036,.027,"252d34")
 for s in [-1,1]:
  part(.48,.599,.512*s,.047,.048,.125,"161c22")
  oval(.484,.62,.575*s,.083,.045,.089,"ffffff",.55)
  oval(.426,.622,.585*s,.019,.033,.066,"79858c")
  part(.497,.615,.661*s,.087,.011,.009,"ff9715",.85)
  if s==1:loft(Vector3.ZERO,[[.54,.038,.524,-.15],[.823,.032,.419,-.15]],"18212a",1.,8,.3)
  for handle in [-.58,.017]:part(handle,.495,.548*s,.105,.018,.015,"bcc3c8")
  part(0,.204,.54*s,1.12,.044,.025,"232733")
  if s==1:
   for edge in [-1,1]:
    loft(Vector3.ZERO,[[.54,.034,.496,-.09+edge*.72],[.64,.036,.466,-.11+edge*.599],[.816,.034,.399,-.14+edge*.402]],"ffffff",.55,8,.35)
  part(-.084,.551,.501*s,1.46,.013,.024,"b2bdbe")

# The alpha channel encodes the joint and fabric for the shared crowd mesh.
# V3 doors measure 1.1872 units, sedans 2.56 x 0.88.
const PERSON_SCALE=.565
func pedestrian(courier=false):
 loft(Vector3.ZERO,[[.75,.06,.08,0.],[.78,.145,.19,0.],[.84,.163,.202,0.],[.94,.152,.19,0.],[1.08,.14,.181,0.],[1.24,.161,.223,.008],[1.34,.137,.216,0.],[1.415,.093,.092,0.]],"ffffff",.55,16)
 loft(Vector3.ZERO,[[.768,.146,.191,0.],[.811,.161,.204,0.]],"242d39")
 oval(-.072,1.368,0,.142,.088,.192,"343644")
 oval(0,1.406,0,.12,.064,.148,"283345")
 oval(0,1.436,0,.082,.057,.086,"c78965")
 for row in [[.91,.158,.205],[1.12,.148,.221],[1.294,.158,.142]]:
  part(row[1],row[0],0,.011,row[2],.013,"283039")
 part(.169,1.304,0,.014,.042,.019,"d5c9b0")
 for s in [-1,1]:
  part(.131,.932,s*.094,.014,.148,.022,"2d3542")
  if courier:
   part(.134,1.245,s*.105,.024,.041,.117,"f3ddac")
   part(.117,1.307,s*.135,.031,.13,.04,"272c38")
 # Jaw, cheeks, eyelids and a separate brow line.
 loft(Vector3.ZERO,[[1.444,.024,.034,.062],[1.469,.082,.078,.041],[1.525,.123,.114,.016],[1.581,.139,.129,.01],[1.628,.138,.128,.004],[1.695,.128,.122,-.003],[1.76,.083,.087,-.01],[1.778,.01,.01,0.]],"dfa47c",1.,18)
 oval(.148,1.581,0,.021,.037,.017,"d49872")
 oval(.159,1.562,0,.016,.012,.02,"c88963")
 oval(.14,1.522,0,.006,.007,.035,"834b40")
 oval(.139,1.513,0,.005,.005,.024,"bb765f")
 oval(-.016,1.708,0,.151,.093,.146,"412a20")
 oval(-.093,1.613,0,.062,.117,.127,"392920")
 if courier:
  oval(-.006,1.728,0,.159,.098,.153,"b62e1e")
  oval(.127,1.69,0,.103,.015,.145,"87241d")
  part(.146,1.739,0,.012,.029,.064,"ffcf55")
 else:
  oval(.086,1.699,-.046,.058,.043,.088,"56382a")
 for s in [-1,1]:
  oval(.135,1.607,s*.05,.01,.011,.024,"edd9bf")
  oval(.143,1.607,s*.048,.006,.011,.01,"25242b")
  oval(.148,1.611,s*.045,.003,.003,.003,"fff6ce",1.,6)
  oval(.13,1.636,s*.051,.011,.006,.031,"56382a")
  oval(0,1.576,s*.126,.029,.042,.016,"c18969")
  oval(.023,1.646,s*.122,.042,.054,.014,"432e24")
  var shoulder=Vector3(0,0,s*.227)
  loft(shoulder,[[1.015,.071,.071,0.],[1.09,.08,.08,0.],[1.25,.094,.084,0.],[1.33,.074,.068,0.],[1.37,.004,.004,0.]],"ffffff",.27,12)
  loft(shoulder,[[.81,.056,.055,0.],[.87,.064,.065,0.],[.935,.075,.069,0.],[1.017,.074,.073,0.],[1.07,.062,.061,0.],[1.096,.003,.003,0.]],"ffffff",.24,12)
  loft(shoulder,[[.784,.054,.054,0.],[.832,.059,.059,0.]],"262c37",.37)
  if courier:loft(shoulder,[[.878,.07,.07,0.],[.911,.077,.072,0.]],"f2d491",.37)
  var hand="252c39" if courier else "d49770"
  oval(0,.761,s*.227,.05,.07,.044,hand,.34)
  oval(.042,.761,s*.206,.021,.044,.023,hand,.34,7)
  loft(Vector3(0,0,s*.097),[[.422,.077,.074,0.],[.52,.083,.081,0.],[.72,.103,.096,0.],[.85,.098,.091,0.]],"293348",.1,10)
  loft(Vector3(0,0,s*.097),[[.137,.064,.061,0.],[.31,.074,.07,-.012],[.44,.079,.075,0.],[.48,.065,.066,0.]],"293348",.15,10)
  oval(.047,.105,s*.097,.147,.079,.081,"303440",.15)
  oval(.047,.059,s*.097,.153,.031,.083,"d4cabe",.15)
  part(.08,.174,s*.097,.06,.012,.091,"bbb9ad",.15)

func make_mesh(car,limit):
 builder.begin(Mesh.PRIMITIVE_TRIANGLES)
 if car:sedan()
 else:pedestrian()
 builder.index()
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_custom_data=true
 mm.use_colors=true
 mm.mesh=builder.commit()
 mm.instance_count=limit
 for i in limit:mm.set_instance_color(i,Color.WHITE)
 mm.visible_instance_count=0
 var node=MultiMeshInstance3D.new()
 node.multimesh=mm
 node.material_override=vehicle if car else paint
 add_child(node)
 meshes.append(mm)

func setup(mobile):
 vehicle.shader=preload("res://vehicle.gdshader")
 rng.seed=53012
 paint.shader=preload("res://traffic.gdshader")
 make_mesh(false,12 if mobile else 16)
 make_mesh(true,6 if mobile else 8)

func connect_street(a,b,track):
 var graph=links[int(track==2)]
 if not graph.has(a):graph[a]=[]
 if not graph.has(b):graph[b]=[]
 graph[a].append(b)
 graph[b].append(a)

func nearby(g,p):
 last=p
 pool=[[],[]]
 var k=Vector2i((p/16.).floor())
 for x in range(k.x-3,k.x+4):
  for z in range(k.y-3,k.y+4):
   var data=g.viewcells.get(Vector2i(x,z))
   var paths=g.lanes.paving.get(Vector2i(x,z),[])
   for j in range(0,paths.size(),3):
    if g.lanes.stripes[paths[j]]:continue
    var first=g.lanes.WALK+paths[j+1]
    var last_id=g.lanes.WALK+paths[j+2]
    if g.point(first).distance_squared_to(g.point(last_id))>4.:pool[0].append([first,last_id])
   if not data:continue
   for entry in data[0]:
    var e=g.edges[int(entry[0])]
    var car=int(entry[2]==2)
    if car and g.point(e[0]).distance_squared_to(g.point(e[1]))>4.:
     pool[car].append(e)

func lane(a,dir,car):
 return a-dir.orthogonal()*(.73 if car else .08)

func spawn(g,car,p):
 var list=fleets[car]
 if list.size()>=meshes[car].instance_count or pool[car].is_empty():return
 var edge=pool[car][rng.randi()%pool[car].size()]
 var side=rng.randi()%2
 var a=int(edge[side])
 var b=int(edge[1-side])
 var start=g.point(a)
 var end=g.point(b)
 var dir=start.direction_to(end)
 var loc=lane(start.lerp(end,rng.randf_range(.15,.85)),dir,car)
 var d=p.distance_squared_to(loc)
 if d<25. or d>2200.:return
 if g.shift_time>1. and d<400. and g.camera.is_position_in_frustum(g.grounded(loc,.88)):return
 for other in list:
  if loc.distance_squared_to(other.pos)<(80. if car else 8.):return
 var color=Color(COLORS[rng.randi()%COLORS.size()])
 list.append({"a":a,"b":b,"pos":loc,"end":lane(end,dir,car),"yaw":dir.angle(),"speed":rng.randf_range(3.9,5.6) if car else rng.randf_range(.91,1.38),"color":color,"phase":0.})

 if car:
  serial+=1
  var agent=list.back()
  agent.uid=serial
  agent.velocity=agent.speed
  agent.brake=false
  plan(g,agent)

var serial=0
# A car owns its planned exit until it reaches the next lane.
var crossings={}
func plan(g,a):
 var center=g.point(a.b)
 var incoming=g.point(a.a).direction_to(center)
 var best=-INF
 var exit=-1
 for id in links[1][a.b]:
  if id==a.a:continue
  var outgoing=center.direction_to(g.point(id))
  var score=incoming.dot(outgoing)
  if score<-.45:continue
  score+=rng.randf()*1.55
  if score>best:
   best=score
   exit=id
 a.next=exit
 a.turn=0
 a.control=null
 a.curve=-1.
 a.end=lane(center,incoming,1)
 if exit<0:return
 var out=center.direction_to(g.point(exit))
 var theta=incoming.angle_to(out)
 var radius=minf(1.86,minf(g.point(a.a).distance_to(center),center.distance_to(g.point(exit)))*.43)
 radius=minf(radius,maxf(0.,(a.end-a.pos).dot(incoming)))
 if absf(theta)<.12 or radius<.35:return
 var corner=clampf(-.73*tan(theta*.5),-radius*.74,radius*.74)
 a.control=a.end+incoming*corner
 a.end-=incoming*radius
 a.leave=lane(center,out,1)+out*radius
 if absf(theta)>.42:a.turn=2 if theta>0 else 1

func release_crossing(a):
 if crossings.get(a.b,-1)==a.uid:crossings.erase(a.b)

func enter_exit(g,a):
 release_crossing(a)
 if a.next<0:return false
 a.a=a.b
 a.b=a.next
 plan(g,a)
 return true

func drive_car(g,a,dt,p):
 var old=a.pos
 var dir=Vector2.from_angle(a.yaw)
 var remaining=old.distance_to(a.end)
 var limit=a.speed
 var clearance=INF
 if a.turn!=0:
  limit=lerpf(2.,limit,smoothstep(.35,5.,remaining)) if a.curve<0. else 2.
 var stop=old.distance_to(g.point(a.b))
 if links[1][a.b].size()>2 and stop<5.:
  if not crossings.has(a.b):crossings[a.b]=a.uid
  if crossings[a.b]!=a.uid:
   clearance=minf(clearance,maxf(0.,stop-3.1))
 var gap=p-old
 if gap.dot(dir)>0. and absf(gap.cross(dir))<.94:
  clearance=minf(clearance,gap.dot(dir)-2.)
 for person in fleets[0]:
  gap=person.pos-old
  if gap.dot(dir)>0. and absf(gap.cross(dir))<.91:
   clearance=minf(clearance,gap.dot(dir)-1.94)
 for other in fleets[1]:
  if other.uid==a.uid:continue
  gap=other.pos-old
  if gap.dot(dir)>.05 and absf(gap.cross(dir))<1.16:
   clearance=minf(clearance,gap.dot(dir)-3.08)
 clearance=maxf(0.,clearance)
 limit=minf(limit,sqrt(7.*clearance))
 a.brake=limit<a.velocity-.05 or limit<.25
 a.velocity=move_toward(a.velocity,limit,dt*(5. if a.brake else 2.45))
 var step=minf(dt*a.velocity,clearance)
 if step<dt*a.velocity:a.velocity=step/maxf(.001,dt)
 if a.curve<0.:
  a.pos=old.move_toward(a.end,step)
  step=maxf(0.,step-remaining)
  if remaining<=old.distance_to(a.pos)+.0001:
   if a.control==null:
    if not enter_exit(g,a):return false
   else:
    a.curve=0.
 if a.curve>=0.:
  var rate=2.*(a.control-a.end).lerp(a.leave-a.control,a.curve).length()
  a.curve=minf(1.,a.curve+step/maxf(.1,rate))
  # Once at the start of the arc, consume only the remaining travel budget.
  a.pos=a.end.bezier_interpolate(a.end.lerp(a.control,2./3.),a.leave.lerp(a.control,2./3.),a.leave,a.curve)
  if a.curve>=1. and not enter_exit(g,a):return false
 var traveled=old.distance_to(a.pos)
 if traveled>.00001:
  a.yaw=lerp_angle(a.yaw,old.direction_to(a.pos).angle(),1.-exp(-dt*13.))
  a.phase=fmod(a.phase+traveled/.216,TAU)
 return true

func lighting(g,a):
 var blink=a.turn if a.curve>=0. or a.pos.distance_to(g.point(a.b))<6. else 0
 var state=1+blink+(3 if a.brake else 0)+(6 if a.curve>=0. else 0)
 return (state+a.phase/TAU*.96)/16.

func advance(g,agent,car,dt,p):
 var loc=agent.pos
 if loc.distance_squared_to(p)>3600.:
  if car:release_crossing(agent)
  return false
 if car:return drive_car(g,agent,dt,p)
 var dir=loc.direction_to(agent.end)
 if loc.distance_squared_to(agent.end)<.04:
  var best=-1.
  var next=-1
  var start=g.point(agent.b)
  var prev=g.point(agent.a).direction_to(start)
  for id in g.lanes.net.get_point_connections(agent.b):
   if id>=g.lanes.CAR:continue
   if id==agent.a:continue
   var score=prev.dot(start.direction_to(g.point(id)))+rng.randf()*.18
   if score>best:
    best=score
    next=id
  if next<0:
   next=agent.a
  agent.a=agent.b
  agent.b=next
  var end=g.point(next)
  agent.end=lane(end,start.direction_to(end),car)
  dir=loc.direction_to(agent.end)
 agent.yaw=lerp_angle(agent.yaw,dir.angle(),minf(1.,dt*10.))
 var delta=dt*agent.speed
 agent.pos=loc.move_toward(agent.end,delta)
 agent.phase=fmod(agent.phase+loc.distance_to(agent.pos)*5.4,TAU)
 return true

func tick(g,p,dt):
 if p.distance_squared_to(last)>64.:nearby(g,p)
 for car in 2:
  var list=fleets[car]
  if list.size()<meshes[car].instance_count:
   for attempt in 3:spawn(g,car,p)
  var mm=meshes[car]
  var n=0
  for i in range(list.size()-1,-1,-1):
   var a=list[i]
   if not advance(g,a,car,dt,p):
    list.remove_at(i)
    continue
   var origin=g.grounded(a.pos,.04)
   if not car:
    origin.y+=PERSON_SCALE*.029*absf(sin(a.phase))
    var side=Vector2.from_angle(a.yaw).orthogonal()
    var offset=(1.-smoothstep(.2,1.65,p.distance_to(a.pos)))
    origin+=g.xyz(side)*offset*(.31 if side.dot(a.pos-p)>0. else -.31)
   # Keep the first-person camera out of the moving models.
   if g.eyes:
    var rel=(Vector2(origin.x,origin.z)-p).rotated(-a.yaw)
    if abs(rel.x)<(1.48 if car else .34) and abs(rel.y)<(.78 if car else .30):continue
   if not g.camera.is_position_in_frustum(origin+Vector3.UP*(.46 if car else .52)):continue
   mm.set_instance_transform(n,Transform3D(Basis(Vector3.UP,-a.yaw).scaled(Vector3.ONE*(1. if car else PERSON_SCALE)),origin))
   var c=a.color
   c.a=lighting(g,a) if car else a.phase
   mm.set_instance_custom_data(n,c)
   n+=1
  mm.visible_instance_count=n

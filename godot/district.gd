extends Node3D
var terrain=preload("res://terrain31.gd").new()
func sample_ground_height(x:float,z:float)->float:
 return terrain.sample_ground_height(x,z)
func grounded(p:Vector2,h=0.):
 return xyz(p,h+sample_ground_height(p.x,p.y))

var mobile=OS.has_feature("android")
var material=ShaderMaterial.new()
var frame_metal=ShaderMaterial.new()
var paving=material
var graphics=preload("res://graphics.gd").new()
var moon=DirectionalLight3D.new()
var grade_rect=ColorRect.new()
var fx=ShaderMaterial.new()
var camera=Camera3D.new()
var batch=[]
var unit_cube=BoxMesh.new()
var rng=RandomNumberGenerator.new()
var ink="161b2c"
var gold="ffc127"
var red="f24020"
var waterfront
var shore_parts={}
var candidates_center=Vector2i(-999,-999)
var visible_candidates=[]
var quay_posts
var viewcells
var obstacles={}
var collision_center=Vector2i(-999,-999)
var last_view=Transform3D.IDENTITY
var last_fov=-1.
var last_size=Vector2.ZERO
var last_boom=Vector3.INF
var last_focus=Vector3.INF
var camera_safe=Vector3.ZERO
var water_lights=[]
var bike=Node3D.new()
var wheels=[]
var cranks=[]
var angle=0.
func block(x,y,z,w,h,d,hex,rot=0.,glow=false):
 var color=Color(hex) if hex is String else hex
 color.a=0.25 if glow else 1.
 batch.append([Transform3D(Basis(Vector3.BACK,rot)*Basis.from_scale(Vector3(w,h,d)),Vector3(x,y,z)),color])

func flush(parent,mat=material,layer=1):
 if batch.is_empty(): return
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_colors=true
 mm.mesh=unit_cube
 mm.instance_count=batch.size()
 for i in batch.size():
  var tr:Transform3D=batch[i][0]
  if mat==city_mat or parent==waterfront:
   var p=tr.origin
   tr.origin.y+=sample_ground_height(p.x,p.z)
  mm.set_instance_transform(i,tr)
  mm.set_instance_color(i,batch[i][1])
 var obj=MultiMeshInstance3D.new()
 obj.multimesh=mm
 obj.material_override=mat
 obj.layers=layer
 parent.add_child(obj)
 batch.clear()

func randf2(a,b): return rng.randf_range(a,b)
func pick(items): return items[rng.randi()%items.size()]
func rod(a,b,z,w,col):
 var m=(a+b)*.5
 block(m.x,m.y,z,a.distance_to(b)+.01,w,w,col,(b-a).angle())

func promenade(left):
 block(left+4,-.18,.4,8,.26,10.6,"30344a")
 for i in range(roundi(left*2.5),roundi((left+8)*2.5)):
  for j in 35:
   var x=i*.4+(j%2)*.2
   var z=j*.29-4.74
   var col=pick(["394357","30384a","4c5062","39405a","4e5867"])
   block(x,.0,z,.393,.11,.282,col)
   if rng.randf()<.09:
    block(x,.065,z,.09,.015,.075,pick(["fa631b","f59728","d84a17"]),.02)
    block(x+.036,.066,z,.09,.015,.036,"ffb02c")
 flush(waterfront,paving,2)
 for i in quay_posts:
  if i<left or i>=left+8:continue
  if int(i)%3==0:
   block(i,.46,-4.69,.28,.96,.29,"858596")
   block(i,1,-4.69,.36,.13,.36,"ad9c84")
  for j in 5:block(i+j*.2,.45,-4.69,.035,.83,.035,ink)
  block(i+.5,.88,-4.69,1,.065,.09,ink)
  block(i+.5,.15,-4.69,1,.06,.05,ink)
 for x in [-23,-12,-2,7,18]:
  if x<left or x>=left+8:continue
  block(x,1.46,-4.45,.105,2.96,.105,ink)
  block(x,.3,-4.45,.26,.62,.26,ink)
  block(x,2.84,-4.45,.48,.1,.48,ink)
  block(x,3.15,-4.45,.36,.55,.36,"ffdf89",0,true)
  for a in [-.19,.19]:
   for b in [-.19,.19]:block(x+a,3.15,-4.45+b,.038,.6,.038,ink)
  for j in 4:block(x,3.48+j*.09,-4.45,.62-j*.15,.1,.62-j*.15,ink)
  grove.plant(Vector2(x+1.5,-4.48),1.24)
 grove.flush(waterfront,traffic)

var grove=preload("res://grove.gd").new()
func bicycle():
 for x in [-.63,.63]:
  var wheel=Node3D.new()
  bike.add_child(wheel)
  wheel.position=Vector3(x,.36,0)
  wheels.append(wheel)
  for i in 44:
   var a=TAU*i/44
   block(cos(a)*.335,sin(a)*.335,0,.056,.058,.068,"101523")
   block(cos(a)*.301,sin(a)*.301,0,.049,.024,.044,"9d9c99")
   if i%4==0:rod(Vector2.ZERO,Vector2.from_angle(a)*.31,0,.009,"c5b7a5")
  flush(wheel)
 var crank=Vector2(0,.35)
 var seat=Vector2(-.21,.88)
 var handle=Vector2(.42,.85)
 for pt in [Vector2(-.63,.36),handle]:
  rod(pt,seat,0,.052,gold)
  rod(pt,crank,0,.05,gold)
 rod(crank,seat,0,.055,gold)
 rod(Vector2(.63,.36),Vector2(.36,1.05),0,.05,gold)
 block(-.22,.91,0,.28,.064,.17,ink)
 block(.39,1.06,0,.05,.05,.55,ink)
 flush(bike,frame_metal)
 block(-.68,.78,0,.09,.055,.12,"ff3114",0,true)
 block(.51,.91,0,.1,.07,.08,"ffefad",0,true)
 flush(bike)
 for side in [-1,1]:
  var limbs=[]
  for i in 3:
   var part=MeshInstance3D.new()
   part.mesh=BoxMesh.new()
   var paint=StandardMaterial3D.new()
   paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   paint.albedo_color=Color(["233354","17263e","f0e5d7"][i])
   part.material_override=paint
   bike.add_child(part)
   limbs.append(part)
  cranks.append(limbs)
 block(0,.003,0,1.64,.01,.17,"121729")
 flush(bike)

func pedal():
 for i in 2:
  var foot=Vector2(0,.4)+Vector2.from_angle(angle+i*PI)*.163
  var hip=Vector2(-.2,.96)
  var knee=(foot+hip)*.5+(foot-hip).normalized().orthogonal()*-sqrt(max(.0,.17-hip.distance_squared_to(foot)/4.))
  var z=.135*(2*i-1)
  for j in 2:
   var a=hip if j==0 else knee
   var b=knee if j==0 else foot
   var m=(a+b)*.5
   var part=cranks[i][j]
   part.position=Vector3(m.x,m.y,z)
   part.rotation.z=(b-a).angle()
   part.scale=Vector3(a.distance_to(b)+.03,.15-j*.035,.128)
  cranks[i][2].position=Vector3(foot.x+.048,foot.y-.034,z)
  cranks[i][2].scale=Vector3(.228,.088,.135)

func scene_setup():
 rng.seed=53
 material.shader=preload("res://blocks.gdshader")
 var env=Environment.new()
 env.background_mode=Environment.BG_SKY
 var sky=Sky.new()
 var gradient=ShaderMaterial.new()
 gradient.shader=preload("res://twilight.gdshader")
 sky.sky_material=gradient
 env.sky=sky
 camera.environment=env
 camera.fov=42
 add_child(camera)
 add_child(bike)
 atmosphere(env)

 camera.far=240
 var plane=MeshInstance3D.new()
 var ground=PlaneMesh.new()
 ground.size=Vector2(6144,6144)
 plane.mesh=ground
 var paint=ShaderMaterial.new()
 paint.shader=preload("res://land.gdshader")
 preload("res://pbr31.gd").bind_to(paint)
 paint.set_shader_parameter("city_ao",preload("res://city_ao.png"))
 paint.set_shader_parameter("land",preload("res://land.png"))
 paint.set_shader_parameter("grain",material.get_shader_parameter("grain"))
 plane.material_override=paint
 plane.position=Vector3(300,-.045,-650)
 add_child(terrain)
 if not terrain.setup(paint):add_child(plane)
 else:plane.free()
 grove.terrain=terrain
 bicycle()
 camera.near=.105
 cockpit_setup()

func make_quay(left):
 waterfront=Node3D.new()
 add_child(waterfront)
 shore_parts[left]=waterfront
 rng.seed=53+left
 promenade(left)
 flush(waterfront)
 if left==0:
  # The coffee counter now belongs to a V3 facade.
  # V3 marks this moored vessel as a building. Add its hull and name.
  block(7,.35,-11.1,22.7,.78,4.7,"273549")
  block(7,.8,-11.1,22.8,.12,4.75,"db9e52")
  for i in 12:
   block(-4.4+i*2.,.42,-8.71,.19,.19,.06,"ffce74",0,true)
  for h in [1.73,3.55,5.28]:
   block(6.6,h,-8.77,13.2,.10,.27,"ead7aa")
  for x in [1.,5.,9.,12.]:
   block(x,5.72,-9.3,.04,.86,.04,"dfd3ad")
  block(6.5,6.14,-9.3,11.06,.04,.04,"dfd3ad")
  block(5,5.55,-9.21,6.6,.88,.36,"21344a")
  var title=Label3D.new()
  title.text="Ф Л А Г М А Н"
  title.position=grounded(Vector2(5,-8.99),5.56)
  title.font_size=60
  title.pixel_size=.011
  title.modulate=Color("ffdda2")
  waterfront.add_child(title)
 for i in 280:
  var x=randf2(left,left+8)
  var z=randf2(-75,-5)
  block(x,-.084,z,randf2(.22,1.3),.015,.15,pick(["255475","226089","133c5b","2770a1"]))
 flush(waterfront)

func atmosphere(env):
 var noise=FastNoiseLite.new()
 noise.seed=53
 noise.frequency=.051
 noise.fractal_octaves=5
 var grain_map=noise.get_seamless_image(256,256)
 grain_map.generate_mipmaps()
 var tex=ImageTexture.create_from_image(grain_map)
 grove.bark.set_shader_parameter("wood",preload("res://bark_color.jpg"))
 grove.bark.set_shader_parameter("grooves",preload("res://bark_normal.jpg"))
 grove.understory.set_shader_parameter("grain",tex)
 env.sky.sky_material.set_shader_parameter("clouds",tex)
 for mat in [material,paving,frame_metal]:
  mat.shader=preload("res://blocks.gdshader")
  mat.set_shader_parameter("grain",tex)
 preload("res://pbr31.gd").bind_to(material)
 frame_metal.set_shader_parameter("metal",true)
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("bcccef")
 env.ambient_light_energy=.42
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED

 moon.rotation_degrees=Vector3(-32,-38,0)
 moon.light_color=Color("ffdda9")
 moon.light_energy=.45
 moon.shadow_bias=.045
 moon.shadow_normal_bias=.92
 moon.shadow_enabled=true
 moon.directional_shadow_max_distance=24 if mobile else 36
 add_child(moon)
 for x in [-23,-12,-2,7,18]:
  var light=OmniLight3D.new()
  light.position=grounded(Vector2(x,-4.2),2.77)
  light.omni_range=7.
  light.light_color=Color("ffb54d")
  light.light_energy=3.45
  light.omni_attenuation=1.38
  add_child(light)
  water_lights.append(light)
 var post=CanvasLayer.new()
 post.layer=0
 add_child(post)
 var rect=grade_rect
 rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
 fx.shader=preload("res://weather.gdshader")
 rect.material=fx
 post.add_child(rect)

func coffee_truck():
 # Parked on the river side, clear of the bicycle path.
 var van=Node3D.new()
 van.position=Vector3(7.7,.06,-3.22)
 waterfront.add_child(van)
 block(0,.63,0,3.8,.66,1.42,"146571")
 block(-.52,1.47,0,2.77,1.32,1.42,"258484")
 block(1.19,1.25,0,.98,.79,1.38,"258484")
 block(1.19,1.51,0,1.08,.14,1.43,"b9d1c4")
 block(-.52,2.14,0,2.91,.1,1.5,"cecfb8")
 flush(van,frame_metal)
 for x in [-1.22,1.22]:
  for side in [-1,1]:
   for i in 12:
    block(x,.32,.68*side,.61,.16,.23,ink,PI*i/12)
   block(x,.32,.81*side,.24,.24,.05,"93a5b0")
 block(1.21,1.22,.709,.78,.42,.048,"132637")
 block(-.51,1.45,.72,2.34,.9,.07,"381c23")
 block(-.51,1.47,.76,2.17,.73,.02,"b96b32",0,true)
 block(-.51,1.01,.85,2.45,.1,.38,"6f3930")
 for x in [-1.24,-1.,-.76]:
  block(x,1.16,.9,.11,.21,.11,"fff8e2")
  block(x,1.27,.9,.14,.032,.14,ink)
 for i in 13:
  block(-1.73+i*.2,1.95,.89,.2,.13,.43,"f55e37" if i%2 else "fff4bc")
 for side in [-1,1]:
  block(-1.91,.53,side*.62,.05,.22,.11,"ff2605",0,true)
  block(1.92,.74,side*.55,.08,.19,.19,"ffefaf",0,true)
 block(-.52,2.41,0,2.5,.51,.18,"15252a")
 flush(van)
 var sign=Label3D.new()
 sign.text="К О Ф Е   •   5 3"
 sign.font_size=82
 sign.pixel_size=.0037
 sign.double_sided=false
 sign.outline_size=0
 sign.modulate=Color("fff6ad")
 sign.position=Vector3(-.52,2.4,.1)
 van.add_child(sign)
 var lamp=OmniLight3D.new()
 lamp.position=Vector3(-.5,1.55,1.2)
 lamp.light_energy=1.38
 lamp.light_color=Color("ffb258")
 lamp.omni_range=3.
 van.add_child(lamp)

# Street tiles and characters share the same box mesh and palette.
var city_mat
var sections={}
var cached_cells={}
var center_tile=Vector2i(-999,-999)
var road_edges
var edges
var tiles
var places
var redirects={}
func junction(id):
 return redirects.get(int(id),int(id))

var lanes=preload("res://lanes.gd").new()
var graph=AStar2D.new()
var imported=preload("res://v3.gd").new()
var facades=preload("res://facade.gd").new()
var traffic=preload("res://traffic.gd").new()
func atlas():
 var db=JSON.parse_string(FileAccess.get_file_as_string("res://atlas.json"))
 road_edges=JSON.parse_string(FileAccess.get_file_as_string("res://road_edges.json"))
 var road=db[0]
 edges=db[1]
 tiles=db[2]
 places=db[3]
 read_streets()
 graph.reserve_space(road.size())
 for i in road.size():
  if redirects.has(i):continue
  var a=road[i]
  graph.add_point(i,Vector2(a[0],a[1]))
 for data in viewcells.values():
  for entry in data[0]:
   var edge=edges[int(entry[0])]
   graph.connect_points(int(edge[0]),int(edge[1]))
   traffic.connect_street(int(edge[0]),int(edge[1]),int(entry[2]))
 city_mat=material.duplicate()
 city_mat.set_shader_parameter("city",true)
 city_mat.set_shader_parameter("city_ao",preload("res://city_ao.png"))
 add_child(imported)
 add_child(facades)
 facades.setup()
 imported.setup(city_mat,facades)
 add_child(headlights)
 add_child(traffic)
 traffic.setup(mobile)
 lanes.setup(self)

func point(i)->Vector2:
 if i>=lanes.WALK:return lanes.net.get_point_position(i)
 return graph.get_point_position(junction(i))

func xyz(v:Vector2,h=0.):
 return Vector3(v.x,h,v.y)

func segment(a:Vector2,b:Vector2,h,width,height,color,tag=1.):
 var delta=b-a
 if delta.length()>3.5 and not terrain.grid.is_empty():
  var mid=(a+b)*.5
  segment(a,mid,h,width,height,color,tag)
  segment(mid,b,h,width,height,color,tag)
  return
 var mat=Basis(Vector3.UP,-delta.angle())*Basis.from_scale(Vector3(delta.length()+.045,height,width))
 var rise=sample_ground_height(b.x,b.y)-sample_ground_height(a.x,a.y)
 mat.x.y=rise
 var side=delta.normalized().orthogonal()*width*.5
 var m=(a+b)*.5
 mat.z.y=sample_ground_height(m.x-side.x,m.y-side.y)-sample_ground_height(m.x+side.x,m.y+side.y)
 var tint=Color(color)
 tint.a=tag
 batch.append([Transform3D(mat,xyz((a+b)*.5,h)),tint])

func footprint_point(h,i):
 var j=int(i)*2
 return Vector2(h[3][j],h[3][j+1])

# Surface tags shared with blocks.gdshader. Keep road furniture in the cell batch.
const PAINT=.865
const KERB=.975
const COVER=.53
func street_edges(a,b,u,v,width,eid,kind,junctions):
 var start=width*.5+.28 if junctions&1 else 0.
 var end=width*.5+.28 if junctions&2 else 0.
 var length=a.distance_to(b)
 var run=length-start-end
 if run<.55:return
 var runs=road_edges[str(eid)][1]
 for i in range(0,runs.size(),3):
  var side=runs[i]
  var lo=maxf(start,runs[i+1]-a.distance_to(point(edges[eid][0])))
  var hi=minf(length-end,runs[i+2]-a.distance_to(point(edges[eid][0])))
  if hi-lo<.5:continue
  var left=a+u*lo
  var right=a+u*hi
  var shift=v*side*(width*.5+.165)
  segment(left+shift,right+shift,.016,.37,.132,"91867b",KERB)
  if kind==1:
   shift=v*side*(width*.5-.135)
   segment(left+shift,right+shift,.04,.058,.01,"d9d4c6",PAINT)
 if kind==1:
  for j in floori(run/2.4):
   var stripe=a+u*(start+j*2.4+.6)
   segment(stripe,stripe+u,.04,.075,.01,"ede4c9",PAINT)

func build_cell(k,data):
 rng.seed=hash(k)
 var district=Node3D.new()
 add_child(district)
 sections[k]=district
 poles[k]=[]
 storefronts(k,district,data[2])
 var play=lanes.gardens.get(k)
 if play!=null:playground(play)
 for prop in data[4]:
  if play==null or play.distance_to(Vector2(prop[0],prop[1]))>3.65:yard(prop)
 if lanes.paving.has(k):
  var paths=lanes.paving[k]
  for j in range(0,paths.size(),3):
   var pa=point(lanes.WALK+paths[j+1])
   var pb=point(lanes.WALK+paths[j+2])
   var vec=pa.direction_to(pb)
   if lanes.stripes[paths[j]]==0:
    segment(pa-vec*.19,pb+vec*.19,-.026,1.24,.088,"a09587",.51)
   else:
    var count=mini(18,floori(pa.distance_to(pb)/.39))
    for n in count:
     var mid=pa.lerp(pb,(n+.5)/count)
     segment(mid-vec*.092,mid+vec*.092,.045,1.02,.009,"e2dcc8",PAINT)

 for entry in data[0]:
  var eid=int(entry[0])
  var allowed=int(entry[1])
  var e=edges[int(eid)]
  var a=point(e[0])
  var b=point(e[1])
  var m=(a+b)*.5
  var u=(b-a).normalized()
  var v=u.orthogonal()
  var style=photo.get(street(e[0]),[""])[0]
  var curb=2.28 if style=="wide" else 1.64
  var track=int(entry[2])
  var road_width=[1.36,2.14,curb*2-.36][track]
  var shade=["948879","555364","484858"][track]
  if track!=2:segment(a-u*.38,b+u*.38,-.055,road_width+.72,.11,"877f7a",.51)
  var utility=track==2 and eid%4==0 and a.distance_to(b)>6. and int(kinds[eid])!=2 and not (int(entry[3])&1 and eid%5==1)
  if track==2:
   rounded_road(a,b,e,road_width,shade,utility,eid,int(kinds[eid]),int(entry[3]))
  else:segment(a-u*.32,b+u*.32,-.022+track*.011,road_width,.066,shade,.51)
  if abs(m.x)<23 and m.y> -4.7 and m.y<4:continue
  if style in ["grove","wide","river"]:
   var grass=v*(curb+.53)
   segment(a+grass,b+grass,-.061,.78,.104,"48613b")
   if allowed&1 and a.distance_to(b)>5:
    var t=m+grass
    grove.plant(t,.97)
    grove.patch(t,u,-.012,1.72)
    for i in [-1,1]:
     if a.distance_to(b)>9.7 or (a.distance_to(b)>6.6 and not (int(entry[3])&(1 if i<0 else 2))):
      grove.patch(t+u*i*1.56,u,-.012,1.48)
  if style=="river" and allowed&2:
   segment(a-v*1.58,b-v*1.58,.87,.08,.08,ink)
   for n in ceili(a.distance_to(b)):
    var post=a+u*n-v*1.58
    block(post.x,.45,post.y,.09,.9,.09,ink)
  if style in ["wide","block"] and a.distance_to(b)>4:
   if allowed&4 and (track!=2 or road_edges[str(eid)][0]>0):
    var post=a+v*(curb if track==2 else 1.5)
    block(post.x,2.12,post.y,.095,4.24,.09,"323044")
    segment(post,post-v*.95,3.8,.075,.09,ink)
    block(post.x-v.x*.91,3.72,post.y-v.y*.91,.42,.09,.34,"ffc65e",0,true)

  var kind=int(kinds[int(eid)])
  if kind==2 or (m.x> -21 and m.x< -15 and m.y> -76 and m.y< -5):
   segment(a,b,-.075,3.21,.15,"7e7773")
   for sign_side in [-1,1]:
    if not (allowed & (8 if sign_side==1 else 16)):continue
    var shift=v*1.59*sign_side
    segment(a+shift,b+shift,.53,.08,.08,"384863")
    segment(a+shift,b+shift,.96,.08,.08,"fdab52")
    for part_idx in ceili(a.distance_to(b)/.85):
     var rail=a+shift+u*part_idx*.85
     block(rail.x,.48,rail.y,.07,.96,.07,ink)
   continue

  if allowed&32 and a.distance_to(b)>5:
   var l=m+v*curb
   if eid%10<5:
    poles[k].append(l)
    block(l.x,1.22,l.y,.075,2.52,.075,ink)
    block(l.x,.21,l.y,.19,.42,.19,"252a36")
    for height in [.44,2.36,2.74]:block(l.x,height,l.y,.19,.042,.19,"b98642")
    block(l.x,2.57,l.y,.25,.35,.25,"ffce68",0,true)
    block(l.x,2.8,l.y,.36,.11,.36,ink)
   elif eid%10<8:
    grove.plant(l,1.)
   elif allowed&64:
    for slat in [-1,0,1]:
     var off=v*.158*slat
     segment(l-u*.9+off,l+u*.9+off,.44,.14,.12,"c47d48" if slat else "a95833")
    segment(l-u*.9+v*.21,l+u*.9+v*.21,.78,.08,.28,"b76d42")
    for end in [-1,1]:
     var foot=l+u*.7*end
     block(foot.x,.22,foot.y,.09,.43,.39,ink)
   for f in [-1,1]:
    var p=m+u*randf2(-2,2)+v*f*(road_width*.5-.39)
    grove.leaves_at(p,.015+track*.011,eid*.23+f)
 flush(district,city_mat)
 grove.flush(district,traffic)

var walker=Node3D.new()
var guest=Node3D.new()
var parcel=Node3D.new()
var board=Node3D.new()
var motor=Node3D.new()
var battery=Node3D.new()
var player_limbs=[]
var guest_limbs=[]
var bag=Node3D.new()
# Reuse the street character's geometry, split at the animated shoulder and hip pivots.
var torso=Node3D.new()
func person(parent,player):
 var src=traffic.meshes[0].mesh.surface_get_arrays(0)
 if player:
  traffic.builder.begin(Mesh.PRIMITIVE_TRIANGLES)
  traffic.pedestrian(true)
  traffic.builder.index()
  src=traffic.builder.commit().surface_get_arrays(0)
  parent.add_child(torso)
 var limbs=[]
 var groups=[torso if player else parent]
 var offsets=[Vector3.ZERO]
 for side in [-1,1]:
  var arm=Node3D.new()
  var leg=Node3D.new()
  var elbow=Node3D.new()
  var knee=Node3D.new()
  arm.position=Vector3(0,1.31,side*.227)
  leg.position=Vector3(0,.8,side*.097)
  elbow.position=Vector3.DOWN*.265
  knee.position=Vector3.DOWN*.35
  parent.add_child(arm)
  parent.add_child(leg)
  arm.add_child(elbow)
  leg.add_child(knee)
  groups.append_array([arm,leg,elbow,knee])
  offsets.append_array([arm.position,leg.position,arm.position+elbow.position,leg.position+knee.position])
  limbs.append([arm,leg,elbow,knee])
 var surfaces=[]
 for group in groups:
  var builder=SurfaceTool.new()
  builder.begin(Mesh.PRIMITIVE_TRIANGLES)
  surfaces.append(builder)
 for i in src[Mesh.ARRAY_INDEX]:
  var v=src[Mesh.ARRAY_VERTEX][i]
  var c=src[Mesh.ARRAY_COLOR][i]
  var index=0
  if c.a<.4:
   index=1 if v.z<0. else 5
   if c.a<.2:index+=3 if c.a>.12 else 1
   elif c.a<.255 or c.a>.31:index+=2
  var builder=surfaces[index]
  builder.set_color(c)
  builder.set_normal(src[Mesh.ARRAY_NORMAL][i])
  builder.add_vertex(v-offsets[index])
 for i in groups.size():
  surfaces[i].index()
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.use_custom_data=true
  mm.mesh=surfaces[i].commit()
  mm.instance_count=1
  mm.set_instance_transform(0,Transform3D.IDENTITY)
  mm.set_instance_color(0,Color.WHITE)
  var coat=Color(red if player else "28978f")
  coat.a=0.
  mm.set_instance_custom_data(0,coat)
  var obj=MultiMeshInstance3D.new()
  obj.multimesh=mm
  obj.material_override=traffic.paint
  groups[i].add_child(obj)
 return limbs

var courier_pack=Node3D.new()
var theatre_badge=Node3D.new()
var client_specs=Node3D.new()
func prepare_glasses():
 guest.add_child(courier_pack)
 block(-.32,1.14,0,.33,.48,.48,"edaa23")
 block(-.32,1.32,0,.35,.035,.50,"302733")
 block(-.32,1.,0,.35,.028,.50,"fff2aa")
 flush(courier_pack)
 courier_pack.hide()
 guest.add_child(theatre_badge)
 block(.17,1.26,.086,.02,.128,.088,"fff6ce")
 block(.182,1.29,.086,.008,.031,.087,"356b85")
 flush(theatre_badge)
 theatre_badge.hide()
 guest.add_child(client_specs)
 for side in [-1,1]:
  var z=side*.053
  for i in 12:
   var a=TAU*i/12.
   var basis=Basis(Vector3.RIGHT,a)*Basis.from_scale(Vector3(.006,.006,.023))
   batch.append([Transform3D(basis,Vector3(.158,1.606+.035*cos(a),z+.035*sin(a))),Color("382d31")])
  block(.083,1.616,side*.098,.145,.007,.008,"483932")
 block(.159,1.608,0,.006,.006,.041,"342b2c")
 flush(client_specs)
 client_specs.hide()

func uniform_for_client(delivery,id,role=""):
 courier_pack.visible=role=="roma" or (role=="vera" and not delivery)
 theatre_badge.visible=role=="nina"
 client_specs.visible=delivery and id%2==0
 var shade=Color(["ad4936","546a98","c98d37","734561","507150"][id%5] if delivery else "24857d")
 if role!="":
  client_specs.visible=role in ["nina","vera","misha","lena"]
  shade=Color({"misha":"215983","lena":"228278","asya":"d44b64","pavel":"b68634","nina":"764597","vera":"a33748","roma":"df672a","duty":"305287"}[role])
 shade.a=0.
 for obj in guest.find_children("*","MultiMeshInstance3D",true,false):
  if obj.material_override==traffic.paint:obj.multimesh.set_instance_custom_data(0,shade)

const PERSON_SCALE=preload("res://traffic.gd").PERSON_SCALE
func actors():
 for node in [bike,board,motor,guest,walker]:node.scale=Vector3.ONE*PERSON_SCALE
 for node in [walker,guest,parcel,board,motor]:add_child(node)
 player_limbs=person(walker,true)
 guest_limbs=person(guest,false)
 prepare_glasses()
 walker.add_child(bag)
 bike.add_child(battery)
 block(0,.549,0,.245,.201,.19,"1a4651")
 block(0,.582,.105,.113,.041,.016,"38ffd5",0,true)
 flush(battery)
 block(-.354,1.185,0,.38,.523,.506,gold)
 block(-.354,1.39,0,.409,.044,.535,ink)
 block(-.354,.976,0,.404,.038,.531,"fff7b2")
 for side in [-1,1]:
  for j in 5:
   for i in 7:
    if ["1110111","1000001","1110111","0010001","1110111"][j][i]=="1":
     block(-.354+(i-3)*.039*side,1.18+(.078-j*.039),side*.264,.04,.04,.013,ink)
     if side==1:block(-.546,1.18+(.078-j*.039),.051*(i-3),.015,.04,.052,ink)
  block(-.354,1.176,.252*side,.366,.36,.012,"ffad1b")
  block(-.526,1.184,side*.251,.036,.52,.034,ink)
 flush(bag)
 block(0,0,0,.255,.32,.323,"ee9a40")
 block(0,.13,0,.272,.05,.34,"f8d591")
 block(0,0,0,.276,.055,.341,"a3391c")
 for side in [-1,1]:
  block(.14*side,.019,0,.009,.128,.116,"fff0ca")
  for j in 3:block(.146*side,.053-.023*j,0,.005,.009,.077-.013*j,"493326")
  block(.14*side,-.027,0,.013,.015,.087,"ce4123")
 for i in [-1,1]:block(0,.193,i*.067,.023,.091,.022,ink)
 block(0,.235,0,.023,.022,.15,ink)
 flush(parcel)
 for vehicle in [board,motor]:
  var big=vehicle==motor
  var r=.25 if big else .116
  for x in [-.49,.49]:
   for i in 10:block(x,r,0,r*2,.057,.134,ink,i*PI/10)
   block(x,r,0,r,r,.148,"b1b8c2")
  block(0,r,0,1.07,.093,.245,gold)
  block(.45,.616,0,.06,1.,.064,"74798a")
  block(.45,1.112,0,.065,.073,.562,ink)
  if big:
   block(-.235,.458,0,.753,.415,.43,"ea542d")
   block(-.221,.701,0,.687,.123,.408,ink)
   block(.42,.657,0,.215,.691,.413,red)
   block(.553,.899,0,.065,.16,.23,"ffdd95",0,true)
  flush(vehicle)

var names=[]
var street_ids=[]
var kinds=[]
var areas={}
var photo={}
var headlights=preload("res://night.gd").new()
var street_lights=[]
var poles={}
var previous_light_pos=Vector2.INF
func read_streets():
 photo=JSON.parse_string(FileAccess.get_file_as_string("res://streets_photo.json"))
 var view=JSON.parse_string(FileAccess.get_file_as_string("res://viewcells.json"))
 # Convert JSON keys once. Keep footprint coordinates at Vector2 precision.
 viewcells={}
 for name_key in view[0]:
  var xy=name_key.split(",")
  var cell=view[0][name_key]
  viewcells[Vector2i(int(xy[0]),int(xy[1]))]=cell
  for h in cell[1]:
   h[3]=PackedFloat32Array(h[3])
   for i in [4,5,6]:h[i]=PackedInt32Array(h[i])
 view[0]=null
 quay_posts=view[1]
 for id in view[2]:redirects[int(id)]=int(view[2][id])
 var meta=JSON.parse_string(FileAccess.get_file_as_string("res://streets.json"))
 for i in 4:
  var lamp=OmniLight3D.new()
  lamp.light_color=Color("ffbd78")
  lamp.light_energy=0.
  lamp.omni_range=7.6
  lamp.omni_attenuation=1.22
  lamp.light_specular=.39
  lamp.hide()
  add_child(lamp)
  street_lights.append(lamp)
 names=meta[0]
 street_ids=meta[1]
 kinds=meta[2]
 for title in meta[3]:
  areas[title]=Vector2(meta[3][title][0],meta[3][title][1])
func area_name(p):
 var best=INF
 var name_here=""
 for a in areas:
  var dist=p.distance_squared_to(areas[a])
  if dist<best:
   best=dist
   name_here=a
 return name_here

func street(id):
 var at=point(id)
 if at.distance_to(Vector2(22,-130))<15:return "Софийский собор"
 if at.distance_to(Vector2(-4,-144))<14:return "Тысячелетие России"
 if at.y< -103 and at.y> -180 and at.x> -45 and at.x<44:return "Новгородский кремль"
 var i=int(street_ids[int(id)])
 return names[i] if i>=0 else area_name(point(id))

func storefronts(k,parent,entries):
 var used=[]
 for entry in entries:
  var i=int(entry[0])
  var row=places[i] if i>=0 else ["Кофе 53"]
  var p=Vector2(entry[1],entry[2])
  var u=Vector2(entry[3],entry[4])
  var side=u.orthogonal()
  var color="ae3c22" if i<165 else "225376"
  # +Z of a V3 door is the street-facing side.
  p-=side*.09
  var awning=p-side*.18
  segment(awning-u*1.38,awning+u*1.38,1.67,.27,.39,color)
  for j in 9:
   var aw=p+u*(j-4)*.30-side*.36
   segment(aw-u*.148,aw+u*.148,1.41,.70,.075,color if j%2 else "fff4c9")
  for d in [-1,1]:
   var pane=p+u*d*.87
   segment(pane-u*.42,pane+u*.42,.75,.115,1.14,"253244")
   pane-=side*.063
   segment(pane-u*.375,pane+u*.375,.78,.024,.91,"ffbd75" if i<165 else "8db9c9")
   for y in [.48,.91]:
    segment(pane-u*.4,pane+u*.4,y,.049,.03,"263447")
   segment(pane-u*.44,pane+u*.44,.2,.29,.12,"c5b194")
  var sign=Label3D.new()
  sign.text="Кафе" if i<165 else "Магазин"
  sign.font_size=42
  sign.pixel_size=minf(.006, .095/maxi(1,sign.text.length()))
  sign.position=grounded(p-side*.34,1.67)
  sign.rotation.y=-u.angle()
  sign.double_sided=false
  sign.visibility_range_end=32
  parent.add_child(sign)

var lit_positions=[]
func light_street(pos,dt):
 var budget=[1,2,3,4][graphics.active]
 if pos.distance_squared_to(previous_light_pos)>.36:
  previous_light_pos=pos
  var candidates=[]
  for group in poles.values():
   for p in group:
    var d=pos.distance_to(p)
    if d<16.:candidates.append([d-(.9 if p in lit_positions else 0.),p])
  candidates.sort()
  lit_positions.clear()
  for i in mini(budget,candidates.size()):lit_positions.append(candidates[i][1])
 # A lamp fades out before its slot can be reused at another pole.
 var missing=lit_positions.duplicate()
 for lamp in street_lights:
  if not lamp.visible:continue
  var at=Vector2(lamp.position.x,lamp.position.z)
  var selected=at in missing
  if selected:missing.erase(at)
  var target=4.15*(1.-smoothstep(8.,16.,pos.distance_to(at))) if selected else 0.
  lamp.light_energy=move_toward(lamp.light_energy,target,dt*14.)
  if not selected and lamp.light_energy<.01:lamp.hide()
 for lamp in street_lights:
  if missing.is_empty():break
  if lamp.visible:continue
  var p=missing.pop_front()
  lamp.position=grounded(p,2.44)
  lamp.light_energy=minf(dt*14.,4.15*(1.-smoothstep(8.,16.,pos.distance_to(p))))
  lamp.show()

# Per-cell conservative bounds include long road segments and projecting roofs.
const CELL=16.

func in_view(planes,center:Vector3,extent:Vector3)->bool:
 for plane:Plane in planes:
  if plane.distance_to(center)>plane.normal.abs().dot(extent):return false
 return true

var pending_cells=false
func stream(pos):
 terrain.stream(pos,graphics.active)
 var here=Vector2i((pos/CELL).floor())
 var size=get_viewport().get_visible_rect().size
 if not facades.pending and not pending_cells and not imported.pending_cells and last_fov==camera.fov and size==last_size:
  # Ignore sub-pixel rotation drift after the camera settles.
  if camera.position.distance_squared_to(last_view.origin)<.31 and camera.basis.z.distance_squared_to(last_view.basis.z)<.000009 and camera.basis.x.distance_squared_to(last_view.basis.x)<.000009:return
 last_view=camera.transform
 last_fov=camera.fov
 last_size=size
 center_tile=here
 var planes=camera.get_frustum()
 var wanted={}
 var eye=camera.position
 var flat=Vector2(eye.x,eye.z)
 var radius=graphics.DISTANCE[graphics.active]+(0. if eye.y<15. else 16.)
 var key=Vector2i((flat/CELL).floor())
 if key!=candidates_center:
  candidates_center=key
  visible_candidates.clear()
  for x in range(key.x-14,key.x+15):
   for z in range(key.y-14,key.y+15):
    var data=viewcells.get(Vector2i(x,z))
    if data==null or (not lanes.paving.has(Vector2i(x,z)) and not lanes.gardens.has(Vector2i(x,z)) and data[0].is_empty() and data[2].is_empty() and data[4].is_empty()):continue
    var r=float(data[3])+.65
    var center=Vector2(x,z)*CELL+Vector2(8,8)
    if center.distance_squared_to(flat)>pow(118.+1.415*r,2):continue
    visible_candidates.append([Vector2i(x,z),center,Vector3(r,10.65,r),data])
 var missing=[]
 for item in visible_candidates:
  var k=item[0]
  var center:Vector2=item[1]
  var reach:float=radius+1.415*item[2].x
  if center.distance_squared_to(flat)>reach*reach:continue
  if not in_view(planes,grounded(center,10.),item[2]):continue
  wanted[k]=true
  if not sections.has(k):
   if cached_cells.has(k):
    sections[k]=cached_cells[k][0]
    poles[k]=cached_cells[k][1]
    cached_cells.erase(k)
    sections[k].show()
   else:missing.append([flat.distance_squared_to(center),k,item[3]])
   previous_light_pos=Vector2.INF
 # One soft deadline across all layers. Always allow one road batch.
 var deadline=Time.get_ticks_usec()+[1050,1200,1400,1650][graphics.active]
 pending_cells=false
 if not missing.is_empty():
  missing.sort_custom(func(a,b):return a[0]<b[0])
  var road_end=mini(deadline,Time.get_ticks_usec()+750)
  for i in missing.size():
   if i>0 and (i>=4 or Time.get_ticks_usec()>=road_end):
    pending_cells=true
    break
   build_cell(missing[i][1],missing[i][2])
 for k in sections.keys():
  if wanted.has(k):continue
  sections[k].hide()
  cached_cells[k]=[sections[k],poles[k]]
  sections.erase(k)
  poles.erase(k)
  previous_light_pos=Vector2.INF
 var keep=[24,40,64,96][graphics.active]
 if cached_cells.size()>keep:
  for k in cached_cells.keys().slice(0,cached_cells.size()-keep):
   cached_cells[k][0].queue_free()
   cached_cells.erase(k)
 for left in range(-24,24,8):
  var shore=flat.length()<92 and in_view(planes,Vector3(left+4,3,-.5),Vector3(8,4,7))
  if shore and not shore_parts.has(left):make_quay(left)
  if not shore and shore_parts.has(left):
   shore_parts[left].hide()
   shore_parts[left].queue_free()
   shore_parts.erase(left)
 for lamp in water_lights:lamp.visible=flat.length()<48
 imported.stream(flat,planes,radius+([8.,24.,50.,58.][graphics.active] if flat.length()<220. else 0.),deadline)
 facades.stream(eye,planes,graphics.active,deadline)

func discard_hidden():
 for entry in cached_cells.values():entry[0].queue_free()
 cached_cells.clear()
 for cache in [imported.sleeping,facades.cache]:
  for node in cache.values():node.queue_free()
  cache.clear()

# A camera boom swept against solid oriented boxes. This never masks screen pixels.
func obstacle(key,p,u,w,d,h,bottom=0.):
 var local=Transform3D(Basis(Vector3.UP,-u.angle()),grounded(p)).inverse()
 var bounds=AABB(Vector3(-w*.5,bottom,-d*.5),Vector3(w,h-bottom,d)).grow(.14)
 obstacles[key].append([local,bounds])

func free_distance(origin,end,nearby):
 var length=origin.distance_to(end)
 for shape in nearby:
  var start=shape[0]*origin
  var hit=shape[1].intersects_segment(start,shape[0]*end)
  if hit!=null:length=minf(length,start.distance_to(hit))
 return length

# Only collision bounds, never meshes, are needed behind the camera.
func refresh_collision_grid(p):
 var here=Vector2i((p/CELL).floor())
 if here==collision_center:return
 collision_center=here
 for k in obstacles.keys():
  if abs(k.x-here.x)>8 or abs(k.y-here.y)>8:obstacles.erase(k)
 for x in range(here.x-8,here.x+9):
  for z in range(here.y-8,here.y+9):
   var k=Vector2i(x,z)
   if obstacles.has(k):continue
   var data=viewcells.get(Vector2i(x,z))
   if data==null:continue
   obstacles[k]=[]
   for h in data[1]:
    for i in range(0,h[6].size(),2):
     var p1=footprint_point(h,h[6][i])
     var p2=footprint_point(h,h[6][i+1])
     obstacle(k,(p1+p2)*.5,p1.direction_to(p2),p1.distance_to(p2),.2,h[0],2.28)
    for i in range(0,h[5].size(),2):
     var a=footprint_point(h,h[5][i])
     var b=footprint_point(h,h[5][i+1])
     obstacle(k,(a+b)*.5,a.direction_to(b),a.distance_to(b),.52,h[0]+.12,h[1])
   for shop in data[2]:
    var u=Vector2(shop[3],shop[4])
    obstacle(k,Vector2(shop[1],shop[2])-u.orthogonal()*.2,u,3.,1.16,2.5)

var filtered_arm=Vector3.ZERO
var arm_settled=false
var lift=0.
func follow_camera(focus,boom,dt):
 var reset=not last_focus.is_finite() or last_focus.distance_to(focus)>4.
 if not reset:focus=last_focus.lerp(focus,1.-exp(-dt*21.))
 if arm_settled and focus.is_equal_approx(last_focus) and boom.is_equal_approx(last_boom):
  camera.position=camera_safe
  camera.look_at(focus)
  return
 var previous=camera_safe-last_focus
 last_focus=focus
 last_boom=boom
 var nearby=[]
 var p=Vector2(focus.x,focus.z)
 refresh_collision_grid(p)
 var reach=Vector2(boom.x,boom.z).length()
 for k in obstacles:
  if obstacles[k].is_empty():continue
  var center=Vector2(k)*CELL+Vector2(8,8)

  var r=viewcells[k][3]
  if center.distance_to(p)<reach+1.415*r+1.:nearby.append_array(obstacles[k])
 if p.length()<60:
  nearby.append([Transform3D.IDENTITY,AABB(Vector3(5.5,0,-4.4),Vector3(4.4,2.95,2.45))])
 # High views use a fixed boom. Street furniture never changes zoom.
 if boom.y>=3.0 or boom.length()>=11.:
  behind_wall=free_distance(focus,focus+boom,nearby)<boom.length()-.05
  filtered_arm=boom
  lift=0.
  camera_safe=focus+boom
  camera.position=camera_safe
  camera.look_at(focus)
  arm_settled=true
  return
 behind_wall=false
 # Ease up near walls without switching between preset camera angles.
 var straight=free_distance(focus,focus+boom,nearby)
 var target_lift=(1.-smoothstep(1.6,4.8,straight)) if straight<boom.length()-.001 else 0.
 lift=target_lift if reset else lerpf(lift,target_lift,1.-exp(-dt*(6. if target_lift>lift else 2.8)))
 var desired=boom.slerp(Vector3.UP*boom.length(),lift*.89)
 filtered_arm=desired if reset else filtered_arm.lerp(desired,1.-exp(-dt*12.))
 var axis=filtered_arm.normalized()
 var length=filtered_arm.length()
 var clearance=free_distance(focus,focus+filtered_arm,nearby)
 if clearance<length-.001:length=maxf(.12,clearance-.12)
 if not reset and length>previous.length():
  length=lerpf(previous.length(),length,1.-exp(-dt*4.5))
 var offset=axis*length
 arm_settled=offset.distance_to(previous)<.0001 and filtered_arm.distance_to(desired)<.0001 and abs(lift-target_lift)<.0001
 camera_safe=focus+offset
 camera.position=camera_safe
 camera.look_at(focus)

func yard(item):
 var p=Vector2(item[0],item[1])
 var u=Vector2.from_angle(item[2])
 var v=u.orthogonal()
 match int(item[3]):
  0:
   grove.plant(p,1.16)
   grove.patch(p,u,-.026,1.6)
   for side in [-1,1]:
    grove.patch(p+u*.67+v*.49*side,u,-.025,1.26)
   grove.leaves_at(p+u*.36,-.038,item[2])
  1:
   grove.hedge(p,u)
  2:
   var paint=pick(["8d3b31","455e87","cbc4b9","424453","3c6973"])
   grove.parked.append([Transform3D(Basis(Vector3.UP,-u.angle()).scaled(Vector3.ONE*1.32),xyz(p,.02)),Color(paint)])

# First-person handlebar, levers and gloves. One small instanced mesh.
var cockpit=Node3D.new()
func cockpit_setup():
 add_child(cockpit)
 cockpit.visible=false
 cockpit.position=Vector3(0,-.244,-.515)
 block(0,0,0,.62,.022,.023,"424855")
 block(0,-.047,.015,.047,.1,.042,"d39a2e")
 block(0,.004,0,.08,.048,.042,"202531")
 traffic.builder.begin(Mesh.PRIMITIVE_TRIANGLES)
 for sign_x in [-1,1]:
  var x=sign_x*.255
  block(x,0,0,.154,.038,.043,"121621")
  block(sign_x*.168,0,0,.019,.046,.054,"acb3bc")
  block(sign_x*.196,.004,-.043,.022,.022,.083,"242535")
  block(x,.008,-.081,.138,.014,.018,"8e98a3",sign_x*.11)
  var gl=traffic
  gl.oval(x,.009,.018,.059,.041,.067,"1e2935")
  gl.oval(x,.023,.032,.051,.028,.052,"364353")
  for i in 4:
   var dx=x+(i-1.5)*.024
   gl.oval(dx,.023,-.018,.014,.026,.043,"293544")
   gl.oval(dx,.003,-.045,.013,.024,.016,"151e29")
   gl.oval(dx,.045,-.012,.011,.006,.02,"526071")
  gl.oval(x-sign_x*.047,.001,.013,.023,.026,.05,"1a2331")
  gl.loft(Vector3(x,0,0),[[.043,.044,.033,.0],[.081,.051,.041,.0],[.106,.054,.044,.0]],"182334",1.,14,1.,true)
  gl.loft(Vector3(x,0,0),[[.094,.055,.046,0.],[.106,.059,.048,0.]],"e9b64c",1.,14,1.,true)
  gl.loft(Vector3(x,0,0),[[.105,.056,.048,0.],[.127,.067,.06,0.],[.145,.066,.059,.0],[.235,.078,.073,.018*sign_x]],"bd351f",1.,14,1.,true)
  gl.loft(Vector3(x,0,0),[[.15,.068,.062,.002*sign_x],[.168,.072,.065,.005*sign_x]],"f1d4aa",1.,14,1.,true)
  for j in 3:
   block(x+sign_x*(.062+.006*j),0,.0,.004,.041,.045,"313746")
  block(sign_x*.022,.014,.022,.009,.01,.006,"c7cace")
 block(-.12,.025,-.005,.046,.047,.043,"c78d36")
 block(-.12,.049,-.005,.031,.009,.029,"fae398")
 block(.11,.022,-.016,.064,.068,.035,"0c1419")
 block(.11,.022,.003,.054,.056,.005,"285264")
 for i in 3:block(.097+i*.013,.023,.007,.008,.014+i*.007,.002,"77e8cd",0,true)
 traffic.builder.index()
 var gloves=MeshInstance3D.new()
 gloves.mesh=traffic.builder.commit()
 var textile=StandardMaterial3D.new()
 textile.vertex_color_use_as_albedo=true
 textile.vertex_color_is_srgb=true
 textile.roughness=.91
 gloves.material_override=textile
 cockpit.add_child(gloves)
 flush(cockpit)
 for item in cockpit.get_children():item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

var behind_wall=false
var outlines=[]
func setup_silhouette():
 var tint=StandardMaterial3D.new()
 tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 tint.no_depth_test=true
 tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 tint.albedo_color=Color("ffbb55e6")
 for body in [walker,bike,board,motor]:
  for part in body.find_children("*","MultiMeshInstance3D",true,false):
   var overlay=MultiMeshInstance3D.new()
   overlay.multimesh=part.multimesh
   overlay.material_override=tint
   overlay.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   part.add_child(overlay)
   overlay.hide()
   outlines.append(overlay)

func playground(p):
 block(p.x,-.012,p.y,5.25,.085,4.2,"ba825b")
 block(p.x,.038,p.y,5.07,.024,4.02,"538989")
 # Two swings, steel A-frames and timber seats.
 for dx in [-2.,.35]:
  for s in [-1,1]:
   var foot=p+Vector2(dx,s*.62-.96)
   block(foot.x,.73,foot.y-s*.31,.078,1.5,.078,"f5c34b")
   batch[-1][0].basis=Basis(Vector3.RIGHT,-s*.425)*batch[-1][0].basis
 block(p.x-.82,1.42,p.y-.96,2.58,.11,.11,"bd5044")
 for dx in [-1.4,-.33]:
  for side in [-.23,.23]:block(p.x+dx+side,.9,p.y-.96,.024,1.03,.024,"344054")
  block(p.x+dx,.375,p.y-.96,.57,.07,.29,"ffd169")
 # Slide, ladder and sandpit.
 for side in [-.31,.31]:
  block(p.x+1.94,.72,p.y+.83+side,.075,1.38,.075,"efa72d")
  block(p.x+1.21,.69,p.y+.83+side,1.75,.15,.062,"e96236",.54)
 for y in [.26,.54,.82,1.1]:block(p.x+1.94,y,p.y+.83,.09,.064,.66,"ffe869")
 block(p.x+1.21,.59,p.y+.83,1.75,.08,.61,"ffe48d",.54)
 block(p.x-1.42,.09,p.y+.99,1.42,.13,1.18,"edc47a")
 for s in [-1,1]:
  block(p.x-1.42,.18,p.y+.99+s*.61,1.58,.19,.12,"e15c36")
  block(p.x-1.42+s*.74,.18,p.y+.99,.13,.19,1.15,"ffbf42")

func road_cap(p,r,shade):
 # Semicircular strips close the outside of a junction without a square end.
 for i in 7:
  var offset=(i-3)*r*2./7.
  var span=sqrt(maxf(0.,r*r-offset*offset))
  segment(p+Vector2(-span,offset),p+Vector2(span,offset),-.007,r*.295,.074,shade,.54)

func rounded_road(a,b,e,width,shade,utility,eid,kind,flags):
 var ends=[a,b]
 var axis=a.direction_to(b)
 for i in 2:
  var id=int(e[i])
  var links=traffic.links[1][id]
  var center=point(id)
  if links.size()!=2:
   if links.min()==int(e[1-i]):road_cap(center,width*.5,shade)
   continue
  var x=point(links[0])
  var y=point(links[1])
  var first=center.direction_to(x)
  var second=center.direction_to(y)
  if first.dot(second)<-.989:continue
  var cut=minf(width*.83,.42*minf(center.distance_to(x),center.distance_to(y)))
  ends[i]=center+center.direction_to(point(e[1-i]))*cut
  if int(e[1-i])!=links[0]:continue
  var start=center+first*cut
  var finish=center+second*cut
  var prev=start
  for j in range(1,6):
   var t=j*.2
   var dest=start.lerp(center,t).lerp(center.lerp(finish,t),t)
   var direction=prev.direction_to(dest)
   var pad=direction*minf(.48,width*.13)
   segment(prev-pad,dest+pad,-.002,width,.066,shade,.54)
   prev=dest
 var pad=axis*.095
 segment(ends[0]-pad,ends[1]+pad,0.,width,.066,shade,COVER if utility else .54)
 street_edges(ends[0],ends[1],axis,axis.orthogonal(),width,eid,kind,flags)

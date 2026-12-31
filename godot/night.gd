extends Node3D
# Reuse a fixed set of projector pairs. Distant and parked cars keep the
# emissive lens material without allocating any additional scene lights.
const LIMIT=[1,2,2,3]
const RANGE=[12.,16.,20.,24.]
var pairs=[]
var owners=[]
var levels=[]
var quality=-1

func _init():
 for i in 3:
  var pair=[]
  for side in 2:
   var light=SpotLight3D.new()
   light.light_color=Color("fff0d6")
   light.spot_angle=24.
   light.spot_angle_attenuation=1.48
   light.spot_range=9.6
   light.spot_attenuation=.76
   light.light_specular=.48
   light.shadow_enabled=false
   light.hide()
   add_child(light)
   pair.append(light)
  pairs.append(pair)
  owners.append(-1)
  levels.append(0.)

func configure(q):
 quality=q
 for i in pairs.size():
  owners[i]=-1
  levels[i]=0.
  for lamp in pairs[i]:lamp.hide()

func update(cars,camera,dt):
 if quality<0:return
 var candidates=[]
 var limit=LIMIT[quality]
 var twin=quality>=2
 for car in cars:
  var origin=get_parent().grounded(car.pos,.486)
  var axis=Vector3(cos(car.yaw),0,sin(car.yaw))
  var target=origin+axis*4.
  var d=camera.position.distance_to(target)
  if d>RANGE[quality]+3.:continue
  if not camera.is_position_in_frustum(target) and not camera.is_position_in_frustum(origin) and d>6.:continue
  candidates.append([d-(1.4 if car.uid in owners else 0.),car.uid,origin,axis,d])
 candidates.sort()
 var occupied=[]
 for i in limit:
  var found=false
  for j in mini(limit,candidates.size()):
   if owners[i]==candidates[j][1]:
    found=true
    break
  if not found:owners[i]=-1
 for j in mini(limit,candidates.size()):
  var data=candidates[j]
  var slot=owners.find(data[1])
  if slot<0:
   slot=owners.find(-1)
   owners[slot]=data[1]
   levels[slot]=0.
  occupied.append(slot)
  var forward=data[3]
  var lateral=forward.cross(Vector3.UP)
  levels[slot]=move_toward(levels[slot],1.,dt*6.)
  var fade=1.-smoothstep(RANGE[quality]*.68,RANGE[quality]+3.,data[4])
  for k in (2 if twin else 1):
   var lamp=pairs[slot][k]
   var offset=(-1. if k==0 else 1.) if twin else 0.
   lamp.position=data[2]+forward*1.29+lateral*offset*.353
   lamp.look_at(lamp.position+forward+lateral*offset*.058+Vector3.DOWN*.143)
   lamp.spot_angle=21. if twin else 27.
   lamp.light_energy=levels[slot]*fade*(5.6 if twin else 9.)
   lamp.visible=lamp.light_energy>.01
 for i in limit:
  if i not in occupied:
   for lamp in pairs[i]:lamp.hide()

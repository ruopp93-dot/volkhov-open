extends RefCounted
# Disjoint ID ranges preserve the atlas IDs used by orders and story saves.
const WALK=100000
const CAR=200000
const DOOR=300000
var net=AStar2D.new()
var original=[]
var doors:PackedFloat32Array
var closest:PackedInt32Array
var shop={}
var paving={}
var gardens={}
var foot:PackedInt32Array
var parking:PackedInt32Array
var access:PackedInt32Array
var data:StreamPeerBuffer

func chunk():
 var n=data.get_u32()
 return data.get_data(n)[1]

func setup(city):
 var f=FileAccess.open("res://lanes.bin",FileAccess.READ)
 var size=f.get_32()
 data=StreamPeerBuffer.new()
 data.data_array=f.get_buffer(f.get_length()-4).decompress(size,FileAccess.COMPRESSION_DEFLATE)
 net.reserve_space(90000)
 var walks
 for start in [WALK,CAR]:
  var xy=chunk().to_float32_array()
  var links=chunk().to_int32_array()
  original.append(chunk().to_int32_array())
  for i in range(0,xy.size(),2):
   net.add_point(start+(i>>1),Vector2(xy[i],xy[i+1]))
  for i in range(0,links.size(),2):
   net.connect_points(start+links[i],start+links[i+1])
  if start==WALK:walks=links
 var crossing=chunk().to_int32_array()
 for i in crossing.size():
  var a=net.get_point_position(WALK+walks[2*i])
  var b=net.get_point_position(WALK+walks[2*i+1])
  var key=cell(city,(a+b)*.5)
  if not paving.has(key):paving[key]=PackedInt32Array()
  paving[key].append(i)
  paving[key].append(walks[2*i])
  paving[key].append(walks[2*i+1])
  city.viewcells[key][3]=maxf(city.viewcells[key][3],10.+a.distance_to(b)*.5)
 stripes=crossing
 doors=chunk().to_float32_array()
 closest=chunk().to_int32_array()
 var shops=chunk().to_int32_array()
 for rec in city.viewcells.values():rec[2].clear()
 for i in range(0,shops.size(),2):
  var idx=shops[i] if shops[i]<city.places.size() else -1
  var door=shops[i+1]
  var p=wall(door)
  var u=normal(door).orthogonal()
  shop[idx]=door
  city.viewcells[cell(city,p)][2].append([idx,p.x,p.y,u.x,u.y])
 var lawns=chunk().to_float32_array()
 for i in range(0,lawns.size(),2):
  var p=Vector2(lawns[i],lawns[i+1])
  gardens[cell(city,p)]=p
 foot=chunk().to_int32_array()
 parking=chunk().to_int32_array()
 access=chunk().to_int32_array()
 data=null

var stripes:PackedInt32Array
func cell(city,p):
 var k=Vector2i((p/16.).floor())
 if not city.viewcells.has(k):city.viewcells[k]=[[],[],[],12.,[]]
 return k

func wall(i):
 return Vector2(doors[i*5],doors[i*5+1])

func normal(i):
 return Vector2(doors[i*5+2],doors[i*5+3])

func entrance(i):
 var id=DOOR+i
 if not net.has_point(id):
  net.add_point(id,wall(i)+normal(i)*1.12)
  net.connect_points(id,WALK+int(doors[i*5+4]))
 return id

func on_foot(id):
 if id>=DOOR:return WALK+int(doors[(id-DOOR)*5+4])
 if id>=CAR:
  var link=foot[id-CAR]
  return WALK+link if link>=0 else WALK+access[address(id)]
 return id

func driving(id):
 return id>=CAR and id<DOOR

func address(id):
 if driving(id):return original[1][id-CAR]
 return original[0][on_foot(id)-WALK]

func path(start,goal,auto,parked=-1):
 if not auto:return Array(net.get_id_path(start,goal))
 var entry=start if driving(start) else CAR+parking[on_foot(start)-WALK]
 if not driving(start) and driving(parked):entry=parked
 var exit=CAR+parking[on_foot(goal)-WALK]
 if not driving(start) and (entry==exit or net.get_point_position(start).distance_to(net.get_point_position(goal))<9.):
  return Array(net.get_id_path(start,goal))
 var result=[]
 if not driving(start):result=Array(net.get_id_path(start,on_foot(entry)))
 result.append_array(Array(net.get_id_path(entry,exit)))
 result.append_array(Array(net.get_id_path(on_foot(exit),goal)))
 return result

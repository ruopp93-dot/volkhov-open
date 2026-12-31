extends "res://district.gd"
const Ride=["Пешком","Самокат","Велосипед","Электросамокат","Электровелосипед","Скутер","Автомобиль"]
const Price=[0,2500,7500,18000,35000,65000,120000]
const Level=[1,2,3,5,8,12,20]
const Pace=[2.6,4.6,6.6,8.,10.,13.,17.]
const BagPrice=[0,1800,5500,12000]
const Save="user://shift03.json"
var story=preload("res://story/story_state.gd").new()
var cash=500
var done=0
var ride=0
var owned=0
var capacity=1
var source=-1
var carrying=false
var orders=[]
var lane_node=-1
var destination=-1
var sedan=MultiMeshInstance3D.new()
var parked=-1
var fetching_car=false
var at_node=38799
var next_node=-1
var pos=Vector2.ZERO
var route=[]
var walking=false
var heading=Vector2.RIGHT
var zoom=.93
var tilt=0.
var stick
var stick_id=-1
var stick_base=Vector2(156,559)
var stick_axis=Vector2.ZERO
var fingers={}
var layout={}
var mouse_look=false
var yaw=0.
var eyes=false
var orbit=0.
var pitch=-.07
var free_look=0.
var faced_guest=-1
var eye_zoom=1.
var feet=0.
var transfer=-1.
var hand_dir=Vector2.RIGHT
var meet=Vector2.ZERO
var toast_time=0.
var npc_title=Label3D.new()
var path_marks=[]
var selected=-1
var preview=[]
var payout=0
var world_ui=CanvasLayer.new()
var panel=CanvasLayer.new()
var keys={}
var menu_body=Control.new()
var status
var money
var toast
var nav
var current_tab=""
var viewport_map
var map_center=Vector2.ZERO
var map_zoom=.38
var pending=[]
var map_tip
var map_relief=true
var relief_button:Button
var wait_time=5.
var resting=false
var stamina=100.
var food=100.
var phone_open=false
var gauges=[]
var alert
var phone
var dispatch=RandomNumberGenerator.new()
var last_offer=-1
var rest_label
var offer_route=[]
var stacked=true
var previous_delay=0
var shift_time=0.
var phone_time
var total_reward=0
var marker_mat
var taken=0
var last_manual=false
var waypoint=-1
var target_name=""
var pin=-1
var pin_name=""
var trial=[]
var go_button
var address
var last_address=-1

func _ready():
 scene_setup()
 atlas()
 player_car()
 lane_node=lanes.WALK+lanes.access[at_node]
 actors()
 setup_silhouette()
 pos=point(lane_node)
 dispatch.randomize()
 story.setup(self)
 load_shift()
 if not OS.get_cmdline_user_args().has("--test"):graphics.read_settings()
 graphics.apply(self)
 setup_ui()
 install_markers()
 rebuild()
 pose(0.)
 if resting:tip("Перерыв • откройте телефон для выхода на линию")
 else:tip("Вы на линии • заказы придут автоматически" if orders.is_empty() else "Продолжайте доставку")

func level():
 return 1+done

# Store coordinates on a real navigation segment, never an arbitrary point.
# Old 10/15/16/18-field saves still migrate through the node fallback.
func save_lane_point(id:int)->Vector2:
 if lanes.net.has_point(id):return lanes.net.get_point_position(id)
 if id>=lanes.DOOR and id<lanes.DOOR+lanes.doors.size()/5:
  var door=id-lanes.DOOR
  return lanes.wall(door)+lanes.normal(door)*1.12
 return Vector2.INF

func save_adjacent(a:int,b:int)->bool:
 if a<0 or b<0 or a==b:return false
 if lanes.net.has_point(a) and lanes.net.has_point(b):
  return lanes.net.are_points_connected(a,b)
 if a>=lanes.DOOR and a<lanes.DOOR+lanes.doors.size()/5:
  return b==lanes.WALK+int(lanes.doors[(a-lanes.DOOR)*5+4])
 if b>=lanes.DOOR and b<lanes.DOOR+lanes.doors.size()/5:
  return a==lanes.WALK+int(lanes.doors[(b-lanes.DOOR)*5+4])
 return false

func save_segment_position(a:int,b:int,p:Vector2)->bool:
 if not p.is_finite():return false
 var start=save_lane_point(a)
 if not start.is_finite():return false
 if b==-1:return p.distance_to(start)<=.05
 if not save_adjacent(a,b):return false
 var end=save_lane_point(b)
 if not end.is_finite():return false
 return p.distance_to(Geometry2D.get_closest_point_to_segment(p,start,end))<=.05

func position_snapshot()->Array:
 var start=save_lane_point(lane_node)
 if not start.is_finite():return [[pos.x,pos.y],-1]
 if save_segment_position(lane_node,-1,pos):return [[pos.x,pos.y],-1]
 if next_node>=0 and save_segment_position(lane_node,next_node,pos):return [[pos.x,pos.y],next_node]
 # A route rebuild can clear next_node while the player is still on an edge.
 # Find the connected edge containing the current position, deterministically.
 if lanes.net.has_point(lane_node):
  for id in lanes.net.get_point_connections(lane_node):
   if save_segment_position(lane_node,id,pos):return [[pos.x,pos.y],id]
 return [[start.x,start.y],-1]

func shift_data():
 var data=[cash,done,ride,owned,capacity,source,carrying,orders,at_node,taken,stamina,food,resting,wait_time,shift_time,story.snapshot(),lane_node,parked]
 data.append_array(position_snapshot())
 return data

# Read only bounded local saves; malformed files must never mutate the world.
func parse_shift_file(path):
 var file=FileAccess.open(path,FileAccess.READ)
 if not file:return null
 if file.get_length()>65536:
  file.close()
  return null
 var raw=file.get_as_text()
 file.close()
 var parser=JSON.new()
 return parser.data if parser.parse(raw)==OK else null

func write_shift(path):
 var snapshot=shift_data()
 if not valid_shift(snapshot):return false
 var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
 if not file:return false
 file.store_string(JSON.stringify(snapshot))
 file.flush()
 var ok=file.get_error()==OK
 file.close()
 if not ok:return false
 # Preserve the last known good backup even when the primary is corrupt.
 if FileAccess.file_exists(path) and valid_shift(parse_shift_file(path)):
  if DirAccess.copy_absolute(path,path+".bak.tmp")!=OK:return false
  if DirAccess.rename_absolute(path+".bak.tmp",path+".bak")!=OK:return false
 return DirAccess.rename_absolute(path+".tmp",path)==OK

func save_shift():
 if OS.get_cmdline_user_args().has("--test"):return
 if not write_shift(Save):push_warning("Не удалось сохранить смену")

# JSON numbers arrive as floats in Godot 4. Check type, finiteness and range
# before int()/array access; conversions must not turn corrupt text into IDs.
func save_number(value,low:float,high:float)->bool:
 return (value is int or value is float) and is_finite(float(value)) and float(value)>=low and float(value)<=high

func save_int(value,low:float,high:float)->bool:
 return save_number(value,low,high) and floorf(float(value))==float(value)

func save_atlas_node(value)->bool:
 return save_int(value,0,lanes.access.size()-1) and graph.has_point(junction(value))

func save_lane(value)->bool:
 if not save_int(value,-1,lanes.DOOR+lanes.doors.size()/5-1):return false
 var id=int(value)
 return id==-1 or lanes.net.has_point(id) or (id>=lanes.DOOR and id<lanes.DOOR+lanes.doors.size()/5)

func valid_story_shift(data)->bool:
 if not data is Dictionary:return false
 if data.is_empty():return true # some legacy saves predate story state
 if not save_int(data.get("v"),1,3):return false
 if not data.get("id","") is String or data.get("phase","new") not in ["new","later","active","reply","complete"]:return false
 if data.get("choice","") not in ["","roma","vera"] or data.get("final","") not in ["","keep","share"]:return false
 for key in ["used","muted","meal_used","together","help_ready"]:
  if data.has(key) and not data[key] is bool:return false
 if data.has("dinners") and not save_int(data.dinners,0,2):return false
 var decisions=data.get("decisions",{})
 if not decisions is Dictionary:return false
 var options={}
 for chapter in story.first.get("season",[]):options[chapter.id]=chapter.get("options",{})
 for key in decisions:
  if not key is String or not decisions[key] is String or not options.has(key) or not options[key].has(decisions[key]):return false
 if data.get("phase")=="complete" and options.has(data.get("id")) and not decisions.has(data.id):return false
 var receipt=data.get("receipt",{})
 if not receipt is Dictionary:return false
 if not receipt.is_empty():
  if not receipt.get("client") is String or not save_atlas_node(receipt.get("site")) or not save_int(receipt.get("origin"),-1,places.size()-1):return false
  for key in ["total","fee","left"]:
   if not save_int(receipt.get(key),0,1000000000):return false
  if not save_int(receipt.get("count"),1,3) or int(receipt.total)!=int(receipt.fee)+int(receipt.left):return false
 return true

func valid_shift(data)->bool:
 if not data is Array or data.size() not in [10,15,16,18,20]:return false
 if not save_int(data[0],0,9007199254740991) or not save_int(data[1],0,9007199254740991):return false
 if not save_int(data[2],0,Ride.size()-1) or not save_int(data[3],0,Ride.size()-1) or int(data[2])>int(data[3]):return false
 if not save_int(data[4],1,BagPrice.size()) or not save_int(data[5],-1,places.size()-1):return false
 if not data[6] is bool or not data[7] is Array or data[7].size()>int(data[4]) or not save_atlas_node(data[8]):return false
 if not save_int(data[9],0,int(data[4])):return false
 if data[7].is_empty() and (data[6] or int(data[9])!=0):return false
 if data[6] and int(data[9])==0:return false
 for order in data[7]:
  if not order is Array or order.size() not in [3,4,6]:return false
  if not save_atlas_node(order[0]) or not order[1] is String or order[1].length()>256 or not save_int(order[2],0,1000000000):return false
  for i in range(3,order.size()):
   if not order[i] is String:return false
 if data.size()>=15:
  if not save_number(data[10],0,100) or not save_number(data[11],0,100) or not data[12] is bool:return false
  if not save_number(data[13],-1000000000,1000000000) or not save_number(data[14],0,1000000000000):return false
 if data.size()>=16 and not valid_story_shift(data[15]):return false
 if data.size()>=18:
  if not save_lane(data[16]) or not save_lane(data[17]):return false
  if int(data[17])!=-1 and not lanes.driving(int(data[17])):return false
 if data.size()==20:
  if not data[18] is Array or data[18].size()!=2 or not save_lane(data[19]):return false
  if not save_number(data[18][0],-100000,100000) or not save_number(data[18][1],-100000,100000):return false
  var a=int(data[16]); var b=int(data[19])
  if not save_segment_position(a,b,Vector2(float(data[18][0]),float(data[18][1]))):return false
  if int(data[2])!=6 and (lanes.driving(a) or lanes.driving(b)):return false
 return true

func load_shift():
 if not OS.get_cmdline_user_args().has("--test"):read_shift(Save)

func read_shift(path):
 for candidate in [path,path+".bak"]:
  if not FileAccess.file_exists(candidate):continue
  var data=parse_shift_file(candidate)
  if valid_shift(data):
   restore_shift(data)
   return true
 return false

func restore_shift(data):
 cash=int(data[0])
 done=int(data[1])
 ride=int(data[2])
 owned=int(data[3])
 capacity=int(data[4])
 source=int(data[5])
 carrying=data[6]
 orders=data[7]
 at_node=junction(data[8])
 for order in orders:order[0]=junction(order[0])
 taken=int(data[9])
 story.restore(data[15] if data.size()>=16 else {},orders)
 if data.size()>=15:
  stamina=float(data[10])
  food=float(data[11])
  resting=data[12]
  wait_time=maxf(3.,float(data[13]))
  shift_time=float(data[14])
 elif done>0:delay_order()
 lane_node=lanes.WALK+lanes.access[at_node]
 parked=-1
 if data.size()>=18:
  var saved=int(data[16])
  if saved>=lanes.DOOR and saved<lanes.DOOR+lanes.doors.size()/5:lanes.entrance(saved-lanes.DOOR)
  if lanes.net.has_point(saved) and (ride==6 or not lanes.driving(saved)):lane_node=saved
  if lanes.driving(int(data[17])) and lanes.net.has_point(int(data[17])):parked=int(data[17])
 next_node=-1
 pos=point(lane_node)
 if data.size()==20 and lane_node==int(data[16]):
  var saved_next=int(data[19])
  var saved_pos=Vector2(float(data[18][0]),float(data[18][1]))
  if save_segment_position(lane_node,saved_next,saved_pos):
   if saved_next>=lanes.DOOR and not lanes.net.has_point(saved_next):lanes.entrance(saved_next-lanes.DOOR)
   pos=saved_pos
   next_node=saved_next

func _notification(what):
 if what==NOTIFICATION_OS_MEMORY_WARNING and is_node_ready():discard_hidden()
 if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT] and is_node_ready():release_controls()
 if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_CLOSE_REQUEST] and is_node_ready():save_shift()

func endpoint():
 if waypoint>=0:return waypoint
 if orders.is_empty():return -1
 if carrying:return int(orders[0][0])
 return 38798 if source<0 else int(places[source][2])

func goal_name():
 if waypoint>=0:return target_name
 if orders.is_empty():return "Свободная прогулка"
 if carrying:return str(orders[0][1])
 return "Кофе 53" if source<0 else str(places[source][0])

func near():
 return endpoint()>=0 and destination>=0 and not lanes.driving(lane_node) and pos.distance_to(point(destination))<.55

func tip(s):
 toast_time=3.0
 toast.text=s

func road_length(ids):
 var total=0.
 for j in range(1,ids.size()):total+=point(ids[j]).distance_to(point(ids[j-1]))
 return total

func ids_between(a,b):
 return Array(graph.get_id_path(int(a),int(b)))

func rebuild():
 fetching_car=false
 faced_guest=-1
 route.clear()
 if endpoint()<0:
  destination=-1
  walking=false
  guest.hide()
  npc_title.hide()
  return
 var id=endpoint()
 var door=int(lanes.closest[id]) if carrying else int(lanes.shop.get(source,lanes.closest[id]))
 destination=lanes.WALK+lanes.access[id] if waypoint>=0 else lanes.entrance(door)
 var start=lane_node
 var on_edge=next_node>=0 and save_segment_position(lane_node,next_node,pos) and pos.distance_to(point(lane_node))>.01 and pos.distance_to(point(next_node))>.01
 if next_node>=0 and lanes.net.has_point(next_node) and pos.distance_to(point(next_node))<pos.distance_to(point(lane_node)):start=next_node
 route=lanes.path(start,destination,ride==6,parked)
 if route.size()>0 and pos.distance_to(point(route[0]))<.01:route.pop_front()
 if on_edge:
  # Keep the actual edge valid for manual input and the first automatic step.
  # If we chose the nearer starting endpoint in reverse, orient the edge to it.
  if start==lane_node:
   var other=next_node
   next_node=lane_node
   lane_node=other
 else:next_node=-1
 if waypoint>=0:
  guest.hide()
  npc_title.hide()
  return
 guest.show()
 var role=""
 if story.tagged(orders):
  role=story.episode.recipient if carrying else ("vera" if story.chapter==2 else "")
 uniform_for_client(carrying,endpoint(),role)
 npc_title.visible=source>=0 or carrying or role!=""
 npc_title.text=("Клиент" if carrying else "Выдача")+"  •  "+goal_name().left(28)
 if role=="vera" and not carrying:npc_title.text="Вера Павловна  •  Кофе 53"
 hand_dir=-lanes.normal(door)
 meet=lanes.wall(door)-hand_dir*.44
 guest.position=grounded(meet,.065)
 guest.rotation.y=-lanes.normal(door).angle()
 npc_title.visible=true
 npc_title.position=guest.position+Vector3.UP*1.35

func choose(i):
 selected=i
 var row=places[i]
 var start=int(row[2])
 var candidates=[]
 for j in range(165,places.size()):
  var dist=point(places[j][2]).distance_to(point(start))
  if dist>22 and dist<245:
   candidates.append([dist,j])
 candidates.sort()
 if candidates.is_empty():
  for j in range(165,places.size()):
   var dist=point(start).distance_to(point(places[j][2]))
   if dist>16:candidates.append([dist,j])
  candidates.sort()
 var client=places[candidates[(done+i)%mini(6,candidates.size())][1]]
 preview=ids_between(start,client[2])
 var meters=roundi(road_length(preview)*3.05)
 payout=clampi(440+meters*2,500,2700)
 pending=[[int(client[2]),client[0],payout]]
 if stacked and capacity>1:
  var count=mini(capacity,mini(4,int(preview.size()/3)))
  var extra=[]
  for j in range(1,count):
   var k=int(preview[floori(float(j)*preview.size()/count)])
   if point(k).distance_to(point(start))>4 and point(k).distance_to(point(preview[-1]))>4:
    extra.append([k,"Попутный клиент "+str(j),roundi(payout*.67)])
  pending=extra+pending
 prepare_offer()

func prepare_offer():
 total_reward=0
 for order in pending:total_reward+=int(order[2])
 var start=38798 if selected<0 else int(places[selected][2])
 var from_id=lanes.entrance(lanes.shop[selected])
 var to_id=lanes.entrance(lanes.closest[int(pending[0][0])])
 offer_route=lanes.path(lane_node,from_id,ride==6,parked)
 preview=lanes.path(from_id,to_id,ride==6)
 offer_route.append_array(preview)
 var last=to_id
 for i in range(1,pending.size()):
  var next=lanes.entrance(lanes.closest[int(pending[i][0])])
  var leg=lanes.path(last,next,ride==6)
  preview.append_array(leg)
  offer_route.append_array(leg)
  last=next

func delay_order():
 pending.clear()
 preview.clear()
 offer_route.clear()
 selected=-1
 var seconds=dispatch.randi_range(16,48)
 if seconds==previous_delay:seconds=16+(seconds-15)%33
 previous_delay=seconds
 wait_time=seconds

func incoming():
 stacked=true
 if story.phase=="new" and not story.muted and story.prepare(self):
  save_shift()
 elif done==0 and at_node==38799 and last_offer!=-2:
  selected=-1
  last_offer=-2
  pending=[[38808,"Набережная",650]]
  preview=ids_between(38798,38808)
  prepare_offer()
 else:
  var nearby=[]
  for i in 165:
   if i!=last_offer:nearby.append([pos.distance_to(point(places[i][2])),i])
  nearby.sort()
  last_offer=nearby[dispatch.randi_range(0,3)][1]
  choose(last_offer)
 if phone_open:open_menu("orders")
 elif panel.visible:keys.inbox.text="Заказы •"
 if OS.has_feature("android"):Input.vibrate_handheld(160)

func accept():
 if pending.is_empty() or resting or not orders.is_empty():return
 waypoint=-1
 source=selected
 if story.tagged(pending):story.phase="active"
 orders=pending.duplicate(true)
 pending.clear()
 preview.clear()
 offer_route.clear()
 selected=-1
 carrying=false
 taken=0
 rebuild()
 close_menu()
 save_shift()
 tip("Нажми «По маршруту» или двигайся стрелками")

func interact():
 if resting:
  open_menu("orders")
  return
 if transfer>=0:return
 if waypoint>=0:
  if last_manual:
   rebuild()
   last_manual=false
  if near():end_trip()
  else:walking=not walking
  return
 if orders.is_empty():
  open_menu("orders")
  return
 if not near():
  if last_manual:rebuild()
  walking=not walking
  last_manual=false
  return
 walking=false
 transfer=0.
 npc_title.hide()
 toast_time=0.
 hand_dir=pos.direction_to(meet)
 if hand_dir.length()<.1:hand_dir=Vector2.RIGHT
 heading=hand_dir
 guest.rotation.y=PI-hand_dir.angle()
 parcel.show()

func finish_exchange():
 if transfer<0. or orders.is_empty():return
 var episode_delivery=carrying and story.tagged(orders)
 transfer=-1.
 parcel.hide()
 if carrying:
  var reward=int(orders.pop_front()[2])
  var bonus=story.available("roma") and not episode_delivery
  if bonus:
   reward+=150
   story.used=true
  if episode_delivery:story.phase="reply"
  elif orders.is_empty():story.ordinary_delivery()
  cash+=reward
  done+=1
  taken=0 if episode_delivery else taken-1
  tip("Заказ вручён  •  +%d ₽    Уровень %d"%[reward,level()])
  if bonus:tip("Заказ вручён  •  +%d ₽, включая 150 ₽ от Ромы"%reward)
  if orders.is_empty():
   if not episode_delivery and story.promised() and not story.help_ready:
    story.help_ready=true
    tip("+%d ₽  •  %s предлагает подмену. Открой «Истории»"%[reward,story.helper().name])
   carrying=false
   source=-1
   delay_order()
 else:
  taken+=1
  carrying=taken==(story.packages() if story.tagged(orders) else orders.size())
  tip("В сумке %d из %d"%[taken,capacity]+("    Забери следующий пакет" if not carrying else "    Теперь к клиенту"))
 rebuild()
 save_shift()
 if episode_delivery:open_menu("story")

func buy(i):
 var previous=ride
 if i<=owned:
  ride=i
 elif i==owned+1 and level()>=Level[i] and cash>=Price[i]:
  cash-=Price[i]
  owned=i
  ride=i
 else:return
 if previous!=ride:
  if ride==6:
   lane_node=lanes.CAR+lanes.parking[lanes.on_foot(lane_node)-lanes.WALK]
   parked=lane_node
  elif lanes.driving(lane_node):lane_node=lanes.on_foot(lane_node)
  pos=point(lane_node)
  at_node=lanes.address(lane_node)
  next_node=-1
  walking=false
  rebuild()
 save_shift()
 open_menu("shop")

func upgrade():
 if capacity>=4 or cash<BagPrice[capacity]:return
 cash-=BagPrice[capacity]
 capacity+=1
 save_shift()
 open_menu("shop")

func pace_factor():
 var rested=clampf(stamina/80.,0.,1.)
 var fed=clampf(food/70.,0.,1.)
 return lerpf(.44,1.,rested)*lerpf(.72,1.,fed)

func rest_rate():
 return 2.5 if food<20 else (3.75 if food<50 else 5.)

func park_or_return():
 if ride!=6 or walking or resting or transfer>=0:return
 if lanes.driving(lane_node):
  if lanes.foot[lane_node-lanes.CAR]<0 or pos.distance_to(point(lane_node))>2.:
   tip("Нет выхода к тротуару • проедь чуть дальше")
   return
  parked=lane_node
  lane_node=lanes.on_foot(parked)
  next_node=-1
  pos=point(lane_node)
  at_node=lanes.address(lane_node)
  rebuild()
  save_shift()
 else:
  if parked<0:parked=lanes.CAR+lanes.parking[lanes.on_foot(lane_node)-lanes.WALK]
  route=Array(lanes.net.get_id_path(lane_node,lanes.on_foot(parked)))
  route.append(parked)
  walking=true
  fetching_car=true
  last_manual=false

func player_car():
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_custom_data=true
 mm.use_colors=true
 mm.mesh=traffic.meshes[1].mesh
 mm.instance_count=1
 mm.set_instance_transform(0,Transform3D.IDENTITY)
 mm.set_instance_color(0,Color.WHITE)
 mm.set_instance_custom_data(0,Color(.98,.52,.06,.0625))
 sedan.multimesh=mm
 sedan.material_override=traffic.vehicle
 add_child(sedan)
 sedan.hide()

func travel_mode():
 if ride!=6:return ride
 return 6 if lanes.driving(lane_node) else 0

func drive(dt,dir):
 var force=dir.length()
 var manual=force>.1
 if manual:
  fetching_car=false
  dir=dir.normalized()
  walking=false
  route.clear()
  last_manual=true
  if next_node>=0 and dir.dot(point(lane_node).direction_to(point(next_node)))<-.52:
   var before=lane_node
   lane_node=next_node
   next_node=before
 elif last_manual:
  last_manual=false
  if endpoint()>=0:rebuild()
 if not manual and not walking:return
 var distance=dt*Pace[travel_mode()]*(clampf(force,.22,1.) if manual else 1.)*pace_factor()
 for guard in 20:
  if distance<.0001:break
  if manual and next_node<0:
   var best=.08
   for id in lanes.net.get_point_connections(lane_node):
    var score=dir.dot(pos.direction_to(point(id)))
    if score>best:
     next_node=id
     best=score
  if not manual:
   if route.is_empty():
    walking=false
    break
   next_node=int(route[0])
   if lanes.driving(lane_node)!=lanes.driving(next_node):
    parked=lane_node if lanes.driving(lane_node) else next_node
    lane_node=next_node
    pos=point(lane_node)
    at_node=lanes.address(lane_node)
    next_node=-1
    route.pop_front()
    if fetching_car:
     walking=false
     rebuild()
    tip("За рулём" if lanes.driving(lane_node) else "Авто у обочины • дальше пешком")
    break
  if next_node<0:break
  var q=point(next_node)
  var delta=pos.distance_to(q)
  if delta>.001:
   var direction=pos.direction_to(q)
   heading=Vector2.from_angle(lerp_angle(heading.angle(),direction.angle(),1.-exp(-dt*13.)))
  var ahead=pos.move_toward(q,1.)
  var grade=(sample_ground_height(ahead.x,ahead.y)-sample_ground_height(pos.x,pos.y))/maxf(.001,pos.distance_to(ahead))
  var factor=clampf(1.-grade*(.6 if travel_mode()>=3 else 2.),.74,1.08)
  pos=pos.move_toward(q,distance*factor)
  distance-=delta/factor
  if pos.distance_to(q)>.001:break
  pos=q
  lane_node=next_node
  at_node=lanes.address(lane_node)
  next_node=-1
  if not manual:route.pop_front()
  if lane_node==destination and not fetching_car:
   walking=false
   break

func install_markers():
 npc_title.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 npc_title.font_size=42
 npc_title.pixel_size=.0042
 npc_title.modulate=Color("ffde98")
 npc_title.visibility_range_end=19
 add_child(npc_title)
 parcel.hide()
 marker_mat=StandardMaterial3D.new()
 marker_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 for i in 12:
  var marker=MeshInstance3D.new()
  marker.mesh=BoxMesh.new()
  marker.mesh.size=Vector3(.126,.04,.126)
  marker.material_override=marker_mat
  path_marks.append(marker)
  add_child(marker)

func markers():
 marker_mat.albedo_color=Color("71f7da" if carrying else "ffbc53")
 var k=0
 var from=pos
 var left=1.1
 for id in route:
  var dest=point(id)
  while from.distance_to(dest)>=left and k<12:
   from=from.move_toward(dest,left)
   path_marks[k].position=grounded(from,.105)
   path_marks[k].show()
   k+=1
   left=1.15
  if k==12:break
  left-=from.distance_to(dest)
  from=dest
 for j in range(k,12):path_marks[j].hide()

func pose(dist):
 var exchange=transfer>=0
 var mounted=travel_mode() if not exchange and not (guest.visible and near()) else 0
 sedan.visible=ride==6 and (mounted==6 or parked>=0)
 if mounted==6 or (ride==6 and parked>=0):
  var moving_car=mounted==6
  sedan.position=grounded(pos if moving_car else point(parked).lerp(point(lanes.on_foot(parked)),.55),.045)
  if moving_car:sedan.rotation.y=-heading.angle()
  sedan.visible=not (eyes and moving_car)
 var seated=mounted in [2,4,5]
 bike.visible=mounted in [2,4]
 motor.visible=mounted==5
 board.visible=mounted in [1,3]
 battery.visible=mounted==4
 var base=grounded(pos,.065)
 if exchange:base=base.lerp(guest.position-xyz(hand_dir*1.18*PERSON_SCALE),smoothstep(0.,.21,transfer)*(1.-smoothstep(1.19,1.4,transfer)))
 var spin=-heading.angle()
 for v in [bike,board,motor]:
  v.position=base
  v.rotation.y=spin
 angle-=dist/(.36*PERSON_SCALE)
 for wheel in wheels:wheel.rotation.z=angle
 if bike.visible:pedal()
 feet+=dist*5.7/PERSON_SCALE
 var swing=sin(feet) if dist>.0001 and not seated else 0.
 walker.position=base+Vector3.UP*PERSON_SCALE*(.035*abs(swing)+(.135 if board.visible else 0.))
 walker.rotation.y=spin
 if seated:
  walker.position-=xyz(heading*.18*PERSON_SCALE)
  walker.position.y+=PERSON_SCALE*(.035 if bike.visible else -.07)
 walker.scale.y=PERSON_SCALE*(.98 if seated else 1.)
 bag.scale.z=1.+.065*(capacity-1)
 var stage=smoothstep(.0,.21,transfer)*(1.-smoothstep(1.19,1.4,transfer)) if exchange else 0.
 var handoff=.5*(smoothstep(.2,.62,transfer)+smoothstep(.78,1.2,transfer))
 var progress=handoff if carrying else 1.-handoff
 var reach=lerpf(.334,.846,progress)
 var height=1.025+.115*sin(PI*progress)
 torso.visible=not eyes
 bag.visible=not eyes
 if eyes:walker.visible=exchange
 if mounted==6:walker.hide()
 if exchange:
  parcel.position=walker.position+xyz(hand_dir*reach,height)*PERSON_SCALE
  parcel.rotation.y=spin
  parcel.scale=Vector3.ONE*PERSON_SCALE*maxf(stage,.001)
 for i in 2:
  var arm=player_limbs[i][0]
  var leg=player_limbs[i][1]
  var sign_i=1 if i else -1
  leg.visible=not bike.visible and not eyes
  leg.rotation.z=.31 if seated else (swing*.45*sign_i if mounted==0 else .19*sign_i)
  var stride=cos(feet)*sign_i if dist>.0001 and mounted==0 else 0.
  player_limbs[i][3].rotation.z=-.49*maxf(0.,stride)
  arm.rotation.z=.82 if mounted!=0 else -swing*.38*sign_i-.1
  player_limbs[i][2].rotation.z=.34 if mounted!=0 else .22+.13*stride
  var other=guest_limbs[i]
  other[0].rotation.z=-.1
  other[2].rotation.z=.21
  var hold=1.-smoothstep(.53,.79,progress)
  grip(player_limbs[i],reach,height,stage*hold,sign_i)
  grip(other,1.18-reach,height,stage*smoothstep(.21,.47,progress),sign_i)

# Two-link planar IK. Both pairs of hands touch opposite edges of the bag.
func grip(limb,distance,height,weight,side):
 limb[0].position.z=side*lerpf(.227,.187,weight)
 if weight<=0.:return
 var x=distance-.117
 var y=1.31-height
 var bend=acos(clampf((x*x+y*y-.265*.265-.284*.284)/(2.*.265*.284),-1.,1.))
 var shoulder=atan2(x,y)-atan2(.284*sin(bend),.265+.284*cos(bend))
 limb[0].rotation.z=lerpf(limb[0].rotation.z,shoulder,weight)
 limb[2].rotation.z=lerpf(limb[2].rotation.z,bend,weight)

func _process(dt):
 var elapsed=minf(dt,1.)
 shift_time+=elapsed
 if resting:
  stamina=minf(100.,stamina+elapsed*rest_rate())
 elif orders.is_empty() and pending.is_empty():
  wait_time-=elapsed
  if wait_time<=0:incoming()
 if panel.visible:
  phone_time.text="%02d:%02d"%[int(18+shift_time/3600)%24,int(shift_time/60)%60]
  if resting and phone_open:rest_label.text=rest_text()
 update_gauges()
 if panel.visible:return
 graphics.update(self,dt)
 frame_timer-=dt
 if graphics.stats and frame_timer<=0.:
  frame_timer=.5
  frame_label.text=" %d FPS  •  %d%%  •  %s"%[Engine.get_frames_per_second(),roundi(graphics.factor*100),graphics.TITLES[graphics.active]]
 alert.visible=not pending.is_empty() and not resting
 if alert.visible:alert.text=("История" if story.tagged(pending) else "Новый заказ")+"   •   %d ₽     ›"%total_reward
 dt=minf(dt,.12)
 var dir=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
 dir+=stick_axis+Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
 var before=pos
 if transfer>=0:
  transfer+=dt
  if transfer>=1.4:finish_exchange()
 elif not resting:
  drive(dt,dir.limit_length().rotated(-yaw if eyes else .22565-yaw))
 if not resting:
  var old_stamina=stamina
  var old_food=food
  var moving=before.distance_to(pos)>.0001
  food=maxf(0.,food-elapsed*(.24 if moving else .065))
  if moving:stamina=maxf(0.,stamina-elapsed*[1.12,.87,.74,.57,.45,.34,.15][travel_mode()]*lerpf(2.,1.,clampf(food/70.,0.,1.)))
  elif food>=20:stamina=minf(100.,stamina+elapsed*.45*food*.01)
  if old_stamina>=20 and stamina<20:tip("Мало сил • Телефон → Перерыв")
  if old_food>=20 and food<20:tip("Пора перекусить • открой телефон")
 if waypoint>=0 and near():end_trip()
 if last_address!=at_node:
  last_address=at_node
  address.text="  "+street(at_node)
 pose(pos.distance_to(before))
 markers()
 var focus=grounded(pos,.065+1.195*PERSON_SCALE)
 if transfer>=0:focus=focus.lerp(guest.position+Vector3.UP*1.13*PERSON_SCALE,.46)
 var mode=travel_mode()
 cockpit.visible=eyes and mode in [1,2,3,4,5] and transfer<0 and not (guest.visible and near())
 if cockpit.visible:
  cockpit.rotation=Vector3(0,-heading.angle()-PI*.5,0)
  cockpit.scale=Vector3.ONE*PERSON_SCALE
  var h=[1.61,1.74,1.54,1.74,1.54,1.49][mode]
  cockpit.position=xyz(pos+heading*.607*PERSON_SCALE,sample_ground_height(pos.x,pos.y)+.065+(h-.328)*PERSON_SCALE)
 if eyes:
  for vehicle in [bike,board,motor]:vehicle.hide()
  free_look-=dt
  var stopped=guest.visible and near() and not walking and not last_manual and transfer<0.
  if not stopped:faced_guest=-1
  if stopped and faced_guest!=endpoint():
   if free_look>0.:
    faced_guest=endpoint()
   else:
    var target=-pos.direction_to(meet).angle()-PI*.5
    yaw=lerp_angle(yaw,target,1.-exp(-dt*7.))
    pitch=lerpf(pitch,-.21,1.-exp(-dt*7.))
    if absf(angle_difference(yaw,target))<.01 and absf(pitch+.21)<.01:faced_guest=endpoint()
  elif transfer>=0 or (walking and free_look<=0.):
   yaw=lerp_angle(yaw,-heading.angle()-PI*.5,1.-exp(-dt*9.))
   pitch=lerpf(pitch,-.26 if transfer>=0 else -.08,1.-exp(-dt*9.))
  var forward=Vector3.FORWARD.rotated(Vector3.RIGHT,pitch).rotated(Vector3.UP,yaw)
  camera.fov=62.*eye_zoom
  var eye_height=[1.61,1.74,1.54,1.74,1.54,1.49][mode] if cockpit.visible else (1.29 if mode==6 else 1.61)
  camera.position=grounded(pos,.065+eye_height*PERSON_SCALE)
  if transfer>=0:
   var blend=smoothstep(.0,.21,transfer)*(1.-smoothstep(1.19,1.4,transfer))
   camera.fov=lerpf(camera.fov,maxf(camera.fov,69.),blend)
   camera.position=walker.position+Vector3.UP*1.61*PERSON_SCALE-xyz(hand_dir*.12*blend)*PERSON_SCALE
  camera.look_at(camera.position+forward)
  stream(pos)
 else:
  var boom=Vector3(-1.32,.48+maxf(0,zoom-1.2)*3.5,5.75).rotated(Vector3.UP,yaw)*zoom
  var elevation=clampf(atan2(boom.y,Vector2(boom.x,boom.z).length())+tilt,.045,1.35)
  var horizontal=Vector3(boom.x,0,boom.z).normalized()
  boom=boom.length()*(horizontal*cos(elevation)+Vector3.UP*sin(elevation))
  follow_camera(focus,boom,dt)
  walker.visible=mode!=6 and camera.position.distance_to(focus)>(1.05 if walker.visible else 1.28)
  if not walker.visible:
   bike.hide()
   board.hide()
   motor.hide()
  stream(pos)
 for overlay in outlines:overlay.visible=behind_wall and not eyes and walker.visible
 light_street(pos,dt)
 traffic.tick(self,pos,dt)
 headlights.update(traffic.fleets[1],camera,dt)
 toast_time-=dt
 toast.visible=toast_time>0
 var ready_now=near()
 status.text=goal_name().left(30)
 nav.text="Выбери цель на карте или иди сам"
 if endpoint()>=0:
  var towards=point(route[0]) if route.size() else point(destination)
  var arrow=["→","↘","↓","↙","←","↖","↑","↗"][posmod(roundi((towards-pos).rotated(yaw).angle()*4/PI),8)]
  var m=pos.distance_to(point(destination))*3.05
  nav.text=("Клиент рядом" if carrying else "Здесь выдают заказ") if ready_now else (("К клиенту" if carrying else "К выдаче")+"   "+arrow+"   "+str(ceili(m))+" м по прямой")
 if waypoint>=0:
  nav.text="Прогулка   •   %d м по улицам"%roundi((road_length(route)+(pos.distance_to(point(route[0])) if route.size() else 0.))*3.05)
 money.text="%s  •  Ур. %d  |  %d ₽  |  Сумка %d/%d"%[Ride[ride],level(),cash,taken,capacity]
 keys.action.text="Заказы" if orders.is_empty() else (("Вручить" if carrying else "Забрать") if ready_now else ("Стоп" if walking else "По маршруту"))
 if waypoint>=0:keys.action.text="Завершить" if ready_now else ("Стоп" if walking else "Продолжить")
 keys.back.visible=waypoint>=0
 if resting:
  status.text="Перерыв"
  nav.text=rest_text()
  keys.action.text="К смене"
 elif orders.is_empty() and waypoint<0:
  nav.text="Ожидание заказа" if pending.is_empty() else "Открой телефон, чтобы принять"
  keys.action.text="Телефон"
 keys.car.visible=ride==6 and not resting and transfer<0 and not walking
 if keys.car.visible:keys.car.text="Припарковаться" if lanes.driving(lane_node) else "К машине"
 keys.action.disabled=transfer>=0
 keys.stop.visible=walking and ready_now and waypoint<0

const IVORY=Color("fff3dc")
const AMBER=Color("ffc15a")
const MINT=Color("69ebcd")
func skin(color,r=14):
 var s=StyleBoxFlat.new()
 s.bg_color=Color(color)
 s.set_corner_radius_all(r)
 s.set_content_margin_all(9)
 return s

func place(parent,c,x,y,w,h):
 c.position=Vector2(x,y)
 c.size=Vector2(w,h)
 parent.add_child(c)
 return c

func text_at(parent,value,x,y,w,h,sz=22,col=IVORY):
 var c=Label.new()
 c.text=value
 c.add_theme_font_size_override("font_size",sz)
 c.add_theme_color_override("font_color",col)
 c.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 c.clip_text=true
 return place(parent,c,x,y,w,h)

func plate(parent,x,y,w,h):
 var p=Panel.new()
 p.add_theme_stylebox_override("panel",skin("0b1624f5"))
 return place(parent,p,x,y,w,h)

func button(parent,title,x,y,w,h,call=Callable(),primary=false):
 var b=Button.new()
 b.text=title
 b.focus_mode=Control.FOCUS_NONE
 b.add_theme_font_size_override("font_size",22)
 for state in ["normal","hover","pressed","disabled"]:
  var bg="172c40f5"
  if state=="hover":bg="284561"
  if primary:bg="ffbb54"
  if state=="pressed":bg="4bc7b0"
  if state=="disabled":bg="253342"
  b.add_theme_stylebox_override(state,skin(bg))
 b.add_theme_color_override("font_color",Color("151c25") if primary else IVORY)
 b.add_theme_color_override("font_hover_color",Color("151c25") if primary else IVORY)
 if call.is_valid():b.pressed.connect(call)
 return place(parent,b,x,y,w,h)

func setup_ui():
 world_ui.layer=4
 panel.layer=6
 add_child(world_ui)
 add_child(panel)
 plate(world_ui,22,18,437,89)
 status=text_at(world_ui,"",40,24,405,42,26)
 nav=text_at(world_ui,"",40,65,400,34,19,AMBER)
 address=text_at(world_ui,"",22,115,437,45,20,MINT)
 address.add_theme_stylebox_override("normal",skin("0a1626e5"))
 keys.back=button(world_ui,"Снять метку",1015,526,240,69,end_trip)
 keys.back.hide()
 plate(world_ui,482,18,505,62)
 money=text_at(world_ui,"",495,24,484,50,17)
 button(world_ui,"Телефон",1062,18,195,62,open_menu.bind("orders"))
 keys.car=button(world_ui,"К машине",1040,177,217,58,park_or_return)
 keys.car.hide()
 keys.view=button(world_ui,"Из глаз",1062,99,195,62,toggle_view)
 stick=Control.new()
 stick.mouse_filter=Control.MOUSE_FILTER_IGNORE
 stick.draw.connect(draw_stick)
 world_ui.add_child(stick)
 keys.action=button(world_ui,"Забрать",1015,606,240,84,interact,true)
 keys.stop=button(world_ui,"Стоп",1015,526,240,69,stop_auto)
 button(world_ui,"−",1078,418,80,78,scale_view.bind(1.25))
 button(world_ui,"+",1175,418,80,78,scale_view.bind(.8))
 toast=text_at(world_ui,"",316,551,648,53,21,MINT)
 toast.add_theme_stylebox_override("normal",skin("0a1626e5"))
 toast.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 toast.hide()
 plate(world_ui,22,171,343,78)
 condition_label=text_at(world_ui,"",22,255,343,39,19,AMBER)
 condition_label.add_theme_stylebox_override("normal",skin("0a1626e5"))
 gauges.append(meter(world_ui,38,176,308,false))
 alert=button(world_ui,"",467,97,346,62,open_menu.bind("orders"),true)
 alert.hide()
 place(panel,menu_body,0,0,1280,720)
 panel.hide()
 frame_label=text_at(world_ui,"",22,302,326,45,18,MINT)
 frame_label.add_theme_stylebox_override("normal",skin("0a1626e5"))
 frame_label.visible=graphics.stats
 for c in world_ui.get_children():layout[c]=c.position
 get_viewport().size_changed.connect(resize_controls)
 resize_controls()

func stop_auto():
 walking=false

func toggle_view():
 eyes=not eyes
 walker.visible=not eyes
 keys.view.text="Со стороны" if eyes else "Из глаз"
 if eyes:
  orbit=yaw
  yaw=-heading.angle()-PI*.5
  pitch=-.07
  free_look=0.
  eye_zoom=1.
  scale_view(1.)
 else:
  last_focus=Vector3.INF
  yaw=orbit
  camera.fov=42

func scale_view(f):
 if eyes:
  eye_zoom=clampf(eye_zoom*f,.66,1.22)
  camera.fov=62.*eye_zoom
  return
 zoom=clampf(zoom*f,.62,3.8)
 if zoom>=3.8:
  zoom=3.0
  open_menu("map")

func _input(e):
 if not panel.visible and (e is InputEventScreenTouch or e is InputEventScreenDrag):
  if touch_event(e):get_viewport().set_input_as_handled()
  return
 if e is InputEventKey and e.pressed and not e.echo:
  if panel.visible:
   if e.keycode==KEY_ESCAPE:close_menu()
   return
  match e.physical_keycode:
   KEY_V:toggle_view()
   KEY_M:open_menu("map")
   KEY_R,KEY_ESCAPE:open_menu("orders")
   KEY_G:open_menu("graphics")
   KEY_P:open_menu("shop")
   KEY_E,KEY_SPACE:interact()
 if panel.visible:return
 if e.device==-1:return
 if e is InputEventMouseButton:
  if e.button_index==MOUSE_BUTTON_LEFT:
   if not e.pressed:
    mouse_look=false
    if stick_id==-2:reset_stick()
   elif stick_zone(e.position):
    begin_stick(-2,e.position)
   else:mouse_look=look_zone(e.position)
  elif e.pressed and e.button_index==MOUSE_BUTTON_WHEEL_UP:scale_view(.83)
  elif e.pressed and e.button_index==MOUSE_BUTTON_WHEEL_DOWN:scale_view(1.2)
 if e is InputEventMouseMotion and e.button_mask&1:
  if stick_id==-2:update_stick(e.position)
  elif mouse_look:look_drag(e.relative)

func close_menu():
 phone_open=false
 panel.hide()
 world_ui.show()

func open_menu(tab):
 if transfer>=0:return
 release_controls()
 walking=false
 world_ui.hide()
 panel.show()
 phone_open=tab=="orders"
 current_tab=tab
 gauges.resize(1)
 for c in menu_body.get_children():
  menu_body.remove_child(c)
  c.queue_free()
 phone_shell(tab)
 if tab=="help":help_page()
 elif tab=="story":story_page()
 elif tab=="shop":shop()
 elif tab=="map":show_map()
 elif tab=="graphics":video_menu()
 else:jobs()

var frame_label
var frame_timer=0.
func video_change(option,value):
 if option=="quality":graphics.quality=value
 if option=="adaptive":graphics.adaptive=not graphics.adaptive
 if option=="stats":graphics.stats=not graphics.stats
 if option!="stats":graphics.apply(self)
 frame_label.visible=graphics.stats
 if not OS.get_cmdline_user_args().has("--test") and graphics.save_settings()!=OK:
  push_warning("Не удалось сохранить настройки графики")
 open_menu("graphics")

func video_menu():
 var q=graphics.quality
 caption("Качество графики",21,100,390,40,25)
 for i in 4:
  var x=17+(i%2)*202
  var y=151+(i>>1)*65
  phone_button(graphics.TITLES[i],x,y,193,55,video_change.bind("quality",i),Yellow if i==q else "e5e9ef",20)
 caption("До %d м   ·   "%roundi(graphics.DISTANCE[q]*3.05)+["Без теней","Короткие тени","Мягкие тени","Дальние тени"][q],21,281,390,36,18,"586578")
 for i in 2:
  var y=330+i*124
  var enabled=graphics.adaptive if i==0 else graphics.stats
  slab(phone,15,y,400,114,"ffffff",19)
  caption("Автоподбор" if i==0 else "Счётчик FPS",31,y+10,250,42,21)
  phone_button("Вкл." if enabled else "Выкл.",293,y+10,108,46,video_change.bind("adaptive" if i==0 else "stats",0),"c8f2de" if enabled else "e5e9ef")
  caption("При просадках снижает разрешение,\nдальность и качество теней." if i==0 else "Показывает частоту кадров, масштаб\n3D и текущий уровень графики.",31,y+55,371,51,17,"546177")

func shop():
 caption("Ур. %d   ·   %d ₽"%[level(),cash],20,93,395,39,23)
 for i in Ride.size():
  var y=137+i*51
  slab(phone,14,y,402,49,"ffffff",13)
  caption(Ride[i],25,y,238,30,18)
  caption("×%.1f   ·   с ур. %d"%[Pace[i]/Pace[0],Level[i]],25,y+25,218,25,15,"5a687b")
  var title="Выбран" if ride==i else ("Выбрать" if i<=owned else str(Price[i])+" ₽")
  var b=phone_button(title,266,y+3,143,43,buy.bind(i),Yellow if i==owned+1 else ("ccf4e0" if i==ride else "eef0f3"),17)
  b.disabled=i==ride or i>owned+1 or (i>owned and (cash<Price[i] or level()<Level[i]))
 slab(phone,14,498,402,86,"fff1bb",16)
 caption("Сумка  %d / 4"%capacity,27,504,225,38,21)
 caption("Попутные заказы",27,538,212,34,16)
 if capacity<4:
  phone_button("+1  ·  %d ₽"%BagPrice[capacity],239,516,164,50,upgrade,Yellow,17).disabled=cash<BagPrice[capacity]
 else:caption("Максимум",281,514,126,49,18)

func cancel_order():
 if story.tagged(orders):story.phase="later"
 delay_order()
 taken=0
 orders.clear()
 source=-1
 carrying=false
 rebuild()
 save_shift()
 open_menu("orders")

func show_map():
 map_idx=-1
 pin=-1
 trial.clear()
 map_center=Vector2(350,-550)
 map_zoom=.065
 if story.tagged(orders) or story.tagged(pending):
  var site=point(story.episode.pickup)
  var dest=point(story.episode.destination)
  map_center=(site+dest)*.5
  map_zoom=clampf(minf(315./(1+absf(site.x-dest.x)),175./(1+absf(site.y-dest.y))),.05,4.)
 elif waypoint<0 and orders.is_empty() and not preview.is_empty():
  var bounds=Rect2(point(preview[0]),Vector2.ZERO)
  for id in preview:bounds=bounds.expand(point(id))
  map_center=bounds.get_center()
  map_zoom=clampf(minf(345./(1+bounds.size.x),225./(1+bounds.size.y)),.05,4.)
 viewport_map=Control.new()
 viewport_map.clip_contents=true
 place(phone,viewport_map,14,152,402,278)
 viewport_map.draw.connect(draw_map)
 viewport_map.gui_input.connect(map_input)
 var search=LineEdit.new()
 search.placeholder_text="Район, улица, кафе"
 search.clear_button_enabled=true
 search.add_theme_font_size_override("font_size",19)
 search.add_theme_stylebox_override("normal",skin("ffffff",14))
 search.add_theme_color_override("font_color",Color(Dark))
 search.add_theme_color_override("font_placeholder_color",Color("647388"))
 search.add_theme_color_override("caret_color",Color(Dark))
 place(phone,search,14,94,336,50)
 search.text_changed.connect(find_place.bind(false))
 phone_button("→",356,94,60,50,func():find_place(search.text,true),Yellow,23)
 caption("© OpenStreetMap contributors · OpenFreeMap · OpenMapTiles",16,431,402,21,12,"606c80")
 phone_button("−",14,458,61,49,map_scale.bind(.55),"e4e9ef",24)
 phone_button("+",80,458,61,49,map_scale.bind(1.82),"e4e9ef",24)
 phone_button("Город",146,458,65,49,whole,"e4e9ef",16)
 relief_button=phone_button("Высоты",216,458,66,49,toggle_relief,"c5e9d8" if map_relief and not terrain.grid.is_empty() else "e4e9ef",14)
 relief_button.disabled=terrain.grid.is_empty()
 relief_button.tooltip_text="Карта высот: горизонтали через 5 м"
 phone_button("К курьеру",287,458,129,49,show_center,"e4e9ef",17)
 map_tip=caption("Выбери точку на карте"+height_caption(pos),17,514,229,74,16)
 map_tip.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 go_button=phone_button("Идти сюда",255,524,160,52,start_trip,Yellow,18)
 go_button.disabled=true
 if story.tagged(orders) or story.tagged(pending):
  map_tip.text=story.episode.client+" / "+story.episode.route

var landmarks=JSON.parse_string(FileAccess.get_file_as_string("res://landmarks.json"))
var map_idx=-1
func find_place(term,cycle):
 var value=term.strip_edges().to_lower()
 if value.is_empty():return
 for a in areas:
  if a.to_lower().contains(value):
   map_center=areas[a]
   map_zoom=1.1
   select_pin(graph.get_closest_point(map_center),a)
   return
 if value.length()>=4 and not cycle:
  for mark in landmarks:
   if mark[0].to_lower().contains(value):
    var spot=Vector2(mark[1],mark[2])
    var dest=graph.get_closest_point(spot)
    if point(dest).distance_to(spot)>45:continue
    map_center=spot
    map_zoom=4.
    select_pin(dest,mark[0])
    return
 var start=map_idx+1 if cycle else 0
 for n in places.size():
  var idx=(start+n)%places.size()
  var row=places[idx]
  if (row[0]+" "+row[1]).to_lower().contains(value):
   map_center=point(row[2])
   map_zoom=4.
   mark_place(idx)
   return
 for j in names.size():
  if names[j].to_lower().contains(value):
   var id=street_ids.find(float(j))
   if id<0:continue
   map_center=point(id)
   map_zoom=2.
   select_pin(id,names[j])
   return
 pin=-1
 go_button.disabled=true
 trial.clear()
 viewport_map.queue_redraw()
 map_tip.text="Ничего не найдено"

func mark_place(idx):
 map_idx=idx
 select_pin(int(places[idx][2]),places[idx][0])
 viewport_map.queue_redraw()

func height_caption(p:Vector2)->String:
 if not map_relief or terrain.grid.is_empty():return ""
 return "\nВысота ≈ %.0f м"%terrain.elevation_m(p)

func toggle_relief():
 map_relief=not map_relief
 for state in ["normal","hover","pressed"]:
  relief_button.add_theme_stylebox_override(state,skin("c5e9d8" if map_relief else "e4e9ef",16))
 if pin>=0:
  map_tip.text=pin_name.left(23)+"\n%d м по улицам"%roundi(road_length(trial)*3.05)+height_caption(point(pin))
 else:
  map_tip.text="Выбери точку на карте"+height_caption(pos)
 viewport_map.queue_redraw()

func whole():
 map_center=Vector2(350,-620)
 map_zoom=.065
 viewport_map.queue_redraw()

func show_center():
 map_center=pos
 map_zoom=2.
 viewport_map.queue_redraw()

func map_scale(f):
 map_zoom=clampf(map_zoom*f,.05,12.)
 viewport_map.queue_redraw()

var drag=0.
func map_input(e):
 if e is InputEventMouseMotion and e.button_mask&1:
  drag+=e.relative.length()
  map_center-=e.relative/map_zoom
  viewport_map.queue_redraw()
 if e is InputEventMouseButton:
  if e.pressed:
   drag=0.
   if e.button_index==MOUSE_BUTTON_WHEEL_UP:map_scale(1.4)
   if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:map_scale(.72)
  elif e.button_index==MOUSE_BUTTON_LEFT and drag<9:
   var idx=-1
   var best=9.
   for i in places.size():
    var dist=mp(point(places[i][2])).distance_to(e.position)
    if dist<best:
     best=dist
     idx=i
   if idx<0:
    map_idx=-1
    var id=graph.get_closest_point(map_center+(e.position-viewport_map.size*.5)/map_zoom)
    select_pin(id,street(id))
    return
   mark_place(idx)

func mp(p):
 return viewport_map.size*.5+(p-map_center)*map_zoom

func map_houses(c,base,scale_map,tint):
 var region=Rect2(-base/scale_map,c.size/scale_map).grow(96.)
 var first=Vector2i((region.position/CELL).floor())
 var last=Vector2i((region.end/CELL).ceil())
 for x in range(first.x,last.x+1):
  for y in range(first.y,last.y+1):
   var data=viewcells.get(Vector2i(x,y))
   if not data:continue
   for h in data[1]:
    for j in range(0,h[4].size(),3):
     var triangle=PackedVector2Array()
     for i in 3:triangle.append(base+footprint_point(h,h[4][j+i])*scale_map)
     c.draw_colored_polygon(triangle,tint)

func draw_map():
 var c=viewport_map
 var map_rect=Rect2(mp(Vector2(-2772,-3722)),Vector2.ONE*6144*map_zoom)
 c.draw_texture_rect(preload("res://terrain.png"),map_rect,false)
 if map_relief and not terrain.grid.is_empty():
  c.draw_texture_rect(terrain.map_relief_texture(),map_rect,false)
 if map_zoom>=1.:map_houses(c,mp(Vector2.ZERO),map_zoom,Color("839096"))
 var points=PackedVector2Array()
 var line=preview if endpoint()<0 else route
 if pin>=0:line=trial
 if endpoint()>=0 or pin>=0:points.append(mp(pos))
 for id in line:points.append(mp(point(id)))
 if points.size()>1:
  c.draw_polyline(points,Color("071120"),6.)
  c.draw_polyline(points,MINT,3.)
  c.draw_circle(points[-1],8,IVORY)
 for i in range(places.size()-1,-1,-1):
  var loc=mp(point(places[i][2]))
  c.draw_circle(loc,(4 if i<165 else 2.5) if map_zoom>.35 else 1.65,AMBER if i<165 else Color("b0c9ed"))
 var occupied=[]
 for a in areas:
  if map_zoom<.4 and not ("район" in a or "сторона" in a or a in ["Колмово","Антоново","Витославлицы","Деревяницы-1"]):continue
  var xy=mp(areas[a])
  var font=ThemeDB.fallback_font
  var size=font.get_string_size(a,HORIZONTAL_ALIGNMENT_LEFT,-1,16)
  var rect=Rect2(xy-size*.5,size).grow(4)
  if occupied.any(func(other):return other.intersects(rect)):continue
  occupied.append(rect)
  c.draw_rect(rect,Color("091424ce"))
  c.draw_string(font,xy+Vector2(-size.x*.5,6),a,HORIZONTAL_ALIGNMENT_LEFT,-1,16,IVORY)
 if pin>=0:
  c.draw_circle(mp(point(pin)),11,Color("ff6638"))
  c.draw_circle(mp(point(pin)),5,IVORY)
 var highlighted=map_idx if map_idx>=0 else selected
 if highlighted>=0:c.draw_arc(mp(point(places[highlighted][2])),11,0,TAU,32,IVORY,2.)
 c.draw_circle(mp(pos),10,Color("0a1525"))
 c.draw_circle(mp(pos),7,MINT)
 if story.tagged(orders) or story.tagged(pending):
  var target=mp(point(destination if carrying and destination>=0 else story.episode.destination))
  if not Rect2(Vector2.ZERO,c.size).has_point(target):return
  c.draw_circle(target,7,Color(Yellow))
  var label_pos=Vector2(clampf(target.x-86.,2.,222.),maxf(2.,target.y-42.))
  c.draw_rect(Rect2(label_pos,Vector2(178,29)),Color(Dark))
  c.draw_string(c.get_theme_default_font(),label_pos+Vector2(8,20),story.episode.client,HORIZONTAL_ALIGNMENT_LEFT,165,16,IVORY)

func select_pin(id,title):
 pin=junction(id)
 pin_name=title
 trial=ids_between(at_node,pin)
 map_tip.text=title.left(23)+"\n%d м по улицам"%roundi(road_length(trial)*3.05)+height_caption(point(pin))
 go_button.disabled=trial.is_empty()
 viewport_map.queue_redraw()

func start_trip():
 if resting:
  open_menu("orders")
  return
 if pin<0:return
 waypoint=pin
 target_name=pin_name
 last_manual=false
 rebuild()
 close_menu()
 walking=true
 tip("Маршрут построен • стрелки для ручного управления")

func end_trip():
 walking=false
 waypoint=-1
 rebuild()
 save_shift()
 tip("Прогулка завершена" if orders.is_empty() else "Можно продолжить доставку")

const Dark="17191e"
const Yellow="ffda2e"

func slab(parent,x,y,w,h,color,r):
 var p=Panel.new()
 var st=skin(color,r)
 st.set_content_margin_all(0)
 p.add_theme_stylebox_override("panel",st)
 p.mouse_filter=Control.MOUSE_FILTER_IGNORE
 return place(parent,p,x,y,w,h)

func meter(parent,x,y,w,light):
 var rows=[]
 for i in 2:
  var offset=y+33*i
  var col=Color(Dark) if light else IVORY
  text_at(parent,["Выносливость","Сытость"][i],x,offset,151,31,17,col)
  var track=slab(parent,x+150,offset+11,w-199,10,"e4e6eb" if light else "354559",5)
  var fill=slab(track,0,0,w-199,10,"16bc88" if i==0 else "ffab34",5)
  var value=text_at(parent,"",x+w-52,offset,52,31,16,col)
  value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
  rows.append([fill,value,w-199])
 return rows

var condition_label
var phone_speed
func update_gauges():
 var percent=roundi(100.*pace_factor())
 condition_label.visible=percent<100
 condition_label.text="  Темп %d%%  ·  %s"%[percent,"Перекуси" if food<50 else "Нужен отдых"]
 if phone_open and is_instance_valid(phone_speed):
  phone_speed.text="Темп %d%%   ·   Отдых +%s%% сил/с"%[percent,str(rest_rate())]
 for rows in gauges:
  for i in 2:
   var amount=stamina if i==0 else food
   rows[i][0].size.x=rows[i][2]*amount*.01
   rows[i][0].visible=amount>0
   rows[i][1].text=str(roundi(amount))+"%"

func rest_text():
 if stamina>=100.:return "Силы восстановлены"
 return "До восстановления  •  %d с"%ceili((100.-stamina)/rest_rate())

func toggle_rest():
 resting=not resting
 walking=false
 if resting and not pending.is_empty():delay_order()
 if not resting and orders.is_empty():delay_order()
 save_shift()
 open_menu("orders")

func eat():
 if food>=100.:return
 if cash>=90:
  cash-=90
  food=minf(100.,food+45.)
 else:
  food=minf(100.,food+15.)
 save_shift()
 open_menu("orders")

func phone_button(label,x,y,w,h,callback,bg="eef0f3",size_px=19):
 var b=button(phone,label,x,y,w,h,callback)
 for state in ["normal","hover","pressed","disabled"]:
  b.add_theme_stylebox_override(state,skin("d5d9de" if state=="pressed" else bg,16))
 b.add_theme_font_size_override("font_size",size_px)
 for state in ["font_color","font_hover_color","font_pressed_color"]:
  b.add_theme_color_override(state,Color(Dark))
 b.add_theme_color_override("font_disabled_color",Color("8b9097"))
 return b

func caption(label,x,y,w,h,sz=20,col=Dark):
 return text_at(phone,label,x,y,w,h,sz,Color(col))

func bundle():
 stacked=not stacked
 choose(selected)
 open_menu("orders")

func phone_shell(tab):
 phone=slab(menu_body,425,17,430,686,"f6f7f9",35)
 phone_time=caption("18:00",31,4,85,31,16)
 for n in 4:slab(phone,339+n*6,22-n*3,4,5+n*3,Dark,1)
 slab(phone,372,15,26,13,Dark,4)
 slab(phone,399,19,3,6,Dark,1)
 slab(phone,375,18,19,7,"ffffff",1)
 slab(phone,19,42,39,39,Yellow,13)
 caption("53",26,41,38,39,21)
 caption({"help":"Подмена","story":"Истории","orders":"Доставка","map":"Карта","shop":"Прокачка","graphics":"Настройки"}[tab],66,39,150,43,22)
 var tag="Перерыв" if resting else ("В пути" if not orders.is_empty() else "На линии")
 slab(phone,217,46,124,32,"ffebc9" if resting else "d3f6df",16)
 caption("●  "+tag,229,44,114,36,17,"8e5810" if resting else "10794e")
 phone_button("×",358,36,54,49,close_menu,"e8ebef",25)
 slab(phone,18,596,394,1,"d9dfe6",0)
 var tabs=["orders","map","shop","graphics"]
 var titles=["Заказы","Карта","Прокачка","Настройки"]
 for i in 4:
  var title=titles[i]
  if i==0 and tab!="orders" and not pending.is_empty():title+=" •"
  var b=phone_button(title,[7,103,179,293][i],605,[94,74,112,130][i],53,open_menu.bind(tabs[i]),"ffe889" if tab==tabs[i] else "eef1f4",17)
  if i==0:keys.inbox=b
 slab(phone,152,671,126,5,"243042",3)

func jobs():
 if not pending.is_empty():prepare_offer()
 var mini=Control.new()
 mini.clip_contents=true
 place(phone,mini,0,90,430,155)
 mini.draw.connect(draw_phone_map.bind(mini))
 slab(phone,14,100,147,39,"ffffff",15)
 caption(str(cash)+" ₽",29,101,132,36,21)
 if story.pickup>=0:
  var notify=story.can_help() or story.phase=="reply" or story.available("vera") or story.lunch() or story.dinners>0 or story.tagged(pending)
  phone_button("Истории •" if notify else "Истории",167,100,139,43,open_menu.bind("story"),Yellow if notify else "ffffff",18)
 phone_button("Карта",314,100,101,43,open_menu.bind("map"),"ffffff",18)
 slab(phone,0,222,430,371,"ffffff",26)
 slab(phone,187,230,56,5,"dadde1",3)
 var active=not orders.is_empty()
 var offer=not pending.is_empty()
 if resting:
  caption("На перерыве",21,242,380,42,27)
  rest_label=caption(rest_text(),21,288,390,34,20,"138157")
  caption("Голод замедляет отдых вдвое" if food<20 else ("Заказ сохранён" if active else "Новые заказы приостановлены"),21,324,399,37,19,"626972")
  phone_button("Вернуться на линию",18,372,394,55,toggle_rest,Yellow,21)
 elif active or offer:
  var batch=orders if active else pending
  var amount=0
  for job in batch:amount+=int(job[2])
  var from_id=source if active else selected
  var origin="Кофе 53" if from_id<0 else places[from_id][0]
  var special=story.tagged(batch)
  caption(("История" if special else ("В работе" if active else "Новый заказ"))+"   ·   "+str(story.packages() if special else batch.size())+" шт.",18,239,285,38,21)
  caption(str(amount)+" ₽",268,236,141,42,25).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
  caption("●",20,280,26,32,18,"db9e00")
  caption(origin,49,278,360,34,20)
  caption("●",20,313,26,32,18,"12a577")
  caption(str(batch[0][1])+("  +"+str(batch.size()-1) if batch.size()>1 else ""),49,311,360,34,19)
  var info="В сумке %d/%d"%[taken,capacity] if active else "%d м по маршруту"%roundi(road_length(offer_route)*3.05)
  if substitution_possible():
   phone_button("Подмена  ›",17,337,151,37,open_menu.bind("help"),Yellow,17)
   caption("%d м"%roundi(road_length(offer_route)*3.05) if not active else "До выдачи",178,340,99,31,15,"60646c")
  else:caption(info,21,342,262,29,16,"60646c")
  if special:phone_button("Подробнее",279,338,131,33,open_menu.bind("story"),"fff2aa",16)
  elif not active and capacity>1 and selected>=0:
   phone_button("По пути  ✓" if stacked else "По пути  +",279,338,131,33,bundle,"fff2aa" if stacked else "eef0f3",16)
  if active and taken>0:
   phone_button("Продолжить",18,377,394,51,close_menu,Yellow)
  else:
   phone_button("Отменить" if active else ("Позже" if special else "Пропустить"),18,377,155,51,cancel_order)
   phone_button("Продолжить" if active else "Принять",182,377,230,51,close_menu if active else accept,Yellow,21)
 else:
  caption("Ищем заказ рядом",21,245,399,42,27)
  caption("Предложение появится само",21,289,400,34,20,"656a73")
  caption("Можно гулять или взять перерыв",21,323,400,34,19,"656a73")
  phone_button("Вернуться в город",18,372,394,55,close_menu,Yellow,21)
 slab(phone,20,444,390,1,"e6e7ea",0)
 phone_speed=caption("",23,503,390,25,16,"72614b")
 gauges.append(meter(phone,23,441,383,true))
 update_gauges()
 phone_button("Перерыв" if not resting else "Отдыхаю",17,529,152,52,toggle_rest,"eef0f3" if not resting else "ddf5e7").disabled=resting
 phone_button("Перекус  ·  90 ₽" if cash>=90 else "Сухпаёк  ·  0 ₽",179,529,234,52,eat).disabled=food>=99.5

func draw_phone_map(c):
 var path=route if pending.is_empty() else offer_route
 var bounds=Rect2(pos,Vector2.ZERO)
 for id in path:bounds=bounds.expand(point(id))
 var scale_map=minf(7.5,minf(252./(bounds.size.x+1.),83./(bounds.size.y+1.)))
 var center=bounds.get_center()
 var base=Vector2(215,75)-center*scale_map
 c.draw_rect(Rect2(Vector2.ZERO,c.size),Color("dce9d3"))
 var area=Rect2(-base/scale_map,c.size/scale_map).grow(20.)
 var lo=Vector2i((area.position/64.).floor())
 var hi=Vector2i((area.end/64.).ceil())
 if scale_map<.45:
  c.draw_texture_rect(preload("res://terrain.png"),Rect2(base+Vector2(-2772,-3722)*scale_map,Vector2.ONE*6144*scale_map),false)
 else:
  map_houses(c,base,scale_map,Color("d1cec6"))
  for x in range(lo.x,hi.x+1):
   for y in range(lo.y,hi.y+1):
    var cell=tiles.get("%d,%d"%[x,y])
    if not cell:continue
    for eid in cell[0]:
     var edge=edges[int(eid)]
     c.draw_line(base+point(edge[0])*scale_map,base+point(edge[1])*scale_map,Color("fffffb"),4 if int(kinds[int(eid)])==0 else 8,true)
  if abs(center.y)<84 and abs(center.x)<80:
   c.draw_rect(Rect2(base+Vector2(-210,-72)*scale_map,Vector2(420,69)*scale_map),Color("a7dafa"))
 var pts=PackedVector2Array([base+pos*scale_map])
 for id in path:pts.append(base+point(id)*scale_map)
 if pts.size()>1:
  c.draw_polyline(pts,Color("38383a"),8,true)
  c.draw_polyline(pts,Color(Yellow),5,true)
  c.draw_circle(pts[-1],11,Color(Dark))
  c.draw_circle(pts[-1],6,Color(Yellow))
 c.draw_circle(pts[0],11,Color.WHITE)
 c.draw_circle(pts[0],7,Color("347bff"))

func resize_controls():
 var gap=get_viewport().get_visible_rect().size-Vector2(1280,720)
 panel.offset=gap*.5
 for c in layout:
  var origin=layout[c]
  var dx=gap.x if origin.x>800 else (gap.x*.5 if origin.x>=310 else 0.)
  c.position=origin+Vector2(dx,gap.y if origin.y>480 else 0.)
 release_controls()

func draw_stick():
 var p=stick_base
 stick.draw_circle(p,104,Color("0715228f"),true,-1,true)
 stick.draw_arc(p,102,0,TAU,80,Color("fffffea8"),2,true)
 for i in 4:
  var a=Vector2.from_angle(PI*.5*i)
  var b=a.orthogonal()
  stick.draw_polyline(PackedVector2Array([p+a*78+b*10,p+a*87,p+a*78-b*10]),Color("f9fcffcc"),3,true)
 var knob=p+stick_axis*67.
 stick.draw_circle(knob+Vector2(0,4),40,Color("02091966"),true,-1,true)
 stick.draw_circle(knob,40,Color("ffbb54ee" if stick_id!=-1 else "eff5fee0"),true,-1,true)
 stick.draw_arc(knob,33,0,TAU,64,Color("ffffffb0"),2,true)

func reset_stick():
 stick_id=-1
 stick_axis=Vector2.ZERO
 stick_base=Vector2(156,get_viewport().get_visible_rect().size.y-154)
 stick.queue_redraw()

func release_controls():
 fingers.clear()
 mouse_look=false
 if is_instance_valid(stick):reset_stick()

func stick_zone(p):
 return p.x<362 and p.y>get_viewport().get_visible_rect().size.y-337

func look_zone(p):
 for c in layout:
  if c is Button and c.visible and c.get_rect().has_point(p):return false
 return p.y>100

func begin_stick(id,p):
 stick_id=id
 if p.distance_to(stick_base)>110:
  stick_base=p.clamp(Vector2(102,290),Vector2(285,get_viewport().get_visible_rect().size.y-102))
 update_stick(p)

func update_stick(p):
 var d=p-stick_base
 stick_axis=d.normalized()*clampf((d.length()-11.)/54.,0.,1.)
 stick.queue_redraw()

func look_drag(delta):
 if eyes:
  yaw-=delta.x*.005
  pitch=clampf(pitch-delta.y*.004,-1.23,1.23)
  free_look=2.8
 else:
  yaw+=delta.x*.005
  tilt=clampf(tilt+delta.y*.003,-.7,1.1)

func touch_event(e):
 var id=e.index
 var p=e.position
 if e is InputEventScreenTouch:
  if not e.pressed or e.canceled:
   if id==stick_id:
    reset_stick()
    return true
   return fingers.erase(id)
  if stick_id==-1 and stick_zone(p):
   begin_stick(id,p)
   return true
  if look_zone(p):
   fingers[id]=p
   return true
 elif id==stick_id:
  update_stick(p)
  return true
 elif fingers.has(id):
  var old=fingers[id]
  fingers[id]=p
  if fingers.size()==1:look_drag(p-old)
  elif fingers.size()==2:
   var other=fingers[fingers.keys()[1] if fingers.keys()[0]==id else fingers.keys()[0]]
   if p.distance_to(other)>32 and old.distance_to(other)>32:
    scale_view(clampf(old.distance_to(other)/p.distance_to(other),.8,1.25))
  return true
 return false

func story_text(value,x,y,w,h,sz=18,col=Dark):
 var label=caption(value,x,y,w,h,sz,col)
 label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 return label

func story_start():
 if story.muted or resting or not orders.is_empty() or story.phase not in ["new","later"]:return
 if not story.tagged(pending) and not story.prepare(self):return
 accept()

func story_answer(branch):
 if not story.answer(branch):return
 save_shift()
 open_menu("story")

func story_meal():
 if not resting or food>=100:return
 if story.available("vera"):story.used=true
 elif story.lunch():story.meal_used=true
 elif story.dinners>0:story.dinners-=1
 else:return
 food=minf(food+45.,100.)
 save_shift()
 open_menu("story")

func story_mute():
 story.muted=not story.muted
 if story.muted and story.tagged(pending):delay_order()
 save_shift()
 open_menu("story")

func story_page():
 var e=story.episode
 if e.is_empty():return
 slab(phone,15,93,401,67,"142a40",18)
 var heading="0%d    /    ВЕЛИКИЙ НОВГОРОД"%(story.chapter+1) if story.chapter<3 else "0%d    /    ВСТРЕЧА %d ИЗ 2"%[story.chapter+1,2-story.chapter%2]
 if e.id in ["rally","home"]:heading="ФИНАЛ    /    %d ИЗ 2"%(story.chapter-8)
 caption(heading,30,97,360,22,13,"83e3d1")
 caption(e.title,30,116,380,39,20 if e.title.length()>16 else 24,"ffffff")
 if resting and (story.available("vera") or story.lunch() or story.dinners>0):
  phone_button("Поесть +45%" if food<100 else "Вы сыты",268,95,142,29,story_meal,Yellow,16).disabled=food>=100
 elif story.chapter>=3 and story.help_ready and story.promised():
  phone_button("Подмена",284,94,127,31,open_menu.bind("help"),"e1edfc",15)
 if story.chapter>=3 and story.phase in ["reply","complete"]:
  if e.id=="rally":rally_page(e)
  elif e.id=="home":ending_page(e)
  else:season_page(e)
 elif story.chapter>0 and story.phase in ["reply","complete"]:
  story_followup(e)
 elif story.phase=="reply":
  caption("Вручено  •  Оплата получена",21,164,390,32,17,"137359")
  slab(phone,15,201,400,137,"ffffff",17)
  caption(e.client,29,206,370,26,17,"147866")
  caption(e.vera,29,231,370,25,17)
  caption("Вы   ·   "+e.courier,29,257,370,25,17,"466191")
  story_text(e.reply,29,279,370,53,17)
  slab(phone,15,345,400,89,"e1edfc",17)
  caption("Рома  ·  курьер",29,348,355,26,17,"345a93")
  story_text(e.roma,29,372,365,57,17)
  phone_button(e.choices.roma.answer,16,443,398,49,story_answer.bind("roma"),Yellow)
  phone_button(e.choices.vera.answer,16,498,398,49,story_answer.bind("vera"),"dfeae9")
  phone_button("Ответить позже",16,551,398,41,close_menu,"f6f7f9",16)
 elif story.phase=="complete":
  var result=e.choices[story.choice]
  caption("Дальше — одна обычная доставка",21,172,392,35,18,"147866")
  slab(phone,15,217,400,61,"fff0b0",16)
  caption("Вы  ·  "+result.answer,29,220,376,54,18)
  slab(phone,15,289,400,166,"ffffff",17)
  caption(result.sender,30,299,365,32,20,"147866")
  story_text(result.message,30,330,369,116,18)
  story_text(result.used if story.used else result.benefit,23,459,385,65,18,"16735c")
  phone_button("К заказам",18,528,394,53,open_menu.bind("orders"),Yellow)
 else:
  var active=story.tagged(orders)
  var shop_id=[story.pickup,story.theatre,-1][story.chapter] if story.chapter<3 else story.sources[int(e.pickup)]
  var origin=lanes.entrance(lanes.shop[shop_id])
  var path=lanes.path(origin,lanes.entrance(lanes.closest[int(e.destination)]),ride==6)
  var tariff=roundi(road_length(ids_between(e.pickup,e.destination))*3.05)
  var meters=roundi(road_length(path)*3.05)
  var approach=roundi(road_length(lanes.path(lane_node,origin,ride==6,parked))*3.05)
  caption(e.route,21,169,390,35,21)
  caption("%d м  ·  %s  ·  %d ₽"%[meters,"2 пакета" if story.packages()==2 else "1 пакет",story.price(tariff)],21,204,390,30,18,"147866")
  slab(phone,15,245,400,154,"ffffff",17)
  caption(e.client,30,253,365,32,20,"147866")
  story_text(e.note if active and carrying else e.brief,30,284,365,106,19)
  var hint="До выдачи от вас — %d м"%approach
  if done==0:hint="Сначала заверши первую доставку"
  elif resting:hint="Вернись на линию после перерыва"
  elif active:hint="Вручение • "+e.client if carrying else "Забери заказ на выдаче"
  elif not orders.is_empty():hint="Сначала заверши текущие заказы"
  elif story.muted:hint="Сюжетные предложения выключены"
  elif not pending.is_empty() and not story.tagged(pending):hint+=". Предложение в заказах сменится."
  if story.chapter==8 and story.price(tariff)>clampi(440+tariff*2,500,2700) and not active and not resting and orders.is_empty() and not story.muted:
   hint="До выдачи %d м. В цену включены доплаты — %d ₽."%[approach,story.price(tariff)-clampi(440+tariff*2,500,2700)]
  if story.chapter==2 and capacity==1:hint+=". Твой обед ждёт в кафе."
  story_text(hint,21,402,390,60,17,"57657a")
  if story.chapter==2 and capacity>1 and not active:
   phone_button("Везу оба ✓" if story.together else "Взять оба",258,202,152,36,toggle_lunch,"ffe889",16)
  if active:
   phone_button("Вернуться в город",17,468,396,54,close_menu,Yellow)
   phone_button("Открыть карту",17,528,396,52,open_menu.bind("map"))
  else:
   var locked=done==0 or resting or not orders.is_empty() or story.muted
   phone_button("К заказам" if locked else "Принять заказ",17,468,396,54,open_menu.bind("orders") if locked else story_start,Yellow)
   phone_button("Включить истории" if story.muted else "Отключить истории",17,528,396,52,story_mute,"e9edf2",17)

func toggle_lunch():
 if story.chapter!=2 or capacity<2 or not orders.is_empty():return
 story.together=not story.together
 save_shift()
 open_menu("story")

func story_followup(e):
 var bridge=story.chapter==2
 var answered=story.phase=="complete"
 caption("Вручено  •  Оплата получена",21,164,390,32,17,"137359")
 slab(phone,15,201,400,137,"ffffff",17)
 caption("Бирка № 53" if bridge else e.client,29,206,370,26,17,"147866")
 story_text(e[story.choice] if bridge else e.line,29,231,366,102,18)
 slab(phone,15,345,400,91,"e1edfc",17)
 if not bridge:
  story_text("Вы: "+e.response,29,345,365,31,16,"345a93")
  story_text(e.end,29,374,367,60,16)
  if answered:
   story_text("До встречи у моста выполни одну обычную доставку.",21,444,390,64)
   phone_button("К заказам",16,519,398,55,open_menu.bind("orders"),Yellow)
  else:phone_button("До встречи!",16,461,398,56,story_answer.bind("next"),Yellow)
 elif not answered:
  story_text("Обед с тобой. Кому его отдать?" if story.together else "Обед ждёт в кафе. Кому его оставить?",29,350,365,79)
  phone_button(e.keep+"  ·  +45% на перерыве",16,443,398,49,story_answer.bind("keep"),Yellow,18)
  phone_button(e.share,16,498,398,49,story_answer.bind("share"),"dfeae9")
  phone_button("Ответить позже",16,551,398,41,close_menu,"f6f7f9",16)
 else:
  story_text(e[story.final_choice+"_"+story.choice],29,346,367,88,17)
  if story.promised():
   var status="Выполни обычный заказ до конца, чтобы связаться с курьером."
   if story.help_ready:status=story.helper().name+" на связи. Можно передать один попутный заказ."
   if not story.receipt.is_empty():status=story.helper().name+" взял попутный заказ. Обещание выполнено."
   story_text(status,20,442,390,69,18,"147866")
   phone_button("Открыть переписку" if story.help_ready else "К заказам",16,520,398,55,open_menu.bind("help" if story.help_ready else "orders"),Yellow)
   return
  var result=""
  if story.final_choice=="keep":result="Обед съеден" if story.meal_used else "На перерыве открой «Истории» и съешь суп."
  story_text(result,20,442,390,69,18,"147866")
  phone_button("Завершить главу",16,520,398,55,open_menu.bind("orders"),Yellow)

# Only the first intermediate stop can change hands, before any pickup.
func substitution_possible():
 if not story.can_help() or resting or carrying or taken!=0 or transfer>=0:return false
 var batch=pending if orders.is_empty() else orders
 return batch.size()>1 and batch[0].size()==3 and str(batch[0][1]).begins_with("Попутный клиент ")

func help_quote():
 if not substitution_possible():return {}
 var batch=pending if orders.is_empty() else orders
 var total=0
 for job in batch:total+=int(job[2])
 var fee=int(batch[0][2])
 var origin=selected if orders.is_empty() else source
 return {"client":batch[0][1],"site":int(batch[0][0]),"origin":origin,"total":total,"fee":fee,"left":total-fee,"count":batch.size()-1}

func confirm_help(quote):
 if not panel.visible or current_tab!="help" or quote.is_empty() or quote!=help_quote():return
 story.receipt=quote.duplicate()
 if orders.is_empty():
  pending.pop_front()
  prepare_offer()
  accept()
 else:
  orders.pop_front()
  rebuild()
  save_shift()
 open_menu("help")

func help_page():
 if not story.promised() or not story.help_ready:return
 var contact=story.helper()
 var past=not story.receipt.is_empty()
 var q=story.receipt if past else help_quote()
 slab(phone,15,96,400,138,"ffffff",17)
 caption(contact.name+"  ·  курьер",30,103,360,29,19,"147866")
 story_text(contact.thanks if past else contact.offer,30,133,367,96,17)
 if q.is_empty():
  caption("Одна подмена в запасе",22,260,390,40,23)
  story_text("Выбери серию с попутным клиентом и нажми «Подмена» до выдачи первого пакета. Для серии нужна сумка на два заказа.",22,308,380,132,18)
  phone_button("Прокачать сумку" if capacity<2 else "К заказам",17,503,396,58,open_menu.bind("shop" if capacity<2 else "orders"),Yellow)
  return
 caption("Заказ передан" if past else "Передать один заказ?",21,245,388,37,23)
 caption(str(q.client)+"  ·  "+contact.name,21,285,386,31,18,"42657b")
 slab(phone,15,325,400,119,"e1edfc",16)
 var rows=[["Вся серия",q.total],[contact.name+" получит",q.fee],["Тебе за доставку",q.left]]
 for i in rows.size():
  var color="147866" if i==2 else Dark
  caption(rows[i][0],29,329+i*37,248,35,18,color)
  caption("%d ₽"%int(rows[i][1]),273,329+i*37,124,35,19,color).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 if past:
  story_text("Подмена использована. Оплата за твои заказы начисляется при вручении.",21,449,390,65,17)
  phone_button("К заказам",17,524,396,53,open_menu.bind("orders"),Yellow)
 else:
  story_text("У тебя останется %s. Подмену можно взять только один раз."%("1 пакет" if int(q.count)==1 else "%d пакета"%int(q.count)),21,448,388,56,17)
  phone_button("Передать и принять остальные" if orders.is_empty() else "Передать заказ",17,507,396,44,confirm_help.bind(q),Yellow,18)
  phone_button("Назад",17,553,396,39,open_menu.bind("orders"),"eef0f3",17)

func season_page(e):
 var answered=story.phase=="complete"
 caption("Вручено  •  Оплата получена",21,166,390,32,17,"137359")
 slab(phone,15,204,400,156,"ffffff",17)
 caption(e.client,29,210,368,28,18,"147866")
 story_text(e.line,29,238,368,114,18)
 if answered:
  var option=e.options[story.decisions[e.id]]
  slab(phone,15,368,400,106,"e1edfc",17)
  story_text(story.night_message() if story.chapter==8 else option[1],29,371,366,99,17,"28476e")
  var status="Дальше — одна обычная серия заказов."
  if story.chapter==8:
   status="До финала — одна обычная серия."
   if story.dinners>0:status+=" Ужинов в запасе — %d."%story.dinners
  story_text(status,21,476,390,54,17,"147866")
  phone_button("К заказам",17,534,396,50,open_menu.bind("orders"),Yellow)
 else:
  var y=373
  for key in e.options:
   phone_button(e.options[key][0],17,y,396,55,story_answer.bind(key),Yellow if y==373 else "dee9f7",18)
   y+=62
  phone_button("Ответить позже",17,520,396,51,close_menu,"eef0f3",17)

func rally_page(e):
 slab(phone,15,170,400,114,"ffffff",17)
 caption(e.client,29,174,368,27,17,"147866")
 story_text(e.line,29,201,368,79,17)
 var team=story.partner()
 var office=story.founder()
 var support="За районы отвечает "+team+"." if team!="" else "На подмену никто не вышел."
 support+=" "+office+" поможет со службой." if office!="" else "Для службы нет напарника."
 story_text(support,23,286,385,68,16,"355979")
 var y=357
 for key in e.options:
  var enabled=story.can_choose(key)
  var title=e.options[key][0] if enabled else e.options[key][1]+"  ·  недоступно"
  phone_button(title,17,y,396,49,story_answer.bind(key),Yellow if enabled else "e5e9ef",18).disabled=not enabled
  y+=55
 phone_button("Решить позже",17,529,396,50,close_menu,"eef0f3",17)

func ending_page(e):
 if story.phase=="reply":
  caption("Последний ужин доставлен",22,173,390,36,21,"147866")
  slab(phone,15,216,400,150,"ffffff",17)
  caption(e.client,29,222,368,28,18,"147866")
  story_text(e.line,29,252,366,108,18)
  story_text(e.epilogue,24,370,381,128,18,"28476e")
  phone_button(e.options.credits[0],17,515,396,58,story_answer.bind("credits"),Yellow)
 else:
  slab(phone,15,176,400,204,"142a40",18)
  caption("ЧЕРЕЗ ВОЛХОВ",31,185,370,42,27,"ffcf65")
  caption("Конец первого сезона",31,228,370,30,18,"83e3d1")
  story_text(e.epilogue,31,262,365,110,17,"ffffff")
  caption("В главной роли  ·  ты",22,388,389,34,20)
  story_text("На связи — Вера Павловна, Рома, Нина, Миша, Ася, Лена и Павел.\nКарта © OpenStreetMap contributors",22,423,389,87,16,"42657b")
  phone_button("Продолжить свободную смену",17,523,396,56,close_menu,Yellow,18)

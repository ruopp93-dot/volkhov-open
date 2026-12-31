extends SceneTree
# Run from godot/ with --headless -s ../tools/addresses31.gd -- --test
var g
var jobs=[]
var transfers=0
var max_transfer=0.
var driven=0
var failures=0

func _initialize():
 if not OS.get_cmdline_user_args().has("--test"):
  quit(2)
  return
 run.call_deferred()

func collect():
 var s=g.story
 var raw=JSON.parse_string(FileAccess.get_file_as_string("res://story/episodes.json"))
 jobs=[[s.pickup,int(raw.destination)],[s.theatre,int(raw.next[0].destination)],[-1,int(raw.next[1].destination)]]
 for row in raw.season:
  for variant in [row]+row.get("variants",{}).values():
   if variant!=row and not variant.has("pickup") and not variant.has("destination"):continue
   var pickup=int(variant.get("pickup",row.pickup))
   jobs.append([s.sources[pickup],int(variant.get("destination",row.destination))])
 if jobs.size()!=14:return false
 var rng=RandomNumberGenerator.new()
 rng.seed=310050
 var used={}
 for attempt in 1000:
  var target=int(g.places[rng.randi_range(165,g.places.size()-1)][2])
  var door=g.lanes.closest[target]
  if used.has(door):continue
  used[door]=true
  jobs.append([rng.randi_range(0,164),target])
  if used.size()==50:break
 return used.size()==50

func audit_places():
 var distant=0
 var far=0
 var shared=0
 var counts={}
 var signs={}
 var shop_far=0
 var worst=0.
 for i in g.places.size():
  var row=g.places[i]
  var node=int(row[2])
  var xy=Vector2(row[3],row[4])
  var d=xy.distance_to(g.point(node))
  counts[node]=counts.get(node,0)+1
  if d>10:distant+=1
  if d>30:far+=1
  if not g.lanes.shop.has(i):continue
  var door=g.lanes.shop[i]
  signs[door]=true
  var offset=xy.distance_to(g.lanes.wall(door))
  if offset>10:shop_far+=1
  worst=maxf(worst,offset)
  if row[0]=="Лаки стар":print("Лаки стар → door ",offset," vs node ",d)
 for n in counts.values():
  if n>1:shared+=n
 print("POI ",g.places.size()," node >10=",distant," >30=",far," shared=",shared," signed doors=",signs.size()," door >10=",shop_far," worst=",worst)
 # The extra tutorial cafe is not an atlas POI.
 if signs.size()!=g.lanes.shop.size()-1:failures+=1

func follow(job,mode):
 var lanes=g.lanes
 g.source=job[0]
 g.orders=[[job[1],"QA",500]]
 g.carrying=true
 g.ride=mode
 g.parked=-1
 g.lane_node=lanes.entrance(lanes.shop[g.source])
 g.at_node=lanes.address(g.lane_node)
 g.pos=g.point(g.lane_node)
 g.next_node=-1
 g.rebuild()
 var prev=g.lane_node
 if g.destination!=lanes.DOOR+lanes.closest[job[1]]:return "wrong entrance"
 for id in g.route:
  if lanes.driving(id) and mode!=6:return "wrong network"
  if lanes.driving(id)!=lanes.driving(prev):
   if lanes.on_foot(id)!=lanes.on_foot(prev):return "invalid parking"
   transfers+=1
   max_transfer=maxf(max_transfer,g.point(id).distance_to(g.point(prev)))
  elif not lanes.net.are_points_connected(prev,id):return "missing edge"
  elif lanes.driving(id):driven+=1
  prev=id
 if prev!=g.destination:return "no path"
 g.walking=true
 for frame in 50000:
  g.drive(.15,Vector2.ZERO)
  if not g.pos.is_finite():return "invalid position"
  var elevation=g.sample_ground_height(g.pos.x,g.pos.y)
  if not is_finite(elevation) or elevation< -1. or elevation>18.:return "invalid elevation"
  if not g.walking:break
 if g.walking or not g.near() or g.pos.distance_to(g.meet)>.8:return "failed handoff"
 return ""

func run():
 g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g._process(.01)
 g.owned=6
 audit_places()
 if not g.story.season_ready or not collect():
  printerr("Missing job data ",jobs.size())
  quit(1)
  return
 for mode in g.Ride.size():
  for job in jobs:
   var err=follow(job,mode)
   if err!="":
    if failures<5:printerr("FAIL ",job," mode=",mode," ",err)
    failures+=1
 if driven==0:failures+=1
 print("ADDRESSES ", "PASS" if failures==0 else "FAIL", " 14 story + 50 distinct doors x ",g.Ride.size()," modes, failures=",failures," driven edges=",driven," parking transitions=",transfers," longest=",max_transfer)
 g.queue_free()
 await process_frame
 quit(0 if failures==0 else 1)

extends SceneTree

func _initialize():
 run.call_deferred()

func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 for id in g.graph.get_point_ids():
  assert(g.graph.get_point_connections(id).size()>=2)
 for place in g.places:assert(g.graph.has_point(int(place[2])))
 var houses=0
 for cell in g.viewcells.values():
  for h in cell[1]:
   assert(h[4].size()>=3 and h[4].size()%3==0)
   houses+=1
 var speeds=[]
 for state in [[100.,100.],[100.,13.],[35.,100.],[35.,13.],[0.,0.]]:
  g.stamina=state[0]
  g.food=state[1]
  g.pos=g.point(38799)
  g.at_node=38799
  g.next_node=-1
  g.route=g.ids_between(38799,38798)
  g.route.pop_front()
  g.walking=true
  var start=g.pos
  g.drive(.1,Vector2.ZERO)
  var pace=g.pos.distance_to(start)/.26
  assert(abs(pace-g.pace_factor())<.001)
  speeds.append(pace)
 assert(speeds[0]>speeds[1] and speeds[0]>speeds[2] and speeds[2]>speeds[3] and speeds[4]>.3)
 print("PACE PASS ",speeds," buildings ",houses," junctions ",g.graph.get_point_count())
 g.queue_free()
 await process_frame
 quit()

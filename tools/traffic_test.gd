extends SceneTree
func _initialize():run.call_deferred()
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 g.mobile=true
 root.add_child(g)
 g.set_process(false)
 g.toggle_view()
 for id in [36247,38487,37054]:
  g.pos=g.point(id)
  g.at_node=id
  for i in 150:
   if i<100:g.yaw=i*.14
   g._process(.033)
   assert(g.traffic.fleets[0].size()<=12 and g.traffic.fleets[1].size()<=6)
   assert(g.cached_cells.size()<=96 and g.imported.sleeping.size()<=32)
   if i%10==0:await process_frame
  assert(not g.pending_cells and not g.imported.pending_cells)
  for car in 2:
   var agents=g.traffic.fleets[car]
   if car and id==37054:continue
   assert(not agents.is_empty())
   var moved=false
   for a in agents:
    assert(a.b in g.traffic.links[car][a.a] if car else g.lanes.net.are_points_connected(a.a,a.b))
    var start=a.pos
    g._process(.05)
    if start.distance_to(a.pos)>.01:
     moved=true
     break
   assert(moved)
 print("TRAFFIC PASS")
 quit()

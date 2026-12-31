extends SceneTree
func _initialize():run.call_deferred()
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.ride=2
 g.at_node=36156
 g.pos=g.point(36156)
 g.zoom=2.7
 g.yaw=.75
 g.waypoint=36247
 g.rebuild()
 g.walking=true
 g._process(.05)
 var expected=g.camera.position-g.last_focus
 var initial=g.pos
 for i in 300:
  g._process(.05)
  assert((g.camera.position-g.last_focus).distance_to(expected)<.002)
  if i%30==0:await process_frame
 assert(g.pos.distance_to(initial)>5.)
 g.toggle_view()
 g._process(.05)
 assert(g.cockpit.visible and not g.bike.visible and not g.walker.visible)
 g.toggle_view()
 g._process(.05)
 assert(not g.cockpit.visible and g.bike.visible and g.walker.visible)
 print("RIDE PASS ",expected," delta ",g.pos.distance_to(initial))
 quit()

extends SceneTree
func _initialize():run.call_deferred()

func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 for i in 52:g._process(.1)
 g.accept()
 assert(g.orders.size()==1)
 var initial=g.cash
 for delivering in [false,true]:
  g.at_node=g.endpoint()
  g.rebuild()
  g.lane_node=g.destination
  g.pos=g.point(g.destination)
  g.rebuild()
  g.interact()
  for i in 7:g._process(.1)
  assert(g.parcel.visible and g.transfer>0. and g.cash==initial)
  assert(g.carrying==delivering)
  for limbs in [g.player_limbs,g.guest_limbs]:
   for arm in limbs:
    var palm=arm[2].to_global(Vector3.DOWN*.284)
    var local=g.parcel.to_local(palm)
    assert(absf(absf(local.x)-.117)<.006 and absf(local.y)<.006 and absf(absf(local.z)-.187)<.006)
  g.toggle_view()
  g._process(.0)
  assert(g.walker.visible and g.torso.visible!=g.eyes)
  if g.eyes:
   assert(g.camera.is_position_in_frustum(g.parcel.position))
  g.interact()
  assert(g.transfer>.6)
  for i in 8:g._process(.1)
  assert(not g.parcel.visible and g.transfer<0.)
  if not delivering:assert(g.carrying and g.cash==initial)
 assert(g.cash>initial and g.done==1 and g.orders.is_empty())
 print("HANDOVER PASS")
 g.queue_free()
 await process_frame
 quit()

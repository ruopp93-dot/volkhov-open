extends SceneTree
var g
func _initialize():run.call_deferred()
func shot(tag):
 if DisplayServer.get_name()=="headless":return
 for i in 45:
  g._process(.05)
  if i%10==0:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_jpg("user://v30-"+tag+".jpg",.93)
func follow():
 g.walking=true
 var count=0
 var drives=0
 while g.walking and count<30000:
  if g.travel_mode()==6:drives+=1
  else:assert(not g.lanes.driving(g.lane_node))
  g.drive(.1,Vector2.ZERO)
  count+=1
 assert(g.near() and count<30000)
 return drives
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 g=load('res://quay.tscn').instantiate()
 root.add_child(g)
 g.set_process(false)
 g._process(.01)
 print("Loaded ",g.lanes.net.get_point_count()," nodes ",g.lanes.shop.size()," shops")
 for i in 165:
  var id=g.lanes.entrance(g.lanes.shop[i])
  assert(g.lanes.net.get_point_connections(id).size()>0)
 g.incoming()
 g.accept()
 print("tutorial ",g.pos," ",g.meet," ",g.road_length(g.route)," ",g.route.size())
 follow()
 g.interact()
 for i in 16:g._process(.1)
 assert(g.carrying)
 print("drop ",g.meet," ",g.road_length(g.route))
 follow()
 g.interact()
 for i in 16:g._process(.1)
 assert(g.done==1)
 g.done=118
 g.owned=6
 g.ride=4
 g.capacity=1
 g.choose(14)
 g.accept()
 var door=g.destination
 var foot=g.lanes.on_foot(door)
 g.lane_node=foot
 g.pos=g.point(foot)
 g.rebuild()
 follow()
 assert(g.pos.distance_to(g.meet)<.8)
 g.yaw=-g.pos.direction_to(g.meet).angle()-PI*.5
 g.zoom=1.5
 g.tilt=.18
 await shot("shop")
 g.lane_node=foot
 g.pos=g.point(foot)
 g.rebuild()
 g.heading=g.pos.direction_to(g.meet)
 g.toggle_view()
 g.free_look=100.
 g._process(.01)
 var fixed=g.cockpit.global_transform
 g.look_drag(Vector2(30,-100))
 g._process(.01)
 assert(g.cockpit.global_transform.is_equal_approx(fixed))
 assert(g.camera.global_basis.z.y<-.1)
 g.toggle_view()
 g.buy(6)
 g.close_menu()
 assert(g.travel_mode()==6)
 g.rebuild()
 print("car legs ",g.route.size())
 follow()
 g.interact()
 for i in 16:g._process(.1)
 assert(g.carrying)
 g.orders[0][0]=25506
 g.rebuild()
 var steps=follow()
 print("driving steps ",steps)
 assert(steps>0 and g.travel_mode()==0)
 g.interact()
 for i in 16:g._process(.1)
 assert(g.done==119)
 print("LANES PASS")
 g.queue_free()
 await process_frame
 quit()

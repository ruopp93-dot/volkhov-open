extends SceneTree
var g
func _initialize():run.call_deferred()
func shot(tag):
 await process_frame
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("user://phone24-"+tag+".png")
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 g=load('res://quay.tscn').instantiate()
 g.mobile=true
 root.add_child(g)
 g.set_process(false)
 g._process(.05)
 g.toast_time=0.
 g.ride=4
 g.owned=4
 g.capacity=2
 g.cash=16503
 g.done=114
 g.at_node=14692
 g.pos=g.point(14692)
 g.yaw=-4.519
 g.heading=Vector2.UP.rotated(-g.yaw)
 g.toggle_view()
 for i in 58:g._process(.0)
 var man=g.traffic.meshes[0].mesh.get_aabb().size.y*g.PERSON_SCALE
 var car=g.traffic.meshes[1].mesh.get_aabb().size
 print("Height ",man," sedan ",car)
 assert(man<1.10 and man>.94 and car.y<man and man<car.y*1.25)
 var eye=g.camera.position.y-g.sample_ground_height(g.pos.x,g.pos.y)
 assert(eye<1. and eye>.85)
 await shot("eyes")
 g.toggle_view()
 g.yaw=-4.519
 for i in 58:g._process(.0)
 await shot("bike")
 g.open_menu("orders")
 for tab in ["orders","map","shop","graphics"]:
  var title={"orders":"Заказы","map":"Карта","shop":"Прокачка","graphics":"Настройки"}[tab]
  for child in g.phone.get_children():
   if child is Button and child.text.begins_with(title):
    child.pressed.emit()
    break
  assert(g.current_tab==tab and g.menu_body.get_child_count()==1)
  g._process(.05)
  if tab=="map":
   g.find_place("Кремль",false)
   var before=g.pin
   g.incoming()
   assert(g.pin==before and before>=0 and g.current_tab=="map")
  await shot(tab)
  for c in g.phone.get_children():
   if c is Button:
    assert(g.phone.get_global_rect().encloses(c.get_global_rect()))
 g.open_menu("orders")
 await shot("offer")
 g.close_menu()
 print("PHONE PASS")
 g.queue_free()
 await process_frame
 quit()

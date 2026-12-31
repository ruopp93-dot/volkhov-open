extends SceneTree
func _initialize():run.call_deferred()
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 g.mobile=true
 root.add_child(g)
 g.set_process(false)
 g.graphics.quality=3
 g.graphics.apply(g)
 g.toggle_view()
 for i in 66:g._process(1./12.)
 assert(g.graphics.active==0 and g.graphics.quality==3 and not g.moon.shadow_enabled)
 g.accept()
 g.done=112
 g.cash=13407
 g.capacity=4
 g.taken=4
 g.carrying=true
 g.ride=4
 g.at_node=g.endpoint()
 g.rebuild()
 g.lane_node=g.destination
 g.pos=g.point(g.destination)
 g.walking=false
 g.rebuild()
 g.yaw=-g.pos.direction_to(g.meet).angle()+PI*.5
 for i in 80:g._process(1./12.)
 assert(g.camera.is_position_in_frustum(g.guest.position+Vector3.UP*1.35*g.PERSON_SCALE))
 assert(g.graphics.factor<.56)
 print("HUD ",g.money.get_theme_font("font").get_string_size(g.money.text,HORIZONTAL_ALIGNMENT_LEFT,-1,g.money.get_theme_font_size("font_size")).x," of ",g.money.size.x)
 if DisplayServer.get_name()!="headless":
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("user://arrival23.png")
 g.look_drag(Vector2(90,0))
 var yaw=g.yaw
 for i in 50:g._process(1./12.)
 assert(is_equal_approx(g.yaw,yaw))
 print("ARRIVAL PASS")
 g.queue_free()
 await process_frame
 quit()

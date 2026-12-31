extends SceneTree
func _initialize():run.call_deferred()
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 var cfg=g.graphics
 g._process(.05)
 g.open_menu("orders")
 for item in g.phone.get_children():
  if item is Button and item.text=="Настройки":
   item.pressed.emit()
   break
 assert(g.panel.visible and not g.phone_open)
 for i in [3,0,1,2]:
  g.video_change("quality",i)
  assert(is_equal_approx(root.scaling_3d_scale,cfg.MAX_SCALE[i]))
  assert(g.moon.shadow_enabled==(i>0))
  assert(g.grade_rect.visible==(i>0))
  assert(g.city_mat.get_shader_parameter("detail_range")==cfg.DETAIL[i])
  for n in 800:cfg.update(g,.05)
  assert(cfg.active==0 and is_equal_approx(cfg.factor,cfg.MIN_SCALE[0]))
  assert(not g.moon.shadow_enabled and not g.grade_rect.visible)
  for n in 5400:cfg.update(g,1./60.)
  assert(cfg.active==i and cfg.quality==i)
  assert(is_equal_approx(cfg.factor,cfg.MAX_SCALE[i]))
 g.video_change("adaptive",0)
 g.video_change("stats",0)
 g.close_menu()
 for i in 200:g._process(.08)
 assert(g.frame_label.visible and is_equal_approx(root.scaling_3d_scale,.9))
 var path="user://graphics14-test.cfg"
 assert(cfg.save_settings(path)==OK)
 var other=load("res://graphics.gd").new()
 other.read_settings(path)
 assert(other.stats and not other.adaptive and other.quality==2)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 print("GRAPHICS PASS")
 g.queue_free()
 await process_frame
 quit()

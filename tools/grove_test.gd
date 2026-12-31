extends SceneTree

func _initialize():run.call_deferred()

func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g._process(.05)
 var flora=g.grove
 assert(flora.bark.get_shader_parameter("wood").get_width()==512)
 assert(flora.bark.get_shader_parameter("grooves").get_width()==512)
 var sample=Node3D.new()
 root.add_child(sample)
 flora.hedge(Vector2.ZERO,Vector2.RIGHT)
 flora.plant(Vector2(5.,2.),1.)
 flora.leaves_at(Vector2.ZERO,.018,.5)
 flora.flush(sample,g.traffic)
 assert(sample.get_child_count()==5)
 assert(flora.bushes.is_empty() and flora.tufts.is_empty() and flora.fallen.is_empty())
 for q in [3,0,2,1]:
  g.graphics.quality=q
  g.graphics.apply(g)
  var d=g.graphics.DETAIL[q]
  assert(flora.understory.get_shader_parameter("detail_range")==d)
  assert(flora.bark.get_shader_parameter("detail_range")==d)
  assert(get_nodes_in_group("ground_foliage").size()>=2)
  for obj in get_nodes_in_group("ground_foliage"):
   assert(obj.visibility_range_end==d+12)
   assert(obj.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
 print("GROVE PASS")
 sample.queue_free()
 g.queue_free()
 await process_frame
 quit()

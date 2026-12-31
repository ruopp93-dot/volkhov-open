extends SceneTree
func _initialize():run.call_deferred()
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.toggle_view()
 g.pos=g.point(14755)
 g.at_node=14755
 for q in [3,0,1,2]:
  g.graphics.quality=q
  g.graphics.apply(g)
  for angle in [3.015,0.,3.015]:
   g.yaw=angle
   for i in 90:
    g._process(.01)
    if not (g.pending_cells or g.imported.pending_cells or g.facades.pending):break
   assert(not (g.pending_cells or g.imported.pending_cells or g.facades.pending))
   assert(g.cached_cells.size()<=[24,40,64,96][q])
  assert(not g.cached_cells.is_empty())
  var active=[g.sections.size(),g.imported.loaded.size(),g.facades.active.size()]
  g.notification(MainLoop.NOTIFICATION_OS_MEMORY_WARNING)
  await process_frame
  assert(g.cached_cells.is_empty() and g.facades.cache.is_empty() and g.imported.sleeping.is_empty())
  assert(active==[g.sections.size(),g.imported.loaded.size(),g.facades.active.size()])
 print("MEMORY PASS")
 g.queue_free()
 await process_frame
 quit()

extends SceneTree
func _initialize():run.call_deferred()
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 g.mobile=true
 root.add_child(g)
 g.set_process(false)
 g._process(.05)
 g.toggle_view()
 g.graphics.quality=2
 g.graphics.apply(g)
 for row in [[14692,-4.519,-.22],[14755,1.76,-.07],[14755,3.015,.15],[18107,-1.39,-.06],[14755,-1.4,-.08],[14692,1.,-.12]]:
  g.pos=g.point(row[0])
  g.at_node=row[0]
  g.yaw=row[1]
  g.pitch=row[2]
  for i in 80:g._process(0.)
  for i in 3:
   await process_frame
   await RenderingServer.frame_post_draw
  var n=0
  for cell in g.imported.loaded.values():
   for node in cell.get_children():
    if node is MultiMeshInstance3D and node.material_override==g.city_mat and node.visible:
     var mm=node.multimesh
     n+=mm.instance_count if mm.visible_instance_count<0 else mm.visible_instance_count
  print("VIEW ",row," details ",n," primitives ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)," calls ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
  root.get_texture().get_image().save_png("user://view"+str(row[0])+"_"+str(row[1])+".png")
 g.queue_free()
 await process_frame
 quit()

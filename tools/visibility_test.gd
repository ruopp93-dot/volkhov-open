extends SceneTree
func _initialize():run.call_deferred()
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.ride=1
 var count=0
 var camera_changes=0
 for id in [38799,38487,14117,21203,24493,37906,16008,41617,37792]:
  g.pos=g.point(id)
  g.at_node=id
  for angle in [0.,1.57,3.14,4.71]:
   g.yaw=angle
   g._process(.05)
   var total=0
   var planes=g.camera.get_frustum()
   for k in g.sections:
    var r=g.viewcells[k][3]+.65
    assert(g.in_view(planes,g.xyz(Vector2(k)*16+Vector2(8,8),10.),Vector3(r,10.65,r)))
    for node in g.sections[k].get_children():
     if node is MultiMeshInstance3D:total+=node.multimesh.instance_count
   assert(total>0)
   if id!=37792:print("SAMPLE ",id," ",angle," ",total)
   if g.camera.position.distance_to(g.last_focus+g.last_boom)>.01:camera_changes+=1
   for boxes in g.obstacles.values():
    for box in boxes:
     var ray=box[1].intersects_segment(box[0]*g.last_focus,box[0]*g.camera.position)
     assert(ray==null)
   count+=1
   await process_frame
 assert(camera_changes>0)
 print("VISIBILITY PASS ",count," corrections ",camera_changes)
 g.queue_free()
 await process_frame
 quit()

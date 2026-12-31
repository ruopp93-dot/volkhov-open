extends SceneTree
func _initialize():run.call_deferred()
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g._process(.05)
 g.toggle_view()
 var checks=0
 var skipped=0
 for mode in 2:
  if mode==1:
   g.toggle_view()
   g.zoom=3.
  for i in 12:
   g.pos=g.point(14755)
   g.at_node=14755
   g.yaw=i*TAU/12
   for step in 90:
    g._process(.0)
    if not g.imported.pending_cells and not g.pending_cells and not g.facades.pending:break
   var planes=g.camera.get_frustum()
   for sector in g.imported.loaded.values():
    if not sector.details:continue
    var expected=0
    for j in sector.centers.size():
     var retained=bool(sector.last_mask&(1<<j))
     if retained:
      expected+=(sector.offsets[j+1]-sector.offsets[j])>>4
      continue
     skipped+=1
     for k in range(sector.offsets[j],sector.offsets[j+1],16):
      var rows=sector.original
      var center=Vector3(rows[k+3],rows[k+7],rows[k+11])
      var half=Vector3.ZERO
      for axis in 3:
       var base=k+4*axis
       half[axis]=.5*(abs(rows[base])+abs(rows[base+1])+abs(rows[base+2]))
      assert(not g.in_view(planes,center,half))
      checks+=1
    assert(sector.details.visible==(expected>0))
    if expected:assert(sector.details.multimesh.visible_instance_count==expected)
 assert(checks>100 and skipped>10)
 print("CLUSTER PASS ",checks," excluded instances across ",skipped," groups")
 g.queue_free()
 await process_frame
 quit()

extends SceneTree
func _initialize():run.call_deferred()

func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g._process(.05)
 var f=g.facades
 var offset=0
 var labels=0
 for rec in f.records.values():
  assert(int(rec[0])==offset)
  offset+=int(rec[1])
  labels+=rec[9].size()
 assert(offset==f.source.size() and labels>0)
 for k in f.roof_cells:
  assert(g.imported.sector_index.has(k))
  for batch in f.roof_cells[k]:assert(batch.size()%12==0)
 g.toggle_view()
 g.pos=g.point(14755)
 g.at_node=14755
 g.yaw=3.015
 g.pitch=.15
 var counts=[]
 for q in 4:
  g.graphics.quality=q
  g.graphics.apply(g)
  for i in 35:g._process(.01)
  assert(f.quality==q and not f.pending and not f.active.is_empty())
  var count=0
  for group in f.active.values():
   for child in group.get_children():
    if child is MultiMeshInstance3D:count+=child.multimesh.instance_count
  counts.append(count)
 assert(counts[3]>counts[0])
 for i in 24:
  g.yaw+=.4
  g._process(.01)
  assert(f.cache.size()<=f.KEEP)
 print("FACADE PASS ",counts," labels ",labels)
 g.queue_free()
 await process_frame
 quit()

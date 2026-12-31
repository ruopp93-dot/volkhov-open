extends SceneTree
# Run with godot --headless -s ../tools/road_test.gd -- --test
func _initialize():run.call_deferred()
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 var count=0
 var pieces=0
 for cell in g.viewcells.values():
  for row in cell[0]:
   if int(row[2])!=2:continue
   var key=int(row[0])
   var e=g.edges[key]
   var length=g.point(e[0]).distance_to(g.point(e[1]))
   var runs=g.road_edges[str(key)][1]
   count+=1
   assert(runs.size()%3==0)
   for i in range(0,runs.size(),3):
    assert(abs(runs[i])==1 and runs[i+1]>=-.001 and runs[i+2]<=length+.002)
    assert(runs[i+2]-runs[i+1]>.54)
    pieces+=1
 assert(count==g.road_edges.size())
 # Diagonal slip road on Mira must interrupt one side of the kerb.
 var runs=g.road_edges["15916"][1]
 assert(runs[0]==-1 and runs[2]<3.)
 assert(g.road_edges["15592"][0]==0)
 # Crossings are now baked from transverse links instead of an edge-ID heuristic.
 var stripes=0
 for paths in g.lanes.paving.values():
  for j in range(0,paths.size(),3):
   if not g.lanes.stripes[paths[j]]:continue
   var a=g.lanes.WALK+paths[j+1]
   var b=g.lanes.WALK+paths[j+2]
   assert(g.lanes.net.are_points_connected(a,b))
   assert(not g.lanes.driving(a) and not g.lanes.driving(b))
   stripes+=1
 assert(stripes>0 and stripes==g.lanes.stripes.count(1))
 print("ROAD PASS ",count," roads, ",pieces," spans, ",stripes," crossing links")
 g.queue_free()
 await process_frame
 quit()

extends SceneTree
func _initialize():run.call_deferred()
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.ride=2
 g.toggle_view()
 var samples=[]
 for id in [36247,38487,37054]:
  g.pos=g.point(id)
  g.at_node=id
  for i in 480:
   g.yaw=-1.4+sin(i*PI/120.)*2.7
   var start=Time.get_ticks_usec()
   g._process(.033)
   samples.append(Time.get_ticks_usec()-start)
   await process_frame
 samples.sort()
 print("CPU us median ",samples[720]," p95 ",samples[1368]," p99 ",samples[1425]," max ",samples[-1]," spikes >4ms ",samples.filter(func(t):return t>4000).size())
 quit()

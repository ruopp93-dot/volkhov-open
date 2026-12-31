extends SceneTree
func _initialize():run.call_deferred()
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g._process(.05)
 assert(g.imported.loaded.size()>0 and g.imported.loaded.size()<100)
 assert(g.imported.sector_index.size()==11331)
 g.ride=2
 for title in ["Кремль","Софийский собор","Тысячелетие России"]:
  g.open_menu("map")
  g.find_place(title,false)
  assert(g.pin>=0 and not g.trial.is_empty())
  print(g.pin_name,"  ",g.pin,"  ",g.trial.size())
  if title=="Кремль":assert(37052 in g.trial)
  g.start_trip()
  for i in 2000:
   if g.waypoint<0:break
   g._process(.1)
   if i%50==0:await process_frame
  assert(g.waypoint<0 and g.pos.y< -105)
  g.toggle_view()
 print("V3 PASS ",g.imported.loaded.size())
 g.queue_free()
 await process_frame
 quit()

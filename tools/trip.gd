extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 for i in 51:g._process(.1)
 g.accept()
 g.toggle_view()
 assert(g.eyes and not g.walker.visible)
 var total=0.
 var tiles={}
 for title in ["Софийская сторона","Западный район","Колмово","Антоново","Торговая сторона","Большая Московская"]:
  g.toggle_view()
  g.open_menu("map")
  g.find_place(title,false)
  assert(g.pin>=0)
  var dest=g.pin
  print(title," ",g.pin_name," ",g.trial.size()," nodes")
  g.start_trip()
  for j in 45000:
   if g.waypoint<0:break
   var old=g.pos
   g._process(.12)
   var dist=g.pos.distance_to(old)
   assert(dist<.32)
   total+=dist
   tiles[g.center_tile]=true
   if j%120==0:await process_frame
  assert(g.pos.distance_to(g.point(dest))<.16)
  assert(g.endpoint()==38798)
 print("TRIP PASS ",total*3.05," m ",tiles.size()," tiles")
 g.queue_free()
 await process_frame
 quit()

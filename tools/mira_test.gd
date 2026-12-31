extends SceneTree
# Fixed 308 m regression route on Prospekt Mira. No production save is loaded.
func _initialize():run.call_deferred()
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 g.mobile=true
 root.add_child(g)
 g.set_process(false)
 g.toggle_view()
 g.ride=2
 for q in 4:
  g.graphics.quality=q
  g.graphics.apply(g)
  g.at_node=14755
  g.next_node=-1
  g.pos=g.point(g.at_node)
  g.pin=14148
  g.pin_name="проспект Мира"
  g.start_trip()
  var distance=g.road_length(g.route)*3.05
  var traveled=0.
  var peak=0
  for i in 3000:
   var before=g.pos
   g._process(.05)
   traveled+=before.distance_to(g.pos)*3.05
   peak=maxi(peak,g.sections.size())
   if i%20==0:await process_frame
   if g.waypoint<0:break
  print("Mira ",q," traveled ",traveled," peak active cells ",peak)
  assert(g.waypoint<0 and absf(traveled-308.)<2. and distance>260.)
 print("MIRA PASS")
 quit()

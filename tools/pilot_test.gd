extends SceneTree
var g
var path="user://story_test_26.json"
func _initialize():run.call_deferred()
func shot(tag):
 if DisplayServer.get_name()=="headless":return
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_jpg("user://soup-"+tag+".jpg",.94)
func exchange():
 g.at_node=g.endpoint()
 g.rebuild()
 g.lane_node=g.destination
 g.pos=g.point(g.destination)
 g.rebuild()
 g.interact()
 for i in 16:g._process(.1)
func reload_game():
 assert(g.write_shift(path))
 g.story.phase="new"
 g.story.choice=""
 g.story.used=false
 assert(g.read_shift(path))
 g.rebuild()
func ordinary():
 g.incoming()
 assert(not g.story.tagged(g.pending))
 g.accept()
 while not g.orders.is_empty():exchange()

func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 g=load('res://quay.tscn').instantiate()
 root.add_child(g)
 g.set_process(false)
 g._process(.05)
 assert(g.story.theatre>=0)
 print(g.places[g.story.theatre])
 var old=g.shift_data().duplicate(true)
 old[1]=115
 old[5]=-1
 old[6]=false
 old[7]=[]
 old[9]=0
 old[15]={"v":1,"id":"soup_01","phase":"complete","choice":"roma","used":false,"muted":false}
 for branch in ["roma","vera"]:
  for ending in ["keep","share"]:
   old[15].choice=branch
   g.restore_shift(old.duplicate(true))
   g.delay_order()
   g.capacity=1 if ending=="keep" else 2
   g.ride=0 if g.capacity==1 else 4
   g.owned=maxi(g.owned,g.ride) # fixture mirrors a legitimately purchased vehicle
   g.eyes=branch=="vera"
   reload_game()
   ordinary()
   assert(g.story.chapter==1 and g.story.phase=="new")
   g.incoming()
   g.accept()
   exchange()
   reload_game()
   assert(g.endpoint()==36097 and g.orders[0][5]==("nina" if branch=="vera" else "roma"))
   g.open_menu("map")
   if ending=="keep":await shot("map"+branch)
   g.close_menu()
   exchange()
   assert(g.story.phase=="reply")
   if ending=="keep":await shot(branch+"26")
   g.story_answer("next")
   reload_game()
   ordinary()
   g.incoming()
   g.open_menu("story")
   if g.capacity>1:g.toggle_lunch()
   if branch=="roma":await shot("pickup"+ending)
   g.story_start()
   exchange()
   reload_game()
   if g.capacity>1:exchange()
   assert(g.taken==g.capacity and g.endpoint()==37067)
   exchange()
   reload_game()
   assert(g.story.phase=="reply" and g.taken==0)
   g.open_menu("story")
   if branch=="roma":await shot("end"+ending)
   g.story_answer(ending)
   if branch=="vera":await shot("result"+ending)
   reload_game()
   assert(g.story.final_choice==ending and not g.story.answer(ending))
   g.food=1.
   g.toggle_rest()
   for i in 3:g.story_meal()
   reload_game()
   assert(g.food==1.+(45 if branch=="vera" else 0)+(45 if ending=="keep" else 0))
   g.toggle_rest()
   print("PASS ",branch," ",ending)
 for suffix in ["",".bak"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 print("PILOT PASS")
 g.queue_free()
 await process_frame
 quit()

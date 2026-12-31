extends SceneTree
var g
var path="user://story_test_25.json"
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
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 g=load('res://quay.tscn').instantiate()
 root.add_child(g)
 g.set_process(false)
 g._process(.05)
 assert(g.story.pickup==14 and not g.story.prepare(g))
 var old=g.shift_data().slice(0,15)
 old[0]=15691
 old[1]=114
 old[2]=4
 old[3]=4
 old[4]=4
 old[8]=16222
 g.restore_shift(old.slice(0,10))
 assert(g.level()==115 and g.cash==15691 and g.ride==4)
 var busy=old.duplicate(true)
 busy[5]=14
 busy[6]=true
 busy[7]=[[25506,"А",500],[25506,"Б",600],[25506,"В",700],[25506,"Г",800]]
 busy[9]=4
 g.restore_shift(busy)
 assert(not g.story.prepare(g) and g.taken==4 and g.orders.size()==4)
 g.restore_shift(old)
 g.incoming()
 assert(g.story.tagged(g.pending) and g.pending.size()==1)
 g.open_menu("orders")
 await shot("offer")
 g.cancel_order()
 g.story_mute()
 g.incoming()
 assert(not g.story.tagged(g.pending))
 g.story_mute()
 g.open_menu("story")
 await shot("brief")
 g.story_start()
 assert(g.story.phase=="active")
 reload_game()
 g.cancel_order()
 assert(g.story.phase=="later")
 g.capacity=1
 g.story_start()
 exchange()
 assert(g.carrying and g.taken==1)
 reload_game()
 assert(g.endpoint()==25506)
 g.interact()
 for i in 1500:
  g._process(.1)
  if not g.walking:break
  if i%50==0:await process_frame
 assert(g.near())
 g.interact()
 for i in 16:g._process(.1)
 assert(g.current_tab=="story" and g.story.phase=="reply" and g.level()==116)
 var paid=g.cash
 g.finish_exchange()
 assert(g.cash==paid and paid==16991)
 await shot("reply")
 g.close_menu()
 reload_game()
 assert(g.story.phase=="reply" and g.cash==paid)
 var fork=g.shift_data().duplicate(true)
 g.story_answer("roma")
 assert(not g.story.answer("vera"))
 reload_game()
 assert(g.story.available("roma"))
 g.incoming()
 g.accept()
 var reward=g.orders[0][2]
 exchange()
 exchange()
 assert(g.cash==paid+reward+150)
 reload_game()
 assert(not g.story.available("roma"))
 g.restore_shift(fork)
 g.story_answer("vera")
 await shot("vera")
 reload_game()
 g.food=20.
 g.story_meal()
 assert(g.food==20.)
 g.toggle_rest()
 g.story_meal()
 reload_game()
 g.story_meal()
 assert(g.food==65. and g.cash==paid and g.story.used)
 assert(g.write_shift(path))
 var f=FileAccess.open(path,FileAccess.WRITE)
 f.store_string("[]")
 f.close()
 assert(g.read_shift(path) and g.story.used)
 for suffix in ["",".bak"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 print("STORY PASS")
 g.queue_free()
 await process_frame
 quit()

extends SceneTree
var g
var path="user://season_test_28.json"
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
 assert(g.story.season_ready)
 var old=g.shift_data().duplicate(true)
 old[1]=115
 old[4]=1
 old[5]=-1
 old[6]=false
 old[7]=[]
 old[9]=0
 old[15]={"v":2,"id":"bridge_03","phase":"complete","choice":"roma","used":true,"final":"share","help_ready":true,"receipt":{}}
 for n in 8:
  g.restore_shift(old.duplicate(true))
  g.delay_order()
  var answers=["key" if n&1 else "desk","saved","ask" if n&2 else "quiet","ok","cover" if n&4 else "rush","finish"]
  for i in 6:
   ordinary()
   assert(g.story.chapter==i+3 and g.story.phase=="new" and g.story.can_help())
   g.incoming()
   assert(g.story.tagged(g.pending))
   if n==0 and i==5:
    g.open_menu("story")
    await shot("rush28")
   g.accept()
   if n==0 and i==0:
    g.cancel_order()
    g.story_start()
   assert(g.endpoint()==int(g.story.episode.pickup))
   exchange()
   reload_game()
   assert(g.carrying and g.taken==1 and not g.route.is_empty())
   var price=clampi(440+roundi(g.road_length(g.ids_between(g.story.episode.pickup,g.endpoint()))*3.05)*2,500,2700)
   if i==5:
    assert(g.endpoint()==(36097 if n&4 else 24137))
    price+=(200 if n&1 else 0)+(0 if n&4 else 600)
   var before=g.cash
   exchange()
   assert(g.story.phase=="reply" and g.cash==before+price)
   if n==0 and i in [0,2,4]:await shot("choice28-"+str(i))
   g.close_menu()
   reload_game()
   g.story_answer(answers[i])
   assert(not g.story.answer(answers[i]) and g.story.phase=="complete")
   if n==0 and i==5:await shot("finish28")
   g.close_menu()
   reload_game()
   assert(g.story.decisions.size()==i+1 and g.cash==before+price)
   await process_frame
  var meals=(0 if n&1 else 1)+(1 if n&2 else 0)
  assert(g.story.dinners==meals)
  g.food=1.
  g.toggle_rest()
  for j in 3:g.story_meal()
  reload_game()
  assert(g.story.dinners==0 and g.food==1.+45.*meals)
  g.toggle_rest()
  g.close_menu()
  ordinary()
  assert(g.story.chapter==9 and g.story.phase=="new")
  print("SEASON ",n," PASS")
  if DisplayServer.get_name()!="headless":break
 for suffix in ["",".bak"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 print("SEASON PASS")
 g.queue_free()
 await process_frame
 quit()

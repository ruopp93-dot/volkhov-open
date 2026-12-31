extends SceneTree
var g
var path="user://finale_test_29.json"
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
 old[0]=15700
 old[1]=115
 old[2]=4
 old[3]=4
 old[4]=1
 old[5]=-1
 old[6]=false
 old[7]=[]
 old[9]=0
 old[15]={"v":3,"id":"last","phase":"complete","choice":"vera","used":true,"final":"share","help_ready":true,"receipt":{},"decisions":{"wallet":"key","return":"saved","date":"quiet","window":"ok","night":"cover","last":"finish"}}
 var endings={"solo":25506,"team":36097,"office":37008}
 for mode in endings:
  g.restore_shift(old.duplicate(true))
  g.delay_order()
  ordinary()
  assert(g.story.chapter==9 and g.story.can_help())
  g.incoming()
  g.accept()
  exchange()
  reload_game()
  assert(g.endpoint()==37067 and g.taken==1)
  exchange()
  assert(g.story.phase=="reply")
  if mode=="solo":await shot("rally29")
  g.close_menu()
  reload_game()
  g.story_answer(mode)
  assert(g.story.phase=="new" and not g.story.answer(mode))
  reload_game()
  g.story_start()
  g.cancel_order()
  g.story_start()
  assert(g.story.tagged(g.orders))
  var before=g.cash
  var pay=g.orders[0][2]
  exchange()
  reload_game()
  assert(g.endpoint()==endings[mode] and not g.route.is_empty())
  exchange()
  g.finish_exchange()
  assert(g.cash==before+pay and g.story.phase=="reply")
  await shot(mode+"29")
  g.story_answer("credits")
  assert(not g.story.answer("credits"))
  if mode=="team":await shot("credits29")
  g.close_menu()
  reload_game()
  assert(g.story.decisions.rally==mode and g.story.phase=="complete")
  assert(g.cash==before+pay and g.owned==4 and g.ride==4 and g.capacity==1 and g.done==118)
  ordinary()
  assert(g.done==119 and g.story.chapter==10 and g.story.phase=="complete" and g.story.can_help())
  print(mode," PASS")
  await process_frame
 for i in 16:
  old[15].decisions.wallet="key" if i&1 else "desk"
  old[15].decisions.date="quiet" if i&2 else "ask"
  old[15].decisions.night="cover" if i&4 else "rush"
  old[15].final="share" if i&8 else "keep"
  g.restore_shift(old.duplicate(true))
  g.story.select_chapter(9)
  g.story.phase="reply"
  assert(g.story.can_choose("solo"))
  assert(g.story.can_choose("team")==bool(i&14))
  assert(g.story.can_choose("office")==bool(i&1 or not i&2))
  for key in ["team","office"]:
   if not g.story.can_choose(key):assert(not g.story.answer(key))
 for suffix in ["",".bak"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 print("FINALE PASS")
 g.queue_free()
 await process_frame
 quit()

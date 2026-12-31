extends SceneTree
var g
var path="user://story_test_27.json"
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

func series():
 g.stacked=true
 for i in 165:
  g.choose(i)
  if g.pending.size()==g.capacity:return
 assert(false)

func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 g=load('res://quay.tscn').instantiate()
 root.add_child(g)
 g.set_process(false)
 g._process(.05)
 var old=g.shift_data().duplicate(true)
 old[1]=115
 old[5]=-1
 old[6]=false
 old[7]=[]
 old[9]=0
 old[15]={"v":2,"id":"bridge_03","phase":"complete","choice":"roma","used":true,"final":"share"}
 for branch in ["roma","vera"]:
  old[15].choice=branch
  g.restore_shift(old.duplicate(true))
  g.delay_order()
  g.capacity=1
  assert(g.story.promised() and not g.story.can_help())
  ordinary()
  reload_game()
  assert(g.story.can_help())
  g.incoming()
  assert(not g.substitution_possible())
  g.delay_order()
  g.capacity=2 if branch=="roma" else 4
  series()
  g.open_menu("orders")
  if branch=="roma":await shot("offer27")
  g.open_menu("help")
  var q=g.help_quote()
  assert(not q.is_empty())
  g.open_menu("orders")
  g.confirm_help(q)
  assert(g.story.can_help())
  if branch=="vera":
   g.accept()
   reload_game()
  g.open_menu("help")
  await shot(branch+"27")
  var cash=g.cash
  var done=g.done
  g.confirm_help(g.help_quote())
  g.confirm_help(q)
  assert(g.orders.size()==g.capacity-1 and not g.story.can_help() and g.cash==cash)
  if branch=="roma":await shot("receipt27")
  reload_game()
  assert(g.story.receipt.client==q.client and not g.substitution_possible())
  g.close_menu()
  for i in 8:
   if g.orders.is_empty():break
   exchange()
  assert(g.cash==cash+q.left and g.done==done+q.count)
  reload_game()
  series()
  assert(not g.substitution_possible())
  print("PASS ",branch," ",q)
 old[15].final="keep"
 g.restore_shift(old.duplicate(true))
 g.delay_order()
 ordinary()
 assert(not g.story.can_help() and g.story.lunch())
 for suffix in ["",".bak"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 print("HELP PASS")
 g.queue_free()
 await process_frame
 quit()

extends SceneTree
var g
func _initialize():
 run.call_deferred()

func advance(seconds):
 for i in roundi(seconds*10):g._process(.1)

func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.open_menu("orders")
 advance(4)
 assert(g.pending.is_empty())
 advance(1.2)
 assert(g.pending.size()==1 and g.total_reward==650)
 g.accept()
 g.interact()
 for i in 2000:
  if g.near():break
  advance(.1)
 assert(g.near())
 g.interact()
 advance(2)
 assert(g.taken==1)
 g.stamina=10.
 g.food=10.
 g.open_menu("orders")
 g.toggle_rest()
 advance(4)
 assert(abs(g.stamina-20.)<.1 and g.resting and g.taken==1)
 g.eat()
 assert(g.cash==410 and g.food==55.)
 advance(4)
 assert(abs(g.stamina-40.)<.1)
 g.close_menu()
 var at=g.pos
 g.interact()
 assert(g.phone_open and at==g.pos)
 g.toggle_rest()
 g.close_menu()
 g.interact()
 for i in 2000:
  if g.near():break
  advance(.1)
 assert(g.near())
 g.interact()
 advance(2)
 assert(g.done==1 and g.cash==1060 and g.orders.is_empty() and g.pending.is_empty())
 var delays=[]
 for i in 5:
  assert(g.previous_delay>=16 and g.previous_delay<=48)
  assert(delays.is_empty() or g.previous_delay!=delays[-1])
  delays.append(g.previous_delay)
  advance(15)
  assert(g.pending.is_empty())
  advance(34)
  assert(not g.pending.is_empty() and g.alert.visible)
  g.alert.pressed.emit()
  assert(g.phone_open)
  g.cancel_order()
  g.close_menu()
 g.open_menu("orders")
 g.toggle_rest()
 advance(65)
 assert(g.stamina==100. and g.pending.is_empty())
 g.toggle_rest()
 g.cash=0
 g.food=0
 g.eat()
 assert(g.food>0 and g.cash==0)
 print("DISPATCH PASS ",delays)
 g.queue_free()
 await process_frame
 quit()

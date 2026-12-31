extends SceneTree
var g
func _initialize():
 run.call_deferred()
func step():
 if not g.near():
  g.interact()
  for j in 15000:
   if not g.walking:break
   g._process(.1)
 assert(g.near())
 g.interact()
 for i in 16:g._process(.1)
 print(g.cash," ",g.done," ",g.taken," ",g.goal_name())
func run():
 if FileAccess.file_exists("user://shift03.json"):
  push_error("Use an isolated data directory")
  quit(1)
  return
 g=load('res://quay.tscn').instantiate()
 root.add_child(g)
 g.set_process(false)
 assert(g.ride==0 and g.capacity==1)
 assert(g.orders.is_empty() and g.pending.is_empty())
 for i in 51:g._process(.1)
 assert(g.pending.size()==1)
 g.accept()
 step()
 step()
 assert(g.cash==1150 and g.done==1)
 g.open_menu('orders')
 g.choose(11)
 g.accept()
 step()
 step()
 g.upgrade()
 assert(g.capacity==2)
 g.open_menu('orders')
 g.choose(11)
 assert(g.pending.size()==2)
 g.accept()
 step()
 step()
 assert(g.taken==2)
 step()
 step()
 assert(g.taken==0 and g.done==4)
 g.buy(1)
 assert(g.ride==0)
 g.open_menu("orders")
 g.choose(11)
 g.accept()
 while not g.orders.is_empty():step()
 var completed=g.done
 g.buy(1)
 assert(g.ride==1)
 g.queue_free()
 await process_frame
 g=load('res://quay.tscn').instantiate()
 root.add_child(g)
 assert(g.ride==1 and g.done==completed and g.capacity==2)
 g.open_menu("orders")
 for i in 165:
  g.choose(i)
  assert(g.preview.size()>1)
 print("FLOW PASS")
 g.queue_free()
 await process_frame
 quit()

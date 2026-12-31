extends SceneTree
var g
func _initialize():
 run.call_deferred()
func finger(id,p,drag=false,pressed=true):
 var e=InputEventScreenDrag.new() if drag else InputEventScreenTouch.new()
 e.index=id
 e.position=p
 if not drag:e.pressed=pressed
 return g.touch_event(e)
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g._process(.05)
 var base=g.stick_base
 var start=g.pos
 assert(finger(0,base))
 assert(finger(0,base+Vector2(70,0),true))
 for i in 5:g._process(.08)
 assert(g.pos.distance_to(start)>.05)
 var yaw=g.yaw
 assert(finger(1,Vector2(850,340)))
 assert(finger(1,Vector2(925,360),true))
 assert(yaw!=g.yaw and g.stick_axis==Vector2.RIGHT)
 var zoom=g.zoom
 assert(finger(2,Vector2(680,330)))
 assert(finger(2,Vector2(622,330),true))
 assert(g.zoom<zoom)
 assert(finger(0,base,false,false))
 start=g.pos
 g._process(.08)
 assert(g.pos==start)
 assert(not finger(3,g.keys.view.get_rect().get_center()))
 g.open_menu("orders")
 assert(g.fingers.is_empty() and g.stick_id==-1)
 print("PASS touch ",root.get_visible_rect())
 quit()

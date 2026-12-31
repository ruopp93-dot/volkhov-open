extends SceneTree
func _initialize():run.call_deferred()
func run():
 assert(OS.get_cmdline_user_args().has("--test"))
 var g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g._process(.05)
 g.camera.position=Vector3(0,1.7,6)
 g.camera.look_at(Vector3.ZERO)
 var rig=g.headlights
 var cars=[]
 for i in 6:cars.append({"uid":i,"yaw":-PI*.5,"pos":Vector2(0,-i*1.)})
 for q in [3,0,1,2]:
  g.graphics.quality=q
  g.graphics.apply(g)
  rig.update(cars,g.camera,.2)
  var count=0
  for lamp in rig.get_children():
   if lamp.visible:
    assert(lamp.light_energy>0. and not lamp.shadow_enabled)
    assert(-lamp.basis.z.y<0. and -lamp.basis.z.z<-.9)
    count+=1
  assert(count==[1,2,4,6][q])
  rig.update([],g.camera,.04)
  for lamp in rig.get_children():assert(not lamp.visible)
 var car=cars[0]
 rig.update([car],g.camera,.2)
 car.yaw=0.
 rig.update([car],g.camera,.1)
 assert(-rig.pairs[0][0].basis.z.x>.95)
 car.pos=Vector2(70.,0.)
 rig.update([car],g.camera,.1)
 assert(not rig.pairs[0][0].visible)
 g.poles.clear()
 g.poles[Vector2i.ZERO]=[Vector2.ZERO,Vector2(3,0),Vector2(7,0),Vector2(9,0)]
 g.previous_light_pos=Vector2.INF
 for i in 10:g.light_street(Vector2.ZERO,.05)
 assert(g.street_lights[0].visible)
 var power=g.street_lights[0].light_energy
 g.light_street(Vector2(50,0),.05)
 assert(g.street_lights[0].light_energy<power and g.street_lights[0].light_energy>0)
 for i in 10:g.light_street(Vector2(50,0),.05)
 for lamp in g.street_lights:assert(not lamp.visible)
 print("LIGHTING PASS")
 g.queue_free()
 await process_frame
 quit()

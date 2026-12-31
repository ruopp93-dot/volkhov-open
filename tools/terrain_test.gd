extends SceneTree
func _initialize():run.call_deferred()
func run():
 var t=load("res://terrain31.gd").new()
 root.add_child(t)
 if not t.setup(StandardMaterial3D.new()):
  quit(1)
  return
 var errors=0
 var count=0
 for target in [Vector2(0,-138),Vector2(-20,-46),Vector2(500,-602),Vector2(-500,102)]:
  t.stream(target,0)
  await physics_frame
  await physics_frame
  var center=t.ORIGIN+((target-t.ORIGIN)/64).floor()*64
  for i in 33:
   var p=center+Vector2(-.011 if i%2 else .011,i*1.95)
   var h=t.sample_ground_height(p.x,p.y,false)
   var v=Vector3(p.x,0,p.y)
   var ray=PhysicsRayQueryParameters3D.create(v+Vector3.UP*30,v-Vector3.UP*4)
   var hit=t.get_world_3d().direct_space_state.intersect_ray(ray)
   if not hit or absf(hit.position.y-h+.045)>.002:errors+=1
   count+=1
  if t.tiles.size()!=25:errors+=1
 if t.sample_ground_height(-20,-46)-t.sample_ground_height(-20,-46,false)<.7:errors+=1
 if not is_finite(t.sample_ground_height(-9999,9999)):errors+=1
 print("GROUND checks=",count," errors=",errors)
 t.queue_free()
 quit(0 if not errors else 1)

extends SceneTree
var traffic
var nodes=[Vector2(-12,0),Vector2.ZERO,Vector2(0,12),Vector2(0,-12),Vector2(12,0)]
var far=Vector2(20,18)
func point(i):return nodes[i]

func car(id,start,dest,remaining):
 var dir=point(start).direction_to(point(1))
 var pos=traffic.lane(point(1)-dir*remaining,dir,1)
 var a={"a":start,"b":1,"uid":id,"pos":pos,"yaw":dir.angle(),"phase":0.,"speed":4.5,"velocity":4.5,"brake":false}
 traffic.links[1][1]=[start,dest]
 traffic.plan(self,a)
 traffic.links[1][1]=[0,2,3,4]
 traffic.fleets[1].append(a)
 return a

func _initialize():
 assert(OS.get_cmdline_user_args().has("--test"))
 traffic=load("res://traffic.gd").new()
 traffic.links[1]={0:[1],1:[0,2,3,4],2:[1],3:[1],4:[1]}
 var a=car(1,0,2,7.)
 assert(a.turn==2)
 assert(floori(traffic.lighting(self,a)*16)==1)
 var turning=false
 for i in 120:
  var before=a.pos
  assert(traffic.drive_car(self,a,.04,far))
  assert(a.pos.distance_to(before)<.22)
  if a.curve>=0.:
   turning=true
   assert(floori(traffic.lighting(self,a)*16) in [9,12])
  if a.b==2:break
 assert(turning and a.b==2 and absf(a.pos.x+.73)<.01)
 traffic.fleets[1].clear()
 traffic.crossings.clear()
 a=car(2,0,4,8.)
 for i in 60:
  traffic.drive_car(self,a,.05,Vector2(-2,.73))
 assert(a.brake and a.pos.x<=-3.999 and a.velocity<.001)
 traffic.fleets[1].clear()
 traffic.crossings.clear()
 a=car(3,0,4,6.)
 var b=car(4,3,2,6.)
 var waited=false
 for i in 65:
  traffic.drive_car(self,a,.05,far)
  traffic.drive_car(self,b,.05,far)
  if b.brake:waited=true
  assert(a.pos.distance_to(b.pos)>2.)
 assert(waited and a.b==4 and b.b==2)
 traffic.fleets[1].clear()
 traffic.crossings.clear()
 a=car(5,0,4,7.)
 b=car(6,4,0,7.)
 for i in 70:
  traffic.drive_car(self,a,.05,far)
  traffic.drive_car(self,b,.05,far)
  assert(a.pos.distance_to(b.pos)>1.43)
 assert(a.b==4 and b.b==0)
 traffic.fleets[1].clear()
 traffic.crossings.clear()
 a=car(7,0,4,9.)
 b=car(8,0,4,4.)
 for i in 45:traffic.drive_car(self,a,.04,far)
 assert(a.pos.distance_to(b.pos)>=3.07 and a.brake)
 assert(floori(traffic.lighting(self,a)*16)==4)
 traffic.fleets[1].clear()
 traffic.crossings.clear()
 a=car(9,0,3,5.)
 assert(a.turn==1)
 traffic.fleets[0]=[{"pos":Vector2(-2,.73)}]
 for i in 40:traffic.drive_car(self,a,.05,far)
 assert(a.velocity<.001 and a.brake)
 assert(floori(traffic.lighting(self,a)*16)==5)
 traffic.release_crossing(a)
 assert(traffic.crossings.is_empty())
 traffic.free()
 print("JUNCTION PASS")
 quit()

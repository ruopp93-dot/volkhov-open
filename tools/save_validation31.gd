extends SceneTree

var g
const PATH="user://dot_save_validation31.json"
var failures=0
var checks=0

func _initialize():run.call_deferred()

func check(condition:bool,label:String):
 checks+=1
 if not condition:
  failures+=1
  printerr("FAIL: ",label)

func raw(path:String,body:String):
 var file=FileAccess.open(path,FileAccess.WRITE)
 if not file:
  check(false,"open test fixture")
  return
 file.store_string(body)
 file.close()

func cleanup():
 for suffix in ["",".tmp",".bak",".bak.tmp"]:
  DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH+suffix))

func run():
 if not OS.get_cmdline_user_args().has("--test"):
  quit(2)
  return
 cleanup()
 g=load("res://quay.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g._process(.01)
 var good=g.shift_data().duplicate(true)
 check(g.valid_shift(good),"valid current snapshot")
 for size in [10,15,16,18]:
  check(g.valid_shift(good.slice(0,size)),"legacy array size %d"%size)
 check(g.write_shift(PATH),"initial save")
 g.cash=750
 check(g.write_shift(PATH),"rotate first valid save into backup")
 var mutations=[
  [0,-500],[0,"500"],[1,-1],[2,99],[2,1.5],[3,-1],[2,3],
  [4,0],[4,9],[5,999999],[6,"true"],[7,[null]],[7,[[ -1,"Wrong address",500]]],
  [7,[[38808,"Wrong fee",-123]]],[7,[[38808]]],[8,-1],[9,9],
  [10,101],[11,"one"],[12,0],[14,-1],[15,[]],[15,{"v":3,"id":"wallet","phase":"complete","choice":"roma","decisions":{"wallet":"nope"}}],
  [15,{"v":3,"id":"wallet","phase":"complete","choice":"roma","receipt":{"count":1}}],
  [16,999999999],[17,999999999],[18,[99999,99999]],[18,["x",0]],[19,999999999]
 ]
 for mutation in mutations:
  var bad=good.duplicate(true)
  bad[mutation[0]]=mutation[1]
  check(not g.valid_shift(bad),"reject invalid field %d value %s"%[mutation[0],str(mutation[1])])
  raw(PATH,JSON.stringify(bad))
  g.cash=9999
  check(g.read_shift(PATH) and g.cash==500 and g.ride==0,"recover backup for field %d"%mutation[0])
 for contents in ["not JSON","{broken","[1,2,3]","["+"0,".repeat(33000)+"0]"]:
  raw(PATH,contents)
  g.cash=9999
  check(g.read_shift(PATH) and g.cash==500,"recover backup for malformed or oversized primary")
 g.cash=800
 check(g.write_shift(PATH),"write recovered valid state")
 check(g.parse_shift_file(PATH+".bak")[0]==500,"corrupt primary did not overwrite backup")
 g.cash=900
 check(g.write_shift(PATH),"next valid write rotates backup")
 raw(PATH,"bad JSON")
 check(g.read_shift(PATH) and g.cash==800,"latest known-good backup retained")
 DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH+".bak"))
 raw(PATH,"bad JSON")
 g.cash=1234
 check(not g.read_shift(PATH) and g.cash==1234,"invalid files never mutate live state")
 cleanup()
 g.restore_shift(good.duplicate(true))
 g.incoming()
 g.accept()
 var a_id=g.lane_node
 var b_id=-1
 for n in g.lanes.net.get_point_connections(a_id):
  if g.point(a_id).distance_to(g.point(n))>1.0:
   b_id=n
   break
 check(b_id>=0,"test route edge found")
 if b_id>=0:
  var mid=g.point(a_id).lerp(g.point(b_id),.64)
  g.pos=mid
  g.next_node=b_id
  check(g.write_shift(PATH),"save mid-edge position")
  g.pos=g.point(a_id)
  g.next_node=-1
  check(g.read_shift(PATH),"read mid-edge position")
  check(g.pos.distance_to(mid)<.001 and g.next_node==b_id,"exact mid-edge coordinates survive reload")
  g.rebuild()
  check(g.pos.distance_to(mid)<.001,"route rebuild preserves position")
  g.walking=true
  g.drive(.05,Vector2.ZERO)
  check(g.pos.distance_to(mid)<=.5,"resume route without position jump")
  check(g.pos.distance_to(Geometry2D.get_closest_point_to_segment(g.pos,g.point(a_id),g.point(b_id)))<.05,"first resumed step stays on navigation edge")
 cleanup()
 print("SAVE VALIDATION ","PASS" if failures==0 else "FAIL"," checks=",checks," failures=",failures)
 g.queue_free()
 await process_frame
 quit(0 if failures==0 else 1)

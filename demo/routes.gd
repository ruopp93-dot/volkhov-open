extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 var start=g.hero
 var paths=[]
 for i in 4:
  g.hero=start
  g.accept(i)
  var path=[]
  for j in 2:
   g.route.reverse()
   var leg=[]
   for pt in g.route:
    leg.append([int(pt.x),int(pt.y)])
   path.append(leg)
   g.hero=g.target()
   g.action()
  paths.append(path)
 FileAccess.open("/tmp/routes.json",FileAccess.WRITE).store_string(JSON.stringify(paths))
 quit()

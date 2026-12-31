extends RefCounted
var bark=ShaderMaterial.new()
var canopy=ShaderMaterial.new()
var trunk
var foliage
var offset
var cutoff=37.
func set_range(tree,distance):
 cutoff=distance+12.
 for mat in [understory,bark]:mat.set_shader_parameter("detail_range",float(distance))
 for item in tree.get_nodes_in_group("ground_foliage"):
  if item.material_override==understory:item.visibility_range_end=cutoff

var plants=[]
var parked=[]
func _init():
 var scene=preload("res://autumn.glb").instantiate()
 trunk=scene.get_node("Trunk").mesh
 var leaf=scene.get_node("Leaves1")
 offset=leaf.transform
 # Mobile variant keeps one in six leaf cards and enlarges the surviving sprays.
 var a=leaf.mesh.surface_get_arrays(0)
 var verts=a[Mesh.ARRAY_VERTEX]
 var indices=PackedInt32Array()
 for i in range(0,verts.size(),24):
  var center=(verts[i]+verts[i+1]+verts[i+2]+verts[i+3])*.25
  for j in range(i,i+4):verts[j]=center+(verts[j]-center)*1.69
  indices.append_array(PackedInt32Array([i,i+1,i+2,i,i+3,i+1]))
 a[Mesh.ARRAY_VERTEX]=verts
 a[Mesh.ARRAY_INDEX]=indices
 foliage=ArrayMesh.new()
 foliage.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 scene.free()
 random.seed=53017
 bark.shader=preload("res://bark.gdshader")
 understory.shader=preload("res://undergrowth.gdshader")
 understory.set_shader_parameter("leaves",preload("res://leaves.png"))
 bush_mesh=bush_template()
 grass_mesh=grass_template()
 litter_mesh=litter_template()
 canopy.shader=preload("res://canopy.gdshader")
 canopy.set_shader_parameter("leaves",preload("res://leaves.png"))

func plant(p,size):
 var seed_val=abs(hash(p))
 var hue=["ec8d20","d86418","ae3c16","e5a839","a99132"][seed_val%5]
 var scale=Vector3(.61+.027*(seed_val%8),size,.62+.026*(seed_val%7))*(1.+float(seed_val%21)*.01)
 plants.append([Transform3D(Basis(Vector3.UP,seed_val%62*.1)*Basis.from_scale(scale),Vector3(p.x,0.,p.y)),Color(hue)])

var terrain
func group(parent,mesh,mat,items,kind):
 if items.is_empty():return
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_colors=true
 mm.use_custom_data=kind==2
 mm.mesh=mesh
 mm.instance_count=items.size()
 for i in items.size():
  var t:Transform3D=items[i][0]
  if terrain:t.origin.y+=terrain.sample_ground_height(t.origin.x,t.origin.z)
  mm.set_instance_transform(i,t*offset if kind==1 else t)
  mm.set_instance_color(i,items[i][1] if kind in [1,3] else Color.WHITE)
  if kind==2:
   var parked_color=items[i][1]
   parked_color.a=0.
   mm.set_instance_custom_data(i,parked_color)
 var obj=MultiMeshInstance3D.new()
 obj.multimesh=mm
 obj.material_override=mat
 obj.visibility_range_end=60.
 if kind>=4:
  obj.visibility_range_end=cutoff
  obj.add_to_group("ground_foliage")
 if kind==1 or kind>=3:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(obj)

func flush(parent,traffic):
 group(parent,trunk,bark,plants,0)
 group(parent,foliage,canopy,plants,1)
 group(parent,traffic.meshes[1].mesh,traffic.vehicle,parked,2)
 group(parent,bush_mesh,understory,bushes,3)
 group(parent,grass_mesh,understory,tufts,4)
 group(parent,litter_mesh,understory,fallen,5)
 bushes.clear()
 tufts.clear()
 fallen.clear()
 plants.clear()
 parked.clear()

var understory=ShaderMaterial.new()
var bushes=[]
var tufts=[]
var fallen=[]
var bush_mesh
var grass_mesh
var litter_mesh
var random=RandomNumberGenerator.new()

func vertex(st,p,n,c,uv):
 st.set_normal(n)
 st.set_color(c)
 st.set_uv(uv)
 st.add_vertex(p)

func bush_point(center,radius,i,j):
 var lat=-PI*.5+PI*j/5.
 var lon=TAU*i/9.
 var norm=Vector3(cos(lon)*cos(lat),sin(lat),sin(lon)*cos(lat))
 return center+radius*norm*(1.+.105*sin(lon*4.+j)*cos(lat))

func bush_template():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for lobe in 3:
  var h=random.randf_range(.68,1.04)
  var center=Vector3((lobe-1)*.86,h*.39,random.randf_range(-.1,.1))
  var radius=Vector3(.58,h*.55,.44)
  for i in 9:
   for j in 5:
    for q in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.ZERO,Vector2i.ONE,Vector2i.DOWN]:
     var p=bush_point(center,radius,i+q.x,j+q.y)
     var c=Color(.19,.21,.13).lerp(Color(.78,.89,.53),clampf(p.y,0.,1.))
     vertex(st,p,(p-center).normalized(),c,Vector2(4,0))
  for i in 40:
   var y=random.randf_range(-.45,1.)
   var angle=i*2.4
   var normal=Vector3(cos(angle)*sqrt(1.-y*y),y,sin(angle)*sqrt(1.-y*y))
   var p=center+radius*normal
   var across=Vector3(-sin(angle),0,cos(angle))*random.randf_range(.12,.21)
   var up=normal.cross(across)
   var col=Color(.61,.55,.31).lerp(Color(1.,.98,.65),clampf(p.y,0.,1.))
   var tile=Vector2(i%2,(i>>1)%2)*.5
   for q in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
    vertex(st,p+across*(2.*q.x-1.)+up*(2.*q.y-1.),normal,col,tile+q*.478+Vector2.ONE*.011)
 st.index()
 return st.commit()

func grass_template():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 29:
  var origin=Vector3(random.randf_range(-.52,.52),0.,random.randf_range(-.28,.28))
  for blade in 4:
   var axis=Vector3.RIGHT.rotated(Vector3.UP,random.randf_range(0.,TAU))
   var base=origin+axis*.023
   var tip=base+Vector3.UP*random.randf_range(.067,.177)+axis*.069
   var w=axis.cross(Vector3.UP)*.013
   var col=Color(.37,.49,.136).lerp(Color(.81,.57,.204),random.randf())
   for p in [base-w,base+w,tip]:
    vertex(st,p,axis,col if p==tip else Color(.073,.112,.049),Vector2(2,1 if p==tip else 0))
 return st.commit()

func litter_template():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 # Folded, pointed leaves with contrasting halves and short stems.
 for i in 8:
  var axis=Vector3.RIGHT.rotated(Vector3.UP,random.randf_range(0.,TAU))
  var root=axis*random.randf_range(.012,.43)+Vector3.UP*(.002*i)
  var w=axis.cross(Vector3.UP)*random.randf_range(.025,.046)
  var tip=root+axis*.146
  var mid=root+axis*.066+Vector3.UP*.012
  var hue=Color(.46,.065,.01).lerp(Color(1.,.56,.052),random.randf())
  for sign_x in [-1,1]:
   var side=mid+w*sign_x-Vector3.UP*.008
   for p in [root,mid,side,mid,tip,side]:
    vertex(st,p,Vector3.UP,hue if sign_x==1 else hue.darkened(.29),Vector2(3,0))
  for p in [root-w*.09,root+w*.09,root-axis*.046]:
   vertex(st,p,Vector3.UP,hue,Vector2(3,0))
 return st.commit()

func patch(p,u,y,size):
 tufts.append([Transform3D(Basis(Vector3.UP,-u.angle())*Basis.from_scale(Vector3(size,1.,1.)),Vector3(p.x,y,p.y)),Color.WHITE])

func hedge(p,u):
 var id=abs(hash(p))
 var hue=["889943","a48632","859039","c07323","9aaf49"][id%5]
 var basis=Basis(Vector3.UP,-u.angle())*Basis.from_scale(Vector3(1.,.84+(id%32)*.01,1.))
 bushes.append([Transform3D(basis,Vector3(p.x,-.045,p.y)),Color(hue)])
 for side in [-1,1]:
  patch(p+u.orthogonal()*.42*side,u,-.046,2.4)

func leaves_at(p,y,angle):
 fallen.append([Transform3D(Basis(Vector3.UP,angle),Vector3(p.x,y,p.y)),Color.WHITE])

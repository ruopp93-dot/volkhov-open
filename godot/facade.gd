extends Node3D
# Small local batches for close-up fittings. The V3 sector remains the far LOD.
const RADII=[9.,15.,23.,31.]
const KEEP=20
var source:PackedByteArray
var records
var templates=[]
var shader=ShaderMaterial.new()
var builder=SurfaceTool.new()
var cube=BoxMesh.new().get_mesh_arrays()
var active={}
var cache={}
var pending=false
var anchor=Vector2i(-999,-999)
var nearby=[]
var quality=-1
var light="afa99d"
var stone="9e978d"
var metal="424b54"
var dark="25313d"

func box(x,y,z,w,h,d,color,tag=1.):
 var c=Color(color)
 c.a=tag
 builder.set_color(c)
 for i in cube[Mesh.ARRAY_INDEX]:
  builder.set_normal(cube[Mesh.ARRAY_NORMAL][i])
  builder.add_vertex(Vector3(x,y,z)+cube[Mesh.ARRAY_VERTEX][i]*Vector3(w,h,d))

func make(kind):
 builder.begin(Mesh.PRIMITIVE_TRIANGLES)
 match kind:
  0:
   for s in [-1,1]:box(s*.283,0,.027,.039,.955,.097,light)
   box(0,.468,.031,.605,.048,.097,light)
   box(0,-.469,.061,.678,.057,.169,stone)
   box(0,-.449,.067,.668,.021,.173,light)
  1:
   # Door leaf, glass, handle, intercom, address plate and porch light.
   box(0,0,.05,.535,1.18,.042,"304354")
   for s in [-1,1]:
    box(.29*s,0,.042,.065,1.20,.12,stone)
    box(.29*s,.39,.195,.031,.36,.032,metal)
    box(.29*s,.55,.18,.035,.038,.39,metal)
   box(0,.2,.08,.381,.46,.022,"87a0ae",.45)
   box(0,.2,.096,.026,.46,.019,metal)
   box(0,-.326,.079,.399,.36,.027,"223240")
   box(.174,-.086,.118,.023,.245,.065,"ddd2b0")
   box(-.369,-.032,.043,.088,.153,.07,dark)
   box(-.369,-.001,.083,.045,.02,.012,"85ffd6",.1)
   box(0,.573,.125,.23,.041,.09,"ffbf6a",.09)
   box(0,.639,.198,.84,.047,.455,metal)
   box(0,-.57,.098,.762,.048,.25,stone)
  2:
   # Wrap the existing balcony slab, including both returns.
   box(0,.303,0,.994,.037,.062,dark)
   box(0,-.261,.013,.976,.06,.077,stone)
   box(0,.0,.024,.923,.429,.026,"647e89",.44)
   for i in 5:box((i-2)*.222,0,.052,.019,.564,.024,metal)
   for s in [-1,1]:
    box(.456*s,.294,-.19,.033,.036,.419,dark)
    for i in 4:box(.456*s,0,-.12*i,.023,.553,.025,metal)
  3:
   box(0,0,.117,.392,.232,.21,"c8c4ba")
   box(0,0,.226,.39,.228,.018,"e1dcd2",.25)
   for i in 6:box(.121,.071-.028*i,.242,.085,.012,.013,metal)
   for s in [-1,1]:box(.132*s,-.13,.098,.026,.029,.264,dark)
  4:
   box(0,-.049,0,1.,.112,.166,stone)
   box(0,.022,0,1.,.051,.207,metal)
  5:
   box(0,0,0,.075,1.,.075,"80868a")
   for n in [-.44,-.16,.16,.44]:box(0,n,0,.094,.007,.094,metal)
  6:
   box(0,.05,0,.69,.195,.52,metal)
   box(0,.312,0,.446,.411,.354,stone)
   box(0,.524,0,.467,.112,.365,dark)
   box(0,.605,0,.575,.059,.43,metal)
 builder.index()
 return builder.commit()

func setup():
 shader.shader=preload("res://facade.gdshader")
 for kind in 7:templates.append(make(kind))
 roof_cells=JSON.parse_string(FileAccess.get_file_as_string(get_parent().terrain.asset("rooflines.json")))
 pitches=[make_roof(0.),make_roof(.24)]
 source=FileAccess.get_file_as_bytes(get_parent().terrain.asset("facades.v3bin"))
 records=JSON.parse_string(FileAccess.get_file_as_string(get_parent().terrain.asset("facades.json")))

func build(rec):
 var root=Node3D.new()
 var size=0
 for i in 7:size+=int(rec[i+2])*48
 var offset=int(rec[0])
 var buf=source.slice(offset,offset+int(rec[1])).decompress(size,FileAccess.COMPRESSION_DEFLATE)
 assert(buf.size()==size)
 var start=0
 for i in 7:
  var count=int(rec[i+2])
  if count==0:continue
  var end=start+count*48
  if quality>0 or i in [1,2,4]:
   var mm=MultiMesh.new()
   mm.transform_format=MultiMesh.TRANSFORM_3D
   mm.mesh=templates[i]
   mm.instance_count=count
   mm.buffer=buf.slice(start,end).to_float32_array()
   var obj=MultiMeshInstance3D.new()
   obj.multimesh=mm
   obj.material_override=shader
   obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   root.add_child(obj)
  start=end
 if quality>=1:
  for row in rec[9]:
   var label=Label3D.new()
   label.text=" "+str(row[5])+" "
   label.font_size=42
   label.pixel_size=.0028
   label.outline_size=18
   label.outline_modulate=Color("16457d")
   label.modulate=Color("fff3dc")
   label.rotation.y=-atan2(row[4],row[3])
   label.position=Vector3(row[0]+.416*row[3]-.084*row[4],row[1]+.258,row[2]+.416*row[4]+.084*row[3])
   label.double_sided=false
   label.visibility_range_end=14.
   root.add_child(label)
 add_child(root)
 return root

var deferred_ticks=0
func stream(eye,planes,q,frame_end):
 if q!=quality:
  for node in active.values()+cache.values():
   node.hide()
   node.queue_free()
  active.clear()
  cache.clear()
  quality=q
 var flat=Vector2(eye.x,eye.z)
 var here=Vector2i((flat/16.).floor())
 if anchor!=here:
  anchor=here
  nearby.clear()
  for x in range(here.x-3,here.x+4):
   for z in range(here.y-3,here.y+4):
    var rec=records.get("%d,%d"%[x,z])
    if rec:nearby.append([Vector2i(x,z),get_parent().grounded(Vector2(x*16+8,z*16+8),9),rec])
 var wanted={}
 var missing=[]
 for entry in nearby:
  var k=entry[0]
  var center=entry[1]
  var d=eye.distance_squared_to(center)
  if d>pow(RADII[q]+14.,2):continue
  var seen=true
  for plane:Plane in planes:
   if plane.distance_to(center)>plane.normal.abs().dot(Vector3(10,12,10)):
    seen=false
    break
  if not seen:continue
  wanted[k]=true
  if active.has(k):continue
  if cache.has(k):
   active[k]=cache[k]
   cache.erase(k)
   active[k].show()
  else:missing.append([d,k,entry[2]])
 for k in active.keys():
  if wanted.has(k):continue
  active[k].hide()
  cache[k]=active[k]
  active.erase(k)
 while cache.size()>KEEP:
  var oldest=cache.keys()[0]
  cache[oldest].queue_free()
  cache.erase(oldest)
 pending=false
 if missing.is_empty():return
 missing.sort_custom(func(a,b):return a[0]<b[0])
 if Time.get_ticks_usec()>=frame_end and not active.is_empty() and deferred_ticks<4:
  pending=true
  deferred_ticks+=1
  return
 deferred_ticks=0
 var deadline=mini(frame_end,Time.get_ticks_usec()+650)
 for i in missing.size():
  if i and (i>=2 or Time.get_ticks_usec()>=deadline):
   pending=true
   break
  active[missing[i][1]]=build(missing[i][2])

# Pitched roofs use the same lifetime and viewing distance as the V3 buildings.
var roof_cells
var pitches=[]
func roof_triangle(a,b,c,col):
 var norm=(c-a).cross(b-a).normalized()
 if norm.dot((a+b+c)/3.-Vector3(0,.15,0))<0.:
  var swap=b
  b=c
  c=swap
  norm=-norm
 var tint=Color(col)
 tint.a=.68
 builder.set_color(tint)
 builder.set_normal(norm)
 for p in [a,b,c]:builder.add_vertex(p)

func make_roof(inset):
 builder.begin(Mesh.PRIMITIVE_TRIANGLES)
 var l=Vector3(-.5+inset,1,0)
 var r=Vector3(.5-inset,1,0)
 for s in [-1,1]:
  var a=Vector3(-.5,0,.5*s)
  var b=Vector3(.5,0,.5*s)
  roof_triangle(a,l,r,"724236")
  roof_triangle(a,r,b,"724236")
  roof_triangle(Vector3(.5*s,0,-.5),Vector3(.5*s,0,.5),r if s>0 else l,"aa8565" if inset==0 else "724236")
 builder.index()
 return builder.commit()

func add_roofs(key,parent):
 var rec=roof_cells.get("%d,%d"%[key.x,key.y])
 if not rec:return
 for i in 2:
  if rec[i].is_empty():continue
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=pitches[i]
  mm.instance_count=int(rec[i].size()/12)
  mm.buffer=PackedFloat32Array(rec[i])
  var obj=MultiMeshInstance3D.new()
  obj.multimesh=mm
  obj.material_override=shader
  parent.add_child(obj)

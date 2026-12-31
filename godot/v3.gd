extends Node3D
const GRID=48
var sector_index
var source:PackedByteArray
var loaded={}
var sleeping={}
var heavy={}
var candidates=[]
var anchor=Vector2i(-999,-999)
var surface=ShaderMaterial.new()
var detail
var box=BoxMesh.new()
var facades
func setup(mat,fittings):
 facades=fittings
 detail=mat
 surface.shader=preload("res://v3.gdshader")
 preload("res://pbr31.gd").bind_to(surface)
 surface.set_shader_parameter("gate_y",Vector2(get_parent().sample_ground_height(-14.9,-104),get_parent().sample_ground_height(-2.95,-183)))
 source=FileAccess.get_file_as_bytes(get_parent().terrain.asset("novgorod.v3bin"))
 sector_index=JSON.parse_string(FileAccess.get_file_as_string(get_parent().terrain.asset("novgorod.json")))
 # Three outlier meshes dominate worst-case frame time. Prepare them once
 # during scene initialization, before the first interactive frame.
 for key in sector_index:
  var rec=sector_index[key]
  if rec[2]<12000:continue
  var xy=key.split(",")
  var k=Vector2i(int(xy[0]),int(xy[1]))
  spawn_sector(k,rec)
  heavy[k]=loaded[k]
  heavy[k].hide()
  loaded.erase(k)

func vectors(buf,n,empty):
 var header=var_to_bytes(empty)
 header.encode_u32(4,n)
 header.append_array(buf)
 return bytes_to_var(header)

# Keep one draw batch per sector. Only update its buffer on a change of mask.
class Sector extends Node3D:
 var details:MultiMeshInstance3D
 var original:PackedFloat32Array
 var centers:PackedVector3Array
 var extents:PackedVector3Array
 var offsets:PackedInt32Array
 var last_mask=-1

 func prepare(obj,rows,bounds):
  details=obj
  original=rows
  var offset=0
  offsets.append(0)
  for start in range(0,bounds.size(),7):
   centers.append(Vector3(bounds[start],bounds[start+1],bounds[start+2]))
   # Allow for camera motion between visibility refreshes and edge shadows.
   extents.append(Vector3(bounds[start+3],bounds[start+4],bounds[start+5])+Vector3.ONE*1.25)
   offset+=int(bounds[start+6])*16
   offsets.append(offset)
  assert(offset==rows.size() and centers.size()<=63)

 func filter_view(planes,normals):
  if not details:return
  var mask:int=0
  for i in centers.size():
   var center:Vector3=centers[i]
   var extent:Vector3=extents[i]
   var seen=true
   for j in planes.size():
    var plane:Plane=planes[j]
    if plane.distance_to(center)>extent.dot(normals[j]):
     seen=false
     break
   if seen:mask|=1<<i
  if mask==last_mask:return
  last_mask=mask
  details.visible=mask!=0
  if mask==0:return
  var packed=PackedFloat32Array()
  var start=-1
  for i in range(centers.size()+1):
   if i<centers.size() and mask&(1<<i):
    if start<0:start=offsets[i]
   elif start>=0:
    packed.append_array(original.slice(start,offsets[i]))
    start=-1
  var count=packed.size()>>4
  packed.resize(original.size())
  details.multimesh.buffer=packed
  details.multimesh.visible_instance_count=count

func spawn_sector(key,record):
 var n=int(record[2])
 var count=int(record[3])
 var offset=int(record[0])
 var bins=int(record[5]) if record.size()>5 else 0
 var length=n*32+count*64+bins*28
 var data=source.slice(offset,offset+int(record[1])).decompress(length,FileAccess.COMPRESSION_DEFLATE)
 assert(data.size()==length)
 var cell=Sector.new()
 loaded[key]=cell
 facades.add_roofs(key,cell)
 add_child(cell)
 if n:
  var attrs=[]
  attrs.resize(Mesh.ARRAY_MAX)
  attrs[Mesh.ARRAY_VERTEX]=vectors(data.slice(0,n*12),n,PackedVector3Array())
  attrs[Mesh.ARRAY_NORMAL]=vectors(data.slice(n*12,n*24),n,PackedVector3Array())
  attrs[Mesh.ARRAY_TEX_UV]=vectors(data.slice(n*24,n*32),n,PackedVector2Array())
  var node=MeshInstance3D.new()
  var geom=ArrayMesh.new()
  geom.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,attrs)
  node.mesh=geom
  node.material_override=surface
  cell.add_child(node)
 if count:
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.mesh=box
  mm.instance_count=count
  var rows=data.slice(n*32,n*32+count*64).to_float32_array()
  if not bins:mm.buffer=rows
  var obj=MultiMeshInstance3D.new()
  obj.multimesh=mm
  obj.material_override=detail
  cell.add_child(obj)
  if bins:cell.prepare(obj,rows,data.slice(n*32+count*64).to_float32_array())

var pending_cells=false
var deferred_ticks=0
func stream(flat,planes,view_radius,frame_end):
 var here=Vector2i((flat/GRID).floor())
 if here!=anchor:
  anchor=here
  candidates.clear()
  for i in range(here.x-6,here.x+7):
   for j in range(here.y-6,here.y+7):
    var rec=sector_index.get("%d,%d"%[i,j])
    if not rec:continue
    var x=i*GRID+24
    var z=j*GRID+24
    var r=rec[4]
    candidates.append([Vector2i(i,j),rec,Vector2(x,z),get_parent().grounded(Vector2(x,z),16),Vector3(r,19,r),1.415*r])
 var missing=[]
 var wanted={}
 for item in candidates:
  var reach=view_radius+item[5]
  if flat.distance_squared_to(item[2])>reach*reach:continue
  var seen=true
  for plane:Plane in planes:
   if plane.distance_to(item[3])>plane.normal.abs().dot(item[4]):
    seen=false
    break
  if not seen:continue
  var k=item[0]
  wanted[k]=true
  if loaded.has(k):continue
  if heavy.has(k):
   loaded[k]=heavy[k]
   loaded[k].show()
  elif sleeping.has(k):
   loaded[k]=sleeping[k]
   sleeping.erase(k)
   loaded[k].show()
  else:missing.append([flat.distance_squared_to(item[2]),k,item[1]])
 pending_cells=false
 if not missing.is_empty():
  missing.sort_custom(func(a,b):return a[0]<b[0])
  if Time.get_ticks_usec()>=frame_end and not loaded.is_empty() and deferred_ticks<2:
   pending_cells=true
   deferred_ticks+=1
   missing.clear()
  else:deferred_ticks=0
  var deadline=mini(frame_end,Time.get_ticks_usec()+950)
  for i in missing.size():
   if i>0 and (i>=3 or Time.get_ticks_usec()>=deadline):
    pending_cells=true
    break
   spawn_sector(missing[i][1],missing[i][2])
 for k in loaded.keys():
  if wanted.has(k):continue
  loaded[k].hide()
  if not heavy.has(k):sleeping[k]=loaded[k]
  loaded.erase(k)
 var normals=PackedVector3Array()
 for plane in planes:normals.append(plane.normal.abs())
 for cell in loaded.values():cell.filter_view(planes,normals)
 # Dictionary preserves insertion order, evict the oldest hidden sectors first.
 if sleeping.size()>32:
  for k in sleeping.keys().slice(0,sleeping.size()-32):
   sleeping[k].queue_free()
   sleeping.erase(k)

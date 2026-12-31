extends Node3D
# Same frame as land.png. Physical centimetres EGM2008, zero at the Volkhov.
const ORIGIN=Vector2(-2772,-3722)
const N=1537
const STEP=4
const SIZE=64
const SCALE=.33671948356573417
var grid=PackedByteArray()
var tiles={}
var last=Vector2i(-999,-999)
var paint
var detail=-1
var relief_overlay:ImageTexture

func setup(mat):
 relief_overlay=null
 if OS.get_cmdline_user_args().has("--flat") and FileAccess.file_exists("res://novgorod.v3bin"):return false
 var f=FileAccess.open("res://terrain31.bin",FileAccess.READ)
 if not f or f.get_buffer(4).get_string_from_ascii()!="VHG1" or f.get_32()!=4*N*N:return false
 f.get_32()
 grid=f.get_buffer(f.get_length()-12).decompress(4*N*N,FileAccess.COMPRESSION_DEFLATE)
 paint=mat
 if grid.size()!=4*N*N:
  grid.clear()
  return false
 return true

func level(i:int)->float:
 return (clampi(grid.decode_u16(i*2),1500,6800)-1700)*(.01*SCALE)

func sample_ground_height(x:float,z:float,road:=true)->float:
 if grid.is_empty():return 0.
 var u=clampf((x-ORIGIN.x)/STEP,0,N-1)
 var v=clampf((z-ORIGIN.y)/STEP,0,N-1)
 var i=mini(int(u),N-2)
 var j=mini(int(v),N-2)
 var k=i+j*N+(N*N if road else 0)
 u-=i
 v-=j
 # Match triangle diagonal of the collision mesh, including sector edges.
 if u+v<=1.:
  return level(k)*(1.-u-v)+level(k+1)*u+level(k+N)*v
 return level(k+N+1)*(u+v-1.)+level(k+1)*(1.-v)+level(k+N)*(1.-u)

# Global central differences produce matching normals at tile boundaries and both LODs.
func ground_normal(x:int,z:int)->Vector3:
 var left=maxi(0,x-1)
 var right=mini(N-1,x+1)
 var north=maxi(0,z-1)
 var south=mini(N-1,z+1)
 var dx=(level(z*N+right)-level(z*N+left))/float(maxi(1,right-left)*STEP)
 var dz=(level(south*N+x)-level(north*N+x))/float(maxi(1,south-north)*STEP)
 return Vector3(-dx,1.,-dz).normalized()

func elevation_m(p:Vector2)->float:
 return 17.+sample_ground_height(p.x,p.y,false)/SCALE

# Lazy, cached map layer computed from the same real height grid as the terrain.
# Transparent tint leaves the original cartography legible; contours every 5 metres.
func map_relief_texture()->Texture2D:
 if grid.is_empty():return null
 if relief_overlay:return relief_overlay
 const R=384
 var pixels=PackedByteArray()
 pixels.resize(R*R*4)
 for y in R:
  var j=mini(N-1,roundi(float(y)*(N-1)/(R-1)))
  var j2=mini(N-1,j+4)
  for x in R:
   var i=mini(N-1,roundi(float(x)*(N-1)/(R-1)))
   var i2=mini(N-1,i+4)
   var h=grid.decode_u16((j*N+i)*2)*.01
   var east=grid.decode_u16((j*N+i2)*2)*.01
   var south=grid.decode_u16((j2*N+i)*2)*.01
   var band=floori(h/5.)
   var contour=band!=floori(east/5.) or band!=floori(south/5.)
   var c=Color("2a9c92").lerp(Color("e5a84c"),clampf((h-17.)/43.,0.,1.))
   var shade=clampf((east-h+south-h)*.045,-.35,.35)
   c=c.darkened(-shade) if shade<0. else c.lightened(shade)
   c.a=.32 if h>17.4 else .06
   if contour and h>17.4:
    c=c.darkened(.34)
    c.a=.56
   var k=(y*R+x)*4
   pixels[k]=roundi(c.r*255.)
   pixels[k+1]=roundi(c.g*255.)
   pixels[k+2]=roundi(c.b*255.)
   pixels[k+3]=roundi(c.a*255.)
 var image=Image.create_from_data(R,R,false,Image.FORMAT_RGBA8,pixels)
 relief_overlay=ImageTexture.create_from_image(image)
 return relief_overlay

func asset(name:String):
 return ("res://" if grid.is_empty() else "res://relief31/")+name

func stream(p:Vector2,q:int):
 if grid.is_empty():return
 var c=Vector2i(((p-ORIGIN)/SIZE).floor())
 if c==last and detail==q:return
 last=c
 detail=q
 var radius=2 if q<2 else 3
 for k in tiles.keys():
  var d=(k-c).abs()
  if maxi(d.x,d.y)>radius or tiles[k].get_meta("near")!=(maxi(d.x,d.y)<=1):
   tiles[k].queue_free()
   tiles.erase(k)
 for i in range(-radius,radius+1):
  for j in range(-radius,radius+1):
   var k=c+Vector2i(i,j)
   if tiles.has(k) or k.x<0 or k.y<0 or k.x>=96 or k.y>=96:continue
   make(k,maxi(absi(i),absi(j))<=1)

func make(k:Vector2i,close:bool):
 var a=[]
 a.resize(Mesh.ARRAY_MAX)
 var verts=PackedVector3Array()
 var uv=PackedVector2Array()
 var normals=PackedVector3Array()
 var idx=PackedInt32Array()
 var start=k*16
 for j in 17:
  for i in 17:
   var at=start+Vector2i(i,j)
   var pt=ORIGIN+Vector2(at)*STEP
   var h=level(at.y*N+at.x)
   verts.append(Vector3(pt.x,h-.045,pt.y))
   uv.append(Vector2(at)/(N-1))
   normals.append(ground_normal(at.x,at.y))
 # Keep the entire boundary at full resolution, even for coarse neighbours.
 for j in range(0,16,2):
  for i in range(0,16,2):
   var n=j*17+i
   if close:
    for t in [n,n+1,n+17,n+18]:
     idx.append_array(PackedInt32Array([t,t+1,t+17,t+17,t+1,t+18]))
   else:
    var rim=[n]
    if j==0:rim.append(n+1)
    rim.append(n+2)
    if i==14:rim.append(n+19)
    rim.append(n+36)
    if j==14:rim.append(n+35)
    rim.append(n+34)
    if i==0:rim.append(n+17)
    for r in rim.size():idx.append_array(PackedInt32Array([n+18,rim[r],rim[(r+1)%rim.size()]]))
 a[Mesh.ARRAY_VERTEX]=verts
 a[Mesh.ARRAY_NORMAL]=normals
 a[Mesh.ARRAY_TEX_UV]=uv
 a[Mesh.ARRAY_INDEX]=idx
 var obj=MeshInstance3D.new()
 obj.mesh=ArrayMesh.new()
 obj.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 obj.material_override=paint
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(obj)
 obj.set_meta("near",close)
 tiles[k]=obj
 if close:obj.create_trimesh_collision()

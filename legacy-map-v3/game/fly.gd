extends Camera3D
var stream=preload("res://stream.gd").new()
var map=preload("res://map.gd").new()
var data
var body=CharacterBody3D.new()
var walking=false
var car=false
var speed=0.0
var rail=null
var forward=1
var offset=0.0
var lines=[]
var ready_to_walk=false
func nearest_rail():
    var dist=INF
    for line in lines:
        var d=line.get_closest_offset(position)
        var v=position.distance_squared_to(line.sample_baked(d))
        if v<dist:
            rail=line
            offset=d
            dist=v
    forward=1
    walking=false
    car=false
    speed=0
func next_segment():
    var last_point=rail.sample_baked(offset)
    var tangent=(last_point-rail.sample_baked(offset-forward*2)).normalized()
    var best=-0.2
    var choice=null
    var sign_dir=1
    for line in lines:
        if line==rail:continue
        for sign_value in [-1,1]:
            var begin=0.0 if sign_value==1 else line.get_baked_length()
            var pt=line.sample_baked(begin)
            if pt.distance_to(last_point)>.4:continue
            var dot=tangent.dot((line.sample_baked(begin+sign_value*2)-pt).normalized())
            if dot>best:
                best=dot
                choice=line
                sign_dir=sign_value
    if choice==null:
        speed=0
        forward=-forward
    else:
        rail=choice
        forward=sign_dir
        offset=0.0 if forward==1 else rail.get_baked_length()
func ride(dt):
    speed=clamp(speed+axis(KEY_W,KEY_S)*dt*6,0,30)
    if Input.is_key_pressed(KEY_SPACE):speed=0
    offset+=dt*speed*forward
    if offset>rail.get_baked_length() or offset<0:
        offset=clamp(offset,0,rail.get_baked_length())
        next_segment()
    position=rail.sample_baked(offset)+Vector3.UP*2.85
    var dv=rail.sample_baked(offset+4*forward)-rail.sample_baked(offset-1.0*forward)
    if dv.length()>.01:look_at(position+dv)
func leave():
    rail=null
    car=false
    walking=false
    speed=0
var day=0
var wet=false
var quality=1
var timer=0.
var search=LineEdit.new()
var results=ItemList.new()
var matches=[]
var rain=CPUParticles3D.new()
var env=Environment.new()
var surfaces=[]
var road_materials=[]
var start=Time.get_ticks_msec()
@onready var sun=get_node("../Sun")
@onready var hud=get_node("../Label")
func view(i):
    leave()
    walking=false
    position=[Vector3(530,409,530),Vector3(-1441,31,-580),Vector3(590,93,-258),Vector3(0,11500,6800),Vector3(51,17,-79),Vector3(-1316,15,-610),Vector3(-263,81,62),Vector3(1110,96,-1445),Vector3(-1520,70,-802)][i]
    look_at([Vector3(95,5,0),Vector3(-1431,9,-612),Vector3(510,7,-425),Vector3(0,0,-3000),Vector3(97,30,-124),Vector3(-1382,18,-637),Vector3(-300,10,8),Vector3(1073,10,-1543),Vector3(-1547,10,-871)][i])
func _ready():
    view(0)
    if FileAccess.file_exists("res://overrides.json"):
        for o in JSON.parse_string(FileAccess.get_file_as_string("res://overrides.json")):
            var file="res://models/"+o.file
            if ResourceLoader.exists(file):
                var model=load(file).instantiate()
                get_node("../City").add_child(model)
                model.position=Vector3(o.x,o.y,o.z)
                model.rotation_degrees.y=o.yaw
                model.scale=Vector3.ONE*o.scale
                for part in model.find_children("*","MeshInstance3D",true,false):part.create_trimesh_collision()
            else:push_warning("Нет модели "+file)
    data=JSON.parse_string(FileAccess.get_file_as_string("res://index.json"))
    get_parent().add_child.call_deferred(stream)
    stream.setup(data.cells)
    var pathroot=Node3D.new()
    pathroot.name="Железная дорога"
    add_child(pathroot)
    pathroot.top_level=true
    pathroot.global_transform=Transform3D.IDENTITY
    for item in data.tracks:
        var path=Path3D.new()
        path.curve=Curve3D.new()
        for v in item[1]:path.curve.add_point(Vector3(v[0],v[1],v[2]))
        path.name="Путь_"+str(int(item[0]))
        pathroot.add_child(path,true)
        lines.append(path.curve)
    var shape=CollisionShape3D.new()
    shape.shape=CapsuleShape3D.new()
    shape.shape.radius=.29
    shape.shape.height=1.8
    body.add_child(shape)
    body.floor_snap_length=.45
    body.safe_margin=.015
    get_parent().add_child.call_deferred(body)
    for obj in get_node("../City").find_children("*","MeshInstance3D",true,false):
        var key=str(obj.name)
        if key=="Water":
            var water=ShaderMaterial.new()
            water.shader=preload("res://water.gdshader")
            obj.material_override=water
        if key in ["Paint","Glass","Rails","Curb","Steel","Recess","Copper","Limestone"]:
            obj.visibility_range_end=2400
        if key in ["Streets","Bridges","Paths"]:
            road_materials.append(obj.mesh.surface_get_material(0))
        if key in ["Ground","Forest","Parks","Urban","Brick","Stone","Panel","Houses","Tower","Church","Roof","RedRoof","Walls","Bridges","Piers","Steel"]:
            surfaces.append(obj)
    for part in get_node("../Urban").find_children("*","MeshInstance3D",true,false):
        if part.name in ["Platform","Lot","Plaza","Pitch","Play","CarBlue","CarRed","Graphite","Ivory","SteelGrey","Tint","Wood","Amber"]:
            surfaces.append(part)
    print("Дополнительные слои ",get_node("../Urban").get_child_count())
    var sky=Sky.new()
    sky.sky_material=ProceduralSkyMaterial.new()
    env.sky=sky
    env.background_mode=Environment.BG_SKY
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color(.82,.88,1)
    env.fog_enabled=true
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    environment=env
    add_child(rain)
    rain.amount=1400
    rain.lifetime=1
    rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
    rain.emission_box_extents=Vector3(12,1,12)
    rain.direction=Vector3(.1,-1,0)
    rain.initial_velocity_min=17
    rain.initial_velocity_max=21
    rain.spread=3
    rain.mesh=BoxMesh.new()
    rain.mesh.size=Vector3(.009,.31,.009)
    rain.visibility_aabb=AABB(Vector3(-20,-40,-20),Vector3(40,70,40))
    atmosphere()
    map.camera=self
    map.size=Vector2(232,232)
    map.clip_contents=true
    add_child(map)
    add_child(search)
    add_child(results)
    search.placeholder_text="Введите улицу, номер дома или название места"
    search.position=Vector2(18,156)
    search.size=Vector2(525,42)
    results.position=Vector2(18,201)
    results.size=Vector2(525,340)
    search.visible=false
    results.visible=false
    results.item_activated.connect(jump)
    search.text_changed.connect(filter_places)
    search.text_submitted.connect(func(_value):jump(0))
    print("Слои ",get_node("../City").get_child_count()," | Пути ",pathroot.get_child_count()," | Подготовка мс ",Time.get_ticks_msec()-start)
    call_deferred("collide")
func collide():
    for obj in surfaces:
        var fixed=StaticBody3D.new()
        var col=CollisionShape3D.new()
        col.shape=obj.mesh.create_trimesh_shape()
        col.shape.backface_collision=true
        fixed.add_child(col)
        obj.add_child(fixed)
        await get_tree().process_frame
    for key in ["Streets","Paths"]:
        var road=get_node_or_null("../City/"+key)
        if road:
            var arr=road.mesh.surface_get_arrays(0)
            var v=arr[Mesh.ARRAY_VERTEX]
            var ids=arr[Mesh.ARRAY_INDEX]
            var normals=arr[Mesh.ARRAY_NORMAL]
            var tris=PackedVector3Array()
            for j in range(0,ids.size(),3):
                if abs(normals[ids[j]].y)>.6:
                    tris.append(v[ids[j]])
                    tris.append(v[ids[j+1]])
                    tris.append(v[ids[j+2]])
            var col=CollisionShape3D.new()
            var shape=ConcavePolygonShape3D.new()
            shape.set_faces(tris)
            shape.backface_collision=true
            col.shape=shape
            var fixed=StaticBody3D.new()
            fixed.add_child(col)
            road.add_child(fixed)
            surfaces.append(road)
            await get_tree().process_frame
    ready_to_walk=true
    print("Коллизии ",surfaces.size()," | мс ",Time.get_ticks_msec()-start)
func filter_places(q):
    results.clear()
    matches=[]
    for p in (data.places if q.is_empty() else data.places+data.addresses):
        if q.is_empty() or p[0].to_lower().replace("ё","е").contains(q.to_lower().replace("ё","е")):
            matches.append(p)
            results.add_item(p[0])
            if matches.size()>=120:break
func jump(idx):
    if idx<0 or idx>=matches.size():return
    var p=matches[idx]
    leave()
    walking=false
    position=Vector3(p[1],100,-p[2]+65)
    look_at(Vector3(p[1],8,-p[2]))
    search.hide()
    results.hide()
func atmosphere():
    sun.rotation_degrees=Vector3([-44,-10,-26][day],-42,0)
    sun.light_energy=[1.12,.78,.045][day]*(.52 if wet else 1.)
    sun.light_color=[Color("fff1d9"),Color("ff9655"),Color("adceff")][day]
    env.ambient_light_energy=[.56,.36,.115][day]
    env.background_energy_multiplier=[.87,.42,.043][day]
    env.fog_density=.00024 if wet else .000038
    env.fog_light_color=[Color("b1c9de"),Color("e4a181"),Color("132037")][day]
    stream.brighten(day==2)
    rain.emitting=wet
    for mat in road_materials:
        if mat is StandardMaterial3D:mat.roughness=.24 if wet else 1.
func _input(e):
    if e is InputEventKey and e.pressed and not e.echo:
        if e.keycode==KEY_ESCAPE:
            search.hide()
            results.hide()
            Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
            return
        if search.visible:return
        if e.keycode>=KEY_1 and e.keycode<=KEY_9:view(e.keycode-KEY_1)
        match e.keycode:
            KEY_P:
                if rail!=null:leave()
                else:nearest_rail()
            KEY_F,KEY_C:
                if not ready_to_walk:return
                var new_car=e.keycode==KEY_C
                walking=not walking or new_car!=car
                rail=null
                speed=0
                car=walking and new_car
                if walking:
                    var query=PhysicsRayQueryParameters3D.create(Vector3(position.x,150,position.z),Vector3(position.x,-20,position.z))
                    query.exclude=[body.get_rid()]
                    var hit=get_world_3d().direct_space_state.intersect_ray(query)
                    body.position=(hit.position if hit else position)+Vector3.UP*1.12
                    body.velocity=Vector3.ZERO
                    rotation.x=0.
            KEY_M:
                search.show()
                results.show()
                search.clear()
                filter_places("")
                search.grab_focus()
                Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
            KEY_T:
                day=(day+1)%3
                atmosphere()
            KEY_R:
                wet=not wet
                atmosphere()
            KEY_G:
                quality=(quality+1)%3
                stream.radius=quality
                stream.last=Vector2i(999,999)
                sun.shadow_enabled=quality>0
                get_viewport().scaling_3d_scale=[.7,.9,1.][quality]
    if search.visible:return
    if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT:
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if e.pressed else Input.MOUSE_MODE_VISIBLE
    if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        rotation.y-=e.relative.x*.003
        rotation.x=clamp(rotation.x-e.relative.y*.003,-1.56,1.56)
func axis(a,b):
    if search.visible:return 0
    return int(Input.is_physical_key_pressed(a))-int(Input.is_physical_key_pressed(b))
func _physics_process(dt):
    var fast=Input.is_key_pressed(KEY_SHIFT)
    var dir=Vector3(axis(KEY_D,KEY_A),0,axis(KEY_S,KEY_W)).normalized()
    if rail!=null:
        ride(dt)
    elif walking:
        var vel=dir.rotated(Vector3.UP,rotation.y)*(8.0 if fast else 4.2)
        if car:
            var turn=axis(KEY_A,KEY_D)
            speed=move_toward(speed,axis(KEY_W,KEY_S)*25.0,dt*(25.0 if Input.is_key_pressed(KEY_SPACE) else 6.0))
            if Input.is_key_pressed(KEY_SPACE):speed=move_toward(speed,0,dt*48)
            rotation.y+=dt*turn*clamp(speed/4.0,-1.,1.)*1.35
            vel=Vector3.FORWARD.rotated(Vector3.UP,rotation.y)*speed
        body.velocity.x=vel.x
        body.velocity.z=vel.z
        body.velocity.y-=dt*16
        if not car and body.is_on_floor() and Input.is_key_pressed(KEY_SPACE):body.velocity.y=5.0
        body.move_and_slide()
        position=body.position+Vector3.UP*.74
    else:
        position+=(basis*dir+Vector3.UP*axis(KEY_E,KEY_Q))*dt*(450 if fast else 26)
    rain.global_position=position+Vector3.UP*10
    rain.global_rotation=Vector3.ZERO
func _process(dt):
    stream.tick(position)
    timer-=dt
    if timer<=0:
        timer=.35
        map.position=Vector2(get_viewport().get_visible_rect().size.x-250,18)
        map.queue_redraw()
        hud.text="ВЕЛИКИЙ НОВГОРОД   /   "+("Поезд" if rail!=null else "Авто" if car else "Пешком" if walking else "Полёт")+"   /   "+map.street+"\n1–9   виды     M   поиск     F   пешком    C   авто    P   поезд     ПКМ   обзор     WASD   движение     Q/E   высота\nT   время     R   дождь     G   качество "+str(quality+1)+"     Shift   ускорение     Пробел   прыжок\n%d кадр/с   •   %d секторов   •   %d деталей\n© OpenStreetMap contributors (ODbL)   ·   Copernicus DEM GLO-30" % [Engine.get_frames_per_second(),stream.loaded.size(),stream.total]

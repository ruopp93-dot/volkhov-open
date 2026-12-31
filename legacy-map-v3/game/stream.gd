extends Node3D
var library = {}
var loaded = {}
var jobs = {}
var available = {}
var desired = {}
var radius = 1
var last = Vector2i(999,999)
var total = 0
var night = false
var colors = {"tie":"958e82","wood":"74472e","pole":"555f63","canopy":"bbb7ae","door":"483f38","paint":"fff4db","balcony":"a6b0bd","warm":"506170","pane":"395065","trunk":"554131","oak":"567640","birch":"7b9446","pine":"315e46","box":"40514d","red":"be382b","light":"f9e3ac"}
func setup(cells):
    for c in cells:
        available[Vector2i(c[0],c[1])] = true
    for k in colors:
        var mesh: PrimitiveMesh
        if k in ["oak","birch"]:
            mesh = SphereMesh.new()
            mesh.radial_segments = 7
            mesh.rings = 4
            mesh.height = 1
        elif k in ["pine","trunk"]:
            mesh = CylinderMesh.new()
            mesh.radial_segments = 7
            mesh.top_radius = 0.02 if k == "pine" else 0.35
            mesh.height = 1
        else:
            mesh = BoxMesh.new()
        var mat = StandardMaterial3D.new()
        mat.albedo_color = Color(colors[k])
        if k in ["pane","warm"]:
            mat.roughness = 0.19
            mat.metallic = 0.31
        if k in ["oak","pine","birch"]:
            var wind = ShaderMaterial.new()
            wind.shader = preload("res://wind.gdshader")
            wind.set_shader_parameter("tint",mat.albedo_color)
            mesh.material = wind
        else:
            mesh.material = mat
        library[k] = mesh
func brighten(value):
    night = value
    for k in ["warm","light"]:
        var mat = library[k].material
        mat.emission = Color("ffc47a")
        mat.emission_energy_multiplier = 2 if k == "light" else 0.85
        mat.emission_enabled = night
func load_cell(key):
    var obj = JSON.parse_string(FileAccess.get_file_as_string("res://cells/%d_%d.json" % [key.x,key.y]))
    var result = {}
    if obj is Dictionary:
        for k in obj:
            var arr = PackedFloat32Array()
            for b in obj[k]:
                var co = cos(b[3])
                var si = sin(b[3])
                arr.append_array(PackedFloat32Array([co*b[4],0,si*b[6],b[0]-key.x*300,0,b[5],0,b[1],-si*b[4],0,co*b[6],b[2]+key.y*300]))
            result[k] = arr
    return result
func tick(p):
    var cell = Vector2i(floor(p.x/300.0),floor(-p.z/300.0))
    if p.y>1300: cell = Vector2i(-200,-200)
    if last != cell:
        last = cell
        desired.clear()
        for d in range(radius+1):
            for i in range(-d,d+1):
                for j in range(-d,d+1):
                    var key = cell+Vector2i(i,j)
                    if available.has(key): desired[key]=true
        for key in loaded.keys():
            if not desired.has(key):
                total -= loaded[key].get_meta("count")
                loaded[key].queue_free()
                loaded.erase(key)
    for key in jobs.keys():
        if jobs[key].is_alive(): continue
        var data = jobs[key].wait_to_finish()
        jobs.erase(key)
        if not desired.has(key): continue
        var node = Node3D.new()
        node.position = Vector3(key.x*300,0,-key.y*300)
        add_child(node)
        loaded[key]=node
        var count = 0
        for k in data:
            var obj = MultiMeshInstance3D.new()
            var mm = MultiMesh.new()
            mm.transform_format = MultiMesh.TRANSFORM_3D
            mm.mesh = library[k]
            mm.instance_count = int(data[k].size()/12)
            mm.buffer = data[k]
            obj.multimesh = mm
            count += mm.instance_count
            obj.visibility_range_end = 780 if k in ["pine","oak","trunk","birch"] else 400
            node.add_child(obj)
        node.set_meta("count",count)
        total+=count
        break
    for key in desired:
        if jobs.size()>=2: break
        if not loaded.has(key) and not jobs.has(key):
            var th = Thread.new()
            jobs[key] = th
            th.start(load_cell.bind(key))
func _exit_tree():
    for t in jobs.values(): t.wait_to_finish()

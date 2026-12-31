extends SceneTree
func _initialize():
    call_deferred("test")
func test():
    var scene=load("res://Main.tscn").instantiate()
    root.add_child(scene)
    var cam=scene.get_node("Camera")
    for f in range(65):await process_frame
    print("Sectors: ",cam.stream.loaded.size()," objects ",cam.stream.total)
    for k in [KEY_5,KEY_R,KEY_T,KEY_T,KEY_G,KEY_M]:
        var event=InputEventKey.new()
        event.pressed=true
        event.keycode=k
        cam._input(event)
    cam.filter_places("Софийский собор")
    print("Search: ",cam.matches.size())
    cam.jump(0)
    cam.view(4)
    var event=InputEventKey.new()
    event.pressed=true
    event.keycode=KEY_F
    cam._input(event)
    for f in range(100):await physics_frame
    print("Ground: ",cam.body.is_on_floor()," pos ",cam.position," detail ",cam.stream.total)
    event.keycode=KEY_C
    cam._input(event)
    for i in range(12):await physics_frame
    print("Car ",cam.car," touching ground ",cam.body.is_on_floor())
    cam.nearest_rail()
    cam.speed=15
    for i in range(10):await physics_frame
    print("Track ",cam.position," speed ",cam.speed)
    for i in [6,7,8]:
        cam.view(i)
        for f in range(25):await physics_frame
        print("View ",i+1, " sectors ",cam.stream.loaded.size()," detail ",cam.stream.total)
    cam.view(3)
    for f in range(10):await process_frame
    print("Far: ",cam.stream.loaded.size())
    for obj in scene.get_node("City").get_children():
        if obj is MeshInstance3D and obj.name in ["Brick","Stone","Streets"]:print(obj.name," texture ",obj.mesh.surface_get_material(0).albedo_texture)
    quit()

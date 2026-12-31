extends Control
var camera
var nearby=[]
var at=Vector2.INF
var street=""
func _draw():
    if not camera:return
    var p=Vector2(camera.position.x,-camera.position.z)
    if p.distance_to(at)>70:
        at=p
        nearby=[]
        for r in camera.data.streets:
            for a in r[1]:
                if abs(a[0]-p.x)<850 and abs(a[1]-p.y)<850:
                    nearby.append(r)
                    break
    var mid=Vector2(116,116)
    draw_rect(Rect2(0,0,232,232),Color("142734ed"))
    var best=160.0
    street=""
    for r in nearby:
        var prev=null
        for a in r[1]:
            var q=Vector2(a[0],a[1])-p
            if prev!=null:
                var dist=Geometry2D.get_closest_point_to_segment(Vector2.ZERO,prev,q).length()
                if dist<best:
                    best=dist
                    street=r[0]
                draw_line(mid+prev*Vector2(.23,-.23),mid+q*Vector2(.23,-.23),Color("84aab8"),1.8,true)
            prev=q
    for b in camera.data.places:
        var q=Vector2(b[1],b[2])-p
        if q.length()<700:draw_circle(mid+q*Vector2(.23,-.23),3,Color("d7b26d"))
    var rot=-camera.rotation.y
    draw_colored_polygon(PackedVector2Array([mid+Vector2(0,-11).rotated(rot),mid+Vector2(-7,8).rotated(rot),mid+Vector2(7,8).rotated(rot)]),Color.WHITE)
    draw_string(ThemeDB.fallback_font,Vector2(9,21),"С ↑",HORIZONTAL_ALIGNMENT_LEFT,-1,15)

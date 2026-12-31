extends Node2D
const GOLD=Color("#ffbd63")
const MINT=Color("#74e0cc")
const INK=Color("#0b101cf5")
const WHITE=Color("#eeeada")
var NAMES=["Кофейня Леры","Пекарня","Цветочная","Книжная лавка"]
var GOODS=["Два капучино","Пироги с яблоком","Букет для мамы","Сборник легенд"]
var DEST=["Гостиный двор","Кремлёвский парк","Софийская площадь","Набережная"]
var FEES=[350,420,530,480]
var shops=[Vector2(1240,1536),Vector2(1990,1380),Vector2(1970,1760),Vector2(1380,1255)]
var ends=[Vector2(1750,1740),Vector2(1370,1360),Vector2(1160,1430),Vector2(1770,1590)]
var hero=Vector2(1590,1684)
var cam=hero
var z=7.0
var goal=z
var size=Vector2(1280,720)
var mat=ShaderMaterial.new()
var grid=AStarGrid2D.new()
var route=PackedVector2Array()
const Phone=preload("res://phone.gd")
var phone=Phone.new()
var mobile=Phone.enabled()
var job=-1
var loaded=false
var cash=0
var notice=""
var timer=0.0
var hits=[]
var clock=0.0
var moving=false
var facing=1
var bonus=true
var font=ThemeDB.fallback_font


func _ready():
 add_child(phone)
 if get_tree().has_meta("quay_cash"):
  cash=get_tree().get_meta("quay_cash")
  goal=.075
  z=goal
 var bg=ColorRect.new()
 bg.material=mat
 mat.shader=preload("res://ascii.gdshader")
 mat.set_shader_parameter("street",preload("res://street.png"))
 mat.set_shader_parameter("city",preload("res://city.png"))
 mat.set_shader_parameter("glyphs",preload("res://type.png"))
 bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
 bg.show_behind_parent=true
 bg.name="World"
 add_child(bg)
 grid.region=Rect2i(430,515,680,510)
 grid.cell_size=Vector2(2,2)
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 var ground=preload("res://ground.png").get_image()
 if ground.is_compressed(): ground.decompress()
 for y in range(515,1025):
  for x in range(430,1110):
   var c=ground.get_pixel(x*2,y*2)
   if c.b8==60 or c.r8==133:
    grid.set_point_solid(Vector2i(x,y))
   elif c.r8<80: grid.set_point_weight_scale(Vector2i(x,y),2.5)
 hero=snap_point(hero)
 for i in 4:
  shops[i]=snap_point(shops[i])
  ends[i]=snap_point(ends[i])

 setup_catalog()
 if mobile:
  phone.setup(true)
  directory.text="Заведения  ·  "+str(VENUES.size())
  directory.custom_minimum_size.y=60
  list.add_theme_constant_override("v_separation",15)
  order.custom_minimum_size.y=54

func free_at(p:Vector2):
 var cell=Vector2i((p/2).round())
 return grid.is_in_boundsv(cell) and not grid.is_point_solid(cell)

func snap_point(p:Vector2):
 for r in 40:
  for a in 24:
   var q=(p+Vector2.RIGHT.rotated(a*PI/12)*r).snapped(Vector2(2,2))
   if free_at(q): return q
 return p

func target()->Vector2:
 return ends[job] if loaded else shops[job]

func build_path():
 route=grid.get_point_path(Vector2i((hero/2).round()),Vector2i(target()/2))
 route.reverse()

func accept(i):
 job=i
 loaded=false
 bonus=true
 build_path()
 goal=6.5
 timer=0

func action():
 if job<0:
  goal=.075 if goal>1.3 else 7.
 elif hero.distance_to(target())<12:
  if loaded:
   cash+=FEES[job]+(100 if bonus else 0)
   notice="Доставлено  +%d ₽"%[FEES[job]+(100 if bonus else 0)]
   if job==0: notice+="   /   Саня оставил конверт от клиента №53"
   timer=5
   job=-1
   loaded=false
   route.clear()
  else:
   loaded=true
   build_path()
   notice="Заказ в сумке   /   Следуй к бирюзовой метке"
   timer=3

func _input(e):
 if catalog.visible:
  if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
   catalog.hide()
  return
 if job<0 and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_R:
  show_catalog()
  get_viewport().set_input_as_handled()
  return
 if e is InputEventMouseButton and e.pressed:
  if e.button_index==MOUSE_BUTTON_WHEEL_UP: goal*=1.43
  if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: goal/=1.43
  if mobile and e.position.y>=605: return
  if e.button_index==MOUSE_BUTTON_LEFT:
   for index in range(hits.size()-1,-1,-1):
    var item=hits[index]
    if item[0].has_point(e.position):
     accept(item[1])
     return
 if e is InputEventMagnifyGesture: goal*=e.factor
 if e is InputEventKey and e.pressed and not e.echo:
  match e.physical_keycode:
   KEY_M: goal=.075 if goal>1.3 else 7.
   KEY_E,KEY_ENTER: action()
   KEY_ESCAPE:
    if not loaded:
     job=-1
     route.clear()
     goal=.075
   KEY_EQUAL,KEY_KP_ADD: goal*=1.5
   KEY_MINUS,KEY_KP_SUBTRACT: goal/=1.5
   KEY_1,KEY_2,KEY_3,KEY_4:
    if z<1.3 and job<0: accept(e.physical_keycode-KEY_1)
 goal=clampf(goal,.056,38.)

func _process(dt):
 size=get_viewport_rect().size
 $World.size=size
 directory.visible=job<0 and not catalog.visible
 directory.position=Vector2(size.x/2-126,28)
 if mobile:
  phone.visible=not catalog.visible
  phone.sync_city(job,loaded,job>=0 and hero.distance_to(target())<12,z<1.3)
 if catalog.visible:
  catalog.position=(size-catalog.size)/2
  return
 clock+=dt
 timer-=dt
 var old=hero
 var dir=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
 dir+=Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
 if mobile:
  dir+=Vector2(int(phone.held("right"))-int(phone.held("left")),int(phone.held("down"))-int(phone.held("up")))
 if dir.length()>0:
  var offset=dir.normalized()*minf(1.75,dt*36)
  if free_at(hero+Vector2(offset.x,0)): hero.x+=offset.x
  if free_at(hero+Vector2(0,offset.y)): hero.y+=offset.y
  if job>=0: route.clear()
 elif job>=0:
  if route.is_empty() and hero.distance_to(target())>1: build_path()
  if Input.is_key_pressed(KEY_SPACE) or phone.held("auto"):
   var travel=dt*56
   while travel>0 and not route.is_empty():
    var next=route[-1]
    var dist=hero.distance_to(next)
    hero=hero.move_toward(next,travel)
    travel-=dist
    if hero==next: route.resize(route.size()-1)
 moving=hero!=old
 if absf(hero.x-old.x)>.01: facing=1 if hero.x>old.x else -1
 if loaded and moving and z<1.3 and goal<1.3: bonus=false
 z=exp(lerpf(log(z),log(goal),1-exp(-dt*9)))
 cam=Vector2(2048,2048).lerp(Vector2(1540,1520),smoothstep(.056,.18,z)).lerp(hero,smoothstep(.48,1.8,z))
 cam.y-=6.4*smoothstep(2.,16.,z)
 mat.set_shader_parameter("center",cam)
 mat.set_shader_parameter("zoom",z)
 mat.set_shader_parameter("hero",hero)
 mat.set_shader_parameter("screen",size)
 queue_redraw()

func to_screen(p:Vector2)->Vector2:
 return size/2+(p-cam)*z

func label(p,s,n=16,col=WHITE):
 draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,col)

func card(rect,col=INK):
 draw_rect(rect,col)
 draw_rect(rect,Color("#475062"),false,1)

const Courier=preload("res://courier.gd")
func rider():
 var p=to_screen(hero)
 if z<2:
  draw_circle(p,10,INK)
  draw_circle(p,6,MINT)
  return
 var stride=sin(clock*12.) if moving else 0.
 var u=z*.277
 draw_set_transform(p-Vector2(0,23*u),0,Vector2(u*.77,u))
 for radius in range(39,20,-1):
  draw_circle(Vector2.ZERO,radius,Color(.012,.017,.041,.105))
 draw_set_transform(p,0,Vector2(u,u*.24))
 draw_circle(Vector2.ZERO,11,Color(.005,.009,.02,.72))
 var rows=Courier.BODY+(Courier.STEP if abs(stride)>.65 else Courier.LEGS)
 draw_set_transform(p,0,Vector2.ONE*u/24.)
 for i in rows.size():
  var row=rows[i]
  var bounce=abs(stride)*.62 if i<33 else 0.
  for j in row.length():
   var code=row[j]
   if code==" ": continue
   if facing<0 and i>=20 and i<=24 and j>=4 and j<=10: code=row[14-j]
   var paint=Courier.PALETTE[code]
   var pos=Vector2((j-20)*15*facing-8,(i-46-bounce)*24)
   draw_rect(Rect2(pos-Vector2(1,21),Vector2(17,25)),Color(paint[1]).darkened(.68))
   label(pos,paint[0],22,Color(paint[1]))
 draw_set_transform(Vector2.ZERO)

func _draw():
 hits.clear()
 var overview=z<1.3
 if job>=0 and route.size()>1:
  var path=PackedVector2Array()
  for i in range(0,route.size(),2): path.append(to_screen(route[i]))
  if path.size()>1:
   draw_polyline(path,Color("#15182a"),5,true)
   draw_polyline(path,MINT if loaded else GOLD,2,true)
 rider()
 if z<.55:
  for item in [[Vector2(1320,1570),"КРЕМЛЬ"],[Vector2(2000,1860),"ТОРГОВАЯ СТОРОНА"],[Vector2(1600,2000),"В О Л Х О В"]]:
   var point=to_screen(item[0])
   if z>.27 and point.y>100 and point.y<size.y-100:
    label(point,item[1],13,WHITE)
  if z<.14:
   label(to_screen(Vector2(-690,485)),"ЗАПАДНЫЙ",14,WHITE)
   label(to_screen(Vector2(1760,-450)),"КОЛМОВО",14,WHITE)
   label(to_screen(Vector2(2000,3550)),"В О Л Х О В",14,MINT)
 if overview and job<0:
  for i in VENUES.size():
   var row=VENUES[i]
   var dot=to_screen(Vector2(row[2],row[3]))
   if dot.y<105 or dot.y>size.y-94: continue
   draw_circle(dot,3 if available.has(i) else 2,GOLD if available.has(i) else Color("#abb7c4aa"))
   if available.has(i) and z>.29:
    hits.append([Rect2(dot-Vector2(5,5),Vector2(10,10)),available[i]])
    if dot.distance_to(get_local_mouse_position())<5:
     card(Rect2(dot+Vector2(8,-30),Vector2(270,30)))
     label(dot+Vector2(14,-10),row[0].left(26),15,GOLD)
  for i in 4:
   var p=to_screen(shops[i]).clamp(Vector2(25,112),size-Vector2(25,100))
   var left=i==0 or i==3
   var pos=Vector2(38 if left else size.x-308,154 if i==1 or i==3 else size.y-254)
   var box=Rect2(pos,Vector2(270,95))
   var hover=box.has_point(get_local_mouse_position()) or p.distance_to(get_local_mouse_position())<15
   draw_line(p,pos+Vector2(270 if left else 0,48),GOLD if hover else Color("#ba9057"),1.5,true)
   draw_circle(p,13,INK)
   draw_circle(p,10,GOLD)
   label(p+Vector2(-4,5),str(i+1),14,INK)
   card(box,Color("#35302a") if hover else INK)
   draw_rect(Rect2(pos,Vector2(3,95)),GOLD)
   label(pos+Vector2(16,25),str(i+1)+"   "+NAMES[i],17,GOLD)
   label(pos+Vector2(16,50),GOODS[i]+"   ·   "+str(FEES[i])+" ₽",15)
   label(pos+Vector2(16,76),"→  "+DEST[i],14,MINT)
   hits.append([box,i])
   hits.append([Rect2(p-Vector2(13,13),Vector2(26,26)),i])
 if job>=0:
  var p=to_screen(target()).clamp(Vector2(38,110),size-Vector2(48,110))
  var color=MINT if loaded else GOLD
  draw_circle(p,14+sin(clock*4)*3,Color(color,.22))
  draw_circle(p,7,color)
  label(p+Vector2(-4,5),"!",14,INK)
  if hero.distance_to(target())>12:
   var angle=(target()-hero).angle()
   var tip=to_screen(hero)+Vector2.RIGHT.rotated(angle)*62
   for a in [-.5,.5]:draw_line(tip,tip-Vector2.RIGHT.rotated(angle+a)*13,color,3,true)
 card(Rect2(24,22,295,72))
 label(Vector2(41,47),"ВЕЛИКИЙ НОВГОРОД    /    53",13,GOLD)
 label(Vector2(41,78),"Через Волхов",24)
 card(Rect2(size.x-198,22,174,50))
 label(Vector2(size.x-181,54),"Смена    "+str(cash)+" ₽",18,GOLD)
 var hint="M   Карта и заказы      /      WASD   Движение      /      Колесо   Масштаб"
 if overview: hint="Выбери заказ мышью или клавишами 1–4     /     M   К курьеру"
 if job>=0:
  var near=hero.distance_to(target())<12
  var destination=DEST[job] if loaded else NAMES[job].left(21)
  hint=("E   Отдать заказ" if loaded else "E   Забрать заказ") if near else "Пробел   Следовать по маршруту     /     WASD   Вручную     /     M   Карта"
  var title=("Отдать   ·   " if loaded else "Забрать   ·   ")+destination+"   /   %d м"%int(hero.distance_to(target())*1.28)
  card(Rect2(size.x/2-222,22,444,70))
  label(Vector2(size.x/2-204,49),title,18)
  label(Vector2(size.x/2-204,78),("Бонус 100 ₽ за езду без карты" if bonus else "Обычная оплата") if loaded else ("Удерживай «Ехать» для движения" if mobile else "Esc   Отменить заказ"),14,GOLD)
 if timer>0:
  card(Rect2(size.x/2-305,size.y-160,610,44))
  label(Vector2(size.x/2-289,size.y-131),notice,16,MINT)
 if not mobile:
  card(Rect2(size.x/2-355,size.y-79,710,46))
  label(Vector2(size.x/2-337,size.y-50),hint,16)
 label(Vector2(16,size.y-10),"© OpenStreetMap contributors  ·  OpenFreeMap  ·  OpenMapTiles",12,Color("#bbc0cf"))
 label(Vector2(size.x-145,size.y-12),"× %.2f"%z,14,GOLD)

const VENUES=preload("res://venues.gd").DATA
var catalog=PanelContainer.new()
var directory=Button.new()
var search=LineEdit.new()
var list=ItemList.new()
var active_only=CheckBox.new()
var details=Label.new()
var order=Button.new()
var available={}
var selected=-1

func setup_catalog():
 for i in preload("res://venues.gd").REACHABLE:
  var row=VENUES[i]
  var point=Vector2(row[2],row[3])
  if not Rect2(860,1030,1360,1020).has_point(point): continue
  var pickup=snap_point(point)
  if not free_at(pickup): continue
  var dest=0 if pickup.x<1580 else 1
  var meal={"Кафе":"Кофе и десерт","Пекарня":"Свежая выпечка","Быстрое питание":"Комбо на двоих","Мороженое":"Два пломбира"}.get(row[1],"Обед на двоих")
  available[i]=shops.size()
  shops.append(pickup)
  ends.append(ends[dest])
  NAMES.append(row[0])
  DEST.append(DEST[dest])
  GOODS.append(meal)
  FEES.append(200+10*roundi(pickup.distance_to(ends[dest])/24.0))
 add_child(directory)
 directory.text="R    Заведения города   ·   "+str(VENUES.size())
 directory.custom_minimum_size=Vector2(252,43)
 directory.focus_mode=Control.FOCUS_NONE
 directory.pressed.connect(show_catalog)
 add_child(catalog)
 catalog.hide()
 catalog.custom_minimum_size=Vector2(720,580)
 var panel=StyleBoxFlat.new()
 panel.bg_color=INK
 panel.set_content_margin_all(20)
 catalog.add_theme_stylebox_override("panel",panel)
 var col=VBoxContainer.new()
 catalog.add_child(col)
 var top=HBoxContainer.new()
 col.add_child(top)
 var title=Label.new()
 title.text="Великий Новгород   /   Заведения"
 title.add_theme_font_size_override("font_size",23)
 title.modulate=GOLD
 title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 top.add_child(title)
 var close=Button.new()
 close.text="Закрыть" if mobile else "Закрыть   Esc"
 close.pressed.connect(catalog.hide)
 top.add_child(close)
 search.placeholder_text="Поиск по названию или типу заведения"
 search.clear_button_enabled=true
 col.add_child(search)
 active_only.text="Только доступные для доставки  ·  %d из %d"%[available.size(),VENUES.size()]
 col.add_child(active_only)
 list.size_flags_vertical=Control.SIZE_EXPAND_FILL
 list.custom_minimum_size.y=300
 col.add_child(list)
 details.modulate=MINT
 col.add_child(details)
 order.text="Принять заказ"
 col.add_child(order)
 list.item_selected.connect(choose_venue)
 active_only.toggled.connect(func(_value): refresh_list())
 search.text_changed.connect(func(_value): refresh_list())
 order.pressed.connect(func():
  if available.has(selected):
   catalog.hide()
   accept(available[selected]))
 var foot=Label.new()
 foot.text="© OpenStreetMap   ·   Меню и оплата придуманы для игры. Точки могли закрыться."
 foot.add_theme_font_size_override("font_size",13)
 col.add_child(foot)

func show_catalog():
 if job>=0: return
 catalog.show()
 refresh_list()
 search.grab_focus()

func refresh_list():
 list.clear()
 for i in VENUES.size():
  if active_only.button_pressed and not available.has(i): continue
  var row=VENUES[i]
  if not search.text.strip_edges().is_empty() and not (row[0]+" "+row[1]).to_lower().contains(search.text.strip_edges().to_lower()): continue
  var idx=list.add_item(("●   " if available.has(i) else "○   ")+row[0]+"    /    "+row[1])
  list.set_item_metadata(idx,i)
  if available.has(i): list.set_item_custom_fg_color(idx,GOLD)
 if list.item_count:
  list.select(0)
  list.ensure_current_is_visible()
  choose_venue(0)
 else:
  selected=-1
  details.text="Ничего не найдено"
  order.disabled=true

func choose_venue(idx):
 selected=list.get_item_metadata(idx)
 var row=VENUES[selected]
 order.disabled=not available.has(selected)
 if not order.disabled:
  var n=available[selected]
  details.text="%s   →   %s   ·   %d ₽"%[GOODS[n],DEST[n],FEES[n]]
 else:
  details.text="За пределами маршрутов    /    %.5f, %.5f"%[row[4],row[5]]

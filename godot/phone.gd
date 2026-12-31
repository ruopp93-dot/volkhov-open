extends CanvasLayer

var buttons={}
var city=false

static func enabled():
 return OS.has_feature("android") or "--touch-test" in OS.get_cmdline_user_args()

func button(id,title,x,w,callback=Callable()):
 var b=Button.new()
 b.name=id
 b.text=title
 b.position=Vector2(x,614)
 b.size=Vector2(w,78)
 b.focus_mode=Control.FOCUS_NONE
 b.add_theme_font_size_override("font_size",24)
 for state in ["normal","hover","pressed","disabled"]:
  var bg=StyleBoxFlat.new()
  bg.bg_color=Color("116b69ee") if state=="pressed" else Color("081422ec")
  bg.set_corner_radius_all(15)
  bg.set_border_width_all(2)
  bg.border_color=Color("f9bb59") if id=="use" else Color("668090")
  b.add_theme_stylebox_override(state,bg)
 if callback.is_valid(): b.pressed.connect(callback)
 add_child(b)
 buttons[id]=b

func held(id):
 return visible and buttons.has(id) and buttons[id].is_pressed()

func setup(is_city):
 city=is_city
 layer=5
 var game=get_parent()
 button("left","←",24,92)
 button("right","→",124,92)
 if city:
  button("up","↑",224,86)
  button("down","↓",318,86)
  button("auto","Ехать",416,133)
  button("cancel","Отмена",559,133,func(): send(KEY_ESCAPE))
 else:
  button("turn_l","↶",246,82)
  button("turn_r","↷",338,82)
  button("rain","Дождь",445,142,func(): game.toggle_effects())
 button("minus","−",710,76,func(): send(KEY_MINUS))
 button("plus","+",794,76,func(): send(KEY_EQUAL))
 button("map","Карта",891,138,func(): send(KEY_M))
 button("use","Заказ",1043,210,func(): send(KEY_E))

func send(code):
 var e=InputEventKey.new()
 e.physical_keycode=code
 e.keycode=code
 e.pressed=true
 get_parent()._input(e)

func sync_city(job,loaded,near,overview):
 buttons.auto.visible=job>=0
 buttons.cancel.visible=job>=0 and not loaded
 buttons.use.visible=job>=0
 buttons.use.disabled=not near
 buttons.use.text="Отдать" if loaded else "Забрать"
 buttons.map.text="Курьер" if overview else "Карта"

func sync_quay(stage,near):
 buttons.use.disabled=not near
 buttons.use.text=["Забрать","Отдать","Готово"][stage]
 buttons.use.visible=stage<2

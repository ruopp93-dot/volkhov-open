extends RefCounted

const SETTINGS="user://graphics14.cfg"
const TITLES=["Низкое","Среднее","Высокое","Ультра"]
const MAX_SCALE=[.70,.80,.90,1.]
const MIN_SCALE=[.55,.60,.65,.75]
const DISTANCE=[52.,66.,78.,96.]
const SHADOWS=[0,16,26,38]
const DETAIL=[9,16,25,34]

var quality=2
var active=2
var adaptive=true
var stats=false
var factor=1.
var count=0
var duration=0.
var slow=0
var fast=0
var cooldown=2.

func read_settings(path=SETTINGS):
 var config=ConfigFile.new()
 if config.load(path)!=OK:return
 quality=clampi(int(config.get_value("video","quality",2)),0,3)
 adaptive=bool(config.get_value("video","adaptive",true))
 stats=bool(config.get_value("video","stats",false))

func save_settings(path=SETTINGS):
 var config=ConfigFile.new()
 config.set_value("video","quality",quality)
 config.set_value("video","adaptive",adaptive)
 config.set_value("video","stats",stats)
 return config.save(path)

func apply(g):
 active=quality
 factor=MAX_SCALE[quality]
 configure(g)

func configure(g):
 var q=active
 var view=g.get_viewport()
 view.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
 view.scaling_3d_scale=factor
 view.mesh_lod_threshold=[2.5,1.8,1.35,1.][q]
 g.moon.shadow_enabled=q>0
 g.moon.directional_shadow_max_distance=maxf(1.,SHADOWS[q])
 g.moon.shadow_blur=[1.,1.,1.65,1.95][q]
 g.moon.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL if q<2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 RenderingServer.directional_soft_shadow_filter_set_quality([0,1,2,3][q])
 var env=g.camera.environment
 env.fog_enabled=true
 env.fog_mode=Environment.FOG_MODE_DEPTH
 env.fog_depth_begin=DISTANCE[q]*.19
 env.fog_depth_end=DISTANCE[q]*1.17
 env.fog_depth_curve=1.6
 env.fog_density=.54
 env.fog_light_color=Color("9694aa")
 env.fog_light_energy=.73
 env.fog_sky_affect=.0
 g.fx.set_shader_parameter("bloom",[.0,.38,.68,.85][q])
 g.grade_rect.visible=q>0
 g.city_mat.set_shader_parameter("detail_range",float(DETAIL[q]))
 g.imported.surface.set_shader_parameter("detail_range",float(DETAIL[q]))
 g.grove.set_range(g.get_tree(),DETAIL[q])
 g.last_fov=-1.
 g.previous_light_pos=Vector2.INF
 g.headlights.configure(q)
 for lamp in g.street_lights:lamp.hide()
 reset()

func reset():
 count=0
 duration=0.
 slow=0
 fast=0
 cooldown=2.

# Ignore resuming the app and require sustained pressure or headroom.
# A scale change reallocates the render target, so avoid oscillating.
func sample(dt):
 if not adaptive or dt<=0.:return false
 if dt>.5:
  reset()
  return false
 if cooldown>0.:
  cooldown-=dt
  return false
 duration+=dt
 count+=1
 if duration<1.:return false
 var fps=count/duration
 count=0
 duration=0.
 slow=slow+1 if fps<27. else 0
 fast=fast+1 if fps>37. else 0
 if slow<2 and fast<5:return false
 var previous=active
 var old=factor
 if slow>=2:
  if active>0 and (fps<21. or factor<=MIN_SCALE[active]+.001):
   # Skip intermediate shadow profiles on severe, sustained stalls.
   active=0 if fps<16. else active-1
   factor=clampf(minf(factor-.05,.60 if fps<16. else 1.),MIN_SCALE[active],MAX_SCALE[active])
  else:
   factor=maxf(MIN_SCALE[active],factor-.05)
 elif factor<MAX_SCALE[active]-.001:
  factor=minf(MAX_SCALE[active],factor+.05)
 elif active<quality and fps>44.:
  active+=1
  factor=clampf(factor,MIN_SCALE[active],MAX_SCALE[active])
 reset()
 return previous!=active or not is_equal_approx(old,factor)

func update(g,dt):
 var old=active
 if not sample(dt):return
 if old!=active:configure(g)
 else:g.get_viewport().scaling_3d_scale=factor

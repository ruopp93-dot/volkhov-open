import bpy,sys,os,json,math,mathutils
old=sys.argv[-1]=='old';root=os.getcwd();prefix='before' if old else 'after'
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
bpy.ops.import_scene.gltf(filepath=root+('/game/Novgorod.glb' if old else '/V2/game/Novgorod.glb'))
print('IMPORTED',flush=True)
sc.render.engine='CYCLES';sc.cycles.samples=5;sc.cycles.max_bounces=2;sc.cycles.use_denoising=False
sc.render.resolution_x=1152;sc.render.resolution_y=648;sc.render.resolution_percentage=100
sc.world=bpy.data.worlds.new('Небо');sc.world.use_nodes=True
bg=sc.world.node_tree.nodes.get('Background');bg.inputs[0].default_value=(.51,.69,1,1);bg.inputs[1].default_value=.67
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.rotation_euler=(.65,-.48,-.4);sun.data.energy=3.0;sun.data.angle=.045;sun.data.color=(1,.87,.7)
bpy.ops.object.camera_add();cam=bpy.context.object;sc.camera=cam;cam.data.clip_end=35000;cam.data.lens=34
sc.render.image_settings.file_format='JPEG';sc.render.image_settings.quality=93
sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast'
def place(a,b):
 cam.location=a;cam.rotation_euler=(mathutils.Vector(b)-cam.location).to_track_quat('-Z','Y').to_euler()
place((520,-530,405),(70,0,9))
if not old:
 exec(open('extras.py').read())
 bpy.context.preferences.filepaths.save_version=0; bpy.ops.file.pack_all()
 bpy.ops.wm.save_as_mainfile(filepath=root+'/V2/Novgorod.blend',compress=True)
for nm,eye,target in [('center',(520,-530,405),(70,0,9)),('cathedral',(51,79,16),(97,124,30)),('station',(-1316,610,13),(-1382,637,18)),('rail',(-1440,587,15),(-1432,611,10))]:
 place(eye,target);sc.render.filepath=root+'/V2/'+prefix+'-'+nm+'.jpg';bpy.ops.render.render(write_still=True)

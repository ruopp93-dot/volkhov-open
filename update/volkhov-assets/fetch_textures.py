import concurrent.futures, hashlib, io, json, pathlib, time, urllib.request
from PIL import Image,ImageOps,ImageDraw,ImageFont
BASE=pathlib.Path(__file__).parent;ROOT=BASE/'06_textures'; ROOT.mkdir(exist_ok=True)
headers={'User-Agent':'VolkhovAssetPack/1.0 (personal Godot courier game assets; credit Poly Haven)'}
items=[('01_asphalt','asphalt_01','Дорожный асфальт'),('02_road_cracks','road_damaged','Повреждённая дорога'),('03_paver','rectangular_paving','Тротуарная плитка'),('04_cobblestone','cobblestone_floor_01','Брусчатка центра'),('05_concrete','concrete','Бетон'),('06_entry_floor','terrazzo_tiles','Крошка и плитка подъездов'),('07_tile','brown_floor_tiles','Плитка магазина'),('08_brick','red_brick','Красный кирпич'),('09_kremlin_brick','medieval_red_brick','Старинная кирпичная кладка'),('10_panel_facade','precast_concrete_wall','Бетон панели'),('11_facade_tile','concrete_tile_facade','Фасадная облицовка'),('12_plaster','grey_plaster','Штукатурка'),('13_steel','rusty_metal','Ржавый металл'),('14_shutter','painted_metal_shutter','Металлическая дверь/рольставня'),('15_wood','dark_wooden_planks','Деревянные доски'),('16_grass','grass_ground','Трава'),('17_soil','park_dirt','Парковый грунт'),('18_gravel','gravel','Гравий'),('19_snow','snow_01','Зимний снег'),('20_bark','bark_brown_01','Кора деревьев'),('21_roof','grey_roof_01','Кровля'),('22_fabric','denim_fabric','Ткань одежды')]
def get(url):
 for n in range(3):
  try:
   return urllib.request.urlopen(urllib.request.Request(url,headers=headers),timeout=45).read()
  except Exception:
   if n==2:raise
   time.sleep(1+n)
data=json.loads(get('https://api.polyhaven.com/assets?t=textures'))
def task(item):
 folder,key,label=item;d=ROOT/folder;d.mkdir(exist_ok=True)
 try:
  m=json.loads(get('https://api.polyhaven.com/files/'+key));rec={'id':key,'label_ru':label,'title':data[key]['name'],'source':'https://polyhaven.com/a/'+key,'license':'CC0','authors':data[key].get('authors',{}),'dimensions_m':data[key].get('dimensions'),'maps':{},'asset_folder':folder}
  for map_type,name in [('Diffuse','albedo'),('nor_gl','normal'),('arm','orm')]:
   opts=m.get(map_type,{}).get('1k',{})
   if not opts:continue
   ext='jpg' if map_type=='Diffuse' else ('png' if 'png' in opts else 'jpg');info=opts[ext];raw=get(info['url']);assert hashlib.md5(raw).hexdigest()==info['md5']
   im=Image.open(io.BytesIO(raw));im.load();assert im.width>=512 and im.height>=512
   if map_type=='Diffuse':filename='albedo.jpg';(d/filename).write_bytes(raw)
   else:filename=name+'.webp';im.convert('RGB').save(d/filename,'WEBP',lossless=True,method=4)
   rec['maps'][name]={'file':filename,'size_px':[im.width,im.height],'original_url':info['url'],'original_md5':info['md5'],'output_sha256':hashlib.sha256((d/filename).read_bytes()).hexdigest(),'processing':'original JPEG' if name=='albedo' else 'lossless WebP conversion of supplied map'}
  if 'albedo' not in rec['maps']:raise ValueError('no albedo')
  if 'orm' not in rec['maps']:
   # Use exact original roughness/AO/metallic maps if offered; no fabricated AO map beyond neutral white.
   def gray(k,default):
    opt=m.get(k,{}).get('1k',{}); fmt='png' if 'png' in opt else 'jpg';meta=opt.get(fmt)
    if not meta:return Image.new('L',(1024,1024),default),None
    b=get(meta['url']);assert hashlib.md5(b).hexdigest()==meta['md5'];im=Image.open(io.BytesIO(b)).convert('L');return im.resize((1024,1024),Image.Resampling.LANCZOS),meta['url']
   ao,au=gray('AO',255);rough,ru=gray('Rough',180);metal,mu=gray('Metal',0);Image.merge('RGB',(ao,rough,metal)).save(d/'orm.webp','WEBP',lossless=True); rec['maps']['orm']={'file':'orm.webp','size_px':[1024,1024],'processing':'packed AO/Rough/Metal, neutral default if unavailable','source_urls':[au,ru,mu]}
  if 'normal' in rec['maps'] and 'orm' in rec['maps']:
   (d/'material.tres').write_text('[gd_resource type="ORMMaterial3D" load_steps=4 format=3]\n\n'+ '\n'.join(f'[ext_resource type="Texture2D" path="res://volkhov-assets/06_textures/{folder}/{rec["maps"][k]["file"]}" id="{i}"]' for i,k in enumerate(['albedo','normal','orm'],1))+'\n\n[resource]\nalbedo_texture = ExtResource("1")\nnormal_enabled = true\nnormal_texture = ExtResource("2")\norm_texture = ExtResource("3")\n',encoding='utf-8')
  (d/'metadata.json').write_text(json.dumps(rec,ensure_ascii=False,indent=2)); print('OK',folder,key,list(rec['maps']),flush=True);return rec
 except Exception as e:print('FAILED',folder,key,str(e),flush=True);return {'id':key,'label_ru':label,'asset_folder':folder,'error':str(e)}
with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:r=list(pool.map(task,items))
(ROOT/'manifest.json').write_text(json.dumps(r,ensure_ascii=False,indent=2)); good=[i for i in r if 'error' not in i];print('DONE',len(good),len(r),flush=True)
# Preview is a contact sheet of actual diffuse maps, not a generated texture.
w=1000;tile=200;cols=5;rows=(len(good)+cols-1)//cols;im=Image.new('RGB',(w,rows*225),'#172227');draw=ImageDraw.Draw(im);font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',14)
for i,r in enumerate(good):
 x=i%cols*tile;y=i//cols*225;tex=Image.open(ROOT/r['asset_folder']/'albedo.jpg').convert('RGB');im.paste(ImageOps.fit(tex,(190,190)),(x+5,y+5));draw.text((x+5,y+198),r['asset_folder'],font=font,fill='white')
im.save(ROOT/'preview.jpg',quality=90)

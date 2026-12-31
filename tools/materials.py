"""Pack albedo and normal XY + roughness maps from V3 for mobile."""
from PIL import Image,ImageOps
from io import BytesIO
import zipfile,sys
z=zipfile.ZipFile(sys.argv[1])
def read(name,kind,size):
    return Image.open(BytesIO(z.read('game/pbr/'+name+'_'+kind+'.jpg'))).convert('RGB').resize((size,size),Image.Resampling.LANCZOS)
relief=Image.new('RGB',(1024,1024),(128,128,220))
for i,name in enumerate('brick_wall_001 grey_plaster concrete_floor wood_plank_wall rusty_corrugated_iron clay_roof_tiles castle_brick_02_red white_plaster_02 asphalt_02 cobblestone_floor_02 grass_ground sandy_gravel'.split()):
    normal=read(name,'normal',256)
    relief.paste(Image.merge('RGB',(*normal.split()[:2],read(name,'orm',256).getchannel('G'))),(i%4*256,i//4*256))
relief.save('relief.jpg',quality=93,subsampling=0)
for name,base in [('asphalt_02','asphalt'),('brick_pavement_02','pavers'),('grass_ground','grass')]:
    color=read(name,'color',512)
    color.save(base+'.jpg',quality=95)
    if base!='grass':
        normal=read(name,'normal',512)
        Image.merge('RGB',(*normal.split()[:2],read(name,'orm',512).getchannel('G'))).save(base+'_detail.jpg',quality=93,subsampling=0)

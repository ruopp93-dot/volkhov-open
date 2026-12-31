"""Bake ambient occlusion for mapped buildings, including courtyard openings."""
from PIL import Image, ImageDraw, ImageFilter
import json
from pathlib import Path
mask=Image.new("L",(4096,4096),0)
draw=ImageDraw.Draw(mask)
def pixel(x,z):
    return round(2048+(x-300)/1.5),round(2048+(z+650)/1.5)
for cell in json.loads(Path("viewcells.json").read_text())[0].values():
    for height,base,_,verts,faces,*_ in cell[1]:
        if base>1:continue
        points=[pixel(*verts[i:i+2]) for i in range(0,len(verts),2)]
        for i in range(0,len(faces),3):
            draw.polygon([points[k] for k in faces[i:i+3]],255)
soft=mask.filter(ImageFilter.GaussianBlur(2.4))
Image.blend(mask.filter(ImageFilter.GaussianBlur(.72)),soft,.46).resize((2048,2048),Image.Resampling.LANCZOS).save("city_ao.png")

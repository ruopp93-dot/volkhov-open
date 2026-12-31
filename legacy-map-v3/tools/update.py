"""Rebuild into tools/work, leaving the delivered project intact."""
from pathlib import Path
import sys,shutil,subprocess,os,urllib.request
root=Path(__file__).resolve().parent
proj=root.parent
work=root/'work'
work.mkdir(exist_ok=True)
os.chdir(work)
for src in root.glob('*.py'):
 if src.name!='update.py':shutil.copy(src,work)
for sub in ['out','V2/game','V2/source']:Path(sub).mkdir(parents=True,exist_ok=True)
for f in (proj/'game').iterdir():
 if f.is_file() and f.suffix not in ['.glb','.json']:shutil.copy(f,'V2/game')
shutil.copytree(proj/'game/pbr','V2/game/pbr',dirs_exist_ok=True)
if (root/'overrides.json').exists():
 shutil.copy(root/'overrides.json','.')
 shutil.copytree(root/'models','V2/game/models',dirs_exist_ok=True)
elif Path('overrides.json').exists():Path('overrides.json').write_text('{}')
def run(name):subprocess.run([sys.executable,name+'.py'],check=True)
def fetch(url,name):
 if Path(name).exists() and '--refresh' not in sys.argv:return
 urllib.request.urlretrieve(url,name+'.tmp');os.replace(name+'.tmp',name)
fetch('https://download.openstreetmap.fr/extracts/russia/northwestern_federal_district/novgorod_oblast-latest.osm.pbf','region.pbf')
if not Path('geo').exists() or '--refresh' in sys.argv:run('get')
if '--refresh' in sys.argv:
 import rasterio
 import numpy as np
 layer='Copernicus_DSM_COG_10_N58_00_E031_00_DEM'
 fetch('https://copernicus-dem-30m.s3.amazonaws.com/'+layer+'/'+layer+'.tif','dem.tif')
 with rasterio.open('dem.tif') as f:f.read(1).astype('<f4').tofile('dem.raw')
 run('points');run('prep')
else:
 shutil.copy(proj/'source/city.json','out')
 shutil.copy(proj/'source/points.json','.')
for name in ['city','refine','split','audit']:
 run(name)
 Path('last_completed.txt').write_text(name)
if '--blend' in sys.argv:subprocess.run(['blender','-b','-P','render.py','--','new'],check=True)
shutil.copytree('V2/game','V3',dirs_exist_ok=True)
run('more')
run('fill')
run('markings')
Path('V3/areas.csv').replace('areas.csv')
print('Output:',work/'V3')

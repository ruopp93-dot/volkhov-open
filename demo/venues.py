from pathlib import Path
from base64 import b64encode
import json,csv
base=Path(__file__).resolve().parents[1]
out=base.parent/'shared/downloads'
s=(base/'godot/venues.gd').read_text()
data,ids=s.split('const DATA = ')[1].split('const REACHABLE = ')
html=(base/'demo/venues.html').read_text().replace('__VENUES__',data.replace('<','\\u003c')).replace('__IDS__',ids).replace('__CITY__',b64encode((base/'godot/city.png').read_bytes()).decode())
(out/'Novgorod.html').write_text(html)
with (out/'Novgorod.csv').open('w',encoding='utf-8-sig',newline='') as f:
 w=csv.writer(f,delimiter=';')
 w.writerow(['Название','Категория','Широта','Долгота','Заказ в Godot','Источник'])
 for i,r in enumerate(json.loads(data)):w.writerow([r[0],r[1],r[4],r[5],'да' if i in json.loads(ids) else 'нет','© OpenStreetMap contributors / ODbL 1.0 via OpenFreeMap'])

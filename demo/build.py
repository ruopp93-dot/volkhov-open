from pathlib import Path
from base64 import b64encode
s=Path('demo.html').read_text()
for key,path in [('CITY','../godot/city.png'),('STREET','../godot/street.png'),('FONT','/tmp/oswald.ttf'),('VIDEO','/tmp/demo.mp4')]:
 s=s.replace('__'+key+'__',b64encode(Path(path).read_bytes()).decode())
s=s.replace('__ROUTES__',Path('/tmp/routes.json').read_text()).replace('__LICENSE__',Path('/tmp/license').read_text())
Path('../../shared/downloads/Volkhov-Demo.html').write_text(s)

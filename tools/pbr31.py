"""Rebuild mobile PBR atlases from revision B, without changing source maps."""
import hashlib
import io
import json
import math
from pathlib import Path
import struct
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1] / 'godot'
SOURCE = ROOT / 'volkhov-assets/06_textures'
# First 12 match V3 material IDs. The other slots serve live street and yard shaders.
SLOTS = [8, 12, 10, 15, 13, 21, 9, 11, 1, 4, 16, 18, 3, 5, 17, 2]
# Web Mercator at project origin. Rotation in v3_coords.project has near-unit length.
UNITS = 0.42 * math.hypot(.315, .949) * 2**24 / (360 * 111320 * math.cos(math.radians(58.521)))
PAD = 8
SIDE = 256
records = json.loads((SOURCE / 'manifest.json').read_text())
assert len(records) == 22
atlases = [Image.new('RGBA', (1024, 1024)) for i in range(2)]
scales = [0.] * 16
for i, row in enumerate(records, 1):
    assert row['license'] == 'CC0' and int(row['asset_folder'][:2]) == i
    folder = SOURCE / row['asset_folder']
    maps = {}
    for kind in ('albedo', 'normal', 'orm'):
        entry = row['maps'][kind]
        path = folder / entry['file']
        if hashlib.sha256(path.read_bytes()).hexdigest() != entry['output_sha256']:
            raise ValueError(f'Checksum failed: {path}')
        img = Image.open(path).convert('RGB')
        assert list(img.size) == entry['size_px']
        maps[kind] = img.resize((SIDE - 2*PAD,)*2, Image.Resampling.LANCZOS).split()
    if i not in SLOTS:
        continue
    slot = SLOTS.index(i)
    # Rev B fetch_textures.py copied Poly Haven dimensions in millimetres
    # directly into dimensions_m; all delivered maps are square.
    w, h = row['dimensions_m']
    assert 99 <= w <= 8001 and abs(w-h) < 0.01
    scales[slot] = 1000 / (w * UNITS)
    ao, roughness, metal = maps['orm']
    for atlas, channels in zip(atlases, [(*maps['albedo'], ao), (*maps['normal'][:2], roughness, metal)]):
        arr = np.array(Image.merge('RGBA', channels))
        # Some WebP decoders clear RGB when alpha == 0.
        arr[:, :, 3] = np.maximum(arr[:, :, 3], 1)
        tile = Image.fromarray(np.pad(arr, ((PAD,PAD),(PAD,PAD),(0,0)), mode='wrap'))
        atlas.paste(tile, ((slot % 4)*SIDE, (slot // 4)*SIDE))
with (ROOT / 'pbr31.bin').open('wb') as out:
    out.write(struct.pack('<4s16f', b'PBR1', *scales))
    for atlas in atlases:
        stream = io.BytesIO()
        atlas.save(stream, 'WEBP', lossless=True, method=3)
        data = stream.getvalue()
        out.write(struct.pack('<I', len(data)))
        out.write(data)
print('Verified 66 source maps. Packed 16 materials at', UNITS, 'units/metre.')
physical = {
    row['id']: {
        'dimensions_metres': [round(d / 1000, 5) for d in row['dimensions_m']],
        'mobile_atlas_slot': SLOTS.index(i) if i in SLOTS else None,
    }
    for i, row in enumerate(records, 1)
}
(SOURCE / 'scales.json').write_text(json.dumps(physical, indent=2) + '\n')

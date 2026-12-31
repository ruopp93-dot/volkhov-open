# Poly Haven · CC0 1.0

All 22 texture sets in this directory are CC0. The source URLs, authors,
processing history and SHA-256 values for the distributed maps are in
`manifest.json` and per-material `metadata.json`.

- https://polyhaven.com/license
- https://creativecommons.org/publicdomain/zero/1.0/

The original revision B manifests are retained unchanged. Their field
`dimensions_m` contains raw Poly Haven dimensions in **millimetres**,
despite the field name. For example, asphalt_01 spans 2.08 m, not 2080 m.
Use `scales.json` for corrected widths in metres. The standalone .tres
files use the model's UVs. In the actual game, world coordinates at the
project origin determine tiling, using 0.33669019 horizontal game units per metre. V3 walls account for the
separate vertical scale of 0.53 game units per metre in tools/v3_pack.py.

From repository root, run `python tools/pbr31.py` with NumPy and Pillow.
The Android build needs only pbr31.bin. Atlas 1 contains albedo and AO.
Atlas 2 contains OpenGL normal XY, roughness and metallic. Each tile has
240×240 useful pixels plus eight wrapped border pixels on each side.
The two 1024² RGBA8 textures occupy approximately 10.67 MiB including
mipmaps. Six unused sets stay in the source library.

# Runtime 3D models

Place tested, licensed GLB/glTF 2.0 models in this folder. The runtime model library scans this folder recursively and exposes each file through the global `WorldModels` singleton.

Recommended structure:

```
assets/models/
  architecture/
    landmarks/
    modular_buildings/
    interiors/
  vehicles/
    cars/
    trucks/
    motorcycles/
  characters/
    civilians/
    animals/
      cats/
      dogs/
      birds/
  props/
    street/
    furniture/
    tools/
```

Prefer binary GLB for self-contained delivery. Keep textures at 1K for ordinary mobile assets, use 2K only for hero assets, and supply low-poly LOD variants for repeated traffic, pedestrians, animals, and buildings. Do not put unlicensed or unverified downloads here. Keep each source's license and attribution in `assets/attribution/`.

Large optional packs may be extracted under `user://asset_packs/`; the same importer scans those folders automatically.

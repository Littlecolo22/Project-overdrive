# Runtime 3D model import pipeline

## Supported formats

Godot's runtime GLTF importer loads **glTF 2.0** files in either `.glb` or `.gltf` format. GLB is preferred for mobile distribution because geometry, materials, and textures can be packaged together.

## Where models go

- Built-in, tested models: `res://assets/models/<category>/<asset>.glb`
- Optional downloaded packs: `user://asset_packs/<pack-id>/<category>/<asset>.glb`

The `WorldModels` autoload scans both roots recursively at startup. It does not download assets itself; downloadable packs must first be published and installed by the asset-pack manager.

## Runtime API

```gdscript
# List all models or filter by a folder category.
var all_models: Array[Dictionary] = WorldModels.get_models()
var cars: Array[Dictionary] = WorldModels.get_models("vehicles/cars")

# Instantiate a model using the exact path returned in the listing.
var model: Node3D = WorldModels.instantiate_model(cars[0].path)
if model != null:
    add_child(model)

# Refresh after installing a pack.
WorldModels.scan_models()
```

Each result includes `id`, `path`, `category`, and `format`. Loaded scenes are cached; call `clear_model_cache()` only when intentionally releasing the cache. Failed imports emit `model_failed(path, reason)`.

## Mobile asset rules

1. Keep repeated background assets low-poly and use LOD variants.
2. Reserve high-detail models for nearby hero vehicles, player characters, pets, and landmark facades.
3. Use 1K textures for common assets; use 2K only when a model is close to the camera.
4. Keep collision meshes simple and separate from visual geometry.
5. Verify license, attribution, scale, orientation, materials, skeleton, and animation clips before promoting any source model into a release pack.

## Current status

The importer and folder conventions are now in the game project. The model folders are intentionally not populated with placeholder binary files: actual third-party GLB assets still need to be downloaded, license-checked, optimized, and tested in-game. Asset-pack URLs remain unpublished until those archives are assembled.

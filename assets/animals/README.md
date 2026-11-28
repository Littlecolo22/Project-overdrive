# Animal GLB Staging

Place reviewed, imported animal scenes in this directory, grouped by species, for example:

- `assets/animals/dog/dog.glb`
- `assets/animals/cat/cat.glb`
- `assets/animals/bird/bird.glb`

Do not commit source archives, duplicate FBX files, or unused high-resolution textures. Keep only the optimized GLB and any required Godot import metadata.

Before adding an asset:
1. Complete the checks in `docs/ANIMAL_ASSET_SHORTLIST.md`.
2. Record the exact source and license in `assets/attribution/DATASET_CREDITS.md`.
3. Inspect the imported scene in Godot and verify the AnimationPlayer clip names.
4. Configure the matching `OverdriveAnimal` instance's `rigged_model_scene` and clip exports.
5. Run the Android build and test on a physical device.

No third-party animal model files are included yet. The procedural animal visuals remain the default fallback.

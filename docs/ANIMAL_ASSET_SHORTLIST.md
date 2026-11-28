# Realistic Animal Model Shortlist

Status: research and integration planning. No third-party animal model files have been downloaded, imported, or assigned to game scenes yet.

## Art direction

Project Overdrive's final animal art direction is realistic, natural-proportioned 3D animals: believable anatomy, species-appropriate fur/feathers, natural faces, and articulated skeletons. Do not use cube pets, blocky animals, toy-like glossy animals, or exaggerated low-poly silhouettes as final animal visuals.

## Strongest current candidates

### 1. Vinish.Dev realistic cats

- Source: https://vinish.dev/free-3d-models/cats
- License: CC BY 4.0. Include the required creator credit in the game's credits and attribution ledger.
- Contents: 12 cat breeds/types.
- Formats: GLB, glTF, OBJ, STL.
- Animation clips: Idle, Walk, Trot, Run, Sit, Meow.
- Reported geometry: approximately 57,000–131,000 triangles per model.
- Fit: closest current match for realistic pet-cat proportions and breed variety.
- Android note: triangle counts are too high to accept without inspection and optimization. Create mobile LODs, reduce texture sizes where needed, and profile on device.

### 2. Vinish.Dev realistic dogs

- Source: https://vinish.dev/free-3d-models/dogs
- License: CC BY 4.0. Include the required creator credit in the game's credits and attribution ledger.
- Contents: 12 dog breeds/types, including German Shepherd, Golden Retriever, Labrador, Husky, Border Collie, Beagle, Dalmatian, Corgi, Dachshund, Pug, French Bulldog, and Poodle.
- Formats: GLB, glTF, OBJ, STL.
- Animation clips: Idle, Walk, Trot, Run, Sit, Bark.
- Reported geometry: approximately 62,000–98,000 triangles per model.
- Fit: best current dog candidate for the requested realistic pet appearance.
- Android note: optimize before broad use; do not spawn full-detail copies for every distant NPC dog.

### 3. Vinish.Dev realistic birds

- Source: https://vinish.dev/free-3d-models/birds
- License: CC BY 4.0; credit vinish.dev in the game credits and attribution ledger.
- Contents: 12 birds including robin, sparrow, crow, pigeon, kingfisher, bald eagle, owl, macaw, flamingo, penguin, mallard, and herring gull.
- Formats: GLB, glTF, OBJ, STL.
- Animation clips: Idle, Walk, Peck, Call, Fly, Glide; small songbirds hop rather than walk. Penguin uses Flap, Slide, Swim instead of Peck, Fly, Glide.
- Reported geometry: approximately 27,000–61,000 triangles per model; about 1.2–2.9 MB each.
- Fit: realistic feather-by-feather wings that fold against the body, plus separate flight/glide clips. Strong candidate for pigeons and other city birds.
- Android note: optimize and use LODs; keep distant flocks on cheaper impostors or reduced-detail variants.

### 4. Additional realistic wildlife

- Expand only with models that meet the same realism, rig, animation, format, and license checks. Do not substitute cube or toy animals.

## Rejected for final animal art direction

- Kenney Cube Pets: CC0 and animated, but deliberately cube-shaped and low-poly. Not suitable for the requested realistic animal appearance.
- Vuena Cute Pets FREE Sample: CC0 and rigged, but creator describes the current remake as designer-toy animals. Not suitable as final animal art direction. It may be useful only as a temporary import/animation pipeline test if separately approved.

## Import acceptance checklist

1. Download only from the original creator/source page.
2. Save the exact license text and required attribution with the asset.
3. Confirm the specific model is covered by the stated license.
4. Confirm GLB import in the project's Godot version.
5. Verify skeleton, skin, AnimationPlayer, mesh orientation, scale, and material setup.
6. Record exact clip names and test loop behavior.
7. Create at least high, medium, and mobile LOD variants where practical.
8. Reduce texture sizes and material count for Android while retaining recognizable fur/feather detail.
9. Test CPU/GPU and memory impact on the target Android phone before widespread use.
10. Add a completed entry to assets/attribution/DATASET_CREDITS.md.

## Controller clip mapping

| OverdriveAnimal export | Desired animation |
|---|---|
| rigged_idle_clip | idle |
| rigged_walk_clip | walk |
| rigged_run_clip | run or trot |
| rigged_sit_clip | sit |
| rigged_play_clip | play / jump / playful interaction |
| rigged_pet_clip | friendly reaction / meow / bark |
| rigged_fly_clip | bird flap / flight |

Clip aliases must be set per imported model after inspecting the actual GLB. Do not assume all species use identical names.

## Next implementation sequence

1. Validate one realistic cat GLB and one realistic dog GLB.
2. Import both and record their skeleton and animation names.
3. Add per-species animation mappings to OverdriveAnimal.
4. Add mobile LODs and test one of each animal on the Android device.
5. Source realistic birds and additional wildlife only after the pet pipeline passes.
6. Keep procedural fallback enabled until the imported scenes pass Godot and Android validation.

No paid pack or paid model should be purchased without explicit approval.

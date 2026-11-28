# Animal Model Source Shortlist

Status: research only. No third-party model files have been downloaded, imported, or assigned to game scenes by this document.

## First test candidates

### 1. Cute Pets & Wildlife FREE Sample (cat, fox, owl)

- Source: https://vuena.itch.io/blocky-pets-free
- Current sample: CC0 1.0; the author states the sample files may be used commercially, modified, and redistributed without attribution.
- Formats: GLB and FBX.
- Contents: cat, fox, owl; each has 13 in-place animation clips, including idle, walk, run, sit, sleep; owl uses fly instead of run.
- Mobile support: each model includes a full mesh and a lower-detail mobile LOD.
- Current listed sample archive: approximately 4.4 MB (the itch.io download listing has also shown 4.7 MB for earlier revisions).
- Godot note: use the GLB versions. Confirm the actual imported AnimationPlayer clip names and node paths in Godot before wiring exports.
- Limitation: this free sample does not include a dog. It is stylized/toy-like rather than realistic.

Use this as the first import smoke test for cat and bird animation, not as a final art-direction decision.

### 2. Kenney Cube Pets

- Source: https://kenney.nl/assets/cube-pets
- License: CC0, according to the official asset page.
- Contents: 24 animal models, including dog, cat, and bird species; the official page marks the pack as animated.
- Use: candidate source for the missing dog model and a consistent dog/cat/bird art set.
- Limitation: confirm the current downloadable archive's actual GLB files, animation clip names, and mobile cost before committing assets. The style is cube/stylized, not realistic.

## Import acceptance checklist

A model is eligible for the game only after all of these are checked:

1. Download from the original creator/source page, not a third-party rehost.
2. Keep a copy of the license text or a dated record of the exact license statement.
3. Verify the individual model is covered by that license. Do not infer that a dataset or pack license covers unrelated files.
4. Confirm the file is a valid GLB and imports in the project's Godot version.
5. Confirm root is Node3D, skeleton/skin is present, and AnimationPlayer exists.
6. Record exact animation names; do not assume aliases across packs.
7. Inspect mesh orientation, scale, origin, materials, and texture dimensions.
8. Confirm the mobile LOD can be selected or create a Godot LOD alternative if needed.
9. Test on the target Android phone before replacing the procedural fallback.
10. Add a completed entry to `assets/attribution/DATASET_CREDITS.md`.

## Planned mapping to OverdriveAnimal

| Controller export | Suggested source clip |
|---|---|
| `rigged_idle_clip` | `idle` |
| `rigged_walk_clip` | `walk` |
| `rigged_run_clip` | `run` |
| `rigged_sit_clip` | `sit` |
| `rigged_play_clip` | `jump` or a verified play clip |
| `rigged_pet_clip` | `call` or a verified reaction clip |
| `rigged_fly_clip` | `fly` (bird only) |

These are suggested mappings only. Verify exact names in the imported GLB before configuring a scene.

## Decision

- First import test: cat + owl from the CC0 sample. It is a recent creator release; re-check the exact archive and license text at download time.
- Dog candidate: Kenney Cube Pets dog, pending archive inspection.
- Keep procedural animals enabled as fallback until each imported scene passes editor and Android testing.
- Do not add the full paid animal pack or any other paid assets without explicit user approval.

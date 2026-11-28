# 3D Dataset Integration Plan — PROJECT OVERDRIVE

This project is Godot 4.3+, Android-first, and uses the Compatibility renderer. Dataset assets must be curated and converted before they enter the game. Do not download entire dataset repositories into the APK.

## Integration priorities

| Source | Game use | Integration path | Important limits |
|---|---|---|---|
| codepawl/cmu-mocap-glb | Player and pedestrian locomotion: idle, walk, run, turns and other captured actions | Use the `mobile/` GLB tier; retarget/verify clips against the project's player rig; keep one shared skeleton and reuse animation clips | 2,426 clips; dataset declares LicenseRef-CMU-Mocap. Review the CMU source terms and each asset's attribution before shipping |
| codepawl/parkour-mocap-glb | Vaults, climbs, obstacle traversal and parkour actions | Import selected mobile GLBs; map moves to explicit gameplay states and add collision/landing checks | 60 clips; Apache-2.0 stated on the dataset card |
| Sandflow/sand3d-nature | Trees, shrubs, rocks, ground cover, fungi, coral and selected small wildlife props | Convert selected OpenUSD assets to GLB; make low-poly/mobile LODs and collision proxies | 10,057 assets; CC BY 4.0 attribution required; static meshes, not rigged animals |
| scenario-labs/3d-collection | Decorative props, furniture, street objects and environment set dressing | Select assets by category; prefer GLB outputs; inspect materials, scale and polygon count; generate mobile LODs | 1,342 curated examples; CC BY 4.0 credit Scenario |
| ccore/ThreeJS-3D-Scenes-v2 | Reference implementations and ideas for interactive set pieces, educational props, mechanisms and voxel scenes | Port selected scene geometry/interaction concepts into native Godot scenes; do not embed raw Three.js HTML/JS as the game runtime | 3,445 examples; MIT to the extent of publisher rights; outputs vary in style and complexity |
| nvidia/USDCraft-10K | Articulated doors, drawers, appliances, furniture, tools and interactive props with joints | Select individual assets; convert OpenUSD/PhysX assets to GLB plus Godot physics/joint nodes; preserve joint limits and interaction metadata | 10,000 assets; Apache-2.0; 25.8 GB total, so curate only |
| Doxi-AI/NeoWorld-10K | Detailed part-aware household objects, furniture, appliances and movable props | Prefer the portable GLB files; map part hierarchy and joints to Godot nodes; add collision shapes and interaction scripts | Initial public release lists 1,324 assets; CC BY 4.0; repository is very large |
| nvidia/PhysicalAI-Robotics-Locomanipulation-GRAIL | Research/reference for whole-body character motion and human-object interaction, especially animation state design | Use only after inspecting individual trajectories and license conditions; adapt motion data, not robotics policy execution | CC BY-NC 4.0: non-commercial restriction; 288 GB; contains pickle trajectories, which must never be loaded from untrusted sources |

## First implementation batch

1. **Character animation:** choose a small verified CMU subset for idle, walk, run, turn, sit/stand and gesture states. Reuse one rig; do not ship every clip.
2. **Parkour:** add a movement state layer for vault, climb and landing. A clip may play only when the player has a valid obstacle/ledge target; gameplay collision remains authoritative.
3. **Nature and pets:** replace procedural placeholder scenery first with a few optimized tree/rock/plant assets. Keep the existing bird/cat/dog pet logic as the behavior controller; imported animal meshes must be rigged/animated separately before replacing placeholders.
4. **Interior props:** select a small set of doors, drawers, cabinets, appliances and furniture from USDCraft/NeoWorld. Preserve articulation as Godot hinges/sliders; connect them to the existing interaction framework.
5. **Scene dressing:** add a curated selection of Scenario GLBs to city storefronts, apartments, parks and subway areas.
6. **Three.js examples:** port useful interaction ideas into Godot GDScript rather than adding a Three.js runtime to this native Godot project.

## Android asset budget and loading rules

- Keep the current 512 m city-chunk streaming model. Load nearby props with their chunk and release them when the chunk unloads.
- Use mobile GLBs, compressed textures (ETC2/ASTC where supported), mesh LODs and simple collision proxies.
- Prefer 1K or smaller textures for ordinary props; reserve higher resolution for close-up hero assets.
- Avoid importing high-triangle assets directly into the mobile build. Decimate and inspect them first.
- Keep original source files outside the APK; ship only selected converted assets.
- Cache downloaded optional asset packs under app storage only if an online asset-pack feature is added. Core gameplay must continue offline.
- Never execute Python programs or HTML/JavaScript dataset outputs as game code. Treat them as source/reference material and port reviewed behavior into GDScript.

## Suggested project folders

```
assets/
  characters/
    player/
    pedestrians/
  animations/
    locomotion/
    parkour/
  environment/
    nature/
    street/
    interiors/
  props/
    articulated/
    furniture/
  attribution/
    DATASET_CREDITS.md
```

## Attribution and release checks

Before shipping each imported asset, record its source dataset, asset ID/path, license, required attribution, modifications and conversion steps in `assets/attribution/DATASET_CREDITS.md`. Do not assume a dataset-level license clears every upstream asset: verify the source terms, especially CMU motion capture and GRAIL. GRAIL's CC BY-NC 4.0 terms are unsuitable for a commercial release without separate permission.

## Dataset references

- https://huggingface.co/datasets/nvidia/USDCraft-10K
- https://huggingface.co/datasets/ccore/ThreeJS-3D-Scenes-v2
- https://huggingface.co/datasets/Sandflow/sand3d-nature
- https://huggingface.co/datasets/codepawl/cmu-mocap-glb
- https://huggingface.co/datasets/scenario-labs/3d-collection
- https://huggingface.co/datasets/nvidia/PhysicalAI-Robotics-Locomanipulation-GRAIL
- https://huggingface.co/datasets/codepawl/parkour-mocap-glb
- https://huggingface.co/datasets/Doxi-AI/NeoWorld-10K

# PROJECT OVERDRIVE — 2 GB Asset Expansion

The game is planned to reach approximately **2,000 MB of optional installable assets** beyond the lightweight base APK. These are target budgets; they are not assets already present in the repository.

| Pack | Target | Contents |
|---|---:|---|
| HD City & Buildings | 1,200 MB | varied building meshes, facades, interiors, textures, street props |
| Vehicles & Traffic | 300 MB | vehicle models, traffic variants, crash/damage meshes and materials |
| World & Props | 300 MB | environment sets, tools, household and street objects |
| Animals & Pets | 100 MB | animal models, animation sets, pet interactions |
| Audio | 100 MB | ambience, footsteps, vehicles, impact sounds, music |
| **Total target** | **2,000 MB** | |

## Delivery approach
- Keep the base APK lean enough to install on Android phones.
- Download packs separately, on Wi-Fi, with visible progress and storage checks in the eventual UI.
- Packs must be hosted as real release assets/CDN archives; URLs in the manifest remain empty until uploads are ready.
- Stream world chunks and spawn buildings incrementally; only nearby chunks stay active.
- Remove packs from the game's storage settings when space is needed.
- Use licensed/open assets or original assets and retain attribution in the attribution folder.

## Current code
- `scripts/asset_pack_manager.gd`: optional pack download, ZIP validation, safe-path extraction, install/remove signals and API.
- `assets/catalog/asset_pack_manifest.json`: pack budget list.
- No 2 GB binary archive has been committed or downloaded yet. The actual total install size will grow as assets are sourced, licensed, processed, and hosted.

# World asset import pipeline

## What is staged

The **Import world asset packs** workflow downloads GLB models into `asset_source_library/` on branch `feature/world-asset-imports`. It does not place every model in live scenes. The source library is excluded from Android APK exports until individual models are selected, optimized, and moved into runtime asset folders.

Run it from GitHub:
1. Open the repository Actions tab.
2. Select **Import world asset packs**.
3. Choose **Run workflow** on `feature/world-asset-imports`.
4. Keep the categories you want enabled. The first full import is expected to be a sizeable repository change.
5. Wait for the workflow to download, validate GLB v2 headers and declared file lengths, preserve source/credit files, generate a SHA-256 inventory, and commit the models to the branch.

[Open the import workflow](../actions/workflows/import-world-assets.yml)

## Verified initial batches

| Category | Collections | License / source |
|---|---|---|
| Realistic cats | 12 breeds, six animation clips each | Vinish.dev, CC BY 4.0 |
| Realistic dogs | 12 breeds, six animation clips each | Vinish.dev, CC BY 4.0 |
| Realistic birds | 12 species, six animation clips each | Vinish.dev, CC BY 4.0 |
| Realistic cars | 12 original cars with interiors and separate wheel/steering nodes | Vinish.dev, CC BY 4.0 |
| City environment | Commercial, suburban, industrial buildings; roads; modular buildings; nature | CodeLove collections, CC0 1.0 |
| Vehicles | Car kit, train kit, watercraft kit, bikes/motorcycles | CodeLove collections, CC0 1.0 |
| Human characters | 40 rigged adults and 71 rigged professions | CodeLove collections, MIT |
| Props | Furniture, furniture bits, mini-market, food and restaurant objects | CodeLove collections, CC0 1.0 |

Vinish animal models are natural, rigged animal designs rather than cube pets. Cat and dog clips include idle, walk, trot, run, sit, and meow/bark; bird clips include idle, walk/hop, peck, call, fly, and glide. The 12 realistic cars are high-detail hero assets (about 115k–176k triangles each), so they must not be used unchanged for every traffic vehicle.

CodeLove collections provide downloadable GLB files and include collection license metadata. Human character collections are MIT, so retain their license/copyright notices. The other selected CodeLove collections are CC0. Do not mix in CodeLove's separate Cube Pets collection.

## Validation outputs\n\nThe workflow runs `tools/validate_world_assets.py` after downloading. It checks each GLB binary signature, GLB version, and declared file length, then writes `asset_source_library/attribution/asset_inventory.json` and `asset_inventory.txt` with file sizes and SHA-256 hashes. It also warns when a Vinish pack is missing its source note. These checks detect truncated or malformed containers; they do not replace opening each model in Godot, checking animations/materials, or reviewing the upstream license for each asset.\n\n## Mobile performance and packaging

- Keep the full source library outside live gameplay folders.
- `export_presets.cfg` excludes `asset_source_library/**` from Android builds. This prevents the entire download library from inflating the APK.
- Select only a small set of hero models for close-up use; create simplified LODs for traffic, crowds, and distant buildings.
- Reduce textures to 1K or below for most mobile assets and use Android-compatible texture compression.
- Generate simplified collision meshes; do not use detailed render meshes as physics colliders.
- Stream environment chunks and spawn NPCs/vehicles only near the player.
- Test each GLB in Godot 4 before wiring it into a live scene. Check scale, orientation, materials, animation names, skeleton compatibility, and draw-call count.
- Keep original downloaded GLBs and attribution records unchanged in the source library.

## Full object checklist

The complete tools, structures, household objects, clothing, transportation, machines, communication devices, energy systems, medical/science objects, defense objects, food/agriculture equipment, art/play objects, trade objects, materials, and digital hardware checklist is in `assets/catalog/world_asset_manifest.json`.

**Import status:** workflow and sources are configured; the actual binary import is not complete until the GitHub Actions workflow has run successfully.

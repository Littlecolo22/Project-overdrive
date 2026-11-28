# World asset import plan

The manual **Import world asset packs** GitHub Actions workflow stages the first licensed GLB packs into the game repository. It is deliberately separate from the Android runtime build.

## Start the first import

1. Open the repository Actions tab.
2. Select **Import world asset packs**.
3. Choose **Run workflow** on branch `feature/world-asset-imports`.
4. Leave all three import toggles enabled for the first pass.
5. Wait for the job to finish. It downloads, unpacks, inventories, and commits GLBs into `assets/`.

Workflow: [Import world asset packs](../../actions/workflows/import-world-assets.yml)

## First import batch

| Pack | Contents | License | Approx. source size |
|---|---|---|---:|
| Cats, parts 1–2 | 12 rigged realistic cats | CC BY 4.0 | 23 MB |
| Dogs, parts 1–2 | 12 rigged realistic dogs | CC BY 4.0 | 25 MB |
| Birds | 12 rigged birds | CC BY 4.0 | 14.2 MB |
| Realistic cars, part 1 | 6 detailed vehicles | CC BY 4.0 | 14.2 MB |
| Hand tools | 14 workshop tools | CC BY 4.0 | 2.9 MB |

Sources: [cats](https://vinish.dev/free-3d-models/cats), [dogs](https://vinish.dev/free-3d-models/dogs), [birds](https://vinish.dev/free-3d-models/birds), [realistic cars](https://vinish.dev/free-3d-models/realistic-cars), [hand tools](https://vinish.dev/free-3d-models/hand-tools).

The source packs are downloaded by GitHub Actions, not embedded in this setup commit. An import is only complete after the workflow succeeds and the GLB files appear in the repository.

## Godot/Android integration rules

- Keep imported models out of always-loaded scenes; instance them on demand.
- Generate LOD0/LOD1/LOD2 and collision proxies before placing high-detail assets in streamed chunks.
- Cap texture sizes for Android and compress textures for the Compatibility renderer.
- Validate scale, forward axis, materials, skeletons, and animation names in Godot 4.
- Keep original GLBs and attribution metadata; never overwrite source assets with optimized derivatives.
- Human characters, cars, buildings, and animals need separate mobile LOD budgets.
- Use natural, realistic animal silhouettes and textures; no cube/toy animal replacements.

## Full object catalog

The complete category checklist is stored in `assets/catalog/world_asset_manifest.json`. Missing models are marked as planned, not falsely represented as imported.

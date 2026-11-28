# Third-Party Asset Credits

Record each third-party asset before adding it to a distributable build.

| Field | Value |
|---|---|
| In-game asset name | |
| Creator / original author | |
| Original asset URL and asset ID | |
| Dataset / collection | |
| Exact license and version | |
| Commercial use permitted? | |
| Required attribution text | |
| Modifications made | |
| Conversion tools / settings | |
| Included in APK version | |
| Review date | |

## Important source-level checks

- A dataset's repository license may not cover every underlying asset. Verify each asset's original source terms.
- CMU motion-capture material requires review of the applicable CMU source terms.
- Objaverse / Objaverse-XL assets have heterogeneous upstream licenses; retain the per-asset metadata.
- UniML3D combines multiple upstream sources and does not automatically grant commercial redistribution rights.
- NVIDIA PhysicalAI GRAIL is CC BY-NC 4.0 and is not suitable for commercial use without separate permission.
- Do not ship an asset until the license, attribution, and redistribution permissions are recorded.

## Candidate animation source (not yet imported)

| Field | Value |
|---|---|
| In-game asset name | Humanoid hit reactions and death animation (candidate pack) |
| Creator / original author | KinemIQ; source animation library by Quaternius |
| Original asset URL and asset ID | https://huggingface.co/datasets/Kinemiq/free-game-animations |
| Dataset / collection | KinemIQ Free Game Animations (35 clips) |
| Exact license and version | CC0 1.0, as stated by the dataset card |
| Commercial use permitted? | Yes, according to the CC0 declaration |
| Required attribution text | Not required; optional credit to Quaternius and KinemIQ |
| Modifications made | None; candidate only |
| Conversion tools / settings | GLB archive intended for Godot; not downloaded |
| Included in APK version | No |
| Review date | 2026-11-27 |

This is a candidate source record, not a record of an imported/shipped asset. Verify the archive contents and embedded license before use.

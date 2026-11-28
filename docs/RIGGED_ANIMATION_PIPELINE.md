# Rigged Character and Animal Animation Pipeline

This is an additive integration layer for PROJECT OVERDRIVE. It does not replace the current procedural character or pet models. Existing gameplay remains functional until a curated, licensed GLB is imported and explicitly assigned to a scene.

## New runtime adapter

`scripts/rigged_visual.gd` defines `OverdriveRiggedVisual`, a Node3D child for imported GLB visuals. Attach it below a character or animal visual root and point `animation_player_path` at the imported AnimationPlayer. Configure the clip-name exports to match the imported file.

Supported semantic actions:
- Locomotion: `idle`, `walk`, `run`
- Optional actions: `sit`, `pet`, `play`
- Arbitrary clips: `play_named(animation_name, playback_rate)`

The adapter safely ignores unconfigured or missing clips. It does not assume every source rig shares a skeleton. It deliberately leaves movement, collision, navigation, pet ownership, and interaction logic in the existing gameplay controllers.

## Import workflow (Godot 4.3+, Compatibility renderer)

1. Select an individual source asset and verify its original asset page, author, license, attribution, and commercial-use rights. Dataset-level metadata is not sufficient for mixed-license collections.
2. Download only that asset and its required textures/animation files. Never clone a whole multi-gigabyte dataset into the game.
3. Prefer binary GLB. Import the model into Godot and inspect scale, forward axis, skeleton hierarchy, skin weights, materials, texture dimensions, and animation names.
4. Keep one canonical skeleton per compatible character family. Retarget clips in Blender or another trusted DCC tool when source skeletons differ; do not assume matching joint names guarantee matching rest poses.
5. Use GLB import options and Blender to reduce mesh complexity, remove unused bones, generate LODs, bake materials where appropriate, and compress textures for Android. Test ETC2/ASTC on the actual target device.
6. Attach `rigged_visual.gd` to a Node3D containing the imported model and AnimationPlayer. Set the exported clip names exactly as they appear in the AnimationPlayer.
7. Keep the existing procedural visual as a fallback until the imported scene has passed a Godot editor import, desktop run, Android export, and physical-device test.
8. Record the exact source asset ID, source URL, license, attribution text, modifications, and conversion steps in `assets/attribution/DATASET_CREDITS.md` before shipping.

## First asset batch

Start with a very small test pack:
- One humanoid rig with idle, walk, run, sit, and one gesture.
- One dog rig with idle, walk/run, sit, and play.
- One cat rig with idle, walk/run, sit, and a rest/lie-down clip.

Do not include animal assets from UniML3D merely because animal motion captions exist: the dataset description notes that the Truebones animal motion files are not distributed in that dataset. Source animal models and clips separately and verify the Truebones license before use.

## Mobile budgets and runtime rules

- Use shared AnimationLibrary clips for compatible skeletons instead of duplicating animation data per NPC.
- Limit simultaneously animated distant NPCs; use low-frequency updates or idle poses at distance.
- Use simple collision proxies, not per-bone physics, for ordinary pedestrians and pets.
- Load visuals with their streamed city chunk and release them when that chunk unloads.
- Keep source archives and high-resolution authoring files outside the APK.
- Avoid untrusted pickle, executable, HTML, and JavaScript payloads. Import reviewed mesh/animation assets only.

## Current limitations

No third-party GLB assets are bundled by this change. No dataset has been downloaded, no external asset license has been cleared, and the adapter is not yet wired into the player, pedestrian, or animal scene instances. It is a safe, reusable runtime foundation for the first curated import.


## Optional rigged wildlife hookup

The existing `OverdriveAnimal` controller now exposes an optional `rigged_model_scene` PackedScene export. Assign an imported GLB scene to that property on an animal instance; the GLB root must be a Node3D and contain an AnimationPlayer somewhere below it. If either requirement is not met, the procedural animal remains visible.

Configure the exact clip names exposed by that AnimationPlayer:
- `rigged_idle_clip`, `rigged_walk_clip`, `rigged_run_clip`
- `rigged_fly_clip` for birds
- `rigged_sit_clip`, `rigged_play_clip`, `rigged_pet_clip`

The existing animal controller still owns roaming, flight paths, follow/stay/sit/play commands, adoption, and interaction prompts. Imported visuals only supply appearance and animation. No GLB assets are bundled or assigned by default, so the game retains its original procedural fallback until a reviewed asset is configured.

## Animal animation behavior

The optional animal visual hookup supports separate idle, walk, run, bird-fly, sit, play, and pet/reaction clips. The pet/reaction clip is given a short priority window so the regular locomotion selector does not immediately overwrite it on the next frame. Clip names remain per-instance exports because different GLB sources may name actions differently.

For realistic cat and dog candidates, the current Vinish.Dev pages list six clips per model: cats use Idle, Walk, Trot, Run, Sit, and Meow; dogs use Idle, Walk, Trot, Run, Sit, and Bark. The models are CC BY 4.0, so preserve creator attribution. Verify exact imported GLB clip names and optimize their reported 57k–131k (cats) / 62k–98k (dogs) triangle counts for Android before use.

## NPC weapon-hit and death reactions

`OverdrivePedestrian` now exposes an optional rigged visual scene and animation clip exports. Assign a humanoid GLB scene to `rigged_model_scene`, then map the exact imported AnimationPlayer names to idle, walk, directional hit reactions, and death. The procedural pedestrian remains visible if the imported scene or AnimationPlayer is missing.

The damage interface is `apply_damage(amount, impact_world_position, fatal)`. The player weapon system calls it after a confirmed ray hit, passing the impact point in world coordinates. The controller chooses front/back/left/right hit clips from that point, briefly pauses patrol movement, and calls `die()` when health reaches zero or the hit is fatal. `die()` stops patrol and plays the configured death clip. `revive()` is available for scripted respawns.

### Animation source and licensing

- KinemIQ's 35-animation CC0 pack provides GLB/FBX clips on one 66-bone humanoid skeleton, including hit reactions and a death animation. It is a suitable first Godot import/retarget test. Source: https://huggingface.co/datasets/Kinemiq/free-game-animations
- KinemIQ's free animation library also lists specific hit and fall clips; verify each clip's license and attribution before export/use. Source: https://kinemiq.app/free-death-animations/
- Cosindra lists shot-specific reactions such as shot-and-fall, shoulder hits, and collapse animations, but the download/usage terms must be checked for each selected take before adding them to the project. Source: https://cosindra.ai/motionsmith/free-animations/reactions

Do not assume that a free preview means unrestricted redistribution. Record the exact clip license and required attribution in `assets/attribution/DATASET_CREDITS.md`.

### Current integration boundary

The player hitscan prototype is connected to street pedestrians and the store clerk through the `pedestrians` group. The clerk now has a collision capsule and basic damage/flinch/death/revive behavior. No external animation GLBs have been imported or assigned, and no Godot editor or Android runtime test has been performed. Rigged humanoid clips and physical ragdoll skeletons remain optional, unconfigured integrations.

## Player firing and NPC hit integration

The player controller now supports a basic fictional hitscan weapon loop. Collecting the existing weapon pickup calls `add_weapon()`, equips the weapon, and reveals the mobile FIRE button. Desktop firing uses the left mouse button; mobile firing uses the FIRE button. The player camera supplies the ray origin/direction, and a short unshaded tracer marks the shot path.

The raycast applies damage to nodes in the `pedestrians` group that expose `apply_damage()`, including the street pedestrian controller and the store clerk. Current prototype tuning is 35 damage per hit, 85 m range, and a 0.18 s fire interval. NPCs start at 100 health, so repeated hits trigger their death behavior. World geometry blocks the ray; other hit objects do not receive damage. This is a gameplay prototype, not a full weapon inventory/reload system.

NPC reactions support directional animation clips, short patrol interruption, light knockback, and a procedural flinch fallback. Death uses a configured death clip when present, otherwise a non-graphic visual fall. Optional `PhysicalBoneSimulator3D` ragdoll activation is exported but disabled by default; enable it only on a rigged model with a correctly configured physical skeleton. `revive()` stops ragdoll simulation and resets the visual pose for scripted respawn/recovery.

### Quick test

1. Start the game and collect the existing Assault Rifle pickup in the starter storefront.
2. Confirm the FIRE button appears on Android, or use the left mouse button on desktop.
3. Aim at an NPC and fire. A hit message and tracer should appear; the NPC should flinch and briefly stop patrolling.
4. Land enough hits to reduce the NPC's health to zero; it should play its configured death clip or procedural fall.
5. Confirm walls/buildings block the shot and the player cannot fire while seated, in an elevator, or driving.

Godot editor/headless validation and physical Android testing are still required before merging.

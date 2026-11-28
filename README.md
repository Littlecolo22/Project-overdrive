# PROJECT OVERDRIVE — Godot 4 Android prototype

An original, New York-inspired open-world action/driving game foundation.

## Current project systems
- Godot 4 project configured for the mobile Compatibility renderer.
- Procedural open-world footprint targeting roughly 28 km × 28 km (784 km²), with five borough-inspired district zones. Nearby 512 m city chunks stream around the player; distant chunks unload to limit Android memory and rendering load.
- Borough-inspired building-height zones: dense Manhattan-style high-rise core, mixed Brooklyn/Bronx/Queens neighborhoods, and lower-density Staten Island-style edges. Procedural block grid, parks, street corridors and a western waterfront river corridor. Added recognizable greybox landmark silhouettes for the Empire State Building, One World Trade Center, Chrysler Building, Flatiron Building, Brooklyn Bridge and Statue of Liberty; a Central Park-sized green district; and regularly spaced subway entrance props in Manhattan-style areas.
- Building facade window details, avenue sidewalks, streetlights, painted lane dividers and crosswalks.
- Ambient AI street traffic with twelve procedural cars, signalized intersections and posted STOP signs; vehicles stop fully at signs, obey red/green lights, maintain following distance and yield to pedestrians in crosswalks.
- Eighteen sidewalk pedestrian NPCs with simple patrol movement plus four NPCs crossing the avenue on marked crosswalks. Pedestrians now use the Maya’s Office Rocketbox GLB character set with randomized male/female models.
- Start-game character creator with saved character name and outfit.
- Outfit presets: streetwear, business, athletic, tactical, casual and nightlife.
- Additional character options: skin tone, hairstyle and hair color.
- Local character configuration saved to `user://character.cfg`.
- Four selectable camera viewpoints: first-person, close third-person, standard third-person and wide third-person. The mobile VIEW control and keyboard V cycle through the views.
- First drivable street car with enter/exit interaction, acceleration, reverse, steering and follow camera.
- First playable objective: drive the starter car to the green checkpoint to complete the First Drive mission.
- Reusable proximity interaction framework for doors, seats, cash registers, weapon pickups, character gestures, elevators, beds, building exits and wildlife.
- Procedural 3D birds, cats and dogs populate nearby streamed city districts. Animals wander or fly, react to the player, can be petted and adopted, and follow the player as companions. Adopted pet species and names are saved locally with player progress and restored on the next session. Interacting with an adopted companion cycles through follow, stay, sit and play commands. Play mode adds playful movement, body motion and faster tail wagging.
- Every streamed procedural building has an exterior entry point. Entering generates a separate walkable interior on demand, with walls, floors, furniture and a return door; interior instances persist while the player is inside even if the exterior city chunk unloads.
- Building interiors include rideable elevators with a visible cabin, animated doors, a floor-selection overlay and travel between generated floors (up to eight in this prototype). Residential buildings include beds, and the player can lie down and get back up.
- Storefront interaction test area with an opening door, chair, couch, cash register, computer workstation, fictional rifle pickup and a clerk NPC.\n- Maya, Jordan and Alex office NPCs use the extracted Maya’s Office 3D character models; their dialogue, interaction prompts and roaming behavior are retained.
- Clerk NPC responds to first greeting, handshake and follow-up conversation interactions; tracks a simple relationship score.
- Character interaction state includes sitting/standing, cash balance, inventory and equipped-weapon tracking.
- Keyboard E and mobile ENTER / EXIT control to get in and out of the car.
- Keyboard movement, sprint and jump for desktop testing.
- On-screen mobile joystick, viewpoint selector, jump and sprint controls on Android.

## Open and run
1. Open this folder in Godot 4.3 or newer.
2. Open `project.godot` and run the main scene.
3. Desktop: WASD / arrows to move, Shift to sprint, Space to jump, V to switch camera; mouse to look.
4. Android: landscape touch joystick on the left, drag the right side to look, and use VIEW / JUMP / SPRINT buttons on the right.

## Important prototype limitations
The city is procedural greybox geometry, not final realistic art. The 28 km × 28 km footprint is a playable-world target, not a street-accurate reproduction of every New York City block. The streamer currently loads a 3 × 3 neighborhood of 512 m chunks around the player and unloads distant chunks; district layouts are procedural approximations. Landmark silhouettes and subway entrances are visual prototypes only; subway trains, walkable underground stations, exact landmark geometry and street-accurate borough boundaries are not implemented yet. The player avatar still uses the character-creator prototype; office staff and pedestrian NPCs now use imported rigged Maya’s Office GLB models. Their source animation clips are included for a later retargeting pass; current movement and collision behaviors remain prototype-level. Wildlife models are first-pass procedural 3D shapes with simple roaming/follow movement; they do not yet have advanced skeletal animation, animal needs, feeding, veterinary care, breeding or full pet commands. Roads, rivers, bridges and buildings need further collision, navigation, textures, LODs and optimization passes. The interaction demo and generated building interiors are greybox prototypes: interiors use simple geometry and a separate below-world instance rather than final architectural assets. Elevators are first-pass greybox cabins with animated doors and timed vertical travel; the floor-selection panel overlays the game view while the player waits inside. Beds use a basic lying pose rather than a full skeletal animation. The game does not yet include realistic hand/finger animation, a rigged handshake NPC, full inventory UI, weapon firing/reloading, witness AI, police response, advanced pedestrian navigation or schedules, full traffic routing/turning, advanced collision avoidance, pedestrian schedules, police response or multiplayer. Traffic lights currently alternate simple green phases by road axis; traffic following and crosswalk yielding are early prototype behaviors.

## Android export
Install export templates matching your Godot editor version, configure Android SDK/JDK paths, create an Android export preset, then export an APK. A release signing keystore is needed for distribution. This project has not yet been compiled or tested on a physical Android device.

## Performance plan
The project uses Godot's Compatibility renderer. The initial district streamer loads only nearby 512 m chunks (a 3 × 3 neighborhood by default). Next performance work: object pooling, visibility/LOD management, occlusion, baked lighting, traffic/pedestrian population budgets and selectable Android quality tiers. A massive open world must not load every detailed asset simultaneously on a phone.

## GitHub Actions Android build
This repository includes `.github/workflows/android-apk.yml`. After pushing to `main`, GitHub Actions exports a debug-signed Android APK and uploads it as the `PROJECT-OVERDRIVE-Android-APK` workflow artifact. You can also start it manually from the Actions tab using **Build PROJECT OVERDRIVE Android APK**.

The CI workflow uses the Godot 4.3 Android export image and the Android ARM64 target. This is a development APK, not a Play Store release. A production release should use a private signing keystore stored as GitHub Actions secrets.

### Enterable subway station prototype
- Manhattan-style subway entrances are now interactable from the street.
- Entering creates a persistent underground station instance with a platform, tiled floor, track rails, overhead structure, station signage, and a stationary train-car visual.
- The player arrives on the passenger platform and can use the return interaction to travel back to the street entrance.
- This is a first playable station prototype: trains do not yet run on schedules, doors do not open, and the underground network is not yet connected between stations.

### Subway train service prototype
- Enterable street entrances generate underground platforms on demand.
- A low-cost train model now cycles through approach, platform dwell, departure, and out-of-station phases.
- Train doors animate open while the train is stopped and close before departure.
- Station interiors are generated only when entered, rather than being loaded across the whole streamed city.
- This is a visual service prototype: passengers cannot board yet, stations are not connected, and train schedules are not synchronized across stations.


## Accident and collision prototype

Pedestrians now react to traffic impacts with a non-graphic fall animation. Lower-speed collisions trigger a recovery, while high-speed impacts enter a fatal accident state before the NPC respawns. Player-driven vehicles detect impacts, record visible damage, and react to traffic-car crashes. Traffic vehicles also trigger pedestrian impact states. These are first-pass arcade-style collision mechanics; they are not a physics ragdoll or a detailed vehicle deformation system.


### Emergency response prototype

Serious pedestrian impacts and vehicle collisions can trigger a local emergency dispatch. The prototype sends simple police and ambulance response vehicles toward the crash scene, places temporary road cones, flashes emergency lights, and slows nearby AI traffic while crews are present. Incidents and responders clean themselves up after a short period. This is a lightweight visual/gameplay prototype: responders do not yet use a full road-navigation graph, siren audio, rescue animations, or persistent police investigations.

## Browser build
Cloudflare Pages builds the Godot 4.3 Web export with `cloudflare-build.sh`. The script checks GDScript imports, exports the Web build, and runs Binaryen optimization on `index.wasm` so the file fits Cloudflare Pages' per-file upload limit. The production browser URL is https://project-overdrive.pages.dev.

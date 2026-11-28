# PROJECT OVERDRIVE — Godot 4 Android prototype

An original, New York-inspired open-world action/driving game foundation.

## Current project systems
- Godot 4 project configured for the mobile Compatibility renderer.
- Massive procedural city blockout on a roughly 2.2 km square ground plane.
- Borough-inspired building-height zones, road corridors, river corridor and bridge blockouts.
- Building facade window details, avenue sidewalks, streetlights, painted lane dividers and crosswalks.
- Ambient AI street traffic with twelve procedural cars, signalized intersections and posted STOP signs; vehicles stop fully at signs, obey red/green lights, maintain following distance and yield to pedestrians in crosswalks.
- Eighteen sidewalk pedestrian NPCs with simple patrol movement plus four NPCs crossing the avenue on marked crosswalks.
- Start-game character creator with saved character name and outfit.
- Outfit presets: streetwear, business, athletic, tactical, casual and nightlife.
- Additional character options: skin tone, hairstyle and hair color.
- Local character configuration saved to `user://character.cfg`.
- Third-person and first-person camera toggle.
- First drivable street car with enter/exit interaction, acceleration, reverse, steering and follow camera.
- First playable objective: drive the starter car to the green checkpoint to complete the First Drive mission.
- Reusable proximity interaction framework for doors, seats, cash registers, weapon pickups and character gestures.
- Storefront interaction test area with an opening door, chair, couch, cash register, computer workstation, fictional rifle pickup and a clerk NPC.
- Clerk NPC responds to first greeting, handshake and follow-up conversation interactions; tracks a simple relationship score.
- Character interaction state includes sitting/standing, cash balance, inventory and equipped-weapon tracking.
- Keyboard E and mobile ENTER / EXIT control to get in and out of the car.
- Keyboard movement, sprint and jump for desktop testing.
- On-screen mobile joystick, camera, jump and sprint controls on Android.

## Open and run
1. Open this folder in Godot 4.3 or newer.
2. Open `project.godot` and run the main scene.
3. Desktop: WASD / arrows to move, Shift to sprint, Space to jump, V to switch camera; mouse to look.
4. Android: landscape touch joystick on the left, drag the right side to look, and use CAM / JUMP / SPRINT buttons on the right.

## Important prototype limitations
The city is procedural greybox geometry, not final realistic art. The character is a simple placeholder mesh with basic visual variations, not a fully rigged human model. Roads, rivers, bridges and buildings need further collision, navigation, textures, LODs and optimization passes. The interaction demo is a greybox test: it does not yet include realistic hand/finger animation, a rigged handshake NPC, detailed interiors, full inventory UI, weapon firing/reloading, witness AI, police response, advanced pedestrian navigation or schedules, full traffic routing/turning, advanced collision avoidance, pedestrian schedules, police response or multiplayer. Traffic lights currently alternate simple green phases by road axis; traffic following and crosswalk yielding are early prototype behaviors.

## Android export
Install export templates matching your Godot editor version, configure Android SDK/JDK paths, create an Android export preset, then export an APK. A release signing keystore is needed for distribution. This project has not yet been compiled or tested on a physical Android device.

## Performance plan
The project uses Godot's Compatibility renderer. Before expanding the map further, implement district streaming, object pooling, visibility/LOD management, low-cost materials, baked lighting and quality tiers. A massive open world must not load every detailed asset simultaneously on a phone.

## GitHub Actions Android build
This repository includes `.github/workflows/android-apk.yml`. After pushing to `main`, GitHub Actions exports a debug-signed Android APK and uploads it as the `PROJECT-OVERDRIVE-Android-APK` workflow artifact. You can also start it manually from the Actions tab using **Build PROJECT OVERDRIVE Android APK**.

The CI workflow uses the Godot 4.3 Android export image and the Android ARM64 target. This is a development APK, not a Play Store release. A production release should use a private signing keystore stored as GitHub Actions secrets.

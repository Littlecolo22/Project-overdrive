# PROJECT OVERDRIVE — Human Interaction Catalog

This catalog is the design target for the game's character-to-world and character-to-character interaction system. It is a roadmap, not a claim that every action is implemented.

## 1. Locomotion and body control
- Stand, idle, turn in place, look around, walk, jog, sprint, crouch, crawl, kneel, sit, stand up, lie down, roll, stumble, fall, recover, balance, limp.
- Jump, land, vault, climb, mantle, shimmy, descend, use ladders, stairs, ramps and elevators.
- Enter/exit vehicles, mount/dismount bikes, step over obstacles, squeeze through gaps.

## 2. Doors, buildings and architecture
- Reach for handles, turn knobs, push/pull doors, slide doors, lock/unlock, knock, ring doorbells, peek through openings.
- Enter/leave rooms, use gates, shutters, garage doors, windows, drawers, cabinets, safes and lockers.
- Use stairs, elevators, escalators, access panels, switches, intercoms and keypads.
- Respect locked, blocked, occupied, alarmed and restricted entrances.

## 3. Furniture and everyday objects
- Sit on chairs, couches, benches, stools and beds; stand up, recline and lie down.
- Open/close drawers, cupboards, refrigerators, bags and containers.
- Pick up, hold, carry, rotate, inspect, place, drop, throw, push, pull, stack and hand over objects.
- Use phones, computers, keyboards, monitors, controllers, radios, televisions, cameras and tools.
- Eat, drink, pour, cook, clean, wash, sweep, repair and operate common props where appropriate.

## 4. Vehicles and transport
- Approach and inspect a vehicle; open/close doors, trunk, hood and fuel door.
- Sit in driver/passenger seats, fasten seat belt, start/stop engine, steer, accelerate, brake, reverse, use lights, horn and indicators.
- Enter/exit buses, trains, taxis and other transport; board, ride and disembark.
- Refuel, charge, repair, wash, inspect, load and unload cargo.

## 5. Social and communication
- Make eye contact, turn toward a speaker, nod, shake head, wave, point, beckon, shrug, clap and signal.
- Greet, introduce, shake hands, high-five, fist-bump, hug, comfort, congratulate, apologize and say goodbye.
- Talk, listen, interrupt, negotiate, ask questions, give directions, trade, gift, accept/refuse and follow instructions.
- Group behaviors: gather, follow, lead, escort, cooperate, coordinate, warn, celebrate and argue.
- Reactions: surprise, fear, anger, pain, laughter, sadness, confidence, confusion and suspicion.

## 6. Physical contact and conflict
- Friendly contact: handshake, high-five, fist bump, shoulder pat and supportive hug.
- Defensive/reactive movement: flinch, recoil, block, dodge, stumble, fall and recover.
- Sports and play: toss, catch, kick, throw, dance and team gestures.
- Combat actions are a separate game system: stance, aim, attack, defend, take cover, get hit, stagger, surrender and recover.

## 7. Inventory, equipment and tools
- Pick up and equip fictional game equipment; switch slots, holster, stow, inspect, drop, trade and collect.
- Use tools on compatible world objects; operate switches, levers, buttons, valves and control panels.
- Basic fictional weapon pickup, equip, camera-aimed hitscan firing, NPC damage, hit reactions and death behavior are now prototyped. Reloading, weapon switching, recoil tuning, ammunition, cover, surrender and police response remain future work.

## 8. Businesses, money and property
- Use counters, tills, ATMs, vending machines, checkout terminals and service desks.
- Buy, sell, pay, collect change, withdraw, deposit, tip and exchange items.
- Fictional crime gameplay: steal from a register, trespass, break property, trigger alarms, flee, hide and face witness/police consequences.
- Property state should persist: open/closed, locked/unlocked, occupied, empty, damaged, stolen-from and alarmed.

## 9. Character-to-character interaction and AI
- Approach, face, greet, handshake, exchange items, trade, talk, recruit, follow, escort, help and dismiss.
- NPC routines: sit, stand, walk, work, use phones/computers, enter buildings, use doors, sit in vehicles and react to nearby events.
- Awareness: sight, hearing, personal space, line of sight, memory of incidents, trust, fear and suspicion.
- Contextual responses should depend on distance, facing, relationship, current task, permissions and world state.

## 10. World manipulation
- Open/close, switch on/off, activate/deactivate, push/pull, move, rotate, place, build, repair, damage and destroy supported objects.
- Environmental reactions: lights, alarms, security cameras, traffic signals, elevators, garage doors and power systems.
- Physics interactions must be constrained for mobile performance and avoid objects becoming permanently stuck.

## Interaction architecture
Every interactable should declare:
1. A type and player-facing prompt.
2. A valid interaction range and optional facing requirement.
3. An animation/pose and hand target (when a rigged character is available).
4. A state transition (for example closed → open, full → emptied, available → occupied).
5. Gameplay effects, permissions and consequences.
6. Mobile/keyboard/controller input mapping.
7. Save/load behavior when the state must persist.

## Build order
1. Proximity prompts and reusable interaction interface.
2. Doors, seats, cash register and pickup inventory.
3. Rigged character with hand IK, reach poses and sit/stand transitions.
4. NPC clerk with dialogue and handshake animation.
5. Building interiors, locks, keys, drawers, computers and business counters.
6. Vehicle door/seat animations and passenger interactions.
7. NPC schedules, witnesses, alarms and police response.
8. Expanded daily-life actions and advanced physics.

## Current prototype status
The first implementation adds a reusable Godot interactable script and a small greybox storefront test area. Door rotation, sit/stand state, cash balance, a fictional rifle inventory pickup, contextual mobile prompts, a store clerk who greets/talks/shakes hands, simple relationship tracking, and procedural arm/hand gesture poses are prototypes. The character is still built from primitive meshes rather than a skeletal rig, so natural finger motion, hand IK, contact-matched handshake animation, realistic seated leg poses, complete interiors, advanced NPC AI, advanced weapon handling, reload/ammunition systems, and police consequences remain future work.

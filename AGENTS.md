# Southbank (HOOD mod)

A map expansion for HOOD (Steam app 5165390, Godot 4.7, by AOZ). User-facing docs: [README.md](README.md).

## Layout

- `southbank/main.gd`: the district. Block plan (`BLOCKS`), shops, parks, roads, phone app, helpers.
- `southbank/street.gd`: shopfront houses, parked cars, kerb furniture, night lights, the canal walk. `traffic.gd`: moving cars. `air.gd`: no fog indoors.
- `southbank/towers.gd`: walk-in towers, flats, elevators, the penthouse.
- `southbank/people.gd`: staff posts and talk menus, crowds. `crew_group.gd`: Cinders on a corner.
- `southbank/cinders.gd` (delivery run), `cinders_hq.gd` (their building, block 16), `bloom.gd` (Night Bloom and its greenhouse, block 20), `circuit.gd` (street race).
- `southbank/undertow.gd`: the sunken street (block 22), tunnels and bar. Rooms are rectangles in constants at the top: walls and ground holes follow from them.
- `southbank/pins.gd`: icons on the game's map and compass, and how close the map may zoom.
- `southbank/assets/`: our own props, signs and murals, loaded at run time.
- `tools/make_manifest.py`: writes `southbank/mod.json`. Edit names, lines, version and patches there, never in `mod.json`.
- `footage/`, `docs/`: README and Workshop media.

## Rules that keep it working

- Never rename the mod `id`, item ids (`sb_*`) or the `Southbank/CanalHeights/Penthouse` node path: saves use them.
- The `BAKE_BOX` patch is what lets NPCs walk here. New ground must stay inside it, and the grid under 30 million cells (0.15 m).
- Co-op players build the district themselves. Fixed node names (`tick()`), seeded randomness, same order on every peer.
- A joining player builds only ground and routes until their body has arrived. Heavy work before that breaks joining.
- Ground goes through `under.ground()`, so the holes for the Undertow stay open. Never lay a plain `box()` over blocks 16, 20 or 22.
- An archetype id ending in `_vendor` gets a map pin from the game that comes and goes with the NPC. Name ours without it.
- `street.glow()` is off by day. Lights underground or indoors need their own `OmniLight3D`.
- `yaw` 0 looks north (-Z), PI/2 west, PI south. Staff must face their customers.
- Leave 1.5 m of clear floor inside a door: furniture boxes are grown before the walking map is baked.
- The engine stops at 10,240 physics bodies and the city is close. Use `box()` or `solids()`, which share one body per block, not a body per prop.
- Tower meshes have two-sided walls. A view from inside needs an opening cut in `cut()`.
- Use the game's own furnished buildings, props and NPCs before making new ones. Never commit game files.

## The game's code is the spec

Extract the scripts from `HOOD.pck` into a git-ignored `reference/` folder and read them first. Most relevant, under `scripts/`: `world/interior/building_interior.gd`, `npc/npc.gd`, `npc/npc_nav.gd`, `npc/npc_group_point.gd`, `modding/hood_api.gd`.

## Test in the game

Test with the `hood` MCP tools (HoodBridge) when you have them: `start_game` with this mod's folder, `restart_game` after edits, `stop_game` when done. Tell subagents who test to do the same.

1. No errors in the log, solo and with a second player joining.
2. Buy from a shop, run a delivery, ride an elevator, walk into an open flat.
3. A walking path exists from the sidewalk into every building, and no route runs through a wall.
4. Host and client have the same doors, prompts and buildings by name.
5. Look at it on screen. Most mistakes here (people facing walls, blocked doors) never show in a log.

Workshop publishing is public. Ask the maintainer first.

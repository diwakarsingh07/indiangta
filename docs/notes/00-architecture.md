# Note: runtime architecture (M0)

The smallest structure that survives to M4 without a rewrite. Write the surface
first, then the code.

## Autoloads (order matters)

| Name | Script | Responsibility | Milestone |
| --- | --- | --- | --- |
| `Game` | `scripts/core/game.gd` | build version, scene routing, pause/timescale, global flags (debug HUD) | M0 |
| `SaveGame` | `scripts/core/save_game.gd` | 3 slots, JSON at `user://saves/slot_N.json`, checkpoints | M1 |
| `Events` | `scripts/core/events.gd` | signal bus: `wanted_changed`, `mission_started`, `player_died`, `district_entered` | M1 |
| `World` | `scripts/world/world.gd` | chunk streaming, district detection, road graph owner | M1 |
| `Missions` | `scripts/missions/mission_runtime.gd` | load/validate JSON, run steps, checkpoints, rewards | M1 |
| `Radio` | `scripts/audio/radio.gd` | stations, track advance, DJ stingers | M2 |

Rule: autoloads hold state and mediate. Gameplay nodes never reach into each
other directly across systems — they emit on `Events` or call an autoload API.

## Folder → ownership

`scripts/core` infra; `scripts/world` city + streaming; `scripts/vehicles`
driving; `scripts/ai` traffic + crowd; `scripts/missions` runtime; `scripts/ui`
phone/HUD; `scripts/art` palette and art constants; `data/` all authored data
(JSON), never code.

## Data → runtime flow

```
data/missions/*.json ──(validate)──> Missions.load_all()
data/contacts.json   ──> phone Contacts + mission givers
data/city/roads.json ──> World road graph ──> Traffic spawner (M2)
scripts/art/palette.gd ──> district grade + materials (one source of truth)
```

## Determinism
City layout and prop scatter use a seeded RNG (`seed = hash(chunk_key)`), so any
chunk looks the same on every device and every session. Never use unseeded
`randf()` for world content.

## What we deliberately do NOT have in M0
No ECS, no dependency injection, no custom resource framework, no generic
"system manager". Godot's node tree plus five autoloads is enough at this size,
and every abstraction we skip is a week we spend on the lane being fun.

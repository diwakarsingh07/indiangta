# Mission data contract (v1)

Missions are JSON. One runtime interprets all 80. Nothing mission-specific is
allowed in code — if a mission needs behaviour the step types cannot express,
propose a new step type, add it to the schema and to `MissionStepRunner`, and
log it in `DESIGN_DECISIONS.md`.

Files: `data/missions/<id>.json`, one mission per file.
Schema: `data/missions/schema.json` (JSON Schema draft-07 subset, for editors/CI).
Validator: `tools/validate_data.py` (run via `tools/check.sh`).

## Top level

| Field | Type | Req | Notes |
| --- | --- | --- | --- |
| `id` | string `^[a-z0-9_]{3,48}$` | yes | must equal the filename stem, unique |
| `title` | string 1–64 | yes | shown on the phone's mission list |
| `giver_contact` | string | yes | id from `data/contacts.json` |
| `district` | enum | yes | `connaught_place`, `chandni_chowk`, `karol_bagh`, `ito_ring_road`, `dhaula_kuan`, `yamuna_okhla` |
| `trigger` | object | yes | see below |
| `steps` | array 1–12 | yes | executed in order |
| `spawn_table` | array | yes | what to spawn for this mission (may be empty) |
| `fail_conditions` | array | yes | any true → mission failed |
| `reward_cash` | int ≥ 0 | yes | |
| `reward_unlock` | string \| null | yes | unlock id (contact, vehicle, safehouse) |
| `is_story` | bool | yes | story missions get cutscenes, are ordered, cannot be deleted |
| `template` | string \| null | no | template id when this is a configured template mission |
| `act` | int 1–3 | no | story missions only |
| `notes` | string | no | authoring notes, never shown to players |

## `trigger`

```json
{ "type": "radius", "position": [x, z], "radius_m": 12 }
{ "type": "object", "target_ref": "safehouse_paharganj_door" }
{ "type": "time",   "from_hour": 21, "to_hour": 4 }
{ "type": "contact_call", "after_mission": "story_01" }
```
`radius` and `object` triggers need the mission to be unlocked and its contact to
be available. `contact_call` is how story missions chain without a cutscene.

## `steps[]`

| Field | Type | Req | Notes |
| --- | --- | --- | --- |
| `type` | enum | yes | see step types |
| `target_ref` | string \| null | yes | entity/waypoint id, resolved at load |
| `params` | object | yes | per-type, validated |
| `on_complete` | string \| null | yes | step id to jump to; null = next step |
| `on_fail` | string \| null | yes | step id to jump to, or `"@fail"` |
| `dialogue` | array | yes | phone/voice lines played when the step starts (may be empty) |

### Step types and required params

| Type | params | Meaning |
| --- | --- | --- |
| `goto` | `marker_radius_m` | reach a marker |
| `deliver` | `drop_id`, `marker_radius_m`, `requires_vehicle` (bool) | carry a package to a drop |
| `follow` | `distance_min_m`, `distance_max_m`, `fail_after_s` | stay in a band behind a target |
| `protect` | `target_ref`, `health`, `fail_on_death` | keep an NPC alive |
| `destroy` | `target_ref`, `count` | destroy N objects/vehicles |
| `steal_vehicle` | `class`, `district` | take a vehicle of a class |
| `reach_vehicle` | `target_ref` | get to a specific vehicle |
| `survive_timer` | `seconds` | stay alive/wanted for N s |
| `kill_target` | `target_ref` | kill a specific NPC |
| `escape_wanted` | `stars_clear` (1–5) | lose the cops |
| `dialogue` | `lines[]` | phone conversation, no world action |
| `cutscene` | `cutscene_id`, `skippable` | in-engine camera move + phone dialogue |

## `spawn_table[]`

```json
{ "ref": "van_getaway", "kind": "vehicle", "asset": "tempo", "at": [x, y, z], "facing_deg": 90, "count": 1, "tag": "target" }
{ "ref": "guard_1", "kind": "ped", "asset": "guard_lowpoly", "at": [x, y, z], "count": 3, "tag": "hostile" }
{ "ref": "crate_a", "kind": "prop", "asset": "crate", "at": [x, y, z], "count": 4, "tag": "destroyable" }
```
`ref` is what `target_ref` points at. `tag` groups entities for the runtime.

## `fail_conditions[]`

| `type` | params |
| --- | --- |
| `player_death` | — |
| `time_limit` | `seconds` |
| `distance` | `target_ref`, `max_m` |
| `wanted_level` | `min_stars` |
| `target_death` | `target_ref` |
| `vehicle_destroyed` | `target_ref` |
| `abandoned_vehicle` | `target_ref`, `grace_s` |

## Templates

A template mission sets `template` and only overrides configuration. Template
ids and their config keys are fixed by the counts in the spec:

| Template | Count | Config keys (params of the driving step types) |
| --- | --- | --- |
| `courier` | 12 | `package_name`, `pickup`, `drop`, `time_limit_s` |
| `chase` | 10 | `target_vehicle`, `speed_scale`, `distance_max_m` |
| `escape` | 8 | `stars`, `hideout_ref`, `time_limit_s` |
| `protect` | 8 | `target_ref`, `health`, `waves` |
| `steal` | 8 | `vehicle_class`, `district`, `alarm` |
| `race` | 8 | `checkpoints[]`, `laps`, `rival_count` |
| `hit` | 6 | `target_ref`, `escape_stars` |
| `rescue` | 5 | `hostage_ref`, `captor_ref`, `drop` |
| **total** | **65** | |

## Example

See `data/missions/slice_courier_01.json` (authored, M1 slice) and
`data/missions/tmpl_courier_chandni_02.json` (template-configured, M2 shape).

## Rules the validator enforces
1. `id` matches filename, is unique across the folder.
2. `giver_contact` exists in `data/contacts.json`.
3. `district` is one of the six.
4. Every `target_ref` and `object`/`radius` reference resolves inside the mission
   (its `spawn_table` refs or a `checkpoint`/`waypoint` param).
5. Every `on_complete` / `on_fail` points at a real step id or `@fail`.
6. Step params match the per-type required keys.
7. `is_story` ⇒ `act` present; `template` present ⇒ `is_story` false.
8. Rewards within band: story 2000–15000, template 400–3000.

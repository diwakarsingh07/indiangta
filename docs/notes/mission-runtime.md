# Note: mission runtime API surface (M0 design, M1 code)

Written before the code, per the working rules. JSON contract lives in
`docs/MISSION_SCHEMA.md`.

## Data
```gdscript
class_name MissionDef          # immutable, parsed from JSON
var id: String
var title: String
var giver_contact: String
var district: String
var trigger: Dictionary
var steps: Array[Dictionary]
var spawn_table: Array[Dictionary]
var fail_conditions: Array[Dictionary]
var reward_cash: int
var reward_unlock: String
var is_story: bool
var template: String
```

## Runtime (autoload `Missions`)
```gdscript
signal mission_started(id: String)
signal step_entered(mission_id: String, step_index: int)
signal mission_completed(id: String, cash: int)
signal mission_failed(id: String, reason: String)
signal objective_changed(text: String)

func load_all(dir := "res://data/missions") -> Array[String]   # returns errors
func available(district: String) -> Array[MissionDef]
func start(id: String) -> bool                                  # fails if busy
func abort(reason: String) -> void
func complete() -> void
func current_objective() -> String
func save_checkpoint() -> Dictionary                            # into SaveGame
func restore_checkpoint(data: Dictionary) -> void
```

## Step runner
```gdscript
class MissionStepRunner:
    func enter(step: Dictionary) -> void
    func tick(delta: float) -> void           # called by Missions._process
    func evaluate_conditions() -> String      # "" = ok, else fail reason
    func advance(branch: String) -> void      # follows on_complete / on_fail / @fail
```
One runner instance per active mission. Each step type is a small
`StepBehaviour` subclass with `enter/tick/exit` and a `failure_reason()`.
Step behaviours never touch UI; they emit on `Events` and `objective_changed`.

## Contract with other systems
| System | Direction | Signal / call |
| --- | --- | --- |
| Wanted | Wanted → Missions | `Events.wanted_changed(stars)` for `escape_wanted` |
| Player | Player → Missions | `Events.player_died` for `player_death` fail |
| Vehicles | Missions → Vehicles | `spawn_vehicle(asset, pos, facing)` |
| Phone | Phone → Missions | `Missions.start(id)` from the launcher |
| SaveGame | → Missions | `save_checkpoint()` / `restore_checkpoint()` |
| Audio | Missions → Audio | `Events.dialogue_line(contact, text)` |

## Checkpoint rule
A checkpoint is captured at the **start of every step** that follows a `goto`,
`cutscene` or `dialogue` step, plus once at mission start. Restoring puts the
player at the step's spawn point with the step's spawn table re-spawned and the
wanted level at the value it had when the checkpoint was taken. Failure never
restores a checkpoint mid-chase — it restarts at the last step start, which is
how we keep retries quick on a phone.

## TODO for M1
- [ ] Implement `load_all` + validator parity with `tools/validate_missions.py`.
- [ ] Implement step behaviours: goto, deliver, reach_vehicle, survive_timer, dialogue.
- [ ] Build `slice_courier_01` end to end with checkpoints.
- [ ] Add the remaining 7 step types at M2, not before.

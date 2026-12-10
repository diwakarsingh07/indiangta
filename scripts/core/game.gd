extends Node
## Global runtime singleton: build identity, scene routing, debug flags.
## Keep it small — state lives here, gameplay does not.

const BUILD_VERSION := "0.1.0"
const PROJECT_NAME := "Gully"

## Performance HUD (scripts/debug/perf_hud.gd) starts on for debug builds and
## on any mobile build, so a phone install always shows its own numbers.
var show_perf := true

## Virtual joystick output (scripts/ui/virtual_joystick.gd). Read by the player
## controller so touch movement works without coupling UI to gameplay.
var joystick_dir := Vector2.ZERO

## M1 economy / wanted / mission state.
var money := 0
var wanted_level := 0  # 0..5
var heat := 0.0        # decays over time; thresholds raise wanted_level
var mission_state := "idle"  # idle | active | complete
var mission_id := ""
var mission_reward := 0

## Gang territory the player is standing in, or "" outside every zone.
var territory := ""


func _process(delta: float) -> void:
	# Heat decay: wanted level drops over time when not in a chase.
	if heat > 0.0:
		heat = maxf(heat - delta * 4.0, 0.0)
		var new_level := 0
		if heat >= 80.0: new_level = 5
		elif heat >= 60.0: new_level = 4
		elif heat >= 40.0: new_level = 3
		elif heat >= 20.0: new_level = 2
		elif heat > 0.0: new_level = 1
		if new_level != wanted_level:
			wanted_level = new_level

func _ready() -> void:
	show_perf = OS.is_debug_build() or OS.has_feature("mobile")
	print("%s %s | renderer=%s | headless=%s" % [
		PROJECT_NAME,
		BUILD_VERSION,
		RenderingServer.get_video_adapter_name(),
		str(DisplayServer.get_name() == "headless"),
	])


func version_string() -> String:
	return "%s %s" % [PROJECT_NAME, BUILD_VERSION]


## Single entry point for scene swaps so a later streaming system has one place
## to hook (unload chunks, stop audio, drop input focus).
func goto_scene(path: String) -> bool:
	if not ResourceLoader.exists(path):
		push_error("Game.goto_scene: missing scene %s" % path)
		return false
	get_tree().change_scene_to_file(path)
	return true

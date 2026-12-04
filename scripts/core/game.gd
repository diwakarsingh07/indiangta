extends Node
## Global runtime singleton: build identity, scene routing, debug flags.
## Keep it small — state lives here, gameplay does not.

const BUILD_VERSION := "0.1.0-m0"
const PROJECT_NAME := "Gully"

## Performance HUD (scripts/debug/perf_hud.gd) starts on for debug builds and
## on any mobile build, so a phone install always shows its own numbers.
var show_perf := true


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

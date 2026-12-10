extends Node
## Save / checkpoint system. 3 numbered slots + an autosave slot.
## Stores player transform, money, wanted, mission state as JSON.

const SLOT_COUNT := 3

func _slot_path(slot: int) -> String:
	return "user://save_%d.json" % slot

const AUTOSAVE_PATH := "user://save_autosave.json"

func _collect_state() -> Dictionary:
	var state := {}
	state["money"] = Game.money
	state["wanted_level"] = Game.wanted_level
	state["heat"] = Game.heat
	state["mission_state"] = Game.mission_state
	state["mission_id"] = Game.mission_id
	state["mission_reward"] = Game.mission_reward
	var player := get_tree().get_first_node_in_group("player")
	if player:
		state["player_pos"] = [player.global_position.x, player.global_position.y, player.global_position.z]
		state["player_health"] = player.health if "health" in player else 100.0
	var car := _occupied_car()
	if car:
		state["car_name"] = str(car.name)
		state["car_pos"] = [car.global_position.x, car.global_position.y, car.global_position.z]
	return state


func _occupied_car() -> Node3D:
	for node in get_tree().get_nodes_in_group("vehicles"):
		if node is Node3D and node.get("occupied") == true:
			return node as Node3D
	return null

func save(slot: int) -> bool:
	if slot < 1 or slot > SLOT_COUNT:
		return false
	var f := FileAccess.open(_slot_path(slot), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(_collect_state(), "\t"))
	f.close()
	return true

func autosave() -> void:
	var f := FileAccess.open(AUTOSAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(_collect_state(), "\t"))
	f.close()

func load_slot(slot: int) -> bool:
	var path := _slot_path(slot) if slot >= 1 else AUTOSAVE_PATH
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	_apply_state(parsed)
	return true

func _apply_state(s: Dictionary) -> void:
	Game.money = int(s.get("money", 0))
	Game.wanted_level = int(s.get("wanted_level", 0))
	Game.heat = float(s.get("heat", 0.0))
	Game.mission_state = str(s.get("mission_state", "idle"))
	Game.mission_id = str(s.get("mission_id", ""))
	Game.mission_reward = int(s.get("mission_reward", 0))
	var player := get_tree().get_first_node_in_group("player")
	if player and s.has("player_pos"):
		var p = s["player_pos"]
		player.global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
		if "health" in player and s.has("player_health"):
			player.health = float(s["player_health"])
	var car: Node3D = null
	if get_tree().current_scene and s.has("car_name"):
		car = get_tree().current_scene.find_child(str(s["car_name"]), true, false) as Node3D
	if car and s.has("car_pos"):
		var c = s["car_pos"]
		car.global_position = Vector3(float(c[0]), float(c[1]), float(c[2]))

func has_save(slot: int) -> bool:
	var path := _slot_path(slot) if slot >= 1 else AUTOSAVE_PATH
	return FileAccess.file_exists(path)

func delete_slot(slot: int) -> void:
	var path := _slot_path(slot) if slot >= 1 else AUTOSAVE_PATH
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
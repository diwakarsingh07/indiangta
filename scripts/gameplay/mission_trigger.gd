extends Area3D
## M1 vertical slice mission trigger. When the player enters the radius, the HUD
## objective updates and the trigger disables itself. Real mission runtime
## (steps, fail conditions, rewards) arrives in M2.

@export var objective_text := "Objective reached."
@export var one_shot := true
@export var reward := 0

var _fired := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if _fired and one_shot:
		return
	if not body.is_in_group("player"):
		return
	_fired = true
	var hud := _find_hud()
	if hud and hud.has_method("set_mission"):
		hud.set_mission(objective_text)
	if reward > 0:
		Game.money += reward
		Game.mission_state = "complete"
		Game.mission_reward = reward
	if one_shot:
		set_deferred("monitoring", false)

func _find_hud() -> Node:
	var tree := get_tree()
	if tree == null:
		return null
	for n in tree.get_nodes_in_group(""):
		pass
	# Walk up to the scene root then find GameHUD.
	var root := tree.current_scene
	if root == null:
		return null
	return root.find_child("GameHUD", true, false)
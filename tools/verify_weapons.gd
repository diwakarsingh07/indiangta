extends SceneTree
## Headless check of the weapon system: ammo, semi/auto fire, reload, slot
## switch and an actual hitscan hit on a breakable crate.
## Run: ./.tools/godot --headless --path . --script res://tools/verify_weapons.gd

var _failures := 0


func _initialize() -> void:
	_run()


func _check(label: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", label, (" — " + detail) if detail != "" else ""])
	if not ok:
		_failures += 1


func _run() -> void:
	var scene: Node = load("res://scenes/world/test_street.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await physics_frame

	var player = get_first_node_in_group("player")
	var weapons = scene.find_child("WeaponSystem", true, false)
	var crate = scene.find_child("Crate0", true, false)
	_check("player and weapon system exist", player != null and weapons != null and crate != null)
	if player == null or weapons == null or crate == null:
		quit(1)
		return

	_check("starts on the sidearm", weapons.weapon_name() == "Pistol", weapons.weapon_name())
	_check("dual pistols have 12 + 12", weapons.mag() == 12 and int(weapons._reserve["pistol"]) == 96, weapons.ammo_text())

	# --- semi-auto pistol: one tap, one round
	player.fire_weapon()
	await process_frame
	_check("one tap fires one round", weapons.mag() == 11, weapons.ammo_text())
	player.release_trigger()

	# --- hitscan: wait out the pistol's 0.19 s cycle, aim at the crate, fire
	await create_timer(0.3).timeout
	var crate_health: float = crate.health
	if player.camera != null:
		player.camera.look_at(crate.global_position + Vector3.UP * 0.4, Vector3.UP)
	player.fire_weapon()
	await process_frame
	player.release_trigger()
	_check("shot damages the crate", crate.health < crate_health, "%0.0f -> %0.0f" % [crate_health, crate.health])
	_check("the shot spent a round", weapons.mag() == 10, weapons.ammo_text())

	# --- reload
	player.reload_weapon()
	await create_timer(1.4).timeout
	_check("reload refills the magazine", weapons.mag() == 12, weapons.ammo_text())

	# --- primary slot
	player.switch_weapon()
	await process_frame
	_check("swap reaches the SMG", weapons.weapon_name() == "SMG", weapons.weapon_name())
	_check("SMG magazine is 30", weapons.mag() == 30, weapons.ammo_text())
	_check("SMG is full-auto", bool(weapons.current().get("auto", false)))

	# --- auto fire while the trigger is held
	player.fire_weapon()
	await create_timer(0.35).timeout
	player.release_trigger()
	_check("holding the trigger fires several SMG rounds", weapons.mag() <= 27, weapons.ammo_text())

	# --- no launchers in the pack
	var all_ids := ""
	for slot in weapons.slots:
		all_ids += str(slot["id"]) + " "
	_check("pack is two slots, no launcher", weapons.slots.size() == 2, all_ids)

	print("\n%s (%d failure%s)" % ["WEAPONS OK" if _failures == 0 else "WEAPONS FAILED", _failures, "" if _failures == 1 else "s"])
	quit(0 if _failures == 0 else 1)

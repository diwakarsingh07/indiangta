class_name Gangs
extends Node3D
## Three street gangs, one per district. Each gang owns a territory rectangle,
## walks its own members on the street, parks one car and paints one tag.
##
## Behaviour is deliberately simple and readable: a member walks his street
## until the player is inside the territory with heat on him, then the members
## of that gang chase. No combat AI yet — that is the next slice.

const DEFS := [
	{
		"id": "purani_dilli",
		"name": "Purani Dilli Boys",
		"colour": Color(0.72, 0.12, 0.10),
		"accent": Color(0.95, 0.66, 0.11),
		"zone": Rect2(320, -740, 440, 460),
		"spawn": Rect2(340, -560, 400, 120),
		"members": 8,
		"car": "muscle",
		"car_pos": Vector3(420, 0.05, -560),
		"car_yaw": PI * 0.5,
	},
	{
		"id": "karol_bagh",
		"name": "Karol Bagh Crew",
		"colour": Color(0.10, 0.28, 0.62),
		"accent": Color(0.90, 0.90, 0.92),
		"zone": Rect2(-840, -740, 520, 620),
		"spawn": Rect2(-820, -470, 460, 100),
		"members": 7,
		"car": "suv",
		"car_pos": Vector3(-620, 0.05, -420),
		"car_yaw": 0.0,
	},
	{
		"id": "okhla",
		"name": "Okhla Syndicate",
		"colour": Color(0.12, 0.42, 0.24),
		"accent": Color(0.95, 0.80, 0.20),
		"zone": Rect2(320, 210, 440, 530),
		"spawn": Rect2(340, 440, 400, 120),
		"members": 7,
		"car": "pickup",
		"car_pos": Vector3(520, 0.05, 420),
		"car_yaw": PI * 0.5,
	},
]

var members: Array[Pedestrian] = []
var cars: Array[Vehicle] = []

var _zone := ""
var _hostile := false


func build(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	name = "Gangs"

	for g in DEFS:
		for i in int(g["members"]):
			var def := CharacterDef.from_file("res://data/characters/ranveer.json")
			if def == null:
				continue
			def.shirt = g["colour"]
			def.trousers = Color(0.10, 0.10, 0.12)
			def.accent = g["accent"]
			def.headgear = "cap"
			var ped := Pedestrian.new()
			ped.name = "Gang_%s_%d" % [g["id"], i]
			ped.setup_zone(def, g["spawn"], seed_value + members.size() * 17)
			ped.gang_id = g["id"]
			ped.gang_colour = g["colour"]
			add_child(ped)
			members.append(ped)

		var car := Vehicle.new()
		car.name = "GangCar_%s" % g["id"]
		car.spec_id = g["car"]
		car.paint = g["colour"]
		car.position = g["car_pos"]
		car.rotation.y = float(g["car_yaw"])
		add_child(car)
		cars.append(car)

		_tag(g)

	return {"gangs": DEFS.size(), "gang_members": members.size(), "gang_cars": cars.size()}


## A painted tag on the territory edge: a coloured board with the gang name.
func _tag(g: Dictionary) -> void:
	var zone: Rect2 = g["zone"]
	var root := Node3D.new()
	root.name = "Tag_%s" % g["id"]
	root.position = Vector3(zone.get_center().x, 0.0, zone.position.y + 6.0)
	add_child(root)

	var board := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(9.0, 2.4, 0.3)
	board.mesh = mesh
	board.position = Vector3(0, 3.0, 0)
	board.material_override = Palette.flat(g["colour"])
	root.add_child(board)

	var label := Label3D.new()
	label.text = str(g["name"]).to_upper()
	label.font_size = 64
	label.pixel_size = 0.012
	label.modulate = g["accent"]
	label.position = Vector3(0, 3.0, -0.2)
	label.rotation.y = PI
	root.add_child(label)


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var p := Vector2(player.global_position.x, player.global_position.z)
	var inside := ""
	for g in DEFS:
		if (g["zone"] as Rect2).has_point(p):
			inside = str(g["id"])
			break

	if inside != _zone:
		_zone = inside
		_announce(inside)

	var game := get_node_or_null("/root/Game")
	var wanted := int(game.get("wanted_level")) if game != null else 0
	var hostile := inside != "" and wanted > 0
	if hostile != _hostile:
		_hostile = hostile
	for m in members:
		m.hostile = hostile and m.gang_id == inside


func _announce(inside: String) -> void:
	var text := ""
	if inside != "":
		for g in DEFS:
			if str(g["id"]) == inside:
				text = "Territory: %s — keep your head down" % str(g["name"])
				break
	var game := get_node_or_null("/root/Game")
	if game != null:
		game.set("territory", text)
	var scene := get_tree().current_scene
	if scene == null:
		return
	var hud := scene.find_child("GameHUD", true, false)
	if hud != null and hud.has_method("set_mission") and text != "":
		hud.set_mission(text)

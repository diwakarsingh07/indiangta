class_name CharacterDef
extends RefCounted
## Immutable description of a character, parsed from data/characters/*.json.
## Proportions are data on purpose: the placeholder rig, the M1 Blender rig and
## the M3 cutscene blocking all read the same numbers.

const DEFAULT_HEIGHT := 1.75

var id := ""
var display_name := ""
var role := ""
var home_district := ""
var tagline := ""

# Body — all metres, all full widths (not radii).
var height_m := DEFAULT_HEIGHT
var shoulder_m := 0.44
var chest_m := 0.38
var waist_m := 0.30
var hip_m := 0.36
var arm_m := 0.12
var thigh_m := 0.16
var build := "average"

# Look — colours are palette entries or explicit skin/hair values.
var skin := Color(0.55, 0.38, 0.27)
var hair := Color(0.10, 0.08, 0.07)
var shirt := Color(0.75, 0.54, 0.24)
var trousers := Color(0.12, 0.16, 0.22)
var accent := Color(0.95, 0.66, 0.11)
var headgear := "none"
var carry := "none"
# Clothing cut. "crop" leaves the midriff and forearms bare, "shorts" exposes
# the leg below mid-thigh, "sandals" swaps the shoe box for a strapped flat.
var top := "full"
var bottom := "long"
var footwear := "shoes"

# Story relationships (see docs/notes/characters.md).
var partner := ""
var relationship := ""


static func from_file(path: String) -> CharacterDef:
	if not FileAccess.file_exists(path):
		push_error("CharacterDef: missing file %s" % path)
		return null
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("CharacterDef: invalid JSON in %s" % path)
		return null

	var data: Dictionary = parsed
	var def := CharacterDef.new()
	def.id = str(data.get("id", ""))
	def.display_name = str(data.get("display_name", def.id))
	def.role = str(data.get("role", ""))
	def.home_district = str(data.get("home_district", ""))
	def.tagline = str(data.get("tagline", ""))

	var body: Dictionary = data.get("body", {})
	def.height_m = float(body.get("height_m", DEFAULT_HEIGHT))
	def.shoulder_m = float(body.get("shoulder_m", 0.44))
	def.chest_m = float(body.get("chest_m", 0.38))
	def.waist_m = float(body.get("waist_m", 0.30))
	def.hip_m = float(body.get("hip_m", 0.36))
	def.arm_m = float(body.get("arm_m", 0.12))
	def.thigh_m = float(body.get("thigh_m", 0.16))
	def.build = str(body.get("build", "average"))

	var look: Dictionary = data.get("look", {})
	def.skin = _colour(look, "skin", def.skin)
	def.hair = _colour(look, "hair", def.hair)
	def.shirt = _colour(look, "shirt", def.shirt)
	def.trousers = _colour(look, "trousers", def.trousers)
	def.accent = _colour(look, "accent", def.accent)
	def.headgear = str(look.get("headgear", "none"))
	def.carry = str(look.get("carry", "none"))
	def.top = str(look.get("top", "full"))
	def.bottom = str(look.get("bottom", "long"))
	def.footwear = str(look.get("footwear", "shoes"))

	var rel: Dictionary = data.get("relationship", {})
	def.partner = str(rel.get("partner", ""))
	def.relationship = str(rel.get("status", ""))

	if def.id.is_empty():
		push_error("CharacterDef: %s has no id" % path)
		return null
	return def


static func _colour(source: Dictionary, key: String, fallback: Color) -> Color:
	if not source.has(key):
		return fallback
	var raw := str(source[key])
	return Color.html(raw) if Color.html_is_valid(raw) else fallback

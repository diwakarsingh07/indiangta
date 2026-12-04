class_name Palette
extends RefCounted
## The single source of truth for city colour (docs/ART_STYLE_GUIDE.md).
## Never hardcode a hex in a scene, shader or material — add it here.

const DUST_OCHRE := Color(0.7529, 0.5412, 0.2431)      # #C08A3E
const SUNSET_ORANGE := Color(0.8941, 0.3922, 0.1725)   # #E4642C
const MONSOON_GREY := Color(0.4314, 0.4627, 0.5059)    # #6E7681
const MARIGOLD_NEON := Color(0.9490, 0.6588, 0.1137)   # #F2A81D
const YAMUNA_GREEN := Color(0.2471, 0.4196, 0.2902)    # #3F6B4A
const WHITEWASH := Color(0.9098, 0.8863, 0.8392)       # #E8E2D6
const DEEP_SHADOW := Color(0.1176, 0.1647, 0.2196)     # #1E2A38
const KACHRA_BROWN := Color(0.4784, 0.4157, 0.3333)    # #7A6A55

## Shared material cache. One material per colour, reused across every mesh that
## uses it — cheap draw-call batching now, district atlases at M2.
static var _materials: Dictionary = {}


static func flat(color: Color) -> StandardMaterial3D:
	var key := color.to_html(false)
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.resource_name = "flat_%s" % key
	mat.albedo_color = color
	mat.metallic = 0.0
	mat.roughness = 0.85
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_materials[key] = mat
	return mat


## Emissive signage material (marigold neon). Budget: <= 40 on screen.
static func emissive(color: Color, energy: float = 2.2) -> StandardMaterial3D:
	var key := "em_%s_%.2f" % [color.to_html(false), energy]
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.resource_name = key
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_materials[key] = mat
	return mat


## Per-district colour grade + fog, applied with the lighting at load.
static func district_grade(district: String) -> Dictionary:
	match district:
		"chandni_chowk":
			return {
				"fog_color": Color(0.84, 0.71, 0.53),
				"fog_density": 0.014,
				"saturation": 1.18,
				"contrast": 1.08,
				"sun_energy": 1.45,
			}
		"connaught_place":
			return {
				"fog_color": Color(0.78, 0.80, 0.82),
				"fog_density": 0.006,
				"saturation": 1.02,
				"contrast": 1.10,
				"sun_energy": 1.65,
			}
		"karol_bagh":
			return {
				"fog_color": Color(0.55, 0.45, 0.55),
				"fog_density": 0.010,
				"saturation": 1.10,
				"contrast": 1.05,
				"sun_energy": 0.95,
			}
		"ito_ring_road":
			return {
				"fog_color": Color(0.60, 0.64, 0.67),
				"fog_density": 0.012,
				"saturation": 0.82,
				"contrast": 1.00,
				"sun_energy": 0.85,
			}
		"dhaula_kuan":
			return {
				"fog_color": Color(0.85, 0.82, 0.74),
				"fog_density": 0.008,
				"saturation": 0.90,
				"contrast": 1.04,
				"sun_energy": 1.80,
			}
		"yamuna_okhla":
			return {
				"fog_color": Color(0.52, 0.58, 0.52),
				"fog_density": 0.013,
				"saturation": 0.88,
				"contrast": 1.06,
				"sun_energy": 1.10,
			}
		_:
			return {
				"fog_color": Color(0.78, 0.70, 0.58),
				"fog_density": 0.012,
				"saturation": 1.10,
				"contrast": 1.05,
				"sun_energy": 1.45,
			}

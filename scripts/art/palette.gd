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


## Per-district colour grade, sky and depth fog, applied with the lighting at
## load. Fog is DEPTH fog (begin/end in metres) rather than density fog: density
## fog veils the whole frame, including the character 5 m away.
static func district_grade(district: String) -> Dictionary:
	match district:
		"chandni_chowk":
			return {
				"sun_color": Color(1.0, 0.86, 0.66),
				"sun_energy": 1.95,
				"ambient": 0.44,
				"sky_top": Color(0.30, 0.40, 0.54),
				"sky_horizon": Color(0.93, 0.72, 0.50),
				"fog_color": Color(0.86, 0.72, 0.53),
				"fog_energy": 0.75,
				"fog_begin": 26.0,
				"fog_end": 150.0,
				"saturation": 1.16,
				"contrast": 1.18,
			}
		"delhi_city":
			return {
				"sun_color": Color(1.0, 0.93, 0.80),
				"sun_energy": 2.10,
				"ambient": 0.50,
				"sky_top": Color(0.32, 0.52, 0.78),
				"sky_horizon": Color(0.86, 0.84, 0.76),
				"fog_color": Color(0.82, 0.80, 0.72),
				"fog_energy": 0.50,
				"fog_begin": 80.0,
				"fog_end": 700.0,
				"saturation": 1.05,
				"contrast": 1.12,
			}
		"connaught_place":
			return {
				"sun_color": Color(1.0, 0.97, 0.92),
				"sun_energy": 2.25,
				"ambient": 0.45,
				"sky_top": Color(0.34, 0.52, 0.76),
				"sky_horizon": Color(0.80, 0.86, 0.92),
				"fog_color": Color(0.80, 0.84, 0.88),
				"fog_energy": 0.55,
				"fog_begin": 55.0,
				"fog_end": 260.0,
				"saturation": 1.04,
				"contrast": 1.20,
			}
		"karol_bagh":
			return {
				"sun_color": Color(1.0, 0.72, 0.60),
				"sun_energy": 1.05,
				"ambient": 0.30,
				"sky_top": Color(0.22, 0.20, 0.36),
				"sky_horizon": Color(0.68, 0.42, 0.54),
				"fog_color": Color(0.52, 0.40, 0.50),
				"fog_energy": 0.70,
				"fog_begin": 22.0,
				"fog_end": 130.0,
				"saturation": 1.12,
				"contrast": 1.10,
			}
		"ito_ring_road":
			return {
				"sun_color": Color(0.86, 0.90, 0.96),
				"sun_energy": 0.80,
				"ambient": 0.52,
				"sky_top": Color(0.52, 0.57, 0.62),
				"sky_horizon": Color(0.76, 0.78, 0.80),
				"fog_color": Color(0.62, 0.66, 0.69),
				"fog_energy": 0.65,
				"fog_begin": 40.0,
				"fog_end": 220.0,
				"saturation": 0.84,
				"contrast": 1.04,
			}
		"dhaula_kuan":
			return {
				"sun_color": Color(1.0, 0.96, 0.88),
				"sun_energy": 2.45,
				"ambient": 0.55,
				"sky_top": Color(0.46, 0.60, 0.78),
				"sky_horizon": Color(0.92, 0.90, 0.82),
				"fog_color": Color(0.88, 0.85, 0.76),
				"fog_energy": 0.55,
				"fog_begin": 50.0,
				"fog_end": 240.0,
				"saturation": 0.92,
				"contrast": 1.08,
			}
		"yamuna_okhla":
			return {
				"sun_color": Color(0.92, 0.94, 0.82),
				"sun_energy": 1.15,
				"ambient": 0.40,
				"sky_top": Color(0.40, 0.48, 0.42),
				"sky_horizon": Color(0.66, 0.70, 0.60),
				"fog_color": Color(0.55, 0.60, 0.53),
				"fog_energy": 0.70,
				"fog_begin": 24.0,
				"fog_end": 140.0,
				"saturation": 0.90,
				"contrast": 1.08,
			}
		_:
			return {
				"sun_color": Color(1.0, 0.90, 0.74),
				"sun_energy": 1.85,
				"ambient": 0.42,
				"sky_top": Color(0.34, 0.46, 0.60),
				"sky_horizon": Color(0.88, 0.76, 0.60),
				"fog_color": Color(0.80, 0.72, 0.58),
				"fog_energy": 0.65,
				"fog_begin": 30.0,
				"fog_end": 180.0,
				"saturation": 1.05,
				"contrast": 1.08,
			}

class_name Quality
extends RefCounted
## Graphics quality tiers (DESIGN_DECISIONS.md DD-008).
##
## One scene, three looks. The tier changes lighting/shadow/post settings only —
## never scene content, so gameplay stays identical between phone and PC:
##
##   LOW   — what ships to Android (mobile renderer): the pre-DD-008 settings.
##   HIGH  — desktop default. SSAO, 4096 shadow atlas, 4 splits, MSAA 2x.
##   ULTRA — the `pc-look` branch (FORCE_TIER below). HIGH + SSIL + volumetric
##           smog + MSAA 4x + 150 m shadow distance.
##
## Never enable a Forward+ only effect in LOW: the Mobile renderer ignores it,
## so it is frame time spent on a look the shipping phone cannot reproduce
## (DD-002). Every effect here is gated on the renderer actually being
## `forward_plus`, because ULTRA settings on the mobile renderer are the exact
## bug DD-007 had to undo.

const LOW := 0
const HIGH := 1
const ULTRA := 2

## Build-time default tier. "" means auto-detect (mobile -> LOW, desktop ->
## HIGH). The `pc-look` branch sets this to "ultra" for the Windows build.
const FORCE_TIER := ""

static var _resolved := -1


static func current() -> int:
	if _resolved >= 0:
		return _resolved
	var forced := FORCE_TIER
	# A command-line override wins over the build default, so the same exe can
	# be compared at both tiers: godot -- --quality=high
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--quality="):
			forced = arg.split("=")[1].to_lower()
	match forced:
		"low":
			_resolved = LOW
		"high":
			_resolved = HIGH
		"ultra":
			_resolved = ULTRA
		_:
			if OS.has_feature("mobile") or _renderer() == "mobile":
				_resolved = LOW
			else:
				_resolved = HIGH
	return _resolved


static func label() -> String:
	match current():
		LOW:
			return "LOW"
		HIGH:
			return "HIGH"
		_:
			return "ULTRA"


## Camera far plane in metres. ULTRA sees further, but only as far as the
## content allows: the M0 lane's ground is 260 m long, so beyond that there is
## nothing to look at yet. Raise this together with the ground, not before it.
static func camera_far() -> float:
	return 300.0 if current() >= HIGH else 220.0


## Applies the tier to an already-configured Environment and sun. Called from
## TestStreet._build_lighting() once the per-district grade is in place.
static func apply(env: Environment, sun: DirectionalLight3D, viewport: Viewport) -> void:
	var tier := current()
	var forward := _renderer() == "forward_plus"

	if sun != null:
		var near_shadow := tier >= ULTRA
		sun.directional_shadow_max_distance = 150.0 if near_shadow else (130.0 if tier >= HIGH else 90.0)
		sun.directional_shadow_mode = (
			DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			if tier >= HIGH
			else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		)
		RenderingServer.directional_shadow_atlas_set_size(4096 if tier >= HIGH else 2048, true)

	# SSAO/SSIL ground the frame: without them flat-colour boxes float, because
	# nothing collects darkness in corners. Forward+ only.
	env.ssao_enabled = tier >= HIGH and forward
	if env.ssao_enabled:
		env.ssao_radius = 1.4
		env.ssao_intensity = 2.0
		env.ssao_power = 1.6
		env.ssao_detail = 0.6
		env.ssao_light_affect = 0.25

	env.ssil_enabled = tier >= ULTRA and forward
	if env.ssil_enabled:
		env.ssil_radius = 5.0
		env.ssil_intensity = 0.9
		env.ssil_sharpness = 0.98

	# Smog you can see the sun through. Kept thin on purpose: depth fog already
	# attenuates the far field, and stacking a dense volumetric pass on top is
	# exactly how the beige veil in DD-007 happened.
	env.volumetric_fog_enabled = tier >= ULTRA and forward
	if env.volumetric_fog_enabled:
		env.volumetric_fog_density = 0.004
		env.volumetric_fog_albedo = env.fog_light_color.darkened(0.35)
		env.volumetric_fog_emission = Color.BLACK
		env.volumetric_fog_length = 48.0
		env.volumetric_fog_anisotropy = 0.55
		env.volumetric_fog_ambient_inject = 0.2
		env.volumetric_fog_sky_affect = 0.15

	if viewport != null and forward:
		viewport.msaa_3d = Viewport.MSAA_4X if tier >= ULTRA else (Viewport.MSAA_2X if tier >= HIGH else Viewport.MSAA_DISABLED)
		viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED


static func _renderer() -> String:
	if RenderingServer.has_method("get_current_rendering_method"):
		return str(RenderingServer.call("get_current_rendering_method"))
	return "forward_plus"

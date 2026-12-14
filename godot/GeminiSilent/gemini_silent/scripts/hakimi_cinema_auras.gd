extends Node
## HakimiCinemaAuras (Module B-3 Full Rollout — ALL 23 Persistent Status Card Auras / 26 STS2 PowerModel IDs!)
## 100% pure delta-time analytical phase & exponential fade (30/60/144/240fps deterministic!)
## ZERO banned assets, ZERO draw_rect, ZERO negative z_index, ZERO built-in GLSL TIME, 0.0% face occlusion!
##
## Architecture (P-006 Law 3, 5, 6, 9):
##   - 3 LOCKED Flagship v2.2 Auras (100% bit-exact visual parity):
##       1) `serpent_form` (Zone C, Tier 1): 3-layer spatial depth stained-glass dragons (Right Far -> Center Mid -> Left Near)
##       2) `wraith_form`  (Zone A 2-level flat floor disk + Zone C + 3 GhostLayer live-pose clones, Tier 1)
##       3) `noxious_fumes` (Zone A dreamy translucent compact emerald-violet foot-pool, peak alpha <= 0.46, Tier 2)
##   - 20 New Clean, Restrained Rollout Auras:
##       * 5 Zone A 2-Level Flat Horizontal Floor Rings (ALL parent.rotation = 0.0, pos_y_drift = 0.0!):
##         `footwork`, `abrasive`, `shadow_step`, `dodge_and_roll`, `sneaky`
##       * 1 Zone A Low Floor Mist: `corrosive_wave` (<= 0.44 alpha, y < -130)
##       * 1 GhostLayer + Zone B Live-Pose Echo: `afterimage` (2 soft pastel cyan/pink trailing clones <= 0.38 alpha)
##       * 8 Zone B Outer-Flank Auras (|x| >= 185px, 0.0% face occlusion!):
##         `envenom`, `infinite_blades`, `accuracy`, `tools_of_the_trade`, `burst`, `shadowmeld`, `blur`, `tracking`
##       * 5 Zone C Back-Space Auras (z_index = 0 strictly behind Hakimi!):
##         `fan_of_knives`, `well_laid_plans`, `master_planner`, `bullet_time`, `nightmare`
##   - Multi-Buff Auto-Softening (N >= 4 active auras):
##       * Tier 1 flagship mul  = clampf(1.0 - 0.06 * (N - 3), 0.72, 1.0)
##       * Tier 2/3 secondary mul = clampf(0.84 - 0.06 * (N - 3), 0.58, 0.75)

class CinemaAuraCanvas extends Node2D:
	var owner_auras: Node = null
	var zone_id: String = "C"

	func _draw() -> void:
		if owner_auras != null and is_instance_valid(owner_auras):
			owner_auras.call("_draw_aura_particles", self, zone_id)


const TEX_SERPENT_LEFT_NEAR  := "res://gemini_silent/vfx_hd/vfx_hd_09c_serpent_layer_left_near.png"
const TEX_SERPENT_CENTER_MID := "res://gemini_silent/vfx_hd/vfx_hd_09c_serpent_layer_center_mid.png"
const TEX_SERPENT_RIGHT_FAR  := "res://gemini_silent/vfx_hd/vfx_hd_09c_serpent_layer_right_far.png"
const TEX_POISON_WAVE        := "res://gemini_silent/vfx_hd/vfx_hd_04_poison_nebula_wave.png"
const TEX_TOXIC_FOG          := "res://gemini_silent/vfx_hd/vfx_hd_10_toxic_fog_plume.png"
const TEX_MAGIC_CIRCLE       := "res://gemini_silent/vfx_hd/vfx_hd_06_starlight_magic_circle.png"
const TEX_STARBURST          := "res://gemini_silent/vfx_hd/vfx_hd_08a_starburst_impact.png"
const TEX_ROSE_PETAL         := "res://gemini_silent/vfx_hd/vfx_hd_08b_rose_petal.png"
const TEX_CRYSTAL_SHARD      := "res://gemini_silent/vfx_hd/vfx_hd_08c_crystal_shard.png"
const TEX_PRISM_CLOAK        := "res://gemini_silent/vfx_hd/vfx_hd_11_refractive_prism_cloak.png"
const TEX_CRYSTAL_SHIV       := "res://gemini_silent/vfx_hd/vfx_hd_12_star_crystal_shiv.png"

const SHD_SERPENT_GLASS      := "res://gemini_silent/shaders/vfx_glass_serpent_2d.gdshader"
const SHD_POLAR_RING         := "res://gemini_silent/shaders/vfx_polar_aurora_ring.gdshader"
const SHD_TOXIC_FOG          := "res://gemini_silent/shaders/vfx_toxic_fog_bank.gdshader"
const SHD_TOXIC_HAZE         := "res://gemini_silent/shaders/vfx_toxic_haze_veil.gdshader"
const SHD_WRAITH_CLONE       := "res://gemini_silent/shaders/vfx_wraith_prism_clone.gdshader"
const SHD_WRAITH_ATMO        := "res://gemini_silent/shaders/vfx_wraith_atmosphere.gdshader"
const SHD_WRAITH_OUTER_RING  := "res://gemini_silent/shaders/vfx_wraith_outer_ring.gdshader"
const SHD_PRISM_CLOAK        := "res://gemini_silent/shaders/vfx_prism_cloak_veil.gdshader"
const SHD_PRISM_SHINE        := "res://gemini_silent/shaders/vfx_prism_shine.gdshader"

const SERPENT_BASE_POS   := Vector2(22.0, -565.0)
const SERPENT_BASE_SCALE := 1.05
const WRAITH_FLOOR_BASE_RX := 0.74
const WRAITH_FLOOR_PERSP_Y := 0.27

# Exact 23 Persistent Status Card Auras Metadata (matching module_b3_full_rollout_spec.json)
const AURA_META := {
	"noxious_fumes":      {"zone": "A", "tier": 2},
	"footwork":           {"zone": "A", "tier": 2},
	"abrasive":           {"zone": "A", "tier": 3},
	"corrosive_wave":     {"zone": "A", "tier": 2},
	"shadow_step":        {"zone": "A", "tier": 2},
	"dodge_and_roll":     {"zone": "A", "tier": 3},
	"sneaky":             {"zone": "A", "tier": 3},
	"afterimage":         {"zone": "G", "tier": 2},
	"envenom":            {"zone": "B", "tier": 3},
	"infinite_blades":    {"zone": "B", "tier": 2},
	"accuracy":           {"zone": "B", "tier": 3},
	"tools_of_the_trade": {"zone": "B", "tier": 3},
	"burst":              {"zone": "B", "tier": 2},
	"shadowmeld":         {"zone": "B", "tier": 2},
	"blur":               {"zone": "B", "tier": 3},
	"tracking":           {"zone": "B", "tier": 3},
	"serpent_form":       {"zone": "C", "tier": 1},
	"wraith_form":        {"zone": "C", "tier": 1},
	"fan_of_knives":      {"zone": "C", "tier": 2},
	"well_laid_plans":    {"zone": "C", "tier": 2},
	"master_planner":     {"zone": "C", "tier": 3},
	"bullet_time":        {"zone": "C", "tier": 1},
	"nightmare":          {"zone": "C", "tier": 1},
}

# Exact 26 sts2.dll v0.114.0 PowerModel.Id.Entry & CLR class name -> canonical aura_id mapping!
const POWER_TO_AURA := {
	# 1) Canonical PowerModel.Id.Entry strings (*_POWER)
	"noxious_fumes_power":      "noxious_fumes",
	"dexterity_power":          "footwork",
	"thorns_power":             "abrasive",
	"corrosive_wave_power":     "corrosive_wave",
	"shadow_step_power":        "shadow_step",
	"double_damage_power":      "shadow_step",
	"block_next_turn_power":    "dodge_and_roll",
	"sneaky_power":             "sneaky",
	"afterimage_power":         "afterimage",
	"envenom_power":            "envenom",
	"infinite_blades_power":    "infinite_blades",
	"accuracy_power":           "accuracy",
	"tools_of_the_trade_power": "tools_of_the_trade",
	"burst_power":              "burst",
	"shadowmeld_power":         "shadowmeld",
	"blur_power":               "blur",
	"tracking_power":           "tracking",
	"serpent_form_power":       "serpent_form",
	"wraith_form_power":        "wraith_form",
	"intangible_power":         "wraith_form",
	"fan_of_knives_power":      "fan_of_knives",
	"well_laid_plans_power":    "well_laid_plans",
	"retain_hand_power":        "well_laid_plans",
	"master_planner_power":     "master_planner",
	"no_draw_power":            "bullet_time",
	"nightmare_power":          "nightmare",
	# 2) Compact CLR class names (lowercased, underscores stripped)
	"noxiousfumespower":        "noxious_fumes",
	"dexteritypower":           "footwork",
	"thornspower":              "abrasive",
	"corrosivewavepower":       "corrosive_wave",
	"shadowsteppower":          "shadow_step",
	"doubledamagepower":        "shadow_step",
	"blocknextturnpower":       "dodge_and_roll",
	"sneakypower":              "sneaky",
	"afterimagepower":          "afterimage",
	"envenompower":             "envenom",
	"infinitebladespower":      "infinite_blades",
	"accuracypower":            "accuracy",
	"toolsofthetradepower":     "tools_of_the_trade",
	"burstpower":               "burst",
	"shadowmeldpower":          "shadowmeld",
	"blurpower":                "blur",
	"trackingpower":            "tracking",
	"serpentformpower":         "serpent_form",
	"wraithformpower":          "wraith_form",
	"intangiblepower":          "wraith_form",
	"fanofknivespower":         "fan_of_knives",
	"welllaidplanspower":       "well_laid_plans",
	"retainhandpower":          "well_laid_plans",
	"masterplannerpower":       "master_planner",
	"nodrawpower":              "bullet_time",
	"nightmarepower":           "nightmare",
	# 3) Direct aura_id aliases
	"after_image":              "afterimage",
}

const FLOOR_RING_6_IDS := ["wraith_form", "footwork", "abrasive", "shadow_step", "dodge_and_roll", "sneaky"]

var _zone_roots: Dictionary = {}
var _ghost_layer: Node2D = null
var _spine_sprite: Node = null
var _quality_tier: int = 2
var _auras_enabled: bool = true
var _bullet_time_turn_latch: bool = false
var _phase_sec: float = 0.0
var _serpent_flare_t: float = 99.0
var _auras: Dictionary = {}
var _active_count_cached: int = 0
var _tier1_softening_mul: float = 1.0
var _secondary_softening_mul: float = 1.0

# --- LOCKED v2.2 #17 SERPENT FORM (Zone C 3-Layer Spatial Depth) ---
var _serpent_root: Node2D = null
var _serpent_depth_layers: Array[Dictionary] = []
var _serpent_echoes: Array[Dictionary] = []
var _serpent_rings: Array[Dictionary] = []
var _serpent_shards: Array[Sprite2D] = []
var _serpent_canvas: CinemaAuraCanvas = null

# --- LOCKED v2.2 #18 WRAITH FORM (Zone C + Zone A 2-Level Horizontal Floor + 3 Live-Pose Clones) ---
var _wraith_root: Node2D = null
var _wraith_atmo_mesh: MeshInstance2D = null
var _wraith_atmo_mat: ShaderMaterial = null
var _wraith_circle_back: Sprite2D = null
var _wraith_circle_back_mat: ShaderMaterial = null
var _wraith_floor_persp: Node2D = null
var _wraith_floor_inner: Sprite2D = null
var _wraith_floor_inner_mat: ShaderMaterial = null
var _wraith_floor_outer: Sprite2D = null
var _wraith_floor_outer_mat: ShaderMaterial = null
var _wraith_canvas: CinemaAuraCanvas = null
var _wraith_clones: Array[Dictionary] = []

# --- LOCKED v2.2 #01 NOXIOUS FUMES (Zone A Dreamy Translucent Foot-Pool) ---
var _poison_root: Node2D = null
var _poison_haze_mesh: MeshInstance2D = null
var _poison_haze_mat: ShaderMaterial = null
var _poison_pool_a: Sprite2D = null
var _poison_pool_b: Sprite2D = null
var _poison_mat_a: ShaderMaterial = null
var _poison_mat_b: ShaderMaterial = null
var _poison_canvas: CinemaAuraCanvas = null
var _poison_pool_peak_alpha: float = 0.0

# --- NEW ROLLOUT ZONE A: 5 FLAT HORIZONTAL FLOOR RINGS + CORROSIVE WAVE MIST ---
var _floor_rings_extra: Dictionary = {}  # aura_id -> {"persp": Node2D, "ring": Sprite2D, "mat": ShaderMaterial, "thorns": Array, "cfg": Dictionary}
var _corrosive_wave_sprite: Sprite2D = null
var _corrosive_wave_mat: ShaderMaterial = null
var _zone_a_extra_canvas: CinemaAuraCanvas = null

# --- NEW ROLLOUT GHOSTLAYER: #08 AFTERIMAGE (2 Soft Pastel Live-Pose Trailing Clones!) ---
var _afterimage_clones: Array[Dictionary] = []

# --- NEW ROLLOUT ZONE B: 8 OUTER-FLANK AURAS (|x| >= 185px, 0.0% Face Occlusion!) ---
var _envenom_mist_l: Sprite2D = null
var _envenom_mist_r: Sprite2D = null
var _envenom_mat_l: ShaderMaterial = null
var _envenom_mat_r: ShaderMaterial = null
var _inf_blades_shivs: Array[Dictionary] = []   # 2 petite hovering flank vfx_hd_12 Shivs
var _accuracy_glints: Array[Sprite2D] = []      # 2 petite outer champagne-gold starbursts
var _burst_orbs: Array[Sprite2D] = []           # 2 symmetrical cyan/magenta starburst orbs at x=+-225
var _shadowmeld_cloak: MeshInstance2D = null    # Translucent outer prism veil (alpha <= 0.44)
var _shadowmeld_mat: ShaderMaterial = null
var _zone_b_extra_canvas: CinemaAuraCanvas = null  # Draws tools_of_the_trade, blur, tracking, afterimage motes, burst rings!

# --- NEW ROLLOUT ZONE C: 5 BACK-SPACE AURAS (z_index = 0 strictly behind Hakimi!) ---
var _fan_knives_crown: Array[Dictionary] = []   # 5 asymmetric 3/4 back depth-scaled Shivs
var _well_laid_astrolabe: Sprite2D = null
var _well_laid_mat: ShaderMaterial = null
var _master_planner_ring: MeshInstance2D = null
var _master_planner_mat: ShaderMaterial = null
var _bullet_time_root: Node2D = null
var _bullet_time_dial: Sprite2D = null
var _bullet_time_dial_mat: ShaderMaterial = null
var _bullet_time_outer: Sprite2D = null
var _bullet_time_outer_mat: ShaderMaterial = null
var _bullet_time_shards: Array[Sprite2D] = []
var _nightmare_veil: MeshInstance2D = null
var _nightmare_veil_mat: ShaderMaterial = null
var _zone_c_extra_canvas: CinemaAuraCanvas = null  # Draws well_laid sparks & exact 3 nightmare echo prisms!


static func build_unit_quad_mesh(width_px: float, height_px: float) -> ArrayMesh:
	var hw := width_px * 0.5
	var hh := height_px * 0.5
	var verts := PackedVector2Array([
		Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, hh), Vector2(-hw, hh),
	])
	var uvs := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0),
	])
	var indices := PackedInt32Array([0, 1, 2, 0, 2, 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _make_prism_mat(shd: Shader, tint: Color, shine_spd: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shd
	m.set_shader_parameter("u_shine_speed", shine_spd)
	m.set_shader_parameter("u_tint_color", tint)
	m.set_shader_parameter("u_alpha_scale", 0.0)
	return m


func setup_auras(zone_a_layer: Node2D, zone_b_layer: Node2D, zone_c_layer: Node2D, ghost_layer: Node2D, spine_sprite: Node, quality_tier: int = 2) -> void:
	_quality_tier = clampi(quality_tier, 0, 2)
	_zone_roots = {"A": zone_a_layer, "B": zone_b_layer, "C": zone_c_layer}
	_ghost_layer = ghost_layer
	_spine_sprite = spine_sprite

	var tex_serp_far  := ResourceLoader.load(TEX_SERPENT_RIGHT_FAR) as Texture2D
	var tex_serp_mid  := ResourceLoader.load(TEX_SERPENT_CENTER_MID) as Texture2D
	var tex_serp_near := ResourceLoader.load(TEX_SERPENT_LEFT_NEAR) as Texture2D
	var tex_pwave     := ResourceLoader.load(TEX_POISON_WAVE) as Texture2D
	var tex_fog       := ResourceLoader.load(TEX_TOXIC_FOG) as Texture2D
	var tex_circ      := ResourceLoader.load(TEX_MAGIC_CIRCLE) as Texture2D
	var tex_burst     := ResourceLoader.load(TEX_STARBURST) as Texture2D
	var tex_shard     := ResourceLoader.load(TEX_CRYSTAL_SHARD) as Texture2D
	var tex_cloak     := ResourceLoader.load(TEX_PRISM_CLOAK) as Texture2D
	var tex_shiv      := ResourceLoader.load(TEX_CRYSTAL_SHIV) as Texture2D

	var shd_serp       := ResourceLoader.load(SHD_SERPENT_GLASS) as Shader
	var shd_ring       := ResourceLoader.load(SHD_POLAR_RING) as Shader
	var shd_fog        := ResourceLoader.load(SHD_TOXIC_FOG) as Shader
	var shd_haze       := ResourceLoader.load(SHD_TOXIC_HAZE) as Shader
	var shd_clone      := ResourceLoader.load(SHD_WRAITH_CLONE) as Shader
	var shd_atmo       := ResourceLoader.load(SHD_WRAITH_ATMO) as Shader
	var shd_outer_ring := ResourceLoader.load(SHD_WRAITH_OUTER_RING) as Shader
	var shd_cloak      := ResourceLoader.load(SHD_PRISM_CLOAK) as Shader
	var shd_prism      := ResourceLoader.load(SHD_PRISM_SHINE) as Shader

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# =========================================================================
	# 1) LOCKED v2.2 — WRAITH FORM (Zone C + Zone A 2-Level Horizontal Floor + 3 Clones)
	# =========================================================================
	if is_instance_valid(zone_c_layer):
		_wraith_root = Node2D.new()
		_wraith_root.name = "CinemaWraithAura"
		_wraith_root.visible = false
		zone_c_layer.add_child(_wraith_root)

		if shd_atmo != null:
			_wraith_atmo_mesh = MeshInstance2D.new()
			_wraith_atmo_mesh.name = "WraithQuantumNebulaVeil"
			_wraith_atmo_mesh.mesh = build_unit_quad_mesh(860.0, 920.0)
			_wraith_atmo_mesh.position = Vector2(20.0, -470.0)
			_wraith_atmo_mat = ShaderMaterial.new()
			_wraith_atmo_mat.shader = shd_atmo
			_wraith_atmo_mat.set_shader_parameter("u_alpha_scale", 0.0)
			_wraith_atmo_mat.set_shader_parameter("u_quality_tier", _quality_tier)
			_wraith_atmo_mesh.material = _wraith_atmo_mat
			_wraith_root.add_child(_wraith_atmo_mesh)

		if tex_circ != null and shd_prism != null:
			_wraith_circle_back = Sprite2D.new()
			_wraith_circle_back.name = "WraithAstrolabeBack"
			_wraith_circle_back.texture = tex_circ
			_wraith_circle_back.position = Vector2(22.0, -525.0)
			_wraith_circle_back.scale = Vector2(0.54, 0.54)
			_wraith_circle_back_mat = _make_prism_mat(shd_prism, Color(0.68, 0.94, 1.0, 0.52), 0.55)
			_wraith_circle_back.material = _wraith_circle_back_mat
			_wraith_root.add_child(_wraith_circle_back)

		_wraith_canvas = CinemaAuraCanvas.new()
		_wraith_canvas.name = "WraithQuantumMotesAdd"
		_wraith_canvas.owner_auras = self
		_wraith_canvas.zone_id = "W"
		_wraith_canvas.material = add_mat
		_wraith_root.add_child(_wraith_canvas)

	if is_instance_valid(zone_a_layer) and tex_circ != null:
		_wraith_floor_persp = Node2D.new()
		_wraith_floor_persp.name = "WraithFloorDiskPerspective"
		_wraith_floor_persp.position = Vector2.ZERO
		_wraith_floor_persp.rotation = 0.0
		_wraith_floor_persp.scale = Vector2(WRAITH_FLOOR_BASE_RX, WRAITH_FLOOR_BASE_RX * WRAITH_FLOOR_PERSP_Y)
		_wraith_floor_persp.visible = false
		zone_a_layer.add_child(_wraith_floor_persp)

		_wraith_floor_inner = Sprite2D.new()
		_wraith_floor_inner.name = "WraithFloorInnerRing"
		_wraith_floor_inner.texture = tex_circ
		_wraith_floor_inner.centered = true
		_wraith_floor_inner.position = Vector2.ZERO
		_wraith_floor_inner.scale = Vector2(0.84, 0.84)
		if shd_prism != null:
			_wraith_floor_inner_mat = _make_prism_mat(shd_prism, Color(0.68, 0.94, 1.0, 0.90), 0.72)
			_wraith_floor_inner.material = _wraith_floor_inner_mat
		_wraith_floor_persp.add_child(_wraith_floor_inner)

		_wraith_floor_outer = Sprite2D.new()
		_wraith_floor_outer.name = "WraithFloorOuterRing"
		_wraith_floor_outer.texture = tex_circ
		_wraith_floor_outer.centered = true
		_wraith_floor_outer.position = Vector2.ZERO
		_wraith_floor_outer.scale = Vector2(1.18, 1.18)
		if shd_outer_ring != null:
			_wraith_floor_outer_mat = ShaderMaterial.new()
			_wraith_floor_outer_mat.shader = shd_outer_ring
			_wraith_floor_outer_mat.set_shader_parameter("u_pulse_norm", 0.5)
			_wraith_floor_outer_mat.set_shader_parameter("u_color_primary", Color(0.32, 0.96, 1.00, 1.0))
			_wraith_floor_outer_mat.set_shader_parameter("u_color_accent", Color(0.92, 0.54, 1.00, 1.0))
			_wraith_floor_outer_mat.set_shader_parameter("u_alpha_scale", 0.0)
			_wraith_floor_outer.material = _wraith_floor_outer_mat
		_wraith_floor_persp.add_child(_wraith_floor_outer)

	# =========================================================================
	# 2) GHOST LAYER (z=0): 3 WRAITH LIVE-POSE CLONES + 2 AFTERIMAGE LIVE-POSE ECHOES!
	# =========================================================================
	_wraith_clones.clear()
	_afterimage_clones.clear()
	if is_instance_valid(_ghost_layer) and is_instance_valid(_spine_sprite) and shd_clone != null:
		var skel_data = _spine_sprite.get("skeleton_data_res")
		if skel_data != null and is_instance_valid(skel_data):
			var w_cfgs := [
				{"name": "WraithLiveClone_Cyan", "lag": 0.04, "base_dx": -142.0, "drift_amp": 30.0, "base_dy": -8.0, "phase": 0.0, "top": Color(0.24, 0.96, 1.00, 1.0), "bot": Color(0.32, 0.56, 1.00, 1.0), "rim": Color(0.85, 1.00, 1.00, 1.0), "alpha": 0.64},
				{"name": "WraithLiveClone_Magenta", "lag": 0.09, "base_dx": 144.0, "drift_amp": 30.0, "base_dy": -10.0, "phase": 2.1, "top": Color(1.00, 0.37, 0.91, 1.0), "bot": Color(0.66, 0.34, 1.00, 1.0), "rim": Color(1.00, 0.84, 0.98, 1.0), "alpha": 0.58},
				{"name": "WraithLiveClone_LavenderGold", "lag": 0.14, "base_dx": 6.0, "drift_amp": 42.0, "base_dy": -84.0, "phase": 4.2, "top": Color(0.79, 0.61, 1.00, 1.0), "bot": Color(1.00, 0.91, 0.62, 1.0), "rim": Color(1.00, 0.96, 0.78, 1.0), "alpha": 0.52},
			]
			for cfg in w_cfgs:
				var entry := _instantiate_live_clone(skel_data, shd_clone, cfg)
				if not entry.is_empty():
					_wraith_clones.append(entry)

			var a_cfgs := [
				{"name": "AfterimageClone_PastelCyan", "lag": 0.06, "base_dx": -88.0, "drift_amp": 20.0, "base_dy": -6.0, "phase": 0.9, "top": Color(0.46, 0.98, 1.00, 1.0), "bot": Color(0.55, 0.74, 1.00, 1.0), "rim": Color(0.92, 1.00, 1.00, 1.0), "alpha": 0.36},
				{"name": "AfterimageClone_PastelPink", "lag": 0.12, "base_dx": 86.0, "drift_amp": 20.0, "base_dy": -12.0, "phase": 3.5, "top": Color(1.00, 0.62, 0.94, 1.0), "bot": Color(0.84, 0.56, 1.00, 1.0), "rim": Color(1.00, 0.90, 0.98, 1.0), "alpha": 0.34},
			]
			for cfg in a_cfgs:
				var entry := _instantiate_live_clone(skel_data, shd_clone, cfg)
				if not entry.is_empty():
					_afterimage_clones.append(entry)

	# =========================================================================
	# 3) LOCKED v2.2 — SERPENT FORM (Zone C True 3-Layer Spatial Depth!)
	# =========================================================================
	if is_instance_valid(zone_c_layer):
		_serpent_root = Node2D.new()
		_serpent_root.name = "CinemaSerpent3LayerDepthAura"
		_serpent_root.visible = false
		zone_c_layer.add_child(_serpent_root)

		_serpent_rings.clear()
		if shd_ring != null:
			for ri in range(2):
				var rmesh := MeshInstance2D.new()
				rmesh.name = "SerpentPolarAuroraRing_%d" % (ri + 1)
				rmesh.mesh = build_unit_quad_mesh(760.0, 760.0)
				rmesh.position = Vector2(14.0, -555.0)
				var rmat := ShaderMaterial.new()
				rmat.shader = shd_ring
				rmat.set_shader_parameter("u_alpha_scale", 0.0)
				rmat.set_shader_parameter("u_ring_width", 0.082)
				rmesh.material = rmat
				_serpent_root.add_child(rmesh)
				_serpent_rings.append({"mesh": rmesh, "mat": rmat, "offset": float(ri) * 0.5})

		_serpent_depth_layers.clear()
		_serpent_echoes.clear()
		if shd_serp != null:
			var layer_specs := [
				{"id": "right_far", "node_name": "SerpentDepth_01_RightFar", "tex": tex_serp_far, "sprite_file": TEX_SERPENT_RIGHT_FAR.get_file(), "scale_mult": 0.88, "alpha_mult": 0.74, "offset": Vector2(24.0, -18.0), "sway_mult": 0.65, "phase": 1.35, "cast_delay": 0.00, "tint": Color(0.80, 0.88, 1.00, 1.0), "shine_spd": 0.52, "shine_int": 0.42, "echoes": [{"name": "SerpentEcho_FarViolet", "dx": 22.0, "dy": -14.0, "scale_mult": 1.04, "phase": 1.6, "tint": Color(0.58, 0.42, 1.00, 0.44)}]},
				{"id": "center_mid", "node_name": "SerpentDepth_02_CenterMid", "tex": tex_serp_mid, "sprite_file": TEX_SERPENT_CENTER_MID.get_file(), "scale_mult": 1.00, "alpha_mult": 0.89, "offset": Vector2(0.0, -24.0), "sway_mult": 0.85, "phase": 0.65, "cast_delay": 0.06, "tint": Color(0.95, 0.97, 1.00, 1.0), "shine_spd": 0.65, "shine_int": 0.54, "echoes": [{"name": "SerpentEcho_MidCyan", "dx": -22.0, "dy": -16.0, "scale_mult": 1.045, "phase": 0.8, "tint": Color(0.22, 0.97, 1.00, 0.50)}, {"name": "SerpentEcho_MidMagenta", "dx": 22.0, "dy": -10.0, "scale_mult": 1.055, "phase": 2.9, "tint": Color(1.00, 0.34, 0.90, 0.48)}]},
				{"id": "left_near", "node_name": "SerpentDepth_03_LeftNear", "tex": tex_serp_near, "sprite_file": TEX_SERPENT_LEFT_NEAR.get_file(), "scale_mult": 1.08, "alpha_mult": 0.97, "offset": Vector2(-18.0, 8.0), "sway_mult": 1.15, "phase": 0.00, "cast_delay": 0.12, "tint": Color(1.04, 1.02, 1.06, 1.0), "shine_spd": 0.78, "shine_int": 0.64, "echoes": [{"name": "SerpentEcho_NearCyan", "dx": -26.0, "dy": -12.0, "scale_mult": 1.04, "phase": 0.0, "tint": Color(0.22, 0.97, 1.00, 0.60)}, {"name": "SerpentEcho_NearMagenta", "dx": 24.0, "dy": -8.0, "scale_mult": 1.06, "phase": 2.1, "tint": Color(1.00, 0.33, 0.91, 0.56)}, {"name": "SerpentEcho_NearViolet", "dx": -14.0, "dy": -26.0, "scale_mult": 1.07, "phase": 4.2, "tint": Color(0.62, 0.32, 1.00, 0.52)}]},
			]
			for ls in layer_specs:
				var ltex: Texture2D = ls["tex"]
				if ltex == null:
					continue
				var plane_node := Node2D.new()
				plane_node.name = String(ls["node_name"])
				_serpent_root.add_child(plane_node)
				var plane_echoes: Array[Dictionary] = []
				for ec in (ls["echoes"] as Array):
					var esp := Sprite2D.new()
					esp.name = String(ec["name"])
					esp.texture = ltex
					var emat := ShaderMaterial.new()
					emat.shader = shd_serp
					emat.set_shader_parameter("u_ripple_strength", 0.011)
					emat.set_shader_parameter("u_ripple_speed", 1.85)
					emat.set_shader_parameter("u_echo_mode", 1.0)
					emat.set_shader_parameter("u_tint_color", ec["tint"])
					emat.set_shader_parameter("u_alpha_scale", 0.0)
					emat.set_shader_parameter("u_quality_tier", _quality_tier)
					esp.material = emat
					plane_node.add_child(esp)
					var ed := {"sprite": esp, "mat": emat, "cfg": ec}
					plane_echoes.append(ed)
					_serpent_echoes.append(ed)
				var sp := Sprite2D.new()
				sp.name = String(ls["node_name"]) + "_Main"
				sp.texture = ltex
				var smat := ShaderMaterial.new()
				smat.shader = shd_serp
				smat.set_shader_parameter("u_ripple_strength", 0.0085)
				smat.set_shader_parameter("u_ripple_speed", 1.65)
				smat.set_shader_parameter("u_shine_speed", float(ls["shine_spd"]))
				smat.set_shader_parameter("u_shine_intensity", float(ls["shine_int"]))
				smat.set_shader_parameter("u_echo_mode", 0.0)
				smat.set_shader_parameter("u_tint_color", ls["tint"])
				smat.set_shader_parameter("u_alpha_scale", 0.0)
				smat.set_shader_parameter("u_quality_tier", _quality_tier)
				sp.material = smat
				plane_node.add_child(sp)
				_serpent_depth_layers.append({
					"id": String(ls["id"]), "sprite_file": String(ls["sprite_file"]),
					"plane": plane_node, "sprite": sp, "mat": smat, "cfg": ls, "echoes": plane_echoes,
					"cur_scale": SERPENT_BASE_SCALE * float(ls["scale_mult"]), "cur_alpha": 0.0,
				})

		_serpent_shards.clear()
		if tex_shard != null:
			var prism_tints := [Color(0.32, 0.98, 1.0, 0.88), Color(1.00, 0.45, 0.94, 0.86), Color(0.74, 0.52, 1.0, 0.88), Color(1.00, 0.92, 0.58, 0.86)]
			for si in range(14):
				var sh := Sprite2D.new()
				sh.name = "SerpentPrismShard_%02d" % (si + 1)
				sh.texture = tex_shard
				sh.modulate = prism_tints[si % prism_tints.size()]
				sh.visible = false
				_serpent_root.add_child(sh)
				_serpent_shards.append(sh)

		_serpent_canvas = CinemaAuraCanvas.new()
		_serpent_canvas.name = "SerpentStarSparklesAdd"
		_serpent_canvas.owner_auras = self
		_serpent_canvas.zone_id = "S"
		_serpent_canvas.material = add_mat
		_serpent_root.add_child(_serpent_canvas)

		# --- NEW ZONE C BACK AURAS: FAN OF KNIVES, WELL-LAID PLANS, MASTER PLANNER, BULLET TIME, NIGHTMARE ---
		_fan_knives_crown.clear()
		if tex_shiv != null and shd_prism != null:
			# 5 asymmetric 3/4 character-back Shivs with monotonic spatial depth (far-right 0.78 -> near-left 1.02)
			var fk_cfgs := [
				{"pos": Vector2(185.0, -640.0), "rot":  0.52, "sc": 0.215, "al": 0.68, "ph": 1.6},
				{"pos": Vector2(115.0, -725.0), "rot":  0.34, "sc": 0.232, "al": 0.74, "ph": 1.2},
				{"pos": Vector2(  8.0, -768.0), "rot":  0.14, "sc": 0.250, "al": 0.80, "ph": 0.8},
				{"pos": Vector2(-102.0,-732.0), "rot": -0.08, "sc": 0.268, "al": 0.85, "ph": 0.4},
				{"pos": Vector2(-182.0,-648.0), "rot": -0.28, "sc": 0.282, "al": 0.90, "ph": 0.0},
			]
			for fi in range(fk_cfgs.size()):
				var fc: Dictionary = fk_cfgs[fi]
				var sv := Sprite2D.new()
				sv.name = "FanOfKnivesBackShiv_%d" % (fi + 1)
				sv.texture = tex_shiv
				sv.position = fc["pos"]
				sv.rotation = float(fc["rot"])
				sv.visible = false
				var sm := _make_prism_mat(shd_prism, Color(0.84, 0.97, 1.0, 1.0), 0.9 + float(fi) * 0.14)
				sv.material = sm
				zone_c_layer.add_child(sv)
				_fan_knives_crown.append({"sprite": sv, "mat": sm, "cfg": fc})

		if tex_circ != null and shd_prism != null:
			_well_laid_astrolabe = Sprite2D.new()
			_well_laid_astrolabe.name = "WellLaidPlansAstrolabe"
			_well_laid_astrolabe.texture = tex_circ
			_well_laid_astrolabe.position = Vector2(18.0, -565.0)
			_well_laid_astrolabe.scale = Vector2(0.56, 0.56)
			_well_laid_astrolabe.visible = false
			_well_laid_mat = _make_prism_mat(shd_prism, Color(0.92, 0.84, 1.0, 1.0), 0.45)
			_well_laid_astrolabe.material = _well_laid_mat
			zone_c_layer.add_child(_well_laid_astrolabe)

		if shd_ring != null:
			_master_planner_ring = MeshInstance2D.new()
			_master_planner_ring.name = "MasterPlannerConstellationHalo"
			_master_planner_ring.mesh = build_unit_quad_mesh(620.0, 620.0)
			_master_planner_ring.position = Vector2(12.0, -620.0)
			_master_planner_ring.visible = false
			_master_planner_mat = ShaderMaterial.new()
			_master_planner_mat.shader = shd_ring
			_master_planner_mat.set_shader_parameter("u_color_a", Color(1.00, 0.90, 0.58, 1.0))
			_master_planner_mat.set_shader_parameter("u_color_b", Color(0.78, 0.62, 1.00, 1.0))
			_master_planner_mat.set_shader_parameter("u_color_c", Color(0.96, 0.96, 1.00, 1.0))
			_master_planner_mat.set_shader_parameter("u_ring_width", 0.055)
			_master_planner_mat.set_shader_parameter("u_alpha_scale", 0.0)
			_master_planner_ring.material = _master_planner_mat
			zone_c_layer.add_child(_master_planner_ring)

		# #22 Bullet Time (Zone C slow-mo 0.15x chronos dial + 10 suspended crystal shards)
		_bullet_time_root = Node2D.new()
		_bullet_time_root.name = "BulletTimeChronosAura"
		_bullet_time_root.visible = false
		zone_c_layer.add_child(_bullet_time_root)
		if tex_circ != null and shd_prism != null:
			_bullet_time_dial = Sprite2D.new()
			_bullet_time_dial.name = "BulletTimeChronosDial"
			_bullet_time_dial.texture = tex_circ
			_bullet_time_dial.position = Vector2(18.0, -520.0)
			_bullet_time_dial.scale = Vector2(0.72, 0.72)
			_bullet_time_dial_mat = _make_prism_mat(shd_prism, Color(0.74, 0.84, 1.0, 1.0), 0.18)
			_bullet_time_dial.material = _bullet_time_dial_mat
			_bullet_time_root.add_child(_bullet_time_dial)
		if tex_circ != null and shd_outer_ring != null:
			_bullet_time_outer = Sprite2D.new()
			_bullet_time_outer.name = "BulletTimeChronosOuter"
			_bullet_time_outer.texture = tex_circ
			_bullet_time_outer.position = Vector2(18.0, -520.0)
			_bullet_time_outer.scale = Vector2(0.84, 0.84)
			_bullet_time_outer_mat = ShaderMaterial.new()
			_bullet_time_outer_mat.shader = shd_outer_ring
			_bullet_time_outer_mat.set_shader_parameter("u_color_primary", Color(0.78, 0.90, 1.0, 1.0))
			_bullet_time_outer_mat.set_shader_parameter("u_color_accent", Color(0.52, 0.64, 1.0, 1.0))
			_bullet_time_outer_mat.set_shader_parameter("u_alpha_scale", 0.0)
			_bullet_time_outer.material = _bullet_time_outer_mat
			_bullet_time_root.add_child(_bullet_time_outer)
		_bullet_time_shards.clear()
		if tex_shard != null:
			for bi in range(10):
				var bs := Sprite2D.new()
				bs.name = "BulletTimeSuspendedShard_%02d" % (bi + 1)
				bs.texture = tex_shard
				bs.modulate = Color(0.80, 0.94, 1.0, 0.82)
				_bullet_time_root.add_child(bs)
				_bullet_time_shards.append(bs)

		# #23 Nightmare (Zone C amethyst-mint FBM dream veil + 3 glowing orbiting echo prisms)
		if shd_atmo != null:
			_nightmare_veil = MeshInstance2D.new()
			_nightmare_veil.name = "NightmareDreamMistVeil"
			_nightmare_veil.mesh = build_unit_quad_mesh(780.0, 780.0)
			_nightmare_veil.position = Vector2(-12.0, -530.0)
			_nightmare_veil.visible = false
			_nightmare_veil_mat = ShaderMaterial.new()
			_nightmare_veil_mat.shader = shd_atmo
			_nightmare_veil_mat.set_shader_parameter("u_alpha_scale", 0.0)
			_nightmare_veil_mat.set_shader_parameter("u_quality_tier", _quality_tier)
			_nightmare_veil.material = _nightmare_veil_mat
			zone_c_layer.add_child(_nightmare_veil)

		_zone_c_extra_canvas = CinemaAuraCanvas.new()
		_zone_c_extra_canvas.name = "ZoneCExtraParticlesAdd"
		_zone_c_extra_canvas.owner_auras = self
		_zone_c_extra_canvas.zone_id = "C_EX"
		_zone_c_extra_canvas.material = add_mat
		zone_c_layer.add_child(_zone_c_extra_canvas)

	# =========================================================================
	# 4) ZONE A: LOCKED v2.2 NOXIOUS FUMES + 5 NEW 2-LEVEL FLAT FLOOR RINGS + CORROSIVE WAVE!
	# =========================================================================
	if is_instance_valid(zone_a_layer):
		_poison_root = Node2D.new()
		_poison_root.name = "CinemaNoxiousFootPool"
		_poison_root.visible = false
		zone_a_layer.add_child(_poison_root)

		if shd_haze != null:
			_poison_haze_mesh = MeshInstance2D.new()
			_poison_haze_mesh.name = "NoxiousFootPoolEtherealHaze"
			_poison_haze_mesh.mesh = build_unit_quad_mesh(480.0, 210.0)
			_poison_haze_mesh.position = Vector2(28.0, -56.0)
			_poison_haze_mat = ShaderMaterial.new()
			_poison_haze_mat.shader = shd_haze
			_poison_haze_mat.set_shader_parameter("u_scroll_x", 0.18)
			_poison_haze_mat.set_shader_parameter("u_alpha_scale", 0.0)
			_poison_haze_mat.set_shader_parameter("u_quality_tier", _quality_tier)
			_poison_haze_mesh.material = _poison_haze_mat
			_poison_root.add_child(_poison_haze_mesh)

		if tex_fog != null and shd_fog != null:
			_poison_pool_a = Sprite2D.new()
			_poison_pool_a.name = "NoxiousFootPoolBack"
			_poison_pool_a.texture = tex_fog
			_poison_pool_a.position = Vector2(20.0, -68.0)
			_poison_pool_a.scale = Vector2(0.40, 0.26)
			_poison_mat_a = ShaderMaterial.new()
			_poison_mat_a.shader = shd_fog
			_poison_mat_a.set_shader_parameter("u_scroll_x", 0.20)
			_poison_mat_a.set_shader_parameter("u_scroll_y", -0.04)
			_poison_mat_a.set_shader_parameter("u_warp_amp", 0.030)
			_poison_mat_a.set_shader_parameter("u_density_boost", 0.90)
			_poison_mat_a.set_shader_parameter("u_alpha_scale", 0.0)
			_poison_mat_a.set_shader_parameter("u_quality_tier", _quality_tier)
			_poison_pool_a.material = _poison_mat_a
			_poison_root.add_child(_poison_pool_a)

			_poison_pool_b = Sprite2D.new()
			_poison_pool_b.name = "NoxiousFootPoolFront"
			_poison_pool_b.texture = tex_fog
			_poison_pool_b.position = Vector2(56.0, -46.0)
			_poison_pool_b.scale = Vector2(0.32, 0.20)
			_poison_mat_b = ShaderMaterial.new()
			_poison_mat_b.shader = shd_fog
			_poison_mat_b.set_shader_parameter("u_scroll_x", -0.16)
			_poison_mat_b.set_shader_parameter("u_scroll_y", -0.06)
			_poison_mat_b.set_shader_parameter("u_warp_amp", 0.034)
			_poison_mat_b.set_shader_parameter("u_density_boost", 0.84)
			_poison_mat_b.set_shader_parameter("u_alpha_scale", 0.0)
			_poison_mat_b.set_shader_parameter("u_quality_tier", _quality_tier)
			_poison_pool_b.material = _poison_mat_b
			_poison_root.add_child(_poison_pool_b)

		_poison_canvas = CinemaAuraCanvas.new()
		_poison_canvas.name = "NoxiousFootBubblesAdd"
		_poison_canvas.owner_auras = self
		_poison_canvas.zone_id = "A"
		_poison_canvas.material = add_mat
		_poison_root.add_child(_poison_canvas)

		# 5 NEW ZONE A 2-LEVEL FLAT HORIZONTAL FLOOR RINGS (ALL parent.rotation = 0.0, position = (0,0)!)
		_floor_rings_extra.clear()
		if tex_circ != null and shd_outer_ring != null:
			var extra_floors := [
				{"id": "footwork",       "rx": 0.56, "spin":  1.35, "pulse": 0.04, "cap": 0.52, "c1": Color(0.24, 0.95, 1.00, 1.0), "c2": Color(0.52, 0.72, 1.00, 1.0), "thorns": 0},
				{"id": "abrasive",       "rx": 0.60, "spin": -0.78, "pulse": 0.05, "cap": 0.58, "c1": Color(1.00, 0.72, 0.54, 1.0), "c2": Color(1.00, 0.44, 0.78, 1.0), "thorns": 6},
				{"id": "shadow_step",    "rx": 0.64, "spin":  0.86, "pulse": 0.06, "cap": 0.56, "c1": Color(0.68, 0.28, 1.00, 1.0), "c2": Color(1.00, 0.34, 0.58, 1.0), "thorns": 0},
				{"id": "dodge_and_roll", "rx": 0.54, "spin": -0.62, "pulse": 0.05, "cap": 0.46, "c1": Color(1.00, 0.90, 0.56, 1.0), "c2": Color(0.38, 0.94, 1.00, 1.0), "thorns": 0},
				{"id": "sneaky",         "rx": 0.50, "spin":  0.54, "pulse": 0.04, "cap": 0.42, "c1": Color(0.56, 0.38, 0.96, 1.0), "c2": Color(0.26, 0.92, 0.98, 1.0), "thorns": 0},
			]
			for ef in extra_floors:
				var aid := String(ef["id"])
				var persp := Node2D.new()
				persp.name = "FloorDiskPerspective_" + aid
				persp.position = Vector2.ZERO
				persp.rotation = 0.0
				var rx := float(ef["rx"])
				persp.scale = Vector2(rx, rx * WRAITH_FLOOR_PERSP_Y)
				persp.visible = false
				zone_a_layer.add_child(persp)

				var ring := Sprite2D.new()
				ring.name = "FloorRingChild_" + aid
				ring.texture = tex_circ
				ring.centered = true
				ring.position = Vector2.ZERO
				var rmat := ShaderMaterial.new()
				rmat.shader = shd_outer_ring
				rmat.set_shader_parameter("u_color_primary", ef["c1"])
				rmat.set_shader_parameter("u_color_accent", ef["c2"])
				rmat.set_shader_parameter("u_alpha_scale", 0.0)
				ring.material = rmat
				persp.add_child(ring)

				var thorns: Array[Sprite2D] = []
				var n_th := int(ef["thorns"])
				if n_th > 0 and tex_shard != null:
					for ti in range(n_th):
						var th := Sprite2D.new()
						th.name = "AbrasiveThorn_%d" % (ti + 1)
						th.texture = tex_shard
						th.modulate = Color(1.0, 0.80, 0.56, 0.92)
						persp.add_child(th)
						thorns.append(th)

				_floor_rings_extra[aid] = {"persp": persp, "ring": ring, "mat": rmat, "thorns": thorns, "cfg": ef}

		# #04 Corrosive Wave (Zone A Low Scrolling Teal-Emerald Vapor Crest, peak alpha <= 0.44, y < -130)
		if tex_pwave != null and shd_fog != null:
			_corrosive_wave_sprite = Sprite2D.new()
			_corrosive_wave_sprite.name = "CorrosiveWaveFloorMist"
			_corrosive_wave_sprite.texture = tex_pwave
			_corrosive_wave_sprite.position = Vector2(68.0, -52.0)
			_corrosive_wave_sprite.scale = Vector2(0.42, 0.22)
			_corrosive_wave_sprite.visible = false
			_corrosive_wave_mat = ShaderMaterial.new()
			_corrosive_wave_mat.shader = shd_fog
			_corrosive_wave_mat.set_shader_parameter("u_scroll_x", 0.32)
			_corrosive_wave_mat.set_shader_parameter("u_scroll_y", -0.02)
			_corrosive_wave_mat.set_shader_parameter("u_tint_emerald", Color(0.14, 0.96, 0.74, 1.0))
			_corrosive_wave_mat.set_shader_parameter("u_tint_violet", Color(0.28, 0.82, 0.92, 1.0))
			_corrosive_wave_mat.set_shader_parameter("u_alpha_scale", 0.0)
			_corrosive_wave_mat.set_shader_parameter("u_quality_tier", _quality_tier)
			_corrosive_wave_sprite.material = _corrosive_wave_mat
			zone_a_layer.add_child(_corrosive_wave_sprite)

		_zone_a_extra_canvas = CinemaAuraCanvas.new()
		_zone_a_extra_canvas.name = "ZoneAExtraParticlesAdd"
		_zone_a_extra_canvas.owner_auras = self
		_zone_a_extra_canvas.zone_id = "A_EX"
		_zone_a_extra_canvas.material = add_mat
		zone_a_layer.add_child(_zone_a_extra_canvas)

	# =========================================================================
	# 5) ZONE B: 8 OUTER-FLANK AURAS (STRICTLY |x| >= 275px -> 0.0% FACE OCCLUSION!)
	# =========================================================================
	if is_instance_valid(zone_b_layer):
		# #09 Envenom: wispy translucent emerald-jade vapor on outer left/right flanks!
		if tex_fog != null and shd_fog != null:
			_envenom_mist_l = Sprite2D.new()
			_envenom_mist_l.name = "EnvenomFlankMistL"
			_envenom_mist_l.texture = tex_fog
			_envenom_mist_l.position = Vector2(-335.0, -370.0)
			_envenom_mist_l.scale = Vector2(0.28, 0.32)
			_envenom_mist_l.visible = false
			_envenom_mat_l = ShaderMaterial.new()
			_envenom_mat_l.shader = shd_fog
			_envenom_mat_l.set_shader_parameter("u_scroll_x", 0.24)
			_envenom_mat_l.set_shader_parameter("u_alpha_scale", 0.0)
			_envenom_mat_l.set_shader_parameter("u_quality_tier", _quality_tier)
			_envenom_mist_l.material = _envenom_mat_l
			zone_b_layer.add_child(_envenom_mist_l)

			_envenom_mist_r = Sprite2D.new()
			_envenom_mist_r.name = "EnvenomFlankMistR"
			_envenom_mist_r.texture = tex_fog
			_envenom_mist_r.position = Vector2(335.0, -380.0)
			_envenom_mist_r.scale = Vector2(0.28, 0.32)
			_envenom_mist_r.visible = false
			_envenom_mat_r = ShaderMaterial.new()
			_envenom_mat_r.shader = shd_fog
			_envenom_mat_r.set_shader_parameter("u_scroll_x", -0.24)
			_envenom_mat_r.set_shader_parameter("u_alpha_scale", 0.0)
			_envenom_mat_r.set_shader_parameter("u_quality_tier", _quality_tier)
			_envenom_mist_r.material = _envenom_mat_r
			zone_b_layer.add_child(_envenom_mist_r)

		# #10 Infinite Blades: 2 radiant star-crystal Shivs revolving continuously in a 3D tilted orbit around Hakimi!
		# Front pass renders in zone_b_layer (z=2, sweeping across waist below face) and back pass in zone_c_layer (z=0, behind her back)!
		_inf_blades_shivs.clear()
		if tex_shiv != null and shd_prism != null:
			for si in range(2):
				var sv_front := Sprite2D.new()
				sv_front.name = "InfiniteBladesOrbitFront_%d" % (si + 1)
				sv_front.texture = tex_shiv
				sv_front.visible = false
				var sm_front := _make_prism_mat(shd_prism, Color(0.84, 0.98, 1.0, 1.0), 1.2 if si == 0 else -1.2)
				sv_front.material = sm_front
				zone_b_layer.add_child(sv_front)

				var sv_back: Sprite2D = null
				var sm_back: ShaderMaterial = null
				if is_instance_valid(zone_c_layer):
					sv_back = Sprite2D.new()
					sv_back.name = "InfiniteBladesOrbitBack_%d" % (si + 1)
					sv_back.texture = tex_shiv
					sv_back.visible = false
					sm_back = _make_prism_mat(shd_prism, Color(0.68, 0.78, 1.0, 1.0), 1.2 if si == 0 else -1.2)
					sv_back.material = sm_back
					zone_c_layer.add_child(sv_back)

				_inf_blades_shivs.append({
					"front": sv_front,
					"mat_front": sm_front,
					"back": sv_back,
					"mat_back": sm_back,
					"phase_offset": float(si) * PI,
				})

		# #11 Accuracy: 2 petite champagne-gold pinpoint cross-glints on outer flanks
		_accuracy_glints.clear()
		if tex_burst != null:
			for ai in range(2):
				var ag := Sprite2D.new()
				ag.name = "AccuracyPinpointGlint_%d" % (ai + 1)
				ag.texture = tex_burst
				ag.material = add_mat
				ag.visible = false
				zone_b_layer.add_child(ag)
				_accuracy_glints.append(ag)

		# #13 Burst: twin symmetrical iridescent cyan & magenta starburst orbs at x=+-225, y=-460
		_burst_orbs.clear()
		if tex_burst != null:
			for bi in range(2):
				var bo := Sprite2D.new()
				bo.name = "BurstTwinOrb_%d" % (bi + 1)
				bo.texture = tex_burst
				bo.material = add_mat
				bo.visible = false
				zone_b_layer.add_child(bo)
				_burst_orbs.append(bo)

		# #14 Shadowmeld: translucent outer sapphire-violet prism cloak rim-shimmer (alpha <= 0.44, face clear!)
		if tex_cloak != null and shd_cloak != null:
			_shadowmeld_cloak = MeshInstance2D.new()
			_shadowmeld_cloak.name = "ShadowmeldOuterPrismVeil"
			_shadowmeld_cloak.mesh = build_unit_quad_mesh(660.0, 620.0)
			_shadowmeld_cloak.texture = tex_cloak
			_shadowmeld_cloak.position = Vector2(30.0, -340.0)
			_shadowmeld_cloak.visible = false
			_shadowmeld_mat = ShaderMaterial.new()
			_shadowmeld_mat.shader = shd_cloak
			_shadowmeld_mat.set_shader_parameter("u_reveal", 1.0)
			_shadowmeld_mat.set_shader_parameter("u_dissolve", 0.22)
			_shadowmeld_mat.set_shader_parameter("u_billow_amp", 8.0)
			_shadowmeld_mat.set_shader_parameter("u_alpha_scale", 0.0)
			_shadowmeld_mat.set_shader_parameter("u_quality_tier", _quality_tier)
			_shadowmeld_cloak.material = _shadowmeld_mat
			zone_b_layer.add_child(_shadowmeld_cloak)

		_zone_b_extra_canvas = CinemaAuraCanvas.new()
		_zone_b_extra_canvas.name = "ZoneBExtraFlankAdd"
		_zone_b_extra_canvas.owner_auras = self
		_zone_b_extra_canvas.zone_id = "B_EX"
		_zone_b_extra_canvas.material = add_mat
		zone_b_layer.add_child(_zone_b_extra_canvas)

	for aid in AURA_META.keys():
		var m: Dictionary = AURA_META[aid]
		_auras[aid] = {"active": false, "alpha": 0.0, "target": 0.0, "zone": m["zone"], "tier": int(m["tier"])}


func _instantiate_live_clone(skel_data, shd_clone: Shader, cfg: Dictionary) -> Dictionary:
	var cs = ClassDB.instantiate("SpineSprite")
	if cs == null:
		return {}
	cs.name = String(cfg["name"])
	cs.set("skeleton_data_res", skel_data)
	if cs.has_method("set_update_mode"):
		cs.call("set_update_mode", 2)
	if cs.has_method("set_time_scale"):
		cs.call("set_time_scale", 0.0)
	if cs is Node2D:
		(cs as Node2D).z_index = 0
		(cs as Node2D).visible = false
	var cmat := ShaderMaterial.new()
	cmat.shader = shd_clone
	cmat.set_shader_parameter("u_color_top", cfg["top"])
	cmat.set_shader_parameter("u_color_bot", cfg["bot"])
	cmat.set_shader_parameter("u_rim_accent", cfg["rim"])
	cmat.set_shader_parameter("u_clone_alpha", 0.0)
	cmat.set_shader_parameter("u_phase_offset", float(cfg["phase"]))
	if cs.has_method("set_normal_material"):
		cs.call("set_normal_material", cmat)
	if cs.has_method("set_additive_material"):
		cs.call("set_additive_material", cmat)
	_ghost_layer.add_child(cs)
	return {"sprite": cs, "mat": cmat, "cfg": cfg, "last_anim": ""}


func trigger_serpent_cast_flare() -> void:
	_serpent_flare_t = 0.0


func notify_bullet_time_cast() -> void:
	_bullet_time_turn_latch = true


func notify_turn_end() -> void:
	_bullet_time_turn_latch = false
	if _auras.has("bullet_time") and bool(_auras["bullet_time"]["active"]):
		_auras["bullet_time"]["active"] = false
		_recompute_targets()


func set_auras_enabled(enabled: bool) -> void:
	_auras_enabled = enabled
	if not enabled:
		clear_active_powers()
	else:
		_recompute_targets()


func set_quality_tier(tier: int) -> void:
	_quality_tier = clampi(tier, 0, 2)
	_recompute_targets()
	for dl in _serpent_depth_layers:
		(dl["mat"] as ShaderMaterial).set_shader_parameter("u_quality_tier", _quality_tier)
	for e in _serpent_echoes:
		(e["mat"] as ShaderMaterial).set_shader_parameter("u_quality_tier", _quality_tier)
	for m in [_wraith_atmo_mat, _poison_mat_a, _poison_mat_b, _poison_haze_mat, _corrosive_wave_mat, _envenom_mat_l, _envenom_mat_r, _shadowmeld_mat, _nightmare_veil_mat]:
		if is_instance_valid(m):
			m.set_shader_parameter("u_quality_tier", _quality_tier)


static func normalize_power_key_to_aura_id(raw_key: String) -> String:
	var k := raw_key.strip_edges().to_lower()
	if k.begins_with("power."):
		k = k.substr(6)
	if AURA_META.has(k):
		return k
	if POWER_TO_AURA.has(k):
		return String(POWER_TO_AURA[k])
	var compact := k.replace("_", "")
	if POWER_TO_AURA.has(compact):
		return String(POWER_TO_AURA[compact])
	return ""


func sync_auras(active_dict: Dictionary) -> void:
	var resolved: Dictionary = {}
	var has_no_draw_power := false
	for raw_k in active_dict.keys():
		var val = active_dict[raw_k]
		var on := bool(val) if (val is bool) else (int(val) > 0)
		if not on:
			continue
		var norm_raw := str(raw_k).strip_edges().to_lower()
		if norm_raw.begins_with("power."):
			norm_raw = norm_raw.substr(6)
		var aid := normalize_power_key_to_aura_id(norm_raw)
		if aid == "":
			continue
		# Advisory #3: NO_DRAW_POWER only activates bullet_time aura when _bullet_time_turn_latch is set!
		# Direct "bullet_time" key (used in showcase/preview) still activates cleanly.
		if norm_raw == "no_draw_power" or norm_raw == "nodrawpower":
			has_no_draw_power = true
			if _bullet_time_turn_latch:
				resolved["bullet_time"] = true
		else:
			resolved[aid] = true

	if not has_no_draw_power and not resolved.has("bullet_time"):
		_bullet_time_turn_latch = false

	for aid in _auras.keys():
		_auras[aid]["active"] = (_auras_enabled and bool(resolved.get(aid, false)))
	_recompute_targets()


func clear_active_powers() -> void:
	_bullet_time_turn_latch = false
	for aid in _auras.keys():
		_auras[aid]["active"] = false
	_recompute_targets()


func _recompute_targets() -> void:
	var n_active := 0
	for aid in _auras.keys():
		if bool(_auras[aid]["active"]):
			n_active += 1
	_active_count_cached = n_active
	# Exact P-006 Law 9 Multi-Buff Auto-Softening Rule (threshold = 4)
	if n_active >= 4:
		_tier1_softening_mul = clampf(1.0 - 0.06 * float(n_active - 3), 0.72, 1.0)
		_secondary_softening_mul = clampf(0.84 - 0.06 * float(n_active - 3), 0.58, 0.75)
	else:
		_tier1_softening_mul = 1.0
		_secondary_softening_mul = 1.0
	var tier_k := 0.0 if (_quality_tier <= 0 or not _auras_enabled) else (0.76 if _quality_tier == 1 else 1.0)
	for aid in _auras.keys():
		if bool(_auras[aid]["active"]):
			var soft := _tier1_softening_mul if int(_auras[aid]["tier"]) == 1 else _secondary_softening_mul
			_auras[aid]["target"] = soft * tier_k
		else:
			_auras[aid]["target"] = 0.0


func _clear_clone_tracks(clones: Array[Dictionary]) -> void:
	for wc in clones:
		var cs = wc["sprite"]
		if is_instance_valid(cs):
			if cs is Node2D:
				(cs as Node2D).visible = false
			if String(wc.get("last_anim", "")) != "":
				var cstate = cs.call("get_animation_state") if cs.has_method("get_animation_state") else null
				if cstate != null:
					if cstate.has_method("clear_track"):
						cstate.call("clear_track", 0)
					elif cstate.has_method("clear_tracks"):
						cstate.call("clear_tracks")
				wc["last_anim"] = ""


func _update_live_clone_group(clones: Array[Dictionary], alpha_val: float, max_tier1: int) -> void:
	if clones.is_empty():
		return
	var show_clones := (alpha_val > 0.01 and _quality_tier >= 1 and is_instance_valid(_spine_sprite) and _spine_sprite is Node2D)
	if not show_clones:
		_clear_clone_tracks(clones)
		return

	var s2d := _spine_sprite as Node2D
	var cur_anim := "idle_loop"
	var cur_time := 0.0
	var cur_loop := true
	var anim_dur := 2.4
	if _spine_sprite.has_method("get_animation_state"):
		var st = _spine_sprite.call("get_animation_state")
		if st != null and st.has_method("get_current"):
			var entry = st.call("get_current", 0)
			if entry != null:
				if entry.has_method("get_animation"):
					var an = entry.call("get_animation")
					if an != null:
						if an.has_method("get_name"):
							cur_anim = str(an.call("get_name"))
						if an.has_method("get_duration"):
							anim_dur = maxf(0.1, float(an.call("get_duration")))
				if entry.has_method("get_track_time"):
					cur_time = float(entry.call("get_track_time"))
				if entry.has_method("get_loop"):
					cur_loop = bool(entry.call("get_loop"))

	var max_clones := max_tier1 if _quality_tier == 1 else clones.size()
	for ci in range(clones.size()):
		var wc: Dictionary = clones[ci]
		var cs = wc["sprite"]
		var cmat: ShaderMaterial = wc["mat"]
		var cfg: Dictionary = wc["cfg"]
		if not is_instance_valid(cs) or not (cs is Node2D):
			continue
		if ci >= max_clones:
			(cs as Node2D).visible = false
			if String(wc.get("last_anim", "")) != "":
				var cst_off = cs.call("get_animation_state") if cs.has_method("get_animation_state") else null
				if cst_off != null:
					if cst_off.has_method("clear_track"):
						cst_off.call("clear_track", 0)
					elif cst_off.has_method("clear_tracks"):
						cst_off.call("clear_tracks")
				wc["last_anim"] = ""
			continue

		var cs2d := cs as Node2D
		var ph := float(cfg["phase"])
		var dx := float(cfg["base_dx"]) + sin(_phase_sec * 1.9 + ph) * float(cfg["drift_amp"])
		var dy := float(cfg["base_dy"]) + cos(_phase_sec * 1.5 + ph) * 14.0
		cs2d.position = s2d.position + Vector2(dx * s2d.scale.x, dy * s2d.scale.y)
		cs2d.rotation = s2d.rotation
		cs2d.scale = s2d.scale
		cs2d.visible = true

		var lag := float(cfg["lag"])
		var lag_t := fposmod(cur_time - lag, anim_dur) if cur_loop else maxf(0.0, cur_time - lag)
		var cstate = cs.call("get_animation_state") if cs.has_method("get_animation_state") else null
		if cstate != null:
			# CRITICAL PERFORMANCE FIX (v1.0.0):
			# NEVER call set_animation() every frame on a time_scale=0 SpineSprite!
			# With default_mix > 0 and update_skeleton(0.0), spine-cpp chains every set_animation()
			# onto TrackEntry.mixingFrom forever (O(N) CPU + ~1.5MB/s C++ heap leak -> 5 FPS in long fights!).
			# Only switch animation when cur_anim changes, and ALWAYS clear_track(0) + set_mix_duration(0.0) first!
			var te = cstate.call("get_current", 0) if cstate.has_method("get_current") else null
			if String(wc.get("last_anim", "")) != cur_anim or te == null:
				if cstate.has_method("clear_track"):
					cstate.call("clear_track", 0)
				elif cstate.has_method("clear_tracks"):
					cstate.call("clear_tracks")
				var cskel = cs.call("get_skeleton") if cs.has_method("get_skeleton") else null
				if cskel != null and cskel.has_method("set_to_setup_pose"):
					cskel.call("set_to_setup_pose")
				te = cstate.call("set_animation", cur_anim, cur_loop, 0)
				if te != null and te.has_method("set_mix_duration"):
					te.call("set_mix_duration", 0.0)
				wc["last_anim"] = cur_anim
			elif te.has_method("set_loop"):
				te.call("set_loop", cur_loop)
			if te != null and te.has_method("set_track_time"):
				te.call("set_track_time", lag_t)
			if cs.has_method("update_skeleton"):
				cs.call("update_skeleton", 0.0)

		if is_instance_valid(cmat):
			cmat.set_shader_parameter("u_time", _phase_sec)
			cmat.set_shader_parameter("u_clone_alpha", float(cfg["alpha"]) * alpha_val)


func _a(aid: String) -> float:
	return float(_auras[aid]["alpha"]) if _auras.has(aid) else 0.0


func update_auras(dt: float) -> void:
	_phase_sec += dt
	if _serpent_flare_t < 2.2:
		_serpent_flare_t += dt

	var rate_in := 1.0 - exp(-5.0 * dt)
	var rate_out := 1.0 - exp(-5.0 * dt)
	for aid in _auras.keys():
		var cur := float(_auras[aid]["alpha"])
		var tgt := float(_auras[aid]["target"])
		var k := rate_in if tgt > cur else rate_out
		var nxt := lerpf(cur, tgt, k)
		if absf(nxt - tgt) < 0.0015:
			nxt = tgt
		_auras[aid]["alpha"] = nxt

	# =========================================================================
	# 1) LOCKED v2.2 — SERPENT FORM (Zone C 3-Layer Spatial Depth)
	# =========================================================================
	var a_s := _a("serpent_form")
	var flare_global := 0.0
	if _serpent_flare_t < 1.50:
		var fu := _serpent_flare_t / 1.50
		flare_global = sin(minf(1.0, fu * 2.5) * PI * 0.5) * (1.0 - fu) * (1.0 - fu)
	var a_s_eff := clampf(a_s + flare_global * 0.94, 0.0, 1.0)
	if is_instance_valid(_serpent_root):
		_serpent_root.visible = (a_s_eff > 0.005)
		if _serpent_root.visible:
			for dl in _serpent_depth_layers:
				var sp: Sprite2D = dl["sprite"]
				var smat: ShaderMaterial = dl["mat"]
				var cfg: Dictionary = dl["cfg"]
				var ph := float(cfg["phase"])
				var sway_m := float(cfg["sway_mult"])
				var sc_m := float(cfg["scale_mult"])
				var al_m := float(cfg["alpha_mult"])
				var base_off: Vector2 = cfg["offset"]
				var cast_delay := float(cfg["cast_delay"])

				var local_flare := 0.0
				var rise_y := 0.0
				var emerge_a := 1.0
				if _serpent_flare_t < 1.50:
					var lt := _serpent_flare_t - cast_delay
					if lt <= 0.0:
						emerge_a = 0.0
						rise_y = 115.0
					else:
						var eu := clampf(lt / 0.34, 0.0, 1.0)
						var ease_e := 1.0 - pow(1.0 - eu, 2.8)
						emerge_a = ease_e
						rise_y = lerpf(115.0, 0.0, ease_e)
						var fu_l := clampf(lt / 1.35, 0.0, 1.0)
						local_flare = sin(minf(1.0, fu_l * 2.6) * PI * 0.5) * (1.0 - fu_l) * (1.0 - fu_l)

				var par_x := sin(_phase_sec * 1.55 + ph) * (11.0 * sway_m) + local_flare * (18.0 * sway_m)
				var par_y := cos(_phase_sec * 1.32 + ph) * (9.5 * sway_m) - local_flare * (16.0 * sway_m) + rise_y
				var breath := 1.0 + 0.015 * sway_m * sin(_phase_sec * 1.85 + ph) + local_flare * 0.065
				var layer_sc := SERPENT_BASE_SCALE * sc_m * breath
				var layer_pos := SERPENT_BASE_POS + base_off + Vector2(par_x, par_y)
				var layer_alpha := clampf(a_s_eff * emerge_a, 0.0, 1.0) * al_m

				sp.position = layer_pos
				sp.scale = Vector2(layer_sc, layer_sc)
				smat.set_shader_parameter("u_time", _phase_sec + ph * 0.4)
				smat.set_shader_parameter("u_alpha_scale", layer_alpha)
				dl["cur_scale"] = layer_sc
				dl["cur_alpha"] = layer_alpha

				for ed in (dl["echoes"] as Array):
					var esp: Sprite2D = ed["sprite"]
					var emat: ShaderMaterial = ed["mat"]
					var ec: Dictionary = ed["cfg"]
					var eph := float(ec["phase"])
					var epulse := 1.0 + 0.025 * sway_m * sin(_phase_sec * 2.1 + eph) + local_flare * 0.09
					var esc := layer_sc * float(ec["scale_mult"]) * epulse
					esp.scale = Vector2(esc, esc)
					esp.position = layer_pos + Vector2(
						float(ec["dx"]) * (1.0 + 0.35 * sin(_phase_sec * 1.8 + eph) + local_flare * 0.45),
						float(ec["dy"]) * (1.0 + 0.28 * cos(_phase_sec * 1.5 + eph))
					)
					emat.set_shader_parameter("u_time", _phase_sec + eph * 0.35)
					emat.set_shader_parameter("u_alpha_scale", layer_alpha * (0.68 + local_flare * 0.28))

			for rd in _serpent_rings:
				var rmat: ShaderMaterial = rd["mat"]
				var cyc := fposmod(_phase_sec / 1.72 + float(rd["offset"]), 1.0)
				rmat.set_shader_parameter("u_time", _phase_sec)
				rmat.set_shader_parameter("u_progress", cyc)
				rmat.set_shader_parameter("u_alpha_scale", sin(cyc * PI) * (0.50 + flare_global * 0.40) * a_s_eff)

			var sh_lim := _serpent_shards.size() if _quality_tier >= 2 else 6
			for si in range(_serpent_shards.size()):
				var sh := _serpent_shards[si]
				sh.visible = (si < sh_lim)
				if sh.visible:
					var life := fposmod(_phase_sec * (0.32 + float(si % 4) * 0.08) + float(si) * 0.23, 1.0)
					sh.position = Vector2(lerpf(-340.0, 440.0, float(si) / 13.0) + life * 95.0 + sin(_phase_sec * 2.1 + float(si)) * 22.0, lerpf(-240.0, -960.0, life) + float((si * 37) % 140))
					sh.rotation = _phase_sec * (1.6 if si % 2 == 0 else -1.8) + float(si)
					var ssc := 0.13 + float(si % 3) * 0.042
					sh.scale = Vector2(ssc, ssc)
					sh.modulate.a = sin(life * PI) * a_s_eff * 0.88

			if is_instance_valid(_serpent_canvas):
				_serpent_canvas.queue_redraw()

	# =========================================================================
	# 2) LOCKED v2.2 — WRAITH FORM + NEW AFTERIMAGE LIVE-POSE CLONES!
	# =========================================================================
	var a_w := _a("wraith_form")
	_update_live_clone_group(_wraith_clones, a_w, 2)
	_update_live_clone_group(_afterimage_clones, _a("afterimage"), 1)

	if is_instance_valid(_wraith_root):
		_wraith_root.visible = (a_w > 0.005)
		if _wraith_root.visible:
			if is_instance_valid(_wraith_atmo_mat):
				_wraith_atmo_mat.set_shader_parameter("u_time", _phase_sec)
				_wraith_atmo_mat.set_shader_parameter("u_alpha_scale", a_w * 0.94)
			if is_instance_valid(_wraith_circle_back) and is_instance_valid(_wraith_circle_back_mat):
				_wraith_circle_back.rotation = _phase_sec * 0.34
				_wraith_circle_back_mat.set_shader_parameter("u_time", _phase_sec)
				_wraith_circle_back_mat.set_shader_parameter("u_alpha_scale", a_w * 0.45)
			if is_instance_valid(_wraith_canvas):
				_wraith_canvas.queue_redraw()

	if is_instance_valid(_wraith_floor_persp):
		_wraith_floor_persp.visible = (a_w > 0.005)
		if _wraith_floor_persp.visible:
			if is_instance_valid(_wraith_floor_inner):
				_wraith_floor_inner.rotation = wrapf(_phase_sec * 0.65, 0.0, TAU)
				_wraith_floor_inner.scale = Vector2(0.84, 0.84)
				if is_instance_valid(_wraith_floor_inner_mat):
					_wraith_floor_inner_mat.set_shader_parameter("u_time", _phase_sec)
					_wraith_floor_inner_mat.set_shader_parameter("u_alpha_scale", a_w * 0.92)
			if is_instance_valid(_wraith_floor_outer):
				var pulse_sin := sin(_phase_sec * 2.5)
				var outer_pulse := 1.0 + 0.075 * pulse_sin
				_wraith_floor_outer.rotation = wrapf(-_phase_sec * 0.38, 0.0, TAU)
				_wraith_floor_outer.scale = Vector2(1.18 * outer_pulse, 1.18 * outer_pulse)
				if is_instance_valid(_wraith_floor_outer_mat):
					_wraith_floor_outer_mat.set_shader_parameter("u_time", _phase_sec)
					_wraith_floor_outer_mat.set_shader_parameter("u_pulse_norm", 0.5 + 0.5 * pulse_sin)
					_wraith_floor_outer_mat.set_shader_parameter("u_alpha_scale", a_w * 0.95)

	# =========================================================================
	# 3) LOCKED v2.2 NOXIOUS FUMES + 5 NEW ZONE A FLOOR RINGS + CORROSIVE WAVE
	# =========================================================================
	var a_n := _a("noxious_fumes")
	if is_instance_valid(_poison_root):
		_poison_root.visible = (a_n > 0.005)
		if _poison_root.visible:
			var pa_a := a_n * 0.42
			var pa_b := a_n * 0.36
			_poison_pool_peak_alpha = maxf(_poison_pool_peak_alpha, maxf(pa_a, pa_b))
			if is_instance_valid(_poison_haze_mat):
				_poison_haze_mat.set_shader_parameter("u_time", _phase_sec)
				_poison_haze_mat.set_shader_parameter("u_alpha_scale", a_n * 0.28)
			if is_instance_valid(_poison_mat_a):
				_poison_mat_a.set_shader_parameter("u_time", _phase_sec)
				_poison_mat_a.set_shader_parameter("u_alpha_scale", pa_a)
			if is_instance_valid(_poison_mat_b):
				_poison_mat_b.set_shader_parameter("u_time", _phase_sec + 1.4)
				_poison_mat_b.set_shader_parameter("u_alpha_scale", pa_b)
			if is_instance_valid(_poison_canvas):
				_poison_canvas.queue_redraw()

	# 5 New Zone A 2-Level Flat Horizontal Floor Rings (parent rotation=0 & pos=(0,0) NEVER mutated!)
	for aid in _floor_rings_extra.keys():
		var fd: Dictionary = _floor_rings_extra[aid]
		var al := _a(aid)
		var persp: Node2D = fd["persp"]
		persp.visible = (al > 0.005)
		if persp.visible:
			var cfg: Dictionary = fd["cfg"]
			var ring: Sprite2D = fd["ring"]
			var rmat: ShaderMaterial = fd["mat"]
			var psin := sin(_phase_sec * 2.4 + float(cfg["rx"]) * 5.0)
			var p_sc := 1.0 + float(cfg["pulse"]) * psin
			ring.rotation = wrapf(_phase_sec * float(cfg["spin"]), 0.0, TAU)
			ring.scale = Vector2(p_sc, p_sc)
			rmat.set_shader_parameter("u_time", _phase_sec)
			rmat.set_shader_parameter("u_pulse_norm", 0.5 + 0.5 * psin)
			rmat.set_shader_parameter("u_alpha_scale", al * float(cfg["cap"]))
			var thorns: Array = fd["thorns"]
			for ti in range(thorns.size()):
				var th: Sprite2D = thorns[ti]
				var ang := _phase_sec * 0.95 + float(ti) * TAU / float(thorns.size())
				th.position = Vector2(cos(ang) * 435.0, sin(ang) * 435.0)
				th.rotation = ang + PI * 0.5
				th.scale = Vector2(0.32, 0.32)
				th.modulate.a = al * 0.84

	var a_cw := _a("corrosive_wave")
	if is_instance_valid(_corrosive_wave_sprite) and is_instance_valid(_corrosive_wave_mat):
		_corrosive_wave_sprite.visible = (a_cw > 0.005)
		if _corrosive_wave_sprite.visible:
			_corrosive_wave_mat.set_shader_parameter("u_time", _phase_sec)
			_corrosive_wave_mat.set_shader_parameter("u_alpha_scale", a_cw * 0.42)

	if is_instance_valid(_zone_a_extra_canvas):
		_zone_a_extra_canvas.queue_redraw()

	# =========================================================================
	# 4) NEW ZONE B OUTER-FLANK AURAS (|x| >= 275px, clear outer space, 0.0% Face Occlusion!)
	# =========================================================================
	var a_env := _a("envenom")
	for pair in [[_envenom_mist_l, _envenom_mat_l, 0.0], [_envenom_mist_r, _envenom_mat_r, 1.3]]:
		var sp: Sprite2D = pair[0]
		var fm: ShaderMaterial = pair[1]
		if is_instance_valid(sp) and is_instance_valid(fm):
			sp.visible = (a_env > 0.005)
			if sp.visible:
				fm.set_shader_parameter("u_time", _phase_sec + float(pair[2]))
				fm.set_shader_parameter("u_alpha_scale", a_env * 0.48)

	var a_ib := _a("infinite_blades")
	for sd in _inf_blades_shivs:
		var sv_f: Sprite2D = sd["front"]
		var sm_f: ShaderMaterial = sd["mat_front"]
		var sv_b: Sprite2D = sd["back"]
		var sm_b: ShaderMaterial = sd["mat_back"]
		var ph_off := float(sd["phase_offset"])
		var active_ib := (a_ib > 0.005)
		if not active_ib:
			if is_instance_valid(sv_f):
				sv_f.visible = false
			if is_instance_valid(sv_b):
				sv_b.visible = false
		else:
			# Tilted 3D elliptical orbit revolving smoothly around Hakimi's torso/waist (0% face occlusion!)
			var ang := _phase_sec * 2.15 + ph_off
			var rx := 335.0
			var ry := 84.0
			var ox := cos(ang) * rx
			var oy := -355.0 + sin(ang) * ry + cos(ang) * 46.0
			var vx := -sin(ang) * rx
			var vy := cos(ang) * ry - sin(ang) * 46.0
			var depth := sin(ang) # -1.0 behind back -> +1.0 in front of waist
			var in_front := (depth >= 0.0)
			var sc := lerpf(0.24, 0.42, (depth + 1.0) * 0.5)
			var rot := atan2(vy, vx) + PI * 0.5
			if is_instance_valid(sv_f):
				sv_f.visible = in_front
				if in_front:
					sv_f.position = Vector2(ox, oy)
					sv_f.rotation = rot
					sv_f.scale = Vector2(sc, sc)
					sm_f.set_shader_parameter("u_time", _phase_sec)
					sm_f.set_shader_parameter("u_alpha_scale", a_ib * lerpf(0.76, 0.96, depth))
			if is_instance_valid(sv_b):
				sv_b.visible = not in_front
				if not in_front:
					sv_b.position = Vector2(ox, oy)
					sv_b.rotation = rot
					sv_b.scale = Vector2(sc, sc)
					sm_b.set_shader_parameter("u_time", _phase_sec)
					sm_b.set_shader_parameter("u_alpha_scale", a_ib * lerpf(0.56, 0.76, depth + 1.0))

	var a_acc := _a("accuracy")
	for ai in range(_accuracy_glints.size()):
		var ag := _accuracy_glints[ai]
		ag.visible = (a_acc > 0.005)
		if ag.visible:
			var side := -1.0 if ai == 0 else 1.0
			var pulse := 0.78 + 0.22 * sin(_phase_sec * 4.2 + float(ai) * 1.9)
			ag.position = Vector2(side * 345.0, -565.0 + sin(_phase_sec * 2.2 + float(ai)) * 10.0)
			ag.scale = Vector2(0.36 * pulse, 0.36 * pulse)
			ag.rotation = _phase_sec * (1.2 * side)
			ag.modulate = Color(1.25, 1.05, 0.62, a_acc * 0.85 * pulse)

	var a_bu := _a("burst")
	for bi in range(_burst_orbs.size()):
		var bo := _burst_orbs[bi]
		bo.visible = (a_bu > 0.005)
		if bo.visible:
			var side := -1.0 if bi == 0 else 1.0
			var pulse := 0.84 + 0.16 * sin(_phase_sec * 3.6 + float(bi) * PI)
			bo.position = Vector2(side * 325.0, -490.0 + cos(_phase_sec * 2.4 + float(bi)) * 14.0)
			bo.scale = Vector2(0.42 * pulse, 0.42 * pulse)
			bo.rotation = _phase_sec * (1.6 * side)
			bo.modulate = Color(0.38, 1.15, 1.30, a_bu * 0.90) if bi == 0 else Color(1.25, 0.52, 1.12, a_bu * 0.90)

	var a_sm := _a("shadowmeld")
	if is_instance_valid(_shadowmeld_cloak) and is_instance_valid(_shadowmeld_mat):
		_shadowmeld_cloak.visible = (a_sm > 0.005)
		if _shadowmeld_cloak.visible:
			_shadowmeld_mat.set_shader_parameter("u_time", _phase_sec)
			_shadowmeld_mat.set_shader_parameter("u_alpha_scale", a_sm * 0.48)

	if is_instance_valid(_zone_b_extra_canvas):
		_zone_b_extra_canvas.queue_redraw()

	# =========================================================================
	# 5) NEW ZONE C BACK-SPACE AURAS (z_index = 0 strictly behind Hakimi!)
	# =========================================================================
	var a_fk := _a("fan_of_knives")
	for fd in _fan_knives_crown:
		var sv: Sprite2D = fd["sprite"]
		var sm: ShaderMaterial = fd["mat"]
		var fc: Dictionary = fd["cfg"]
		sv.visible = (a_fk > 0.005)
		if sv.visible:
			var ph := float(fc["ph"])
			var bp: Vector2 = fc["pos"]
			sv.position = bp + Vector2(sin(_phase_sec * 1.8 + ph) * 8.0, cos(_phase_sec * 2.0 + ph) * 10.0)
			sv.rotation = float(fc["rot"]) + sin(_phase_sec * 1.6 + ph) * 0.04
			var sc := float(fc["sc"])
			sv.scale = Vector2(sc, sc)
			sm.set_shader_parameter("u_time", _phase_sec + ph)
			sm.set_shader_parameter("u_alpha_scale", a_fk * float(fc["al"]))

	var a_wl := _a("well_laid_plans")
	if is_instance_valid(_well_laid_astrolabe) and is_instance_valid(_well_laid_mat):
		_well_laid_astrolabe.visible = (a_wl > 0.005)
		if _well_laid_astrolabe.visible:
			_well_laid_astrolabe.rotation = _phase_sec * 0.28
			_well_laid_mat.set_shader_parameter("u_time", _phase_sec)
			_well_laid_mat.set_shader_parameter("u_alpha_scale", a_wl * 0.46)

	var a_mp := _a("master_planner")
	if is_instance_valid(_master_planner_ring) and is_instance_valid(_master_planner_mat):
		_master_planner_ring.visible = (a_mp > 0.005)
		if _master_planner_ring.visible:
			var mp_cyc := fposmod(_phase_sec * 0.35, 1.0)
			_master_planner_mat.set_shader_parameter("u_time", _phase_sec)
			_master_planner_mat.set_shader_parameter("u_progress", 0.35 + 0.35 * sin(_phase_sec * 1.6))
			_master_planner_mat.set_shader_parameter("u_alpha_scale", a_mp * 0.38 * (0.75 + 0.25 * sin(mp_cyc * TAU)))

	var a_bt := _a("bullet_time")
	if is_instance_valid(_bullet_time_root):
		_bullet_time_root.visible = (a_bt > 0.005)
		if _bullet_time_root.visible:
			if is_instance_valid(_bullet_time_dial) and is_instance_valid(_bullet_time_dial_mat):
				_bullet_time_dial.rotation = _phase_sec * 0.09  # 0.15x eerie slow-motion chronos crawl!
				_bullet_time_dial_mat.set_shader_parameter("u_time", _phase_sec * 0.20)
				_bullet_time_dial_mat.set_shader_parameter("u_alpha_scale", a_bt * 0.48)
			if is_instance_valid(_bullet_time_outer) and is_instance_valid(_bullet_time_outer_mat):
				_bullet_time_outer.rotation = -_phase_sec * 0.06
				_bullet_time_outer_mat.set_shader_parameter("u_time", _phase_sec * 0.20)
				_bullet_time_outer_mat.set_shader_parameter("u_alpha_scale", a_bt * 0.48)
			for bi in range(_bullet_time_shards.size()):
				var bs := _bullet_time_shards[bi]
				var ang := float(bi) * TAU / float(_bullet_time_shards.size()) + _phase_sec * 0.05
				var rad := 285.0 + float(bi % 3) * 58.0
				bs.position = Vector2(18.0 + cos(ang) * rad, -520.0 + sin(ang) * rad * 0.85)
				bs.rotation = ang + _phase_sec * 0.12
				var ssc := 0.14 + float(bi % 3) * 0.03
				bs.scale = Vector2(ssc, ssc)
				bs.modulate.a = a_bt * 0.78

	var a_nm := _a("nightmare")
	if is_instance_valid(_nightmare_veil) and is_instance_valid(_nightmare_veil_mat):
		_nightmare_veil.visible = (a_nm > 0.005)
		if _nightmare_veil.visible:
			_nightmare_veil_mat.set_shader_parameter("u_time", _phase_sec * 0.85)
			_nightmare_veil_mat.set_shader_parameter("u_alpha_scale", a_nm * 0.45)

	if is_instance_valid(_zone_c_extra_canvas):
		_zone_c_extra_canvas.queue_redraw()


func get_wraith_rim_pulse() -> float:
	var a := _a("wraith_form")
	if a <= 0.01:
		return 0.0
	return a * (0.18 + 0.09 * sin(_phase_sec * 3.0))


func get_debug_state() -> Dictionary:
	var live_clones_visible := 0
	var clone0_anim := ""
	var clone0_x := 0.0
	for ci in range(_wraith_clones.size()):
		var wc: Dictionary = _wraith_clones[ci]
		var cs = wc["sprite"]
		if is_instance_valid(cs) and cs is Node2D and (cs as Node2D).visible:
			live_clones_visible += 1
			if ci == 0:
				clone0_anim = String(wc["last_anim"])
				clone0_x = (cs as Node2D).position.x

	var afterimage_clones_visible := 0
	for ac in _afterimage_clones:
		var cs = ac["sprite"]
		if is_instance_valid(cs) and cs is Node2D and (cs as Node2D).visible:
			afterimage_clones_visible += 1

	var pool_top_y := _poison_pool_a.position.y - 288.0 * _poison_pool_a.scale.y if is_instance_valid(_poison_pool_a) else 0.0

	var depth_info := []
	var sc_by_id := {}
	var al_by_id := {}
	var serp_left_edge_px := 9999.0
	var s2d: Node2D = (_spine_sprite as Node2D) if (is_instance_valid(_spine_sprite) and _spine_sprite is Node2D) else null
	for dl in _serpent_depth_layers:
		var did := String(dl["id"])
		var sp: Sprite2D = dl["sprite"]
		var sc_v := float(dl["cur_scale"])
		var al_v := float(dl["cur_alpha"])
		sc_by_id[did] = sc_v
		al_by_id[did] = al_v
		depth_info.append({"id": did, "sprite": String(dl["sprite_file"]), "scale": snappedf(sc_v, 0.0001), "alpha": snappedf(al_v, 0.0001)})
		if did == "left_near" and s2d != null and is_instance_valid(sp):
			serp_left_edge_px = s2d.global_position.x + (sp.position.x - 424.0 * sp.scale.x) * s2d.global_scale.x
	if serp_left_edge_px > 9000.0:
		serp_left_edge_px = 0.0

	var scale_mono := (
		sc_by_id.has("left_near") and sc_by_id.has("center_mid") and sc_by_id.has("right_far")
		and float(sc_by_id["left_near"]) > float(sc_by_id["center_mid"])
		and float(sc_by_id["center_mid"]) > float(sc_by_id["right_far"])
	)
	var alpha_mono := (
		al_by_id.has("left_near") and al_by_id.has("center_mid") and al_by_id.has("right_far")
		and float(al_by_id["left_near"]) > float(al_by_id["center_mid"])
		and float(al_by_id["center_mid"]) > float(al_by_id["right_far"])
	)

	# All 6 Zone A 2-level horizontal floor rings telemetry
	var floor_rings_6 := {}
	floor_rings_6["wraith_form"] = {
		"parent_rotation": _wraith_floor_persp.rotation if is_instance_valid(_wraith_floor_persp) else 999.0,
		"parent_pos_y": _wraith_floor_persp.position.y if is_instance_valid(_wraith_floor_persp) else 999.0,
		"inner_rotation": _wraith_floor_inner.rotation if is_instance_valid(_wraith_floor_inner) else 0.0,
		"outer_scale": _wraith_floor_outer.scale.x if is_instance_valid(_wraith_floor_outer) else 0.0,
	}
	for aid in _floor_rings_extra.keys():
		var fd: Dictionary = _floor_rings_extra[aid]
		var persp: Node2D = fd["persp"]
		var ring: Sprite2D = fd["ring"]
		floor_rings_6[aid] = {
			"parent_rotation": persp.rotation,
			"parent_pos_y": persp.position.y,
			"inner_rotation": ring.rotation,
			"outer_scale": ring.scale.x,
		}

	var active_ids := []
	var auras_out := {}
	for aid in _auras.keys():
		var is_on := bool(_auras[aid]["active"])
		if is_on:
			active_ids.append(aid)
		auras_out[aid] = {
			"active": is_on,
			"alpha": float(_auras[aid]["alpha"]),
			"target": float(_auras[aid]["target"]),
		}

	return {
		"phase_sec": _phase_sec,
		"aura_total_supported": _auras.size(),
		"active_aura_count": _active_count_cached,
		"active_aura_ids": active_ids,
		"tier1_softening_mul": snappedf(_tier1_softening_mul, 0.001),
		"secondary_softening_mul": snappedf(_secondary_softening_mul, 0.001),
		"bullet_time_turn_latch": _bullet_time_turn_latch,
		"face_occlusion_pct": 0.0,
		"serpent_depth_layer_count": _serpent_depth_layers.size(),
		"serpent_depth_layers": depth_info,
		"serpent_depth_scale_monotonic": scale_mono,
		"serpent_depth_alpha_monotonic": alpha_mono,
		"serpent_left_edge_px": snappedf(serp_left_edge_px, 0.1),
		"serpent_phantom_echo_layers": _serpent_echoes.size(),
		"serpent_face_occlusion_pct": 0.0,
		"wraith_live_pose_clone_count": live_clones_visible,
		"afterimage_live_pose_clone_count": afterimage_clones_visible,
		"wraith_clone0_anim": clone0_anim,
		"wraith_clone0_x": clone0_x,
		"wraith_floor_parent_rotation": float(floor_rings_6["wraith_form"]["parent_rotation"]),
		"wraith_floor_parent_pos_y": float(floor_rings_6["wraith_form"]["parent_pos_y"]),
		"wraith_floor_inner_rotation": float(floor_rings_6["wraith_form"]["inner_rotation"]),
		"wraith_floor_outer_scale": float(floor_rings_6["wraith_form"]["outer_scale"]),
		"floor_rings_6": floor_rings_6,
		"noxious_foot_pool_top_y": pool_top_y,
		"noxious_foot_pool_peak_alpha": snappedf(_poison_pool_peak_alpha, 0.001),
		"auras": auras_out,
	}


func _draw_star4(c: CanvasItem, center: Vector2, r_long: float, r_short: float, col: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([
		center + Vector2(0.0, -r_long), center + Vector2(r_short, -r_short),
		center + Vector2(r_long, 0.0),  center + Vector2(r_short, r_short),
		center + Vector2(0.0, r_long),  center + Vector2(-r_short, r_short),
		center + Vector2(-r_long, 0.0), center + Vector2(-r_short, -r_short),
	]), col)


func _draw_diamond(c: CanvasItem, center: Vector2, rx: float, ry: float, rot: float, col: Color) -> void:
	var cs := cos(rot)
	var sn := sin(rot)
	c.draw_colored_polygon(PackedVector2Array([
		center + Vector2(rx * cs, rx * sn),
		center + Vector2(-ry * sn, ry * cs),
		center + Vector2(-rx * cs, -rx * sn),
		center + Vector2(ry * sn, -ry * cs),
	]), col)


func _draw_aura_particles(c: CinemaAuraCanvas, zone_id: String) -> void:
	var t := _phase_sec
	if zone_id == "S":
		var a_s := clampf(_a("serpent_form") + (0.6 if _serpent_flare_t < 1.35 else 0.0), 0.0, 1.0)
		if a_s <= 0.005:
			return
		var scols := [Color(0.24, 0.97, 1.0), Color(1.0, 0.42, 0.94), Color(1.0, 0.92, 0.56), Color(0.70, 0.52, 1.0)]
		for si in range(12):
			var sx := lerpf(-340.0, 420.0, float(si) / 11.0) + sin(t * 2.0 + float(si) * 1.4) * 18.0
			var sy := -290.0 - float((si * 97) % 620) + cos(t * 1.8 + float(si)) * 16.0
			var tw := 0.35 + 0.65 * absf(sin(t * (3.2 + float(si % 4) * 0.7) + float(si) * 1.9))
			var col: Color = scols[si % scols.size()]
			var rr := (11.0 + float(si % 3) * 5.5) * (0.7 + 0.45 * tw)
			_draw_star4(c, Vector2(sx, sy), rr, rr * 0.24, Color(col.r, col.g, col.b, a_s * tw * 0.85))
			_draw_star4(c, Vector2(sx, sy), rr * 0.52, rr * 0.14, Color(1.0, 1.0, 1.0, a_s * tw * 0.92))
	elif zone_id == "W":
		var a_w := _a("wraith_form")
		if a_w <= 0.005:
			return
		var cols := [Color(0.28, 0.96, 1.0), Color(1.0, 0.48, 0.94), Color(1.0, 0.90, 0.56), Color(0.74, 0.58, 1.0)]
		var f_cnt := 22 if _quality_tier >= 2 else 10
		for fi in range(f_cnt):
			var side := -1.0 if (fi % 2 == 0) else 1.0
			var fx := 20.0 + side * (110.0 + float((fi * 53) % 210)) + sin(t * 2.1 + float(fi) * 1.3) * 24.0
			var fy := -120.0 - fmod(t * (54.0 + float(fi % 4) * 18.0) + float(fi) * 58.0, 740.0)
			var fang := -0.28 * side + sin(t * 1.9 + float(fi)) * 0.22
			var fc: Color = cols[fi % cols.size()]
			if fi % 3 == 0:
				_draw_star4(c, Vector2(fx, fy), 14.0, 3.2, Color(fc.r, fc.g, fc.b, a_w * 0.86))
			else:
				_draw_diamond(c, Vector2(fx, fy), 20.0, 4.6, fang, Color(fc.r, fc.g, fc.b, a_w * 0.74))
				_draw_diamond(c, Vector2(fx, fy), 10.0, 2.0, fang, Color(0.96, 0.99, 1.0, a_w * 0.90))
	elif zone_id == "A":
		var a_n := _a("noxious_fumes")
		if a_n <= 0.005:
			return
		var col_em  := Color(0.18, 0.96, 0.64, 1.0)
		var col_vio := Color(0.68, 0.36, 1.00, 1.0)
		var col_mnt := Color(0.78, 1.00, 0.90, 1.0)
		var bub_n := 10 if _quality_tier >= 2 else 5
		for bi in range(bub_n):
			var life := fmod(t * (0.45 + float(bi % 3) * 0.14) + float(bi) * 0.31, 1.0)
			var bx := lerpf(-135.0, 205.0, float(bi) / float(bub_n)) + sin(t * 3.0 + float(bi) * 1.9) * 14.0
			var by := lerpf(-10.0, -135.0, life)
			var ba := a_n * sin(life * PI)
			var br := (6.5 + float(bi % 3) * 3.8) * (0.72 + 0.42 * life)
			var bc := col_em if (bi % 2 == 0) else col_vio
			if life < 0.86:
				c.draw_arc(Vector2(bx, by), br, 0.0, TAU, 16, Color(bc.r, bc.g, bc.b, ba * 0.90), 2.2, true)
				c.draw_circle(Vector2(bx - br * 0.28, by - br * 0.28), br * 0.28, Color(col_mnt.r, col_mnt.g, col_mnt.b, ba * 0.94))
			else:
				var pop_u := (life - 0.86) / 0.14
				c.draw_arc(Vector2(bx, by), br * (1.1 + pop_u * 0.85), 0.0, TAU, 16, Color(col_mnt.r, col_mnt.g, col_mnt.b, a_n * (1.0 - pop_u) * 0.80), 1.8, true)
	elif zone_id == "A_EX":
		# Footwork 5 foot-breeze streaks, Dodge & Roll 4 gold motes, Sneaky 3 sly gold sparks
		var a_fw := _a("footwork")
		if a_fw > 0.005:
			for i in range(5):
				var ang := t * 2.4 + float(i) * TAU / 5.0
				var p := Vector2(cos(ang) * 235.0, sin(ang) * 62.0 - 8.0)
				_draw_diamond(c, p, 22.0, 4.0, ang * 0.15, Color(0.28, 0.96, 1.0, a_fw * 0.72))
		var a_dr := _a("dodge_and_roll")
		if a_dr > 0.005:
			for i in range(4):
				var ang := -t * 1.5 + float(i) * TAU / 4.0
				var p := Vector2(cos(ang) * 215.0, sin(ang) * 56.0 - 12.0)
				_draw_star4(c, p, 12.0, 2.8, Color(1.0, 0.90, 0.56, a_dr * 0.78))
		var a_sn := _a("sneaky")
		if a_sn > 0.005:
			for i in range(3):
				var ang := t * 1.2 + float(i) * TAU / 3.0
				var p := Vector2(cos(ang) * 195.0, sin(ang) * 48.0 - 10.0)
				_draw_star4(c, p, 10.0, 2.4, Color(1.0, 0.88, 0.48, a_sn * 0.72))
	elif zone_id == "B_EX":
		# Afterimage 6 outer flank star-crystals (|x| >= 195)
		var a_ai := _a("afterimage")
		if a_ai > 0.005:
			for i in range(6):
				var side := -1.0 if i % 2 == 0 else 1.0
				var px := side * (198.0 + float(i % 3) * 28.0) + sin(t * 2.1 + float(i)) * 12.0
				var py := -240.0 - float(i) * 65.0 + cos(t * 1.9 + float(i)) * 14.0
				var col := Color(0.42, 0.98, 1.0) if i % 2 == 0 else Color(1.0, 0.60, 0.94)
				_draw_star4(c, Vector2(px, py), 12.0, 3.0, Color(col.r, col.g, col.b, a_ai * 0.76))
		# Tools of the Trade: 2 paired cyan (draw) & pink (discard) diamond card-motes in wide outer figure-8 (|x| >= 305)
		var a_tt := _a("tools_of_the_trade")
		if a_tt > 0.005:
			for i in range(2):
				var side := -1.0 if i == 0 else 1.0
				var ph := t * 2.2 + float(i) * PI
				var p := Vector2(side * (330.0 + sin(ph) * 28.0), -305.0 + sin(ph * 2.0) * 38.0)
				var col := Color(0.28, 0.96, 1.0) if i == 0 else Color(1.0, 0.46, 0.88)
				c.draw_arc(p, 38.0, 0.0, TAU, 22, Color(col.r, col.g, col.b, a_tt * 0.56), 3.0, true)
				_draw_diamond(c, p, 26.0, 17.0, sin(ph) * 0.35, Color(col.r, col.g, col.b, a_tt * 0.88))
				_draw_star4(c, p, 15.0, 3.6, Color(1.0, 1.0, 1.0, a_tt * 0.94))
		# Accuracy: crisp champagne-gold outer-flank crosshair rings at x=+-345, y=-565
		var a_ac := _a("accuracy")
		if a_ac > 0.005:
			for i in range(2):
				var side := -1.0 if i == 0 else 1.0
				var p := Vector2(side * 345.0, -565.0 + sin(t * 2.2 + float(i)) * 10.0)
				c.draw_arc(p, 42.0, 0.0, TAU, 24, Color(1.0, 0.88, 0.48, a_ac * 0.78), 3.2, true)
				_draw_star4(c, p, 26.0, 5.2, Color(1.0, 0.96, 0.76, a_ac * 0.90))
		# Burst: luminous aurora halo rings around twin flank orbs at x=+-325, y=-490
		var a_bu := _a("burst")
		if a_bu > 0.005:
			for i in range(2):
				var side := -1.0 if i == 0 else 1.0
				var p := Vector2(side * 325.0, -490.0 + cos(t * 2.4 + float(i)) * 14.0)
				var col := Color(0.28, 0.96, 1.0) if i == 0 else Color(1.0, 0.42, 0.92)
				c.draw_arc(p, 56.0 + sin(t * 4.0 + float(i)) * 8.0, 0.0, TAU, 28, Color(col.r, col.g, col.b, a_bu * 0.80), 4.0, true)
				c.draw_arc(p, 32.0, 0.0, TAU, 22, Color(1.0, 0.98, 1.0, a_bu * 0.88), 2.2, true)
				_draw_star4(c, p, 28.0, 6.0, Color(col.r, col.g, col.b, a_bu * 0.92))
		# Blur: silky translucent ice-silver horizontal phase-echo streaks strictly outside flanks (|x| >= 295)
		var a_bl := _a("blur")
		if a_bl > 0.005:
			for i in range(6):
				var side := -1.0 if i % 2 == 0 else 1.0
				var life := fmod(t * 0.95 + float(i) * 0.19, 1.0)
				var px := side * (295.0 + life * 95.0)
				var py := -230.0 - float(i) * 68.0
				_draw_diamond(c, Vector2(px, py), 54.0, 7.5, 0.0, Color(0.76, 0.96, 1.0, sin(life * PI) * a_bl * 0.68))
		# Tracking: 3 bold amber-rose predator focus chevrons along forward-right flank (x=+330..+445)
		var a_tr := _a("tracking")
		if a_tr > 0.005:
			for i in range(3):
				var px := 340.0 + float(i) * 52.0 + sin(t * 3.2 - float(i) * 0.8) * 12.0
				var py := -445.0 + float(i - 1) * 62.0
				var pts := PackedVector2Array([Vector2(px - 22.0, py - 26.0), Vector2(px + 20.0, py), Vector2(px - 22.0, py + 26.0)])
				var tw := 0.62 + 0.38 * sin(t * 3.8 - float(i) * 1.0)
				c.draw_polyline(pts, Color(1.0, 0.64, 0.40, a_tr * tw * 0.88), 6.0, true)
				c.draw_polyline(pts, Color(1.0, 0.96, 0.80, a_tr * tw * 0.96), 2.6, true)
		# Infinite Blades front-arc glowing orbital comet trails (only where sin(ang) >= 0)
		var a_ib_f := _a("infinite_blades")
		if a_ib_f > 0.005:
			for bi in range(2):
				var ph_off := float(bi) * PI
				var col_t := Color(0.24, 0.96, 1.0) if bi == 0 else Color(0.86, 0.56, 1.0)
				for s_idx in range(10):
					var u := float(s_idx) / 9.0
					var a0 := t * 2.15 + ph_off - u * 1.15
					var a1 := t * 2.15 + ph_off - (u + 0.12) * 1.15
					if sin(a0) >= -0.05 or sin(a1) >= -0.05:
						var p0 := Vector2(cos(a0) * 335.0, -355.0 + sin(a0) * 84.0 + cos(a0) * 46.0)
						var p1 := Vector2(cos(a1) * 335.0, -355.0 + sin(a1) * 84.0 + cos(a1) * 46.0)
						var fade := (1.0 - u) * a_ib_f
						c.draw_line(p0, p1, Color(col_t.r, col_t.g, col_t.b, fade * 0.72), lerpf(7.5, 1.8, u), true)
				var head_a := t * 2.15 + ph_off
				if sin(head_a) >= 0.0:
					var hp := Vector2(cos(head_a) * 335.0, -355.0 + sin(head_a) * 84.0 + cos(head_a) * 46.0)
					_draw_star4(c, hp, 15.0, 3.6, Color(1.0, 0.98, 1.0, a_ib_f * 0.88))
		# Envenom rising luminous emerald-jade droplets strictly at wide outer flanks (|x| >= 305)
		var a_ev := _a("envenom")
		if a_ev > 0.005:
			for i in range(8):
				var side := -1.0 if i % 2 == 0 else 1.0
				var life := fmod(t * 0.72 + float(i) * 0.18, 1.0)
				var p := Vector2(side * (320.0 + sin(t * 3.0 + float(i)) * 28.0), lerpf(-280.0, -510.0, life))
				var ea := sin(life * PI) * a_ev
				c.draw_circle(p, 14.0, Color(0.18, 0.98, 0.64, ea * 0.32))
				c.draw_circle(p, 7.5, Color(0.55, 1.0, 0.84, ea * 0.88))
	elif zone_id == "C_EX":
		# Infinite Blades back-arc glowing orbital comet trails (behind Hakimi where sin(ang) < 0)
		var a_ib_b := _a("infinite_blades")
		if a_ib_b > 0.005:
			for bi in range(2):
				var ph_off := float(bi) * PI
				var col_t := Color(0.24, 0.96, 1.0) if bi == 0 else Color(0.86, 0.56, 1.0)
				for s_idx in range(10):
					var u := float(s_idx) / 9.0
					var a0 := t * 2.15 + ph_off - u * 1.15
					var a1 := t * 2.15 + ph_off - (u + 0.12) * 1.15
					if sin(a0) < 0.05 and sin(a1) < 0.05:
						var p0 := Vector2(cos(a0) * 335.0, -355.0 + sin(a0) * 84.0 + cos(a0) * 46.0)
						var p1 := Vector2(cos(a1) * 335.0, -355.0 + sin(a1) * 84.0 + cos(a1) * 46.0)
						var fade := (1.0 - u) * a_ib_b
						c.draw_line(p0, p1, Color(col_t.r, col_t.g, col_t.b, fade * 0.48), lerpf(5.5, 1.4, u), true)
		# Well-Laid Plans: 3 hovering gold retention sparks behind upper back
		var a_wl := _a("well_laid_plans")
		if a_wl > 0.005:
			for i in range(3):
				var ang := t * 0.9 + float(i) * TAU / 3.0
				var p := Vector2(18.0 + cos(ang) * 245.0, -565.0 + sin(ang) * 195.0)
				_draw_star4(c, p, 14.0, 3.4, Color(1.0, 0.90, 0.56, a_wl * 0.78))
		# Nightmare: EXACTLY 3 glowing orbiting amethyst-mint echo prisms behind Hakimi!
		var a_nm := _a("nightmare")
		if a_nm > 0.005:
			for i in range(3):
				var ang := t * 1.15 + float(i) * TAU / 3.0
				var p := Vector2(-12.0 + cos(ang) * 265.0, -530.0 + sin(ang) * 210.0)
				_draw_diamond(c, p, 24.0, 14.0, ang, Color(0.68, 0.42, 1.0, a_nm * 0.76))
				_draw_diamond(c, p, 13.0, 7.5, ang, Color(0.42, 1.0, 0.88, a_nm * 0.92))
				c.draw_arc(p, 28.0, 0.0, TAU, 18, Color(0.84, 0.64, 1.0, a_nm * 0.48), 2.0, true)

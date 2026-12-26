@static_unload
extends Node
## HakimiDirector (Module B-3 Full Rollout — Flagship Production Cinema Engine!)
## Drives:
##  1) 360-degree normal-assisted cel rim-light ShaderMaterial on SpineSprite.normal_material
##     with Steam Deck 3-tier quality presets (Low=0 / Med=1 / High=2) + `rim_prismatic_overdrive`
##  2) Strict 8-layer ZERO-negative-z_index tree order around SpineSprite:
##       [0] HakimiAuraZoneCLayer (z=0) -> [1] HakimiStageVfxBack (z=0) ->
##       [2] HakimiAuraZoneALayer (z=0) -> [3] HakimiGhostLayer (z=0) ->
##       [4] Visuals (SpineSprite, z=0) -> [5] HakimiAuraZoneBLayer (z=+3) ->
##       [6] CombatTargetVfxLayer (z=+5) -> [7] ParticlesRoot (z=+6)
##       + Space 3 FullScreenUltimateLayer (CanvasLayer 60, follow_viewport_enabled=false)
##  3) Power snapshot and bone-bound status wardrobe (`hakimi_cinema_auras.gd`)
##     with N >= 4 exponential multi-buff auto-softening & bullet_time NO_DRAW_POWER turn-latch guard
##  4) ALL 92 active Silent card routes + 3 aliases (`card_action_routes.json` + `hakimi_cinema_stage_vfx.gd`)
##     strictly enforcing P-006 Law 1 mechanic boundary (`enemy_hit_count == 0` on all 50 pure skills!)
##  5) Exclusive Full-Screen `GRAND_FINALE` (`hakimi_cinema_fullscreen_ult.gd`) with single-frame `hurt`/`die` abort,
##     reversible micro-shake (0 Viewport.canvas_transform writes!), and clean Space 2 fallback when disabled
##  6) 100% framerate-independent `1.0 - exp(-k * clampf(delta, 0.0, 0.10))` across 30/60/120/144/240fps
##  7) Preserves 100% of Gate #2C Live2D eye-tracking, 4-clone ghost pool, 5 CPUParticles2D bursts,
##     active-card rim override latch, `is_instance_valid()`, `_exit_tree()` 0-leak cleanup, and `"affects_gameplay": false`!

const RIM_MATERIAL_PATH            := "res://gemini_silent/shaders/hakimi_rim_light.tres"
const GHOST_MATERIAL_PATH          := "res://gemini_silent/shaders/hakimi_ghost_holo.tres"
const CARD_ROUTES_PATH             := "res://gemini_silent/data/card_action_routes.json"
const STAGE_VFX_SCRIPT_PATH        := "res://gemini_silent/scripts/hakimi_cinema_stage_vfx.gd"
const PERSISTENT_AURAS_SCRIPT_PATH := "res://gemini_silent/scripts/hakimi_cinema_auras.gd"
const FULLSCREEN_ULT_SCRIPT_PATH   := "res://gemini_silent/scripts/hakimi_cinema_fullscreen_ult.gd"
const VALID_CARD_RIMS := ["cyan", "emerald", "gold", "prismatic"]

const RIM_PRESETS := {
	"ambient":   [Vector3(0.45, -0.78, 0.42),  Color(0.54, 0.72, 1.00), Color(0.68, 0.44, 1.00), 0.26, 0.0],
	"neutral":   [Vector3(0.45, -0.78, 0.42),  Color(0.54, 0.72, 1.00), Color(0.68, 0.44, 1.00), 0.00, 0.0],
	"cyan":      [Vector3(0.94, -0.12, 0.32),  Color(0.22, 0.94, 1.00), Color(0.66, 0.36, 1.00), 1.18, 0.0],
	"emerald":   [Vector3(-0.78, 0.56, 0.28),  Color(0.18, 1.00, 0.62), Color(0.78, 0.34, 1.00), 1.22, 0.0],
	"gold":      [Vector3(0.05, -0.94, 0.34),  Color(1.00, 0.88, 0.46), Color(0.82, 0.48, 1.00), 1.16, 0.0],
	"impact":    [Vector3(0.85, -0.25, 0.46),  Color(1.00, 0.92, 1.00), Color(0.76, 0.42, 1.00), 1.30, 0.68],
	"prismatic": [Vector3(0.92, -0.22, 0.32),  Color(0.22, 1.00, 1.00), Color(1.00, 0.49, 0.97), 1.06, 0.0],
}

const GHOST_PRESETS := {
	"cyan":    {"top": Color(0.486, 1.000, 1.000), "bot": Color(0.180, 0.659, 1.000), "boost": 1.16},
	"violet":  {"top": Color(0.761, 0.651, 1.000), "bot": Color(0.482, 0.380, 1.000), "boost": 1.16},
	"magenta": {"top": Color(1.000, 0.612, 0.980), "bot": Color(0.851, 0.275, 0.937), "boost": 1.18},
	"gold":    {"top": Color(1.000, 0.976, 0.820), "bot": Color(1.000, 0.855, 0.560), "boost": 1.14},
}

const FALLBACK_PHASE1_ROUTES := {
	"strike_silent": {"card_key": "strike_silent", "anim": "card_light_strike", "rim": "cyan", "luxury_tier": "tier_b", "mechanic_boundary_class": "attack_single", "enemy_hit_allowed": true, "target_mode": "single_enemy"},
	"defend_silent": {"card_key": "defend_silent", "anim": "card_defend", "rim": "gold", "luxury_tier": "tier_b", "mechanic_boundary_class": "skill_defense_cloak", "enemy_hit_allowed": false, "target_mode": "none"},
	"neutralize":    {"card_key": "neutralize", "anim": "card_neutralize", "rim": "cyan", "luxury_tier": "tier_b", "mechanic_boundary_class": "attack_single", "enemy_hit_allowed": true, "target_mode": "single_enemy"},
	"survivor":      {"card_key": "survivor", "anim": "card_survivor", "rim": "gold", "luxury_tier": "tier_b", "mechanic_boundary_class": "skill_defense_cloak", "enemy_hit_allowed": false, "target_mode": "none"},
	"shiv":          {"card_key": "shiv", "anim": "card_shiv", "rim": "cyan", "luxury_tier": "tier_b", "mechanic_boundary_class": "attack_single", "enemy_hit_allowed": true, "target_mode": "single_enemy"},
	"blade_dance":   {"card_key": "blade_dance", "anim": "card_blade_dance", "rim": "prismatic", "luxury_tier": "tier_b", "mechanic_boundary_class": "skill_conjure_shiv", "enemy_hit_allowed": false, "target_mode": "none"},
	"deadly_poison": {"card_key": "deadly_poison", "anim": "card_deadly_poison", "rim": "emerald", "luxury_tier": "tier_b", "mechanic_boundary_class": "poison_single", "enemy_hit_allowed": true, "target_mode": "single_enemy"},
	"acrobatics":    {"card_key": "acrobatics", "anim": "card_acrobatics", "rim": "gold", "luxury_tier": "tier_b", "mechanic_boundary_class": "skill_draw_cycle", "enemy_hit_allowed": false, "target_mode": "none"},
	"backflip":      {"card_key": "backflip", "anim": "card_backflip_star", "rim": "gold", "luxury_tier": "tier_b", "mechanic_boundary_class": "skill_defense_cloak", "enemy_hit_allowed": false, "target_mode": "none"},
	"afterimage":    {"card_key": "afterimage", "anim": "card_after_image", "rim": "prismatic", "luxury_tier": "tier_s", "mechanic_boundary_class": "skill_power_buff", "enemy_hit_allowed": false, "target_mode": "none"},
}
const FALLBACK_PHASE1_ALIASES := {
	"strike": "strike_silent",
	"defend": "defend_silent",
	"after_image": "afterimage",
}

const GHOST_POOL_SIZE := 4

var _visuals: Node = null
var _spine_sprite: Node = null
var _previous_rim: Material
var _rim_mat: ShaderMaterial = null
var _quality_tier: int = 2
var _ward_wait:=0.

# Dynamic lighting & prismatic overdrive state
var _cur_dir: Vector3 = Vector3(0.45, -0.78, 0.42)
var _cur_rim: Color = Color(0.54, 0.72, 1.00)
var _cur_bounce: Color = Color(0.68, 0.44, 1.00)
var _cur_intensity: float = 0.26
var _cur_flash: float = 0.0
var _prismatic_timer: float = 0.0
var _prismatic_dur: float = 0.56
var _prismatic_phase: float = 0.0

var _target_dir: Vector3 = Vector3(0.45, -0.78, 0.42)
var _target_rim: Color = Color(0.54, 0.72, 1.00)
var _target_bounce: Color = Color(0.68, 0.44, 1.00)
var _target_intensity: float = 0.26

var _rim_override_mode: String = "auto"
var _burst_hold_timer: float = 0.0
var _card_action_lock_timer: float = 0.0
var _last_anim_name: String = "idle_loop"

# Data-driven 92-card route cache + active-card rim override latch
# Scene-independent cache. No actor, viewport, track entry or per-rig mutable material belongs here.
static var _shared_resources: Dictionary = {}
static var _shared_textures: Dictionary = {}
static var _shared_gradients: Dictionary = {}
static var _shared_add: CanvasItemMaterial
static var _card_routes_loaded: bool = false
static var _card_routes: Dictionary = {}
static var _card_routes_compact: Dictionary = {}
static var _canonical_route_count: int = 0
var _active_card_rim_override: String = ""
var _active_card_rim_anim: String = ""
var _active_card_rim_started: bool = false
var _active_rim_preset: String = "ambient"

# Live2D Eye-Tracking state (strictly yields during System 2 full-face emotions!)
var _eye_tracking_enabled: bool = false
var _look_target_norm: Vector2 = Vector2.ZERO
var _look_current_norm: Vector2 = Vector2.ZERO
var _auto_track_viewport_mouse: bool = false

# 8-Layer Zero-Negative-Z Scene Graph + Space 3 CanvasLayer 60
var _aura_zone_c_layer: Node2D = null
var _stage_vfx_back: Node2D = null
var _aura_zone_a_layer: Node2D = null
var _ghost_layer: Node2D = null
var _vfx_layer: Node2D = null
var _worn_layer: Node2D = null
var _aura_zone_b_layer: Node2D = null
var _stage_vfx_front: Node2D = null
var _particles_root: Node2D = null
var _fullscreen_ult_layer: CanvasLayer = null
var _stage_vfx: Node = null
var _persistent_auras: Node = null
var _fullscreen_ult: Node = null

# 3 User-Facing B-3 Config Toggles (default all true)
var _fullscreen_finisher_enabled: bool = true
var _persistent_auras_enabled: bool = true
var _extended_combat_vfx_enabled: bool = true

var _applied_impact_offset := Vector2.ZERO
var _impact_first_sample := false
var _impact_tint := Color.WHITE
var _impact_shake_dur: float = 0.0
var _impact_shake_amp: float = 0.0
var _impact_shake_dir: Vector2 = Vector2.LEFT
var _impact_canvas: Node2D = null
var _ward: Sprite2D
var _ward_halo: Sprite2D
var _ward_prism: Sprite2D
var _impact_glint: Texture2D
var _impact_shard: Texture2D
var _impact_fx_kind: String = ""
var _impact_fx_t: float = 0.0
var _impact_fx_dur: float = 0.0
var _impact_fx_heavy: bool = false
var _last_impact_kind: String = ""
var _applied_shake_offset: Vector2 = Vector2.ZERO
var _stage_vfx_latched_anim: String = ""
var _cue_card_key := ""
var _manual_step_mode: bool = false
var _enemy_hit_callback: Callable = Callable()
var _ghost_pool: Array[Dictionary] = []
var _ghost_cursor: int = 0
var _particle_emitters: Dictionary = {}
var _ambient_emitter: CPUParticles2D = null
var _add_canvas_mat: CanvasItemMaterial = null


class DirectorImpactCanvas extends Node2D:
	var owner_director: Node = null
	func _draw() -> void:
		if is_instance_valid(owner_director):
			owner_director.call("_draw_impact_fx", self)


func setup_director(visuals_node: Node, quality_tier: int = 2) -> void:
	if not is_instance_valid(visuals_node):
		return
	_visuals = visuals_node
	_quality_tier = clampi(quality_tier, 0, 2)

	if visuals_node.get_class() == "SpineSprite":
		_spine_sprite = visuals_node
	else:
		_spine_sprite = visuals_node.get_node_or_null("Visuals")
		if _spine_sprite == null:
			for ch in visuals_node.get_children():
				if is_instance_valid(ch) and ch.get_class() == "SpineSprite":
					_spine_sprite = ch
					break

	_ensure_card_routes_loaded()
	_attach_rim_material()
	_setup_vfx_layer()
	_connect_spine_signals()
	_reset_ambient_target()
	_apply_quality_to_vfx()
	_apply_rim_uniforms()


# A draw-only coupon for native idle loading ticks: same painted geometry and canvas
# variants as first combat use, but no actor, combat scene, card or effect callback.
class FirstPaint extends Node2D:
	const RainPaint := preload("res://gemini_silent/scripts/hakimi_sky_scenes.gd")
	const Storm := preload("res://gemini_silent/scripts/hakimi_storm_scenes.gd")
	var pass_id: int
	func _draw() -> void:
		var points: Array[Vector2] = [Vector2(410,-180), Vector2(630,-230)]
		var no_times: Array[float] = []
		match pass_id:
			1: RainPaint.paint(self,"dagger_spray",.18,.56,2,points,0)
			2: Storm.paint(self,"leading_strike",.13,2,points,0,no_times)


static func prime_first_draw(view: SubViewport, pass_id: int) -> void:
	if not is_instance_valid(view) or not view.is_inside_tree() or pass_id < 0 or pass_id > 2:
		return
	if pass_id == 0:
		# Actual poison-impact brush at one sample, with no enemy or combat model.
		var mote := preload("res://gemini_silent/scripts/hakimi_poison_impact.gd").new()
		mote.position = Vector2(32,32)
		mote.scale = Vector2(.16,.16)
		view.add_child(mote)
		mote.setup_poison_impact("deadly_poison",Vector2(150,180),2)
		mote.set_process(false)
		mote._age = .19
		RenderingServer.frame_post_draw.connect(mote.queue_free, CONNECT_ONE_SHOT)
		return
	var coupon := FirstPaint.new()
	coupon.pass_id = pass_id
	coupon.scale = Vector2(.065,.065)
	coupon.position = Vector2(8,44)
	view.add_child(coupon)
	RenderingServer.frame_post_draw.connect(coupon.queue_free, CONNECT_ONE_SHOT)


static func dispose_shared_resources() -> void:
	_card_routes_loaded = false
	_canonical_route_count = 0
	_card_routes.clear()
	_card_routes_compact.clear()
	_shared_resources.clear()
	_shared_textures.clear()
	_shared_gradients.clear()
	_shared_add = null


static func _template(path: String) -> Resource:
	if not _shared_resources.has(path):
		if not ResourceLoader.exists(path):
			return null
		var res := ResourceLoader.load(path)
		if res != null:
			_shared_resources[path] = res
	return _shared_resources.get(path)


func _attach_rim_material() -> void:
	if not is_instance_valid(_spine_sprite):
		return
	if _rim_mat == null and ResourceLoader.exists(RIM_MATERIAL_PATH):
		var loaded = _template(RIM_MATERIAL_PATH)
		if loaded is ShaderMaterial:
			_rim_mat = loaded.duplicate() as ShaderMaterial
	if is_instance_valid(_rim_mat):
		_rim_mat.set_shader_parameter("quality_tier", _quality_tier)
		if _spine_sprite.has_method("get_normal_material"):
			_previous_rim = _spine_sprite.call("get_normal_material")
		if _spine_sprite.has_method("set_normal_material"):
			_spine_sprite.call("set_normal_material", _rim_mat)
		else:
			_spine_sprite.set("normal_material", _rim_mat)


func _setup_vfx_layer() -> void:
	if not is_instance_valid(_spine_sprite):
		return
	var host: Node = _spine_sprite.get_parent()
	if not is_instance_valid(host):
		host = _visuals
	if not is_instance_valid(host):
		return
	if is_instance_valid(_vfx_layer):
		return

	_aura_zone_c_layer = Node2D.new()
	_aura_zone_c_layer.name = "HakimiAuraZoneCLayer"
	_aura_zone_c_layer.z_index = 0
	host.add_child(_aura_zone_c_layer)
	if _spine_sprite.get_parent() == host:
		host.move_child(_aura_zone_c_layer, _spine_sprite.get_index())

	_stage_vfx_back = Node2D.new()
	_stage_vfx_back.name = "HakimiStageVfxBack"
	_stage_vfx_back.z_index = 0
	host.add_child(_stage_vfx_back)
	if _spine_sprite.get_parent() == host:
		host.move_child(_stage_vfx_back, _spine_sprite.get_index())

	_aura_zone_a_layer = Node2D.new()
	_aura_zone_a_layer.name = "HakimiAuraZoneALayer"
	_aura_zone_a_layer.z_index = 0
	host.add_child(_aura_zone_a_layer)
	if _spine_sprite.get_parent() == host:
		host.move_child(_aura_zone_a_layer, _spine_sprite.get_index())

	_ghost_layer = Node2D.new()
	_ghost_layer.name = "HakimiGhostLayer"
	_ghost_layer.z_index = 0
	host.add_child(_ghost_layer)
	if _spine_sprite.get_parent() == host:
		host.move_child(_ghost_layer, _spine_sprite.get_index())

	_vfx_layer = Node2D.new()
	_vfx_layer.name = "HakimiVfxLayer"
	_vfx_layer.z_index = 0
	host.add_child(_vfx_layer)

	# Draw worn trim after the sprite by sibling order, at actor depth.
	# The combat HUD and modal dimmer must cover the complete costume.
	_worn_layer = Node2D.new()
	_worn_layer.name = "HakimiWornLayer"
	_worn_layer.z_index = 0
	_vfx_layer.add_child(_worn_layer)

	_aura_zone_b_layer = Node2D.new()
	_aura_zone_b_layer.name = "HakimiAuraZoneBLayer"
	_aura_zone_b_layer.z_index = 3
	_vfx_layer.add_child(_aura_zone_b_layer)

	_stage_vfx_front = Node2D.new()
	_stage_vfx_front.name = "CombatTargetVfxLayer"
	_stage_vfx_front.z_index = 5
	_vfx_layer.add_child(_stage_vfx_front)

	_fullscreen_ult_layer = CanvasLayer.new()
	_fullscreen_ult_layer.name = "FullScreenUltimateLayer"
	_fullscreen_ult_layer.layer = 60
	_fullscreen_ult_layer.follow_viewport_enabled = false
	host.add_child(_fullscreen_ult_layer)

	_particles_root = Node2D.new()
	_particles_root.name = "ParticlesRoot"
	_particles_root.z_index = 6
	_vfx_layer.add_child(_particles_root)

	if _shared_add == null:
		_shared_add = CanvasItemMaterial.new()
		_shared_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_add_canvas_mat = _shared_add

	_impact_canvas = DirectorImpactCanvas.new()
	_impact_canvas.name = "DirectorImpactFxCanvas"
	_impact_canvas.owner_director = self
	_impact_canvas.z_index = 0
	_impact_canvas.material = _add_canvas_mat
	_impact_canvas.visible = false
	_stage_vfx_front.add_child(_impact_canvas)
	_setup_impact_art()

	if _shared_textures.is_empty():
		_shared_textures["tex_star"] = _make_star4_texture(32)
		_shared_textures["tex_needle"] = _make_needle_texture(24, 8)
		_shared_textures["tex_bubble"] = _make_bubble_texture(28)
		_shared_textures["tex_mote"] = _make_star4_texture(24)
		_shared_textures["tex_shard"] = _make_shard_texture(28, 16)
	var tex_star: Texture2D = _shared_textures["tex_star"]
	var tex_needle: Texture2D = _shared_textures["tex_needle"]
	var tex_bubble: Texture2D = _shared_textures["tex_bubble"]
	var tex_mote: Texture2D = _shared_textures["tex_mote"]
	var tex_shard: Texture2D = _shared_textures["tex_shard"]

	_register_burst_emitter("burst_starlight_prismatic", tex_star, 26, 0.56, 0.35, CPUParticles2D.EMISSION_SHAPE_SPHERE, 115.0, Vector2.ZERO, Vector2(0.0, -1.0), 180.0, 130.0, 380.0, Vector2(0.0, 110.0), 0.30, 0.78, 0.0, 0.0, 0.0, [Color(0.973, 0.988, 1.0, 0.85), Color(0.220, 1.0, 1.0, 0.76), Color(1.0, 0.486, 0.973, 0.68), Color(1.0, 0.878, 0.459, 0.45), Color(1.0, 0.486, 0.973, 0.0)])
	_register_burst_emitter("burst_shield_sparks", tex_needle, 32, 0.38, 0.32, CPUParticles2D.EMISSION_SHAPE_SPHERE, 22.0, Vector2.ZERO, Vector2(0.65, -0.75), 78.0, 220.0, 560.0, Vector2(0.0, 480.0), 0.55, 1.25, 0.0, 0.0, 0.0, [Color(1.0, 0.968, 0.839, 1.0), Color(1.0, 0.878, 0.459, 0.95), Color(1.0, 0.482, 0.161, 0.82), Color(0.902, 0.180, 0.302, 0.45), Color(0.902, 0.180, 0.302, 0.0)])
	_register_burst_emitter("stream_poison_droplets", tex_bubble, 18, 0.68, 0.35, CPUParticles2D.EMISSION_SHAPE_RECTANGLE, 0.0, Vector2(85.0, 95.0), Vector2(0.25, -0.95), 62.0, 55.0, 175.0, Vector2(0.0, -75.0), 0.22, 0.52, 0.0, 0.0, 0.0, [Color(0.680, 1.0, 0.860, 0.64), Color(0.180, 1.0, 0.620, 0.58), Color(0.549, 0.580, 0.878, 0.40), Color(1.0, 0.486, 0.973, 0.0)])
	_register_burst_emitter("burst_card_stardust", tex_mote, 42, 0.74, 0.36, CPUParticles2D.EMISSION_SHAPE_SPHERE, 110.0, Vector2.ZERO, Vector2(0.0, -1.0), 180.0, 80.0, 260.0, Vector2(0.0, -45.0), 0.36, 0.98, 90.0, 160.0, 0.0, [Color(1.0, 0.961, 0.761, 1.0), Color(1.0, 0.878, 0.459, 0.95), Color(1.0, 0.486, 0.973, 0.78), Color(0.549, 0.580, 0.878, 0.0)])
	_register_burst_emitter("burst_shatter_shards", tex_shard, 30, 0.48, 0.34, CPUParticles2D.EMISSION_SHAPE_SPHERE, 26.0, Vector2.ZERO, Vector2(0.85, -0.15), 95.0, 200.0, 520.0, Vector2(0.0, 320.0), 0.48, 1.25, 0.0, 0.0, 440.0, [Color(0.973, 0.988, 1.0, 1.0), Color(0.220, 1.0, 1.0, 0.95), Color(0.902, 0.180, 0.302, 0.80), Color(0.478, 0.125, 0.431, 0.0)])

	_ambient_emitter = CPUParticles2D.new()
	_ambient_emitter.name = "ambient_idle_stardust"
	_ambient_emitter.material = _add_canvas_mat
	_ambient_emitter.texture = tex_mote
	_ambient_emitter.one_shot = false
	_ambient_emitter.explosiveness = 0.0
	_ambient_emitter.amount = 10
	_ambient_emitter.lifetime = 2.4
	_ambient_emitter.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_ambient_emitter.emission_rect_extents = Vector2(185.0, 250.0)
	_ambient_emitter.position = Vector2(20.0, -420.0)
	_ambient_emitter.direction = Vector2(0.0, -1.0)
	_ambient_emitter.spread = 35.0
	_ambient_emitter.initial_velocity_min = 12.0
	_ambient_emitter.initial_velocity_max = 36.0
	_ambient_emitter.gravity = Vector2(0.0, -10.0)
	_ambient_emitter.scale_amount_min = 0.22
	_ambient_emitter.scale_amount_max = 0.46
	if not _shared_gradients.has("ambient"):
		var amb_grad := Gradient.new()
		amb_grad.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
		amb_grad.colors = PackedColorArray([Color(0.55, 0.75, 1.0, 0.0), Color(0.55, 0.88, 1.0, 0.38), Color(1.0, 0.65, 0.96, 0.30), Color(1.0, 0.88, 0.50, 0.0)])
		_shared_gradients["ambient"] = amb_grad
	_ambient_emitter.color_ramp = _shared_gradients["ambient"]
	_ambient_emitter.emitting = (_quality_tier >= 2)
	_worn_layer.add_child(_ambient_emitter)

	if ResourceLoader.exists(PERSISTENT_AURAS_SCRIPT_PATH):
		var pa_script = _template(PERSISTENT_AURAS_SCRIPT_PATH)
		if pa_script != null:
			_persistent_auras = Node.new()
			_persistent_auras.name = "HakimiCinemaAuras"
			_persistent_auras.set_script(pa_script)
			add_child(_persistent_auras)
			_persistent_auras.call("setup_auras", _aura_zone_a_layer, _worn_layer, _aura_zone_c_layer, _ghost_layer, _spine_sprite, _quality_tier)
			_persistent_auras.call("set_auras_enabled", _persistent_auras_enabled)

	if ResourceLoader.exists(STAGE_VFX_SCRIPT_PATH):
		var sv_script = _template(STAGE_VFX_SCRIPT_PATH)
		if sv_script != null:
			_stage_vfx = Node.new()
			_stage_vfx.name = "HakimiCinemaStageVfx"
			_stage_vfx.set_script(sv_script)
			add_child(_stage_vfx)
			_stage_vfx.call("setup_stage_vfx", _stage_vfx_back, _aura_zone_b_layer, _stage_vfx_front, _spine_sprite, _persistent_auras, _quality_tier)
			_stage_vfx.call("set_extended_vfx_enabled", _extended_combat_vfx_enabled)

	if ResourceLoader.exists(FULLSCREEN_ULT_SCRIPT_PATH):
		var fu_script = _template(FULLSCREEN_ULT_SCRIPT_PATH)
		if fu_script != null:
			_fullscreen_ult = Node.new()
			_fullscreen_ult.name = "HakimiCinemaFullscreenUlt"
			_fullscreen_ult.set_script(fu_script)
			add_child(_fullscreen_ult)
			_fullscreen_ult.call("setup_ultimate", _fullscreen_ult_layer, _spine_sprite, _quality_tier)

	_sync_vfx_layer_transform()


func _register_burst_emitter(id: String, tex: Texture2D, base_amount: int, lifetime_sec: float, randomness: float, shape: CPUParticles2D.EmissionShape, sphere_r: float, rect_ext: Vector2, dir: Vector2, spread_deg: float, vel_min: float, vel_max: float, grav: Vector2, scale_min: float, scale_max: float, tan_min: float, tan_max: float, ang_vel: float, colors: Array[Color]) -> void:
	var p := CPUParticles2D.new()
	p.name = id
	p.material = _add_canvas_mat
	p.texture = tex
	p.one_shot = true
	p.explosiveness = 0.86
	p.emitting = false
	p.amount = base_amount
	p.lifetime = lifetime_sec
	p.lifetime_randomness = randomness
	p.emission_shape = shape
	if shape == CPUParticles2D.EMISSION_SHAPE_SPHERE:
		p.emission_sphere_radius = sphere_r
	elif shape == CPUParticles2D.EMISSION_SHAPE_RECTANGLE:
		p.emission_rect_extents = rect_ext
	p.direction = dir
	p.spread = spread_deg
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.gravity = grav
	p.scale_amount_min = scale_min
	p.scale_amount_max = scale_max
	if tan_max > 0.0:
		p.tangential_accel_min = tan_min
		p.tangential_accel_max = tan_max
	if ang_vel > 0.0:
		p.angular_velocity_min = -ang_vel
		p.angular_velocity_max = ang_vel
	elif id == "burst_shield_sparks":
		p.particle_flag_align_y = false
	if not _shared_gradients.has(id):
		var grad := Gradient.new()
		var n := colors.size()
		var offs := PackedFloat32Array()
		var cols := PackedColorArray()
		for i in range(n):
			offs.append(float(i) / float(max(1, n - 1)))
			cols.append(colors[i])
		grad.offsets = offs
		grad.colors = cols
		_shared_gradients[id] = grad
	p.color_ramp = _shared_gradients[id]
	_particles_root.add_child(p)
	_particle_emitters[id] = {"node": p, "base_amount": base_amount}


func _make_star4_texture(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var nx := absf((float(x) - half) / maxf(1.0, half))
			var ny := absf((float(y) - half) / maxf(1.0, half))
			var d := pow(pow(nx, 0.42) + pow(ny, 0.42), 1.0 / 0.42)
			var r := sqrt(nx * nx + ny * ny)
			var a := clampf(clampf((0.92 - d) / 0.72, 0.0, 1.0) + exp(-r * r * 5.2) * 0.55, 0.0, 1.0)
			img.set_pixel(x, y, Color(0, 0, 0, 0) if (r >= 0.96 or a < 0.02) else Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _make_needle_texture(w: int, h: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var hx := float(w - 1) * 0.5
	var hy := float(h - 1) * 0.5
	for y in range(h):
		for x in range(w):
			var nx := absf((float(x) - hx) / maxf(1.0, hx))
			var ny := absf((float(y) - hy) / maxf(1.0, hy))
			var a := clampf(1.0 - (nx * nx + ny * ny * 1.15), 0.0, 1.0)
			a = a * a
			img.set_pixel(x, y, Color(0, 0, 0, 0) if a < 0.02 else Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _make_bubble_texture(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := (float(x) - half) / maxf(1.0, half)
			var dy := (float(y) - half) / maxf(1.0, half)
			var r := sqrt(dx * dx + dy * dy)
			if r >= 0.95:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var a := clampf(exp(-pow((r - 0.68) / 0.16, 2.0)) * 0.95 + clampf(1.0 - r, 0.0, 1.0) * 0.25 + exp(-pow(sqrt(pow(dx + 0.28, 2.0) + pow(dy + 0.28, 2.0)) / 0.20, 2.0)) * 0.85, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _make_shard_texture(w: int, h: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var hx := float(w - 1) * 0.5
	var hy := float(h - 1) * 0.5
	for y in range(h):
		for x in range(w):
			var nx := absf((float(x) - hx) / maxf(1.0, hx))
			var ny := absf((float(y) - hy) / maxf(1.0, hy))
			var a := clampf((0.92 - (nx + ny)) / 0.22, 0.0, 1.0)
			img.set_pixel(x, y, Color(0, 0, 0, 0) if a < 0.02 else Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


# Keep impact recoil off the floor and out of the independent fullscreen shake.
func _sync_vfx_layer_transform(impact_offset: Vector2 = Vector2.ZERO) -> void:
	if not is_instance_valid(_spine_sprite) or not (_spine_sprite is Node2D):
		return
	var s2d := _spine_sprite as Node2D
	# The host owns the Node2D transform. Offset only the rendering of this sprite
	# so relative movement and absolute teleports both remain authoritative.
	if impact_offset != Vector2.ZERO or _applied_impact_offset != Vector2.ZERO:
		var canvas_transform := s2d.transform
		canvas_transform.origin += impact_offset
		RenderingServer.canvas_item_set_transform(s2d.get_canvas_item(), canvas_transform)
		_applied_impact_offset = impact_offset
	if is_instance_valid(_aura_zone_a_layer):
		_aura_zone_a_layer.position = s2d.position
		_aura_zone_a_layer.rotation = 0.0
		_aura_zone_a_layer.scale = s2d.scale
	for layer in [_aura_zone_c_layer, _stage_vfx_back, _worn_layer, _aura_zone_b_layer, _stage_vfx_front, _particles_root]:
		if is_instance_valid(layer):
			(layer as Node2D).position = s2d.position + impact_offset
			(layer as Node2D).rotation = s2d.rotation
			(layer as Node2D).scale = s2d.scale
	for g in _ghost_pool:
		var gs = g["sprite"]
		if is_instance_valid(gs) and (gs is Node2D) and bool(g["active"]):
			(gs as Node2D).scale = s2d.scale


func _connect_spine_signals() -> void:
	if not is_instance_valid(_spine_sprite):
		return
	if _spine_sprite.has_signal("animation_started"):
		var cb_start := Callable(self, "_on_animation_started")
		if not _spine_sprite.is_connected("animation_started", cb_start):
			_spine_sprite.connect("animation_started", cb_start)
	if _spine_sprite.has_signal("animation_event"):
		var cb_ev := Callable(self, "_on_animation_event")
		if not _spine_sprite.is_connected("animation_event", cb_ev):
			_spine_sprite.connect("animation_event", cb_ev)
	if _spine_sprite.has_signal("before_world_transforms_change"):
		var cb_eye := Callable(self, "_on_before_world_transforms_change")
		if not _spine_sprite.is_connected("before_world_transforms_change", cb_eye):
			_spine_sprite.connect("before_world_transforms_change", cb_eye)


func _apply_quality_to_vfx() -> void:
	if _quality_tier <= 0:
		_clear_all_ghosts()
		for k in _particle_emitters.keys():
			var p: CPUParticles2D = _particle_emitters[k]["node"]
			if is_instance_valid(p):
				p.emitting = false
		if is_instance_valid(_ambient_emitter):
			_ambient_emitter.emitting = false
		_prismatic_timer = 0.0
	else:
		var mult := 0.5 if _quality_tier == 1 else 1.0
		for k in _particle_emitters.keys():
			var p: CPUParticles2D = _particle_emitters[k]["node"]
			var base_amt: int = int(_particle_emitters[k]["base_amount"])
			if is_instance_valid(p):
				p.amount = maxi(4, int(round(float(base_amt) * mult)))
		if is_instance_valid(_ambient_emitter):
			_ambient_emitter.emitting = (_quality_tier >= 2 and (_last_anim_name == "idle_loop" or _last_anim_name == "relaxed_loop"))
	if is_instance_valid(_stage_vfx) and _stage_vfx.has_method("set_quality_tier"):
		_stage_vfx.call("set_quality_tier", _quality_tier)
	if is_instance_valid(_persistent_auras) and _persistent_auras.has_method("set_quality_tier"):
		_persistent_auras.call("set_quality_tier", _quality_tier)
	if is_instance_valid(_fullscreen_ult) and _fullscreen_ult.has_method("set_quality_tier"):
		_fullscreen_ult.call("set_quality_tier", _quality_tier)


func _clear_all_ghosts() -> void:
	_ward_wait=0.
	for g in _ghost_pool:
		g["active"] = false
		var gs = g["sprite"]
		if is_instance_valid(gs):
			if gs is Node2D:
				(gs as Node2D).visible = false
			var gst = gs.call("get_animation_state") if gs.has_method("get_animation_state") else null
			if gst != null:
				if gst.has_method("clear_track"):
					gst.call("clear_track", 0)
				elif gst.has_method("clear_tracks"):
					gst.call("clear_tracks")


func set_quality_tier(tier: int) -> void:
	_quality_tier = clampi(tier, 0, 2)
	if is_instance_valid(_rim_mat):
		_rim_mat.set_shader_parameter("quality_tier", _quality_tier)
	_reset_ambient_target()
	_apply_quality_to_vfx()
	_apply_rim_uniforms()


func get_quality_tier() -> int:
	return _quality_tier


func set_cinema_options(fullscreen_finisher: bool, persistent_auras: bool, extended_combat_vfx: bool) -> void:
	_fullscreen_finisher_enabled = fullscreen_finisher
	_persistent_auras_enabled = persistent_auras
	_extended_combat_vfx_enabled = extended_combat_vfx
	if not extended_combat_vfx:
		_cancel_reaction()
	if not extended_combat_vfx and _impact_fx_kind != "":
		_end_damage_impact()
		_sync_vfx_layer_transform()
		_apply_rim_uniforms()
	if not fullscreen_finisher:
		_cancel_fullscreen_ultimate()
	if is_instance_valid(_persistent_auras) and _persistent_auras.has_method("set_auras_enabled"):
		_persistent_auras.call("set_auras_enabled", persistent_auras)
	if is_instance_valid(_stage_vfx) and _stage_vfx.has_method("set_extended_vfx_enabled"):
		_stage_vfx.call("set_extended_vfx_enabled", extended_combat_vfx)


func set_fullscreen_finisher_enabled(enabled: bool) -> void:
	_fullscreen_finisher_enabled = enabled
	if not enabled:
		_cancel_fullscreen_ultimate()


func sync_active_powers(active_powers: Dictionary) -> void:
	if is_instance_valid(_persistent_auras) and _persistent_auras.has_method("sync_auras"):
		_persistent_auras.call("sync_auras", active_powers)


func clear_active_powers() -> void:
	_ward_wait=0.
	if is_instance_valid(_persistent_auras) and _persistent_auras.has_method("clear_active_powers"):
		_persistent_auras.call("clear_active_powers")


func notify_turn_end() -> void:
	if is_instance_valid(_persistent_auras) and _persistent_auras.has_method("notify_turn_end"):
		_persistent_auras.call("notify_turn_end")


func sync_persistent_auras(active_auras_dict: Dictionary) -> void:
	sync_active_powers(active_auras_dict)


func set_preview_auras(active_auras_dict: Dictionary) -> void:
	sync_active_powers(active_auras_dict)


func set_enemy_hit_callback(cb: Callable) -> void:
	_enemy_hit_callback = cb
	if is_instance_valid(_stage_vfx) and _stage_vfx.has_method("set_enemy_hit_callback"):
		_stage_vfx.call("set_enemy_hit_callback", cb)
	if is_instance_valid(_fullscreen_ult) and _fullscreen_ult.has_method("set_enemy_hit_callback"):
		_fullscreen_ult.call("set_enemy_hit_callback", cb)


func set_manual_step_mode(enabled: bool) -> void:
	_manual_step_mode = enabled


func set_rim_override(mode: String) -> void:
	var m := mode.to_lower()
	if m in ["auto", "neutral", "cyan", "emerald", "gold", "prismatic"]:
		_rim_override_mode = m
		if m == "prismatic":
			_prismatic_timer = 999.0
			_prismatic_dur = 0.56
			_active_rim_preset = "prismatic"
			var p: Array = RIM_PRESETS["prismatic"]
			_cur_dir = p[0]; _cur_rim = p[1]; _cur_bounce = p[2]; _cur_intensity = float(p[3]); _cur_flash = 0.0
		elif m != "auto":
			_prismatic_timer = 0.0
			_active_rim_preset = m
			var p: Array = RIM_PRESETS[m]
			_cur_dir = p[0]; _cur_rim = p[1]; _cur_bounce = p[2]; _cur_intensity = float(p[3]); _cur_flash = 0.0
			_target_dir = p[0]; _target_rim = p[1]; _target_bounce = p[2]; _target_intensity = float(p[3])
		else:
			_prismatic_timer = 0.0
			_reset_ambient_target()
		_apply_rim_uniforms()


func trigger_rim_preset(preset_name: String, hold_sec: float = 0.34) -> void:
	if _rim_override_mode != "auto":
		return
	var key := preset_name.to_lower()
	if key == "prismatic":
		trigger_prismatic_overdrive(maxf(0.56, hold_sec))
		return
	if not RIM_PRESETS.has(key):
		return
	_prismatic_timer = 0.0
	_active_rim_preset = key
	var p: Array = RIM_PRESETS[key]
	_cur_dir = p[0]; _cur_rim = p[1]; _cur_bounce = p[2]; _cur_intensity = float(p[3])
	# The hurt animation may send its generic flash before or after the damage hook.
	if _impact_fx_kind == "":
		_cur_flash = maxf(_cur_flash, float(p[4]))
	_target_dir = p[0]; _target_rim = p[1]; _target_bounce = p[2]; _target_intensity = float(p[3])
	_burst_hold_timer = maxf(_burst_hold_timer, hold_sec)
	_apply_rim_uniforms()


func trigger_prismatic_overdrive(duration_sec: float = 0.56) -> void:
	if _rim_override_mode != "auto" or _quality_tier <= 0:
		return
	_prismatic_dur = maxf(0.15, duration_sec)
	_prismatic_timer = _prismatic_dur
	_active_rim_preset = "prismatic"
	var p: Array = RIM_PRESETS["prismatic"]
	_cur_dir = p[0]; _cur_rim = p[1]; _cur_bounce = p[2]
	_cur_intensity = 1.06 if _quality_tier >= 2 else 0.86
	_target_dir = p[0]; _target_rim = p[1]; _target_bounce = p[2]; _target_intensity = _cur_intensity
	_burst_hold_timer = maxf(_burst_hold_timer, _prismatic_dur)
	_apply_rim_uniforms()


func _allocate_ghost_slot() -> bool:
	if _ghost_pool.size() >= GHOST_POOL_SIZE or not is_instance_valid(_ghost_layer):
		return false
	var skel_data = _spine_sprite.get("skeleton_data_res")
	if not is_instance_valid(skel_data):
		return false
	var base_ghost_mat := _template(GHOST_MATERIAL_PATH) as ShaderMaterial
	var gs = ClassDB.instantiate("SpineSprite")
	if gs == null:
		return false
	gs.name = "GhostClone_%d" % (_ghost_pool.size() + 1)
	gs.set("skeleton_data_res", skel_data)
	if gs.has_method("set_update_mode"):
		gs.call("set_update_mode", 2)
	if gs.has_method("set_time_scale"):
		gs.call("set_time_scale", 0.0)
	if gs is Node2D:
		(gs as Node2D).z_index = 0
		(gs as Node2D).visible = false
	var gmat: ShaderMaterial = null
	if base_ghost_mat != null:
		gmat = base_ghost_mat.duplicate() as ShaderMaterial
		if gs.has_method("set_normal_material"):
			gs.call("set_normal_material", gmat)
		if gs.has_method("set_additive_material"):
			gs.call("set_additive_material", gmat)
	_ghost_layer.add_child(gs)
	_ghost_pool.append({
		"sprite": gs, "mat": gmat, "active": false, "age": 0.0,
		"fade_sec": 0.45, "start_alpha": 0.76, "start_x": 0.0, "drift_x": -24.0,
	})
	return true


func spawn_ghost_snapshot(payload: String = "cyan|0.78|0.52") -> bool:
	if _quality_tier <= 0:
		return false
	if not is_instance_valid(_spine_sprite) or not (_spine_sprite is Node2D):
		return false
	var max_ghosts := 2 if _quality_tier == 1 else GHOST_POOL_SIZE

	var sep := "|" if payload.contains("|") else ":"
	var parts := payload.strip_edges().split(sep, false)
	var preset_key := parts[0].to_lower() if parts.size() >= 1 else "cyan"
	if not GHOST_PRESETS.has(preset_key):
		preset_key = "cyan"
	var start_alpha := float(parts[1]) if parts.size() >= 2 else 0.78
	var fade_sec := float(parts[2]) if parts.size() >= 3 else 0.52
	# One echo of the conjuring gesture. Let the fan, rather than an opaque
	# second silhouette, carry the peak. This is limited to this card.
	if _cue_card_key == "fan_of_knives":
		start_alpha *= 0.18
		fade_sec *= 0.68
	if _persistent_auras_enabled and _cue_card_key in ["blur", "tracking", "well_laid_plans", "burst"]:
		start_alpha *= 0.34 if _cue_card_key == "blur" else 0.54
		fade_sec *= 0.74
	var drift_x := float(parts[3]) if parts.size() >= 4 else -24.0

	var anim_name := _last_anim_name
	var track_time := 0.0
	if _spine_sprite.has_method("get_animation_state"):
		var st = _spine_sprite.call("get_animation_state")
		if st != null and st.has_method("get_current"):
			var entry = st.call("get_current", 0)
			if entry != null:
				if entry.has_method("get_animation"):
					var an = entry.call("get_animation")
					if an != null and an.has_method("get_name"):
						anim_name = str(an.call("get_name"))
				if entry.has_method("get_track_time"):
					track_time = float(entry.call("get_track_time"))
	if anim_name == "":
		return false

	# Prefer an already-idle snapshot. Allocate another full Spine rig only for overlap.
	var slot_idx := _ghost_cursor % max_ghosts
	for i in range(mini(max_ghosts, _ghost_pool.size())):
		var candidate := (_ghost_cursor + i) % mini(max_ghosts, _ghost_pool.size())
		if not bool(_ghost_pool[candidate]["active"]):
			slot_idx = candidate
			break
	if slot_idx >= _ghost_pool.size():
		if not _allocate_ghost_slot():
			return false
	elif bool(_ghost_pool[slot_idx]["active"]) and _ghost_pool.size() < max_ghosts:
		slot_idx = _ghost_pool.size()
		if not _allocate_ghost_slot():
			return false
	_ghost_cursor = slot_idx + 1
	var g: Dictionary = _ghost_pool[slot_idx]
	var gs = g["sprite"]
	if not is_instance_valid(gs):
		return false

	var s2d := _spine_sprite as Node2D
	var gs2d := gs as Node2D
	gs2d.position = s2d.position
	gs2d.rotation = s2d.rotation
	gs2d.scale = s2d.scale
	if is_instance_valid(_ghost_layer) and gs.get_parent() == _ghost_layer:
		_ghost_layer.move_child(gs, _ghost_layer.get_child_count() - 1)
	gs2d.visible = true

	var gskel = gs.call("get_skeleton") if gs.has_method("get_skeleton") else null
	if gskel != null and gskel.has_method("set_to_setup_pose"):
		gskel.call("set_to_setup_pose")
	var gst = gs.call("get_animation_state") if gs.has_method("get_animation_state") else null
	if gst != null:
		# CRITICAL: clear_track(0) BEFORE set_animation prevents spine-cpp from chaining
		# mixingFrom TrackEntries on a time_scale=0 snapshot SpineSprite!
		if gst.has_method("clear_track"):
			gst.call("clear_track", 0)
		elif gst.has_method("clear_tracks"):
			gst.call("clear_tracks")
		var ge = gst.call("set_animation", anim_name, false, 0)
		if ge != null:
			if ge.has_method("set_mix_duration"):
				ge.call("set_mix_duration", 0.0)
			if ge.has_method("set_track_time"):
				ge.call("set_track_time", track_time)
	if gs.has_method("update_skeleton"):
		gs.call("update_skeleton", 0.0)

	var gmat: ShaderMaterial = g["mat"]
	if is_instance_valid(gmat):
		var col_spec: Dictionary = GHOST_PRESETS[preset_key]
		gmat.set_shader_parameter("tint_top", col_spec["top"])
		gmat.set_shader_parameter("tint_bottom", col_spec["bot"])
		gmat.set_shader_parameter("rim_boost", float(col_spec["boost"]))
		gmat.set_shader_parameter("ghost_alpha", clampf(start_alpha, 0.05, 0.92))

	g["active"] = true
	g["from_ward"]=false
	g["age"] = 0.0
	g["fade_sec"] = maxf(0.10, fade_sec)
	g["start_alpha"] = clampf(start_alpha, 0.05, 0.92)
	g["start_x"] = gs2d.position.x
	g["drift_x"] = drift_x
	return true


func trigger_particle_burst(payload: String) -> bool:
	if _quality_tier <= 0 or not is_instance_valid(_particles_root):
		return false
	var parts := payload.strip_edges().split("|", false)
	if parts.is_empty():
		return false
	var preset_id := parts[0].strip_edges()
	if not _particle_emitters.has(preset_id):
		return false
	var entry: Dictionary = _particle_emitters[preset_id]
	var p: CPUParticles2D = entry["node"]
	if not is_instance_valid(p):
		return false
	var pos := Vector2(180.0, -480.0)
	if parts.size() >= 2:
		var xy := parts[1].split(",", false)
		if xy.size() >= 2:
			pos = Vector2(float(xy[0]), -float(xy[1]))
	var scale_mult := clampf(float(parts[2]) if parts.size() >= 3 else 1.0, 0.35, 2.2)
	var base_amt: int = int(entry["base_amount"])
	var tier_mult := 0.5 if _quality_tier == 1 else 1.0
	p.amount = maxi(4, int(round(float(base_amt) * tier_mult * minf(scale_mult, 1.35))))
	p.position = pos
	p.emitting = false
	p.restart()
	p.emitting = true
	return true


func set_eye_tracking_enabled(enabled: bool, auto_mouse: bool = false) -> void:
	_eye_tracking_enabled = enabled
	_auto_track_viewport_mouse = auto_mouse
	if not enabled:
		_look_target_norm = Vector2.ZERO


func set_look_target(norm_vec: Vector2) -> void:
	_look_target_norm = Vector2(clampf(norm_vec.x, -1.0, 1.0), clampf(norm_vec.y, -1.0, 1.0))


func set_look_world_pos(world_pos: Vector2) -> void:
	if not is_instance_valid(_spine_sprite) or not (_spine_sprite is Node2D):
		return
	var s2d := _spine_sprite as Node2D
	var head_world := s2d.global_position + Vector2(60.0 * s2d.global_scale.x, -680.0 * s2d.global_scale.y)
	var delta := world_pos - head_world
	_look_target_norm = Vector2(clampf(delta.x / 320.0, -1.0, 1.0), clampf(-delta.y / 260.0, -1.0, 1.0))


func is_card_action_locked() -> bool:
	return _card_action_lock_timer > 0.0


# A generic PowerUp may arrive after our action starts. Only protect the exact
# power card + successful routed pose during the existing 300ms action lock.
const POWER_POSES := {
	"abrasive": "card_abrasive",
	"accuracy": "card_wear_accuracy",
	"afterimage": "card_after_image",
	"accelerant": "card_brew_accelerant",
	"concoct": "card_brew_accelerant",
	"envenom": "card_envenom",
	"fan_of_knives": "card_fan_of_knives",
	"footwork": "card_footwork",
	"infinite_blades": "card_infinite_blades",
	"master_planner": "card_master_planner",
	"noxious_fumes": "card_noxious_fumes",
	"phantom_blades": "card_wear_phantom_blades",
	"serpent_form": "card_wear_serpent_form",
	"sneaky": "card_sneaky",
	"speedster": "card_footwork",
	"tools_of_the_trade": "card_tools_of_the_trade",
	"tracking": "card_wear_tracking",
	"well_laid_plans": "card_wear_well_laid_plans",
	"wraith_form": "card_wraith_form"
}
# Only a successful, current card pose owns the track. A stale latch must
# never swallow the native animation of a later card.
func is_shiv_pose_locked() -> bool:
	if not is_card_action_locked() or _cue_card_key != "shiv" or _last_anim_name != "card_shiv":
		return false
	if not is_instance_valid(_spine_sprite) or not _spine_sprite.has_method("get_animation_state"):
		return false
	var state = _spine_sprite.call("get_animation_state")
	if state == null or not state.has_method("get_current"):
		return false
	var entry = state.call("get_current", 0)
	if entry == null or not entry.has_method("get_animation"):
		return false
	var clip = entry.call("get_animation")
	return clip != null and clip.has_method("get_name") and str(clip.call("get_name")) == "card_shiv"


func is_power_pose_locked() -> bool:
	if not is_card_action_locked():
		return false
	# Queuing a power can emit PowerUp before the preceding random hit.
	# Keep the actual draw stage alive until its recipient is known. Never
	# reserve the generic light strike for other cards or disabled effects.
	if _cue_card_key == "memento_mori" and _last_anim_name == "card_light_strike":
		return ink_serial(_cue_card_key) > 0
	return POWER_POSES.get(_cue_card_key,null)==_last_anim_name

func notify_power_flash(raw_key: String) -> void:
	if _persistent_auras_enabled and _quality_tier>0 and is_instance_valid(_persistent_auras):
		_persistent_auras.call("notify_power_flash",raw_key)
		# Only the real Afterimage block callback can spend this one-shot echo.
		if _persistent_auras.call("claim_ward_echo",raw_key):
			_ward_wait=.74


func _apply_reversible_shake(new_offset: Vector2) -> void:
	var delta_off := new_offset - _applied_shake_offset
	if is_instance_valid(_vfx_layer):
		_vfx_layer.position += delta_off
	if is_instance_valid(_fullscreen_ult_layer):
		_fullscreen_ult_layer.offset = new_offset
	_applied_shake_offset = new_offset


# A damage callback arrives after the game's Hit transition. Keep the queued
# idle selected by the game (including its own 25% low-health threshold).
func _entry_name(entry) -> String:
	if entry == null or not entry.has_method("get_animation"):
		return ""
	var anim = entry.call("get_animation")
	return str(anim.call("get_name")) if anim != null else ""


func _play_reaction(clip: String) -> void:
	if not is_instance_valid(_spine_sprite) or not _spine_sprite.has_method("get_animation_state"):
		return
	var state = _spine_sprite.call("get_animation_state")
	var skel = _spine_sprite.call("get_skeleton")
	if state == null or skel == null:
		return
	var data = skel.call("get_data")
	if data == null or data.call("find_animation", clip) == null:
		return
	var current = state.call("get_current", 0)
	var playing := _entry_name(current)
	if playing == "die":
		return
	var next = current.call("get_next") if current != null and current.has_method("get_next") else null
	var rest := _entry_name(next) if next != null else playing
	if rest not in ["idle_loop", "low_health_loop", "relaxed_loop"]:
		rest = "idle_loop"
	# Do not let a frozen pre-impact attack silhouette remain under a hurt pose.
	_clear_all_ghosts()
	if is_instance_valid(_persistent_auras):
		_persistent_auras.call("discard_reaction")
		_persistent_auras.call("drop_old_opening","")
	var entry = state.call("set_animation", clip, false, 0)
	if entry != null and entry.has_method("set_mix_duration"):
		entry.call("set_mix_duration", 0.035)
	# When returning to the game's low stance, blend out before the last rise.
	# A regular idle still needs the full recovery and the default transition.
	if clip == "react_critical" and rest == "low_health_loop":
		var queued = state.call("add_animation", rest, 0.95, true, 0)
		if queued != null and queued.has_method("set_mix_duration"):
			queued.call("set_mix_duration", 0.24)
	else:
		var ret_idle = state.call("add_animation", rest, 0.0, true, 0)
		if ret_idle != null:
			if ret_idle.has_method("set_mix_duration"):
				ret_idle.call("set_mix_duration", 0.24)
			if ret_idle.has_method("set_attachment_threshold"):
				ret_idle.call("set_attachment_threshold", 0.5)


func _cancel_reaction() -> void:
	if not is_instance_valid(_spine_sprite) or not _spine_sprite.has_method("get_animation_state"):
		return
	var state = _spine_sprite.call("get_animation_state")
	if state == null:
		return
	var current = state.call("get_current", 0)
	if not _entry_name(current).begins_with("react_"):
		return
	var rest := _entry_name(current.call("get_next")) if current.has_method("get_next") else ""
	state.call("set_animation", rest if rest in ["low_health_loop", "relaxed_loop"] else "idle_loop", true, 0)


func trigger_block_impact(blocked_damage: int = 1) -> void:
	if not _extended_combat_vfx_enabled or _last_anim_name == "die":
		return
	var dmg := maxi(1, blocked_damage)
	_impact_shake_dur = 0.16
	_impact_shake_amp = clampf(4.0 + float(dmg) * 0.24, 4.5, 11.5)
	_impact_shake_dir = Vector2(-1.0, 0.14).normalized()
	_impact_tint = Color(0.86, 0.96, 1.0)
	_play_reaction("react_guard")
	_start_damage_impact("block", dmg >= 15, 0.58)
	trigger_rim_preset("gold", 0.34)
	trigger_particle_burst("burst_shield_sparks|356,415|%.2f" % (1.35 if _impact_fx_heavy else 1.15))
	if _quality_tier >= 2:
		trigger_particle_burst("burst_starlight_prismatic|332,418|0.78")


func trigger_hurt_impact(unblocked_damage: int = 1, is_heavy: bool = false, low_hp: bool = false) -> void:
	if not _extended_combat_vfx_enabled or _last_anim_name == "die":
		return
	var dmg := maxi(1, unblocked_damage)
	var heavy := low_hp or is_heavy or dmg >= 15
	_play_reaction("react_critical" if low_hp else ("react_heavy" if heavy else "react_hit"))
	_impact_shake_dur = 0.28 if heavy else 0.20
	_impact_shake_amp = clampf(10.0 + float(dmg) * 0.55, 11.0, 26.0) if heavy else clampf(6.5 + float(dmg) * 0.42, 7.0, 15.0)
	_impact_shake_dir = Vector2(-1.0, 0.24).normalized()
	_impact_tint = Color(1.0, 0.46, 0.68) if heavy else Color(1.0, 0.62, 0.78)
	_start_damage_impact("hurt", heavy, 0.40 if heavy else 0.28)
	if low_hp:
		_last_impact_kind = "hurt_critical"
	trigger_rim_preset("impact", 0.46 if heavy else 0.32)
	trigger_particle_burst("burst_shatter_shards|58,412|%.2f" % (1.65 if heavy else 1.18))
	if heavy and _quality_tier >= 2:
		trigger_particle_burst("burst_starlight_prismatic|42,418|1.05")


func _start_damage_impact(kind: String, heavy: bool, duration: float) -> void:
	_last_impact_kind = "hurt_heavy" if kind == "hurt" and heavy else kind
	_impact_fx_kind = kind
	_impact_fx_heavy = heavy
	_impact_fx_dur = duration
	_impact_fx_t = 0.0
	_impact_first_sample = true
	_step_ward()
	if is_instance_valid(_impact_canvas):
		_impact_canvas.visible = true
		_impact_canvas.queue_redraw()


func _end_damage_impact() -> void:
	_impact_fx_kind = ""
	_step_ward()
	if is_instance_valid(_impact_canvas):
		_impact_canvas.visible = false


func _visible_flash() -> float:
	if _impact_fx_kind == "":
		return _cur_flash
	# Keep the low-tier peaks separate from the base animation's 0.68 preset.
	var peak := 0.44 if _quality_tier >= 1 else 0.16
	if _impact_fx_kind == "hurt":
		peak = (0.95 if _impact_fx_heavy else 0.68) if _quality_tier >= 1 else (0.55 if _impact_fx_heavy else 0.36)
	return maxf(0.0, peak - _impact_fx_t * 3.4)


# Defend's two painted attachments share a page. Keep the UVs paired with
# hakimi.atlas (checked by reaction_tracks.gd); no per-impact loads or copies.
func _ward_backing(page: Texture2D, area: Rect2, label: String, extent: Vector2) -> Sprite2D:
	var layer := Sprite2D.new()
	layer.name = label
	layer.texture = page
	layer.region_enabled = true
	layer.region_rect = area
	layer.region_filter_clip_enabled = true
	layer.scale = extent * float(_ward.texture.get_height()) / area.size
	layer.show_behind_parent = true
	_ward.add_child(layer)
	return layer


# Reuse the painted ward, jewels and four-point glints from the card effects.
# Only the sheen is additive in the artwork. Opaque facets retain their color.
func _setup_impact_art() -> void:
	const LIB := "res://gemini_silent/vfx_hd/"
	const SHINE := "res://gemini_silent/shaders/vfx_prism_shine.gdshader"
	var shield_path := LIB + "vfx_hd_03_star_prism_shield.png"
	var glint_path := LIB + "vfx_hd_08a_starburst_impact.png"
	var shard_path := LIB + "vfx_hd_08c_crystal_shard.png"
	if ResourceLoader.exists(glint_path):
		_impact_glint = _template(glint_path)
	if ResourceLoader.exists(shard_path):
		_impact_shard = _template(shard_path)
	if not ResourceLoader.exists(shield_path):
		return
	_ward = Sprite2D.new()
	_ward.name = "ParryPrism"
	_ward.texture = _template(shield_path)
	_ward.show_behind_parent = true
	_ward.visible = false
	if ResourceLoader.exists(SHINE):
		var mat := ShaderMaterial.new()
		mat.shader = _template(SHINE)
		mat.set_shader_parameter("u_full_guard", true)
		mat.set_shader_parameter("u_pulse_intensity", 0.025)
		mat.set_shader_parameter("u_shine_speed", 1.0)
		mat.set_shader_parameter("u_shine_width", 0.085)
		_ward.material = mat
	const PAGE := "res://gemini_silent/skeleton/hakimi_vfx.png"
	if ResourceLoader.exists(PAGE):
		var page := _template(PAGE) as Texture2D
		if page and page.get_size() == Vector2(2048, 2048):
			_ward_halo = _ward_backing(page, Rect2(930, 10, 440, 440), "DefendHalo", Vector2(1.02, 0.76))
			_ward_prism = _ward_backing(page, Rect2(10, 10, 460, 460), "DefendPrism", Vector2(1.10, 0.66))
	_impact_canvas.add_child(_ward)


func _step_ward() -> void:
	if not is_instance_valid(_ward):
		return
	_ward.visible = _impact_fx_kind == "block"
	if not _ward.visible:
		return
	var t := _impact_fx_t
	var open := 1.0 - pow(1.0 - minf(t / 0.105, 1.0), 3.0)
	var settle := smoothstep(0.105, 0.26, t)
	var release := smoothstep(0.285, 0.52, t)
	var alpha := (0.82 + 0.18 * open) * (1.0 - release)
	var h := (485.0 + 148.0 * open - 57.0 * settle) * (1.095 if _impact_fx_heavy else 1.0)
	_ward.position = Vector2(342.0 - 50.0 * open + 41.0 * settle + 66.0 * release, -413.0 - 32.0 * release)
	_ward.rotation = 0.11 - 0.17 * open + 0.14 * settle + 0.10 * release
	_ward.scale = Vector2(0.63 + 0.15 * open - 0.52 * release, 1.0 - 0.18 * release) * h / float(_ward.texture.get_height())
	# The shader fades only its own draw. Children must also follow release.
	if is_instance_valid(_ward_halo):
		_ward_halo.visible = _quality_tier > 0
		_ward_halo.self_modulate.a = (0.16 + 0.30 * open - 0.14 * settle) * alpha
		_ward_prism.self_modulate.a = 0.56 * alpha
	if _ward.material is ShaderMaterial:
		_ward.material.set_shader_parameter("u_time", 0.26 + t * 1.32)
		_ward.material.set_shader_parameter("u_alpha_scale", alpha)
	else:
		_ward.self_modulate.a = alpha


func _facet(c: Node2D, tex: Texture2D, at: Vector2, size: float, rad: float, tint: Color) -> void:
	if tex == null or tint.a < 0.01 or size < 1.0:
		return
	c.draw_set_transform(at, rad)
	c.draw_texture_rect(tex, Rect2(-0.5 * size, -0.5 * size, size, size), false, tint)


func _draw_impact_fx(c: Node2D) -> void:
	if _impact_fx_kind == "" or _impact_fx_dur <= 0.001:
		return
	var t := _impact_fx_t
	var u := clampf(t / _impact_fx_dur, 0.0, 1.0)
	var guard := _impact_fx_kind == "block"
	var travel := 1.0 - pow(1.0 - u, 3.0)
	var fade := 1.0 - smoothstep(0.23, 1.0, u)
	var ctr := Vector2(398.0, -413.0) if guard else Vector2(92.0, -392.0)
	if guard and is_instance_valid(_ward):
		ctr = _ward.position + Vector2(107.0, -39.0)
	var power := 1.35 if _impact_fx_heavy else 1.0
	var flare := pow(1.0 - minf(t / (0.24 if guard else 0.19), 1.0), 1.65)
	var hue := Color(1.0, 0.87, 0.55) if guard else Color(1.0, 0.45, 0.68)
	hue.a = flare * (0.62 if _quality_tier == 0 else 0.97)
	_facet(c, _impact_glint, ctr, power * (82.0 + 144.0 * flare), t * 1.7, hue)
	# Two gold glints climb the rim as she springs back from the block.
	if guard:
		for i in 2:
			var beat := sin(PI * clampf((t - 0.14 - i * 0.11) / 0.25, 0.0, 1.0))
			var p := Vector2(238.0 - i * 92.0, -642.0 - i * 51.0 - t * 94.0)
			_facet(c, _impact_glint, p, beat * (86.0 - i * 23.0), -t * 1.7, Color(1.0, 0.91, 0.58, beat))
	if _quality_tier > 0:
		var count := (7 if _impact_fx_heavy or guard else 4) if _quality_tier == 2 else 3
		for i in count:
			var a := lerpf(-1.24 if guard else -.48, 1.18, float(i) / (count - 1))
			var ray := Vector2(cos(a), sin(a))
			var spread := (170.0 if guard else 214.0 * power) * (0.7 + 0.15 * (i % 3))
			var p := ctr + ray * (34.0 + travel * spread) + Vector2(0.0, 78.0 * u * u)
			var tint := Color(0.88, 0.96, 1.0, fade) if guard else Color(1.0, 0.52, 0.75, fade)
			_facet(c, _impact_shard, p, (28.0 + 12.0 * (i % 3)) * power * fade, a + 0.8 + u * (2.4 if i % 2 else -1.7), tint)
	c.draw_set_transform(Vector2.ZERO, 0.0)


func _cancel_fullscreen_ultimate() -> void:
	_apply_reversible_shake(Vector2.ZERO)
	if is_instance_valid(_fullscreen_ult) and _fullscreen_ult.has_method("cancel_immediate"):
		_fullscreen_ult.call("cancel_immediate")


func _ensure_card_routes_loaded() -> void:
	if _card_routes_loaded:
		return
	_card_routes_loaded = true
	_card_routes.clear()
	_card_routes_compact.clear()
	_canonical_route_count = 0

	var loaded_ok := false
	if FileAccess.file_exists(CARD_ROUTES_PATH):
		var f := FileAccess.open(CARD_ROUTES_PATH, FileAccess.READ)
		if f != null:
			var raw := f.get_as_text()
			f.close()
			var parsed = JSON.parse_string(raw)
			if parsed is Dictionary and parsed.has("routes") and parsed["routes"] is Dictionary:
				_index_routes(parsed["routes"], true)
				if parsed.has("aliases") and parsed["aliases"] is Dictionary:
					var aliases_dict: Dictionary = parsed["aliases"]
					for raw_alias in aliases_dict.keys():
						var alias_key := str(raw_alias).strip_edges().to_lower()
						var target_key := str(aliases_dict[raw_alias]).strip_edges().to_lower()
						if alias_key != "" and _card_routes.has(target_key):
							var target_route: Dictionary = _card_routes[target_key]
							_card_routes[alias_key] = target_route
							var compact_alias := alias_key.replace("_", "")
							if not _card_routes_compact.has(compact_alias):
								_card_routes_compact[compact_alias] = target_route
				if parsed.get("colorless_routes") is Dictionary:
					_index_routes(parsed["colorless_routes"], false)
				loaded_ok = (_canonical_route_count > 0)

	if not loaded_ok:
		for raw_k in FALLBACK_PHASE1_ROUTES.keys():
			var k := str(raw_k)
			var route: Dictionary = FALLBACK_PHASE1_ROUTES[raw_k]
			_card_routes[k] = route
			_card_routes_compact[k.replace("_", "")] = route
			_canonical_route_count += 1
		for raw_a in FALLBACK_PHASE1_ALIASES.keys():
			var a := str(raw_a)
			var tk := str(FALLBACK_PHASE1_ALIASES[raw_a])
			if _card_routes.has(tk):
				_card_routes[a] = _card_routes[tk]
				var ca: String = a.replace("_", "")
				if not _card_routes_compact.has(ca):
					_card_routes_compact[ca] = _card_routes[tk]


func _index_routes(routes_dict: Dictionary, canonical: bool) -> void:
	for raw_key in routes_dict.keys():
		var key := str(raw_key).strip_edges().to_lower()
		var entry = routes_dict[raw_key]
		if key == "" or _card_routes.has(key) or _card_routes_compact.has(key.replace("_", "")) or not (entry is Dictionary):
			continue
		var anim_val := str(entry.get("anim", "")).strip_edges()
		var rim_val := str(entry.get("rim", "")).strip_edges().to_lower()
		if anim_val == "":
			continue
		if not (rim_val in VALID_CARD_RIMS):
			rim_val = _default_rim_for_anim_name(anim_val)
		var route := {
			"card_key": key,
			"anim": anim_val,
			"rim": rim_val,
			"luxury_tier": str(entry.get("luxury_tier", "tier_b")).strip_edges().to_lower(),
			"mechanic_boundary_class": str(entry.get("mechanic_boundary_class", "skill_power_buff")).strip_edges().to_lower(),
			"enemy_hit_allowed": bool(entry.get("enemy_hit_allowed", false)),
			"target_mode": str(entry.get("target_mode", "none")).strip_edges().to_lower(),
		}
		_card_routes[key] = route
		_card_routes_compact[key.replace("_", "")] = route
		if canonical:
			_canonical_route_count += 1


func get_card_route_count() -> int:
	_ensure_card_routes_loaded()
	return _canonical_route_count


func get_active_card_rim_override() -> String:
	return _active_card_rim_override


func get_active_rim_preset() -> String:
	return _active_rim_preset


func resolve_card_route(card_id: String) -> Dictionary:
	_ensure_card_routes_loaded()
	var norm := card_id.strip_edges().to_lower()
	if norm == "":
		return {}
	if norm.begins_with("card."):
		norm = norm.substr(5)
	# Colourless casts are opt-in, outside the Silent pool's 92-entry catalogue.
	if norm == "neutral_voyage":
		return {"card_key": norm, "anim": "card_sneaky", "rim": "cyan",
				"mechanic_boundary_class": "skill", "enemy_hit_allowed": false, "target_mode": "self"}
	if norm in ["shockwave", "card_shockwave"]:
		return {"card_key": "shockwave", "anim": "card_wear_serpent_form", "rim": "cyan",
				"mechanic_boundary_class": "skill_debuff", "enemy_hit_allowed": false, "target_mode": "all_enemies"}
	if _card_routes.has(norm):
		return (_card_routes[norm] as Dictionary).duplicate()
	if norm.begins_with("card_"):
		var stripped := norm.substr(5)
		if _card_routes.has(stripped):
			return (_card_routes[stripped] as Dictionary).duplicate()
		var stripped_compact := stripped.replace("_", "")
		if _card_routes_compact.has(stripped_compact):
			return (_card_routes_compact[stripped_compact] as Dictionary).duplicate()
	var compact := norm.replace("_", "")
	if _card_routes_compact.has(compact):
		return (_card_routes_compact[compact] as Dictionary).duplicate()
	return {}


func resolve_card_animation(card_id: String) -> String:
	var route := resolve_card_route(card_id)
	return str(route.get("anim", ""))


func _default_rim_for_anim_name(anim_name: String) -> String:
	match anim_name:
		"attack", "card_strike", "card_light_strike", "card_heavy_predator", "card_combo_skewer", "card_combo_return", "card_combo_drive", "card_neutralize", "card_shiv": return "cyan"
		"card_blade_dance", "card_after_image": return "prismatic"
		"cast", "card_deadly_poison": return "emerald"
		"card_defend", "card_survivor", "card_acrobatics", "card_backflip", "card_backflip_star": return "gold"
		"hurt", "die": return "impact"
		_: return ""


func _start_hold_for_rim(rim_preset: String) -> float:
	match rim_preset:
		"cyan": return 0.40
		"prismatic": return 0.62
		"emerald": return 0.48
		"gold": return 0.45
		"impact": return 0.24
		_: return 0.42


func _event_hold_for_rim(rim_preset: String) -> float:
	match rim_preset:
		"cyan": return 0.38
		"prismatic": return 0.56
		"emerald": return 0.46
		"gold": return 0.44
		"impact": return 0.22
		_: return 0.40


func _clear_active_card_rim_latch() -> void:
	_active_card_rim_override = ""
	_active_card_rim_anim = ""
	_active_card_rim_started = false


func trigger_card_action(card_id: String, target_world_positions: Array = []) -> bool:
	return trigger_card_action_ex(card_id, target_world_positions, target_world_positions)


func trigger_card_action_ex(card_id: String, target_world_positions: Array = [], all_enemy_world_positions: Array = []) -> bool:
	if not is_instance_valid(_spine_sprite):
		return false
	return _play_card_route(card_id, resolve_card_route(card_id), target_world_positions, all_enemy_world_positions)


const SNARE := preload("res://gemini_silent/scripts/hakimi_strangle_knot.gd")

func tie_strangle(enemy: CanvasItem, point: Vector2) -> Node2D:
	if not is_instance_valid(enemy) or not is_instance_valid(_stage_vfx_front) or not point.is_finite():
		return null
	var mark := SNARE.new()
	mark.name = "HakimiKnot"
	mark.director = self
	mark.anchor = enemy
	mark.socket = enemy.get_global_transform().affine_inverse() * point
	_stage_vfx_front.add_child(mark)
	mark.global_position = point
	return mark


func trigger_precise_cut(targets: Array, enemies: Array, count: int) -> bool:
	if not is_instance_valid(_spine_sprite):
		return false
	var route := resolve_card_route("precise_cut")
	route["hand_count"] = maxi(0, count)
	return _play_card_route("precise_cut", route, targets, enemies)


# X is visual tension only. Read the per-play snapshot, never the player's remaining energy.
func trigger_malaise_cast(targets: Array, enemies: Array, tension: int) -> bool:
	if not is_instance_valid(_spine_sprite):
		return false
	var route := resolve_card_route("malaise")
	route["tension"] = maxi(tension, 0)
	return _play_card_route("malaise", route, targets, enemies)


func ink_serial(key: String) -> int:
	return _stage_vfx.ink_serial(key) if is_instance_valid(_stage_vfx) else 0


func mirror_gain(serial:int) -> void:
	if serial>0 and serial==ink_serial("mirage") and _stage_vfx._mirror_earned<0.:
		_stage_vfx._mirror_earned = _stage_vfx._elapsed_sec


func ink_mark(serial: int, pos: Vector2) -> void:
	if is_instance_valid(_stage_vfx):
		_stage_vfx.ink_mark(serial, pos)


func ink_gift(key: String, serial: int, count: int) -> void:
	if is_instance_valid(_stage_vfx):
		_stage_vfx.ink_gift(key, serial, count)


func sky_serial(key: String) -> int:
	return _stage_vfx.sky_serial(key) if is_instance_valid(_stage_vfx) else 0


func sky_attack(key: String, serial: int, beat: int) -> bool:
	if serial < 1 or sky_serial(key) != serial or not is_instance_valid(_spine_sprite):
		return false
	if key == "echoing_slash" and beat > 0:
		return true
	if key == "finisher" and beat >= 0 and beat <= _stage_vfx._sky_beat:
		return true
	if not _stage_vfx.sky_beat(key, serial, beat):
		return false
	if key == "finisher":
		var state = _spine_sprite.call("get_animation_state")
		if state == null:
			return false
		var pose := "card_combo_skewer" if beat == 0 else ("card_combo_return" if beat % 2 == 1 else "card_combo_drive")
		var data = _spine_sprite.call("get_skeleton").call("get_data")
		if data == null or data.call("find_animation", pose) == null:
			return false
		_stage_vfx_latched_anim = pose
		_cue_card_key = key
		state.call("set_animation", pose, false, 0)
		var ret_pose = state.call("add_animation", "idle_loop", 0., true, 0)
		if ret_pose != null and ret_pose.has_method("set_mix_duration"):
			ret_pose.call("set_mix_duration", 0.24)
		_card_action_lock_timer = .30
	return true


func sky_echo(serial: int, beat: int, positions: Array) -> void:
	if not positions.is_empty() and is_instance_valid(_stage_vfx):
		_stage_vfx.sky_beat("echoing_slash", serial, beat, positions)


func sky_shiv(serial: int, count: int) -> void:
	if is_instance_valid(_stage_vfx):
		_stage_vfx.sky_shiv(serial, count)


# One pose per native Attack. An interrupted or zero-energy Skewer never
# anticipates a blow. Repeated attacks alternate the return and driving hands.
func trigger_skewer_beat(beat: int, targets: Array, enemies: Array) -> bool:
	if beat < 0 or not is_instance_valid(_spine_sprite):
		return false
	var route := resolve_card_route("skewer").duplicate()
	if route.get("anim", "") != "card_combo_skewer":
		return false
	if beat > 0:
		route["anim"] = "card_combo_return" if beat % 2 == 1 else "card_combo_drive"
	return _play_card_route("skewer", route, targets, enemies)


# Choose an acting track independently of the family that owns the
# shield, stage cues, gameplay callbacks and rim timing. Older atlases
# keep the shared pose. Ghosts follow the actual Spine track.
# Reuse only the weight shift, watch and retreat. The original skill route
# retains its own duration, colours and permissions. The ordinary Backflip
# track is inverted halfway through and cannot be restarted in a fast queue.
const STEP_POSES := {
	"sidestep": "card_footwork",
	"anticipate": "card_wear_tracking",
	"escape_plan": "card_sneaky",
}
const POSE_FAMILIES := {
	"card_hand_trick": "card_defend", "card_mirage": "card_defend",
	"card_untouchable": "card_defend", "card_dagger_throw": "card_shiv",
	"card_flechettes": "card_shiv", "card_pinpoint": "card_shiv",
	"card_ricochet": "card_shiv",
}

# Do not replay the card or restore a gesture superseded by hurt or a new cue.
func throw_contact(key: String, serial: int, beat: int, world: Vector2) -> int:
	if key != _cue_card_key or key not in ["flechettes", "ricochet"] or not is_instance_valid(_spine_sprite):
		return 0
	if not is_instance_valid(_stage_vfx) or not _stage_vfx.has_method("throw_contact"):
		return 0
	var state = _spine_sprite.call("get_animation_state")
	if state == null or _entry_name(state.call("get_current", 0)) != "card_" + key:
		return 0
	return int(_stage_vfx.call("throw_contact", key, serial, beat, world))


# Repeat the hand only. Do not replay the opening effects, start another
# card, guess the next target or override a hurt / death interruption.
func repeat_throw(key: String, beat: int) -> bool:
	if key not in ["flechettes", "ricochet"] or _cue_card_key != key or not is_instance_valid(_spine_sprite):
		return false
	var state = _spine_sprite.call("get_animation_state")
	var clip := "card_" + key
	if state == null or _entry_name(state.call("get_current", 0)) != clip:
		return false
	if beat == 0:
		return true
	# The animation-start callback consumes this latch once. Renew it
	# for every handoff, preserving the cue and the original stage.
	_stage_vfx_latched_anim = POSE_FAMILIES[clip]
	if state.call("set_animation", clip, false, 0) == null:
		_stage_vfx_latched_anim = ""
		return false
	var ret_clip = state.call("add_animation", "idle_loop", 0.0, true, 0)
	if ret_clip != null and ret_clip.has_method("set_mix_duration"):
		ret_clip.call("set_mix_duration", 0.24)
	return true


# Prefer the attachments already worn in idle. Replacing the old head,
# torso, hands and legs at once stalls the first Spine mesh submission.
# Keep the card's target and effect route, fall back on older skeletons.
const GUARD_ALIGNED_POSES := [
	"card_light_strike", "card_heavy_predator", "card_combo_skewer", "card_combo_return", "card_combo_drive",
	"card_shiv", "card_dagger_throw", "card_flechettes", "card_pinpoint", "card_ricochet",
	"card_defend", "card_deflect", "card_hand_trick", "card_mirage", "card_untouchable",
	"card_backflip_star", "card_brew_deadly_poison", "card_brew_haze", "card_brew_poisoned_stab",
]

const FIELD_POSES := {
	"memento_mori": "card_light_strike",
	"shockwave": "card_deflect",
	"slice": "card_light_strike",
	"dash": "card_combo_drive",
	"pounce": "card_combo_return",
	"dagger_spray": "card_combo_drive",
	"flick_flack": "card_combo_return",
	"leading_strike": "card_light_strike",
	"echoing_slash": "card_light_strike",
	"finisher": "card_combo_skewer",
}

func _play_card_route(card_id: String, route: Dictionary, target_world_positions: Array, all_enemy_world_positions: Array) -> bool:
	var anim_name := str(route.get("anim", ""))
	if anim_name == "":
		return false
	if not _spine_sprite.has_method("get_animation_state"):
		return false
	var state = _spine_sprite.call("get_animation_state")
	if state == null:
		return false

	var pose_name := anim_name
	var skel = _spine_sprite.call("get_skeleton") if _spine_sprite.has_method("get_skeleton") else null
	if skel != null:
		var data = skel.call("get_data")
		if data != null and data.has_method("find_animation"):
			if data.call("find_animation", anim_name) == null:
				return false
			var field := str(FIELD_POSES.get(route.get("card_key",""),""))
			if not field.is_empty() and data.call("find_animation", field) != null:
				pose_name = field
				route = route.duplicate()
				route["anim"] = field
				anim_name = field
			var variant := "card_" + str(route.get("card_key", ""))
			if POSE_FAMILIES.get(variant,"") == anim_name and data.call("find_animation",variant) != null:
				pose_name = variant
			elif anim_name == "card_backflip":
				var step_pose := str(STEP_POSES.get(str(route.get("card_key", "")), ""))
				if not step_pose.is_empty() and data.call("find_animation", step_pose) != null:
					pose_name = step_pose

	# A zero-attack Finisher closes the small glint in the hand. Only a
	# real Attack callback may put the body into the first thrust.
	if route.get("card_key","") == "finisher" and pose_name == "card_combo_skewer" and is_instance_valid(_stage_vfx):
		_stage_vfx.trigger_for_route(route, target_world_positions, all_enemy_world_positions, false)
		if sky_serial("finisher") > 0:
			_clear_active_card_rim_latch()
			_cancel_fullscreen_ultimate()
			return true

	var routed_rim := str(route.get("rim", "")).strip_edges().to_lower()
	var default_rim := _default_rim_for_anim_name(anim_name)
	if routed_rim in VALID_CARD_RIMS and routed_rim != default_rim:
		_active_card_rim_override = routed_rim
		_active_card_rim_anim = anim_name
		_active_card_rim_started = false
	else:
		_clear_active_card_rim_latch()

	# Layer 3 Advisory #3: Latch bullet_time turn flag on actual Bullet Time card play!
	if str(route.get("card_key", "")) == "bullet_time":
		if is_instance_valid(_persistent_auras) and _persistent_auras.has_method("notify_bullet_time_cast"):
			_persistent_auras.call("notify_bullet_time_cast")

	# Compare the actual Spine track when its start callback arrives.
	_last_anim_name = str(POSE_FAMILIES.get(pose_name,pose_name))
	_cue_card_key = str(route.get("card_key", ""))
	_stage_vfx_latched_anim = _last_anim_name

	# Space 3 EXCLUSIVE to GRAND_FINALE when EnableFullScreenFinisherEffects == true!
	var use_fullscreen := (_fullscreen_finisher_enabled and anim_name == "card_grand_finale")
	if is_instance_valid(_stage_vfx) and _stage_vfx.has_method("trigger_for_route"):
		_stage_vfx.call("trigger_for_route", route, target_world_positions, all_enemy_world_positions, use_fullscreen)
	if use_fullscreen:
		var ult_targets := all_enemy_world_positions if not all_enemy_world_positions.is_empty() else target_world_positions
		if is_instance_valid(_fullscreen_ult) and _fullscreen_ult.has_method("trigger_grand_finale"):
			_fullscreen_ult.call("trigger_grand_finale", ult_targets)
	else:
		_cancel_fullscreen_ultimate()

	if is_instance_valid(_persistent_auras):
		_persistent_auras.call("discard_reaction")
		_persistent_auras.call("drop_old_opening",card_id)
	# Crossfade the inverted silhouette into the poison pose. Keep both
	# clips on the game clock and finish mixing before the blade coats.
	var flip_weight := 0.0
	if anim_name in ["card_brew_poisoned_stab", "card_brew_deadly_poison"]:
		var previous = state.call("get_current", 0)
		if _entry_name(previous) == "card_backflip_star" and previous.has_method("get_track_time"):
			var t := float(previous.call("get_track_time"))
			# Release before the descending left wrist crosses the torso.
			flip_weight = smoothstep(0.21, 0.34, t) * (1.0 - smoothstep(0.42, 0.48, t))
	var action = state.call("set_animation", pose_name, false, 0)
	var is_guard_aligned := pose_name in GUARD_ALIGNED_POSES
	if action != null and action.has_method("set_mix_duration"):
		var entry_mix := 0.06 if is_guard_aligned else 0.14
		if flip_weight > 0.0:
			entry_mix = maxf(entry_mix, lerpf(entry_mix, 0.14, flip_weight))
		action.call("set_mix_duration", entry_mix)
		if not is_guard_aligned and action.has_method("set_attachment_threshold"):
			action.call("set_attachment_threshold", 0.5)
	var ret_clip = state.call("add_animation", "idle_loop", 0.0, true, 0)
	if ret_clip != null:
		if ret_clip.has_method("set_mix_duration"):
			ret_clip.call("set_mix_duration", 0.24)
		if not is_guard_aligned and ret_clip.has_method("set_attachment_threshold"):
			ret_clip.call("set_attachment_threshold", 0.5)
	_card_action_lock_timer = 0.30

	if _active_card_rim_override != "":
		if is_instance_valid(_ambient_emitter):
			_ambient_emitter.emitting = false
		trigger_rim_preset(_active_card_rim_override, _start_hold_for_rim(_active_card_rim_override))
	else:
		_trigger_rim_for_anim_name(anim_name)
	return true


func _trigger_rim_for_anim_name(anim_name: String) -> void:
	if is_instance_valid(_ambient_emitter):
		_ambient_emitter.emitting = (_quality_tier >= 2 and (anim_name == "idle_loop" or anim_name == "relaxed_loop"))
	match anim_name:
		"attack", "card_strike", "card_light_strike", "card_heavy_predator", "card_combo_skewer", "card_combo_return", "card_combo_drive", "card_neutralize", "card_shiv": trigger_rim_preset("cyan", 0.40)
		"card_blade_dance", "card_after_image":
			if _cue_card_key!="fade":
				trigger_prismatic_overdrive(0.62)
		"cast", "card_deadly_poison": trigger_rim_preset("emerald", 0.48)
		"card_defend", "card_survivor", "card_acrobatics", "card_backflip", "card_backflip_star": trigger_rim_preset("gold", 0.45)
		"hurt", "die":
			trigger_rim_preset("impact", 0.24)
			if anim_name == "die":
				_clear_all_ghosts()
				clear_active_powers()
		_: pass


# Use the additive treatment only while the primary shiv animation is playing.
var _sonic_ink: ShaderMaterial
var _sonic_previous: Material
var _sonic_bound := false

func _sync_sonic_shiv(active: bool) -> void:
	if active == _sonic_bound or not is_instance_valid(_spine_sprite):
		return
	if not _spine_sprite.has_method("get_additive_material") or not _spine_sprite.has_method("set_additive_material"):
		return
	if active:
		if not is_instance_valid(_sonic_ink):
			_sonic_ink = ShaderMaterial.new()
			_sonic_ink.shader = preload("res://gemini_silent/shaders/hakimi_sonic_ink.gdshader")
		_sonic_previous = _spine_sprite.call("get_additive_material")
		_spine_sprite.call("set_additive_material", _sonic_ink)
	else:
		if _spine_sprite.call("get_additive_material") == _sonic_ink:
			_spine_sprite.call("set_additive_material", _sonic_previous)
		_sonic_previous = null
	_sonic_bound = active


func _on_animation_started(_sprite, _state, track_entry) -> void:
	if track_entry == null:
		return
	var anim = track_entry.call("get_animation") if track_entry.has_method("get_animation") else null
	if anim == null:
		return
	var pose_name := str(anim.call("get_name")) if anim.has_method("get_name") else ""
	var aname := str(POSE_FAMILIES.get(pose_name,pose_name))
	if aname == "":
		return
	if track_entry.has_method("get_track_index") and int(track_entry.call("get_track_index")) == 0:
		_sync_sonic_shiv(aname == "card_shiv" or aname == "shiv")
	# On track 0 a new hand supersedes its predecessor, even if the clip
	# and sampled time are identical. Keep the current card's own echoes.
	if (aname.begins_with("card_") or aname in ["attack", "cast", "shiv"]) and track_entry.has_method("get_track_index") and int(track_entry.call("get_track_index")) == 0:
		for ghost in _ghost_pool:
			if bool(ghost["active"]):
				_clear_all_ghosts()
				break
		# Director-routed starts already discarded the old reaction before
		# set_animation. Cover direct starts from other mods as well.
		if aname != _stage_vfx_latched_anim and is_instance_valid(_persistent_auras):
			_persistent_auras.call("discard_reaction")
	_last_anim_name = aname
	if aname != _stage_vfx_latched_anim:
		_cue_card_key = ""
	if aname == "die" or aname.begins_with("card_"):
		_end_damage_impact()
	if aname == "hurt" or aname == "die" or aname.begins_with("react_"):
		_cancel_fullscreen_ultimate()
		if is_instance_valid(_stage_vfx) and _stage_vfx.has_method("clear_active"):
			_stage_vfx.call("clear_active")
		if aname == "die":
			clear_active_powers()
		_stage_vfx_latched_anim = ""
	elif _stage_vfx_latched_anim != "" and aname == _stage_vfx_latched_anim:
		_stage_vfx_latched_anim = ""
	else:
		_stage_vfx_latched_anim = ""
		if not (aname in ["idle_loop", "relaxed_loop", "low_health_loop"]):
			var use_fs := (_fullscreen_finisher_enabled and aname == "card_grand_finale")
			if is_instance_valid(_stage_vfx) and _stage_vfx.has_method("trigger_for_animation"):
				_stage_vfx.call("trigger_for_animation", aname, [], use_fs)
			if use_fs and is_instance_valid(_fullscreen_ult) and _fullscreen_ult.has_method("trigger_grand_finale"):
				_fullscreen_ult.call("trigger_grand_finale", [])

	if _active_card_rim_override != "":
		if aname == _active_card_rim_anim and not _active_card_rim_started and not (aname in ["idle_loop", "relaxed_loop", "low_health_loop", "hurt", "die"]):
			_active_card_rim_started = true
			if is_instance_valid(_ambient_emitter):
				_ambient_emitter.emitting = false
			trigger_rim_preset(_active_card_rim_override, _start_hold_for_rim(_active_card_rim_override))
			return
		_clear_active_card_rim_latch()

	_trigger_rim_for_anim_name(aname)


func _on_animation_event(_sprite, _state, _track_entry, event) -> void:
	if event == null:
		return
	var edata = event.call("get_data") if event.has_method("get_data") else null
	if edata == null:
		return
	var ename := str(edata.call("get_event_name")) if edata.has_method("get_event_name") else ""
	var payload := ""
	if event.has_method("get_string_value"):
		payload = str(event.call("get_string_value"))
	if payload == "" and edata.has_method("get_string_value"):
		payload = str(edata.call("get_string_value"))

	# The shared close-up poses carry a basic follow-through. Prefer a card's
	# own active stage, but keep the basic cue when the stage is unavailable.
	if ename in ["vfx_gpu_burst", "vfx_ghost_snapshot"] and _using_dedicated_cut():
		return
	if _last_anim_name=="cast" and (ename=="rim_emerald_cast" or payload.begins_with("stream_poison_droplets|")) and is_instance_valid(_persistent_auras) and _persistent_auras.call("neutral_card_cast"):return
	# These two old stream events drift past the bottle long before the next turn.
	# Do not filter real power triggers or other casts sharing the same preset.
	if _cue_card_key == "noxious_fumes" and _last_anim_name == "card_noxious_fumes" \
			and ename == "vfx_particle_burst" and payload.begins_with("stream_poison_droplets|"):
		return
	if _cue_card_key == "shockwave" and ename in ["vfx_ghost_snapshot", "vfx_particle_burst"]:
		return
	if is_instance_valid(_stage_vfx):
		if ((_cue_card_key=="dagger_throw" and _stage_vfx.has_target_arc("dagger_throw")) or _stage_vfx.rebound_live()) and ename in ["vfx_particle_burst","vfx_gpu_burst","vfx_ghost_snapshot"]:
			return
		if _last_anim_name=="card_grand_finale" and _extended_combat_vfx_enabled and _quality_tier>0 and ename in ["rim_impact_flash","vfx_particle_burst","vfx_gpu_burst","vfx_ghost_snapshot"]:
			return
	var has_rim_latch := (_active_card_rim_override != "" and _last_anim_name == _active_card_rim_anim)
	match ename:
		"rim_cyan_slash", "rim_emerald_cast", "rim_gold_ward", "rim_gold_guard", "rim_prismatic_overdrive", "rim_prismatic_burst":
			if has_rim_latch:
				trigger_rim_preset(_active_card_rim_override, _event_hold_for_rim(_active_card_rim_override))
			else:
				match ename:
					"rim_cyan_slash": trigger_rim_preset("cyan", 0.38)
					"rim_emerald_cast": trigger_rim_preset("emerald", 0.46)
					"rim_gold_ward", "rim_gold_guard": trigger_rim_preset("gold", 0.44)
					"rim_prismatic_overdrive", "rim_prismatic_burst": trigger_prismatic_overdrive(0.56)
		"rim_impact_flash":
			trigger_rim_preset("impact", 0.22)
		"vfx_ghost_snapshot":
			if is_instance_valid(_stage_vfx) and _stage_vfx.owns_motion_arc(_cue_card_key):
				return
			spawn_ghost_snapshot(payload if payload != "" else "cyan|0.78|0.52")
		"vfx_particle_burst", "vfx_gpu_burst":
			# The new braced pose brings her face through the old chest burst.
			# Keep that fallback only when the hand and heel arcs are absent.
			if (_cue_card_key == "adrenaline" and payload.begins_with("burst_card_stardust|")
					and is_instance_valid(_stage_vfx) and _stage_vfx.owns_motion_arc(_cue_card_key)):
				return
			if payload.begins_with("burst_shield_sparks|") and _using_ward_scene():
				return
			if payload != "":
				trigger_particle_burst(payload)


func confirm_escape_guard() -> void:
	if _cue_card_key == "escape_plan" and is_instance_valid(_stage_vfx):
		_stage_vfx.confirm_escape_guard()


func _using_ward_scene() -> bool:
	return (_last_anim_name == "card_defend" and _cue_card_key in ["hand_trick", "untouchable"]
			and is_instance_valid(_stage_vfx) and _stage_vfx.has_ward(_cue_card_key))

func apothecary_dose(key:String, world:Vector2) -> void:
	if key == _cue_card_key and is_instance_valid(_stage_vfx):
		_stage_vfx.apothecary_dose(key,world)

func _using_dedicated_cut() -> bool:
	return (_last_anim_name in ["card_light_strike", "card_heavy_predator", "card_combo_skewer", "card_combo_return", "card_combo_drive"]
		and is_instance_valid(_stage_vfx) and _stage_vfx.owns_motion_arc(_cue_card_key))


func _on_before_world_transforms_change(_sprite) -> void:
	if not is_instance_valid(_spine_sprite):
		return
	if _using_dedicated_cut():
		var cut_rig = _spine_sprite.call("get_skeleton")
		if is_instance_valid(cut_rig):
			for cut_name in ["vfx_back_speedlines", "vfx_smear_blade", "vfx_slash_hero", "vfx_impact_ring", "vfx_star_burst"]:
				var cut_slot = cut_rig.call("find_slot", cut_name)
				if is_instance_valid(cut_slot) and cut_slot.call("get_attachment") != null:
					cut_slot.call("set_color", Color(1., 1., 1., 0.))
	# The single dagger and confirmed bounces own their image. The
	# underlying clips retain their hand pose and fallback slots.
	if is_instance_valid(_stage_vfx) and ((_cue_card_key=="dagger_throw" and _stage_vfx.has_target_arc("dagger_throw")) or _stage_vfx.rebound_live()):
		var throw_rig=_spine_sprite.call("get_skeleton")
		if is_instance_valid(throw_rig):
			for tag in ["vfx_blade_01","vfx_impact_ring","vfx_slash_cross","vfx_slash_hero"]:
				var mark=throw_rig.call("find_slot",tag)
				if is_instance_valid(mark) and mark.call("get_attachment")!=null:
					mark.call("set_color",Color(1.,1.,1.,0.))
	# Fade shares After Image but grants dexterity to an ally, not block.
	if _cue_card_key=="fade" and _last_anim_name=="card_after_image" and is_instance_valid(_stage_vfx) and _stage_vfx.is_apothecary("fade"):
		var fade_rig = _spine_sprite.call("get_skeleton")
		if is_instance_valid(fade_rig):
			var wall = fade_rig.call("find_slot","vfx_shield_wall")
			if is_instance_valid(wall) and wall.has_method("set_color"):
				wall.call("set_color",Color(1.,1.,1.,0.))
	if _using_ward_scene():
		var skel = _spine_sprite.call("get_skeleton")
		if is_instance_valid(skel):
			for name in ["vfx_shield_wall", "vfx_shield_ring", "vfx_shield_prism", "vfx_shield_sparks"]:
				var slot = skel.call("find_slot", name)
				if is_instance_valid(slot):
					slot.call("set_color", Color(1, 1, 1, 0))
	# Older rigs can fall back to the flip. Its old draw and block slots cannot promise
	# rewards on these cards, even at low quality or with the stage disabled.
	if _last_anim_name == "card_backflip" and _cue_card_key in ["sidestep", "anticipate", "escape_plan", "speedster"]:
		var rig = _spine_sprite.call("get_skeleton")
		if is_instance_valid(rig):
			for slot_name in ["vfx_card_01", "vfx_card_02", "vfx_shield_prism", "vfx_shield_wall"]:
				var piece = rig.call("find_slot", slot_name)
				if is_instance_valid(piece) and piece.has_method("set_color"):
					piece.call("set_color", Color(1, 1, 1, 0))
	# The moon cut, shield rush and paw already have a distinct leading
	# edge. Keep the small hand smear, let Spine restore keyed colour on
	# handoff, and leave the fallback alone when no target is available.
	if is_instance_valid(_stage_vfx) and _cue_card_key not in ["suppress","assassinate"] and _stage_vfx.has_target_arc(_cue_card_key):
		var rig = _spine_sprite.call("get_skeleton")
		if is_instance_valid(rig):
			for slot_name in ["vfx_slash_hero", "vfx_slash_cross", "vfx_impact_ring", "vfx_star_burst"]:
				var part = rig.call("find_slot", slot_name)
				if is_instance_valid(part) and part.call("get_attachment") != null:
					part.call("set_color", Color(1.,1.,1.,0.))
	# Only one fan on the five shared conjuration routes. Spine reapplies
	# its keyed colours next tick. The low-quality/disabled path keeps its own fan.
	if _last_anim_name=="card_blade_dance" and is_instance_valid(_stage_vfx) and _stage_vfx.call("uses_woven_fan"):
		var rig=_spine_sprite.call("get_skeleton")
		if is_instance_valid(rig):
			for slot_name in ["vfx_blade_01","vfx_blade_02","vfx_blade_03","vfx_blade_04"]:
				var piece=rig.call("find_slot",slot_name)
				if is_instance_valid(piece) and piece.has_method("set_color"):
					piece.call("set_color",Color(1,1,1,0))
			# Both use this rig, but the turn now belongs to the two live
			# blades or to the cuff. Keep the keyed fallback on low/off.
			if _cue_card_key in ["blade_dance","up_my_sleeve"]:
				for arc_name in ["vfx_back_vortex_a","vfx_back_vortex_b"]:
					var arc_slot = rig.call("find_slot",arc_name)
					if is_instance_valid(arc_slot) and arc_slot.has_method("set_color"):
						arc_slot.call("set_color",Color(1.,1.,1.,0.))
	# Live cursor gaze smoothly eases to zero during action clips (in step_director)
	# so authored pupil aim never snaps on entry or exit.
	if not _eye_tracking_enabled and _look_current_norm.length_squared() < 0.0001:
		return
	var skel = _spine_sprite.call("get_skeleton") if _spine_sprite.has_method("get_skeleton") else null
	if skel == null:
		return
	var micro_slot = skel.call("find_slot", "face_micro_base")
	if not (micro_slot != null and micro_slot.call("get_attachment") != null):
		_look_current_norm = Vector2.ZERO
		return
	var gx := _look_current_norm.x
	var gy := _look_current_norm.y
	if absf(gx) < 0.002 and absf(gy) < 0.002:
		return
	for pair in [["eye_r_iris", 2.15, 1.15], ["eye_l_iris", 1.70, 0.95]]:
		var b = skel.call("find_bone", pair[0])
		if b != null:
			var bd = b.call("get_data")
			var bx := float(bd.call("get_x")) if bd != null else float(b.call("get_x"))
			var by := float(bd.call("get_y")) if bd != null else float(b.call("get_y"))
			b.call("set_x", clampf(float(b.call("get_x")) + gx * float(pair[1]), bx - 4.0, bx + 4.0))
			b.call("set_y", clampf(float(b.call("get_y")) + gy * float(pair[2]), by - 2.5, by + 2.5))
	for pair in [["brow_r", 0.65], ["brow_l", 0.50]]:
		var b = skel.call("find_bone", pair[0])
		if b != null:
			var bd = b.call("get_data")
			var by := float(bd.call("get_y")) if bd != null else float(b.call("get_y"))
			b.call("set_y", clampf(float(b.call("get_y")) + gy * float(pair[1]), by - 2.5, by + 2.5))


func _reset_ambient_target() -> void:
	var amb: Array = RIM_PRESETS["ambient"]
	_target_dir = amb[0]
	_target_rim = amb[1]
	_target_bounce = amb[2]
	_target_intensity = 0.0 if _quality_tier <= 0 else (0.16 if _quality_tier == 1 else float(amb[3]))
	if _rim_override_mode == "auto":
		_active_rim_preset = "ambient"


func _sample_prismatic_color(t: float) -> Color:
	var c0 := Color(0.220, 1.000, 1.000)
	var c1 := Color(1.000, 0.486, 0.973)
	var c2 := Color(1.000, 0.878, 0.459)
	var f := fposmod(t, 1.0) * 3.0
	if f < 1.0:
		return c0.lerp(c1, f)
	elif f < 2.0:
		return c1.lerp(c2, f - 1.0)
	return c2.lerp(c0, f - 2.0)


func _apply_rim_uniforms() -> void:
	if not is_instance_valid(_rim_mat):
		return
	var prism_strength := 0.0
	if _quality_tier >= 2 and (_prismatic_timer > 0.001 or _rim_override_mode == "prismatic"):
		prism_strength = 1.0 if _rim_override_mode == "prismatic" else clampf(_prismatic_timer / maxf(_prismatic_dur * 0.45, 0.05), 0.0, 1.0)
	_rim_mat.set_shader_parameter("quality_tier", _quality_tier)
	_rim_mat.set_shader_parameter("light_dir", _cur_dir)
	_rim_mat.set_shader_parameter("rim_color", _cur_rim)
	_rim_mat.set_shader_parameter("bounce_color", _cur_bounce)
	var wraith_boost := 0.0
	if _quality_tier >= 1 and is_instance_valid(_persistent_auras) and _persistent_auras.has_method("get_wraith_rim_pulse"):
		wraith_boost = float(_persistent_auras.call("get_wraith_rim_pulse"))
	_rim_mat.set_shader_parameter("rim_intensity", clampf(_cur_intensity + wraith_boost, 0.0, 1.35))
	if is_instance_valid(_persistent_auras):
		_persistent_auras.call("light_costume", _rim_mat)
	_rim_mat.set_shader_parameter("impact_flash", _visible_flash())
	_rim_mat.set_shader_parameter("flash_color", _impact_tint if _impact_fx_kind != "" else Color(1.0, 0.94, 1.0))
	_rim_mat.set_shader_parameter("prismatic_overdrive", prism_strength)
	_rim_mat.set_shader_parameter("prismatic_phase", fposmod(_prismatic_phase, TAU))


# Damage and card poses always take priority. The ward itself responds at once.
# Hold one body echo briefly, cancel it if the source expired or the next pose arrived.
func _spend_ward_echo(delta:float) -> void:
	if _ward_wait<=0.:return
	_ward_wait=maxf(0.,_ward_wait-delta)
	if _ward_wait<=0. or is_card_action_locked() or _last_anim_name!="idle_loop":return
	if _quality_tier<1 or not _persistent_auras_enabled or not is_instance_valid(_persistent_auras) or not _persistent_auras.call("ward_at_rest"):
		return
	for echo in _ghost_pool:
		if bool(echo["active"]):return
	_ward_wait=0.
	if spawn_ghost_snapshot("cyan|0.40|0.39|-139"):
		_ghost_pool[_ghost_cursor - 1]["from_ward"]=true

func _update_ghost_pool(delta: float) -> void:
	if _ghost_pool.is_empty():
		return
	var scale_x := 1.0
	if is_instance_valid(_spine_sprite) and (_spine_sprite is Node2D):
		scale_x = absf((_spine_sprite as Node2D).scale.x)
	for g in _ghost_pool:
		if not bool(g["active"]):
			continue
		var gs = g["sprite"]
		if not is_instance_valid(gs) or not (gs is Node2D):
			g["active"] = false
			continue
		var age := float(g["age"]) + delta
		var fade_sec := float(g["fade_sec"])
		g["age"] = age
		if g.get("from_ward",false) and (is_card_action_locked() or _last_anim_name!="idle_loop" or not _persistent_auras_enabled or _quality_tier<1):
			age=fade_sec
		if age >= fade_sec:
			g["active"] = false
			(gs as Node2D).visible = false
			var gst_done = gs.call("get_animation_state") if gs.has_method("get_animation_state") else null
			if gst_done != null:
				if gst_done.has_method("clear_track"):
					gst_done.call("clear_track", 0)
				elif gst_done.has_method("clear_tracks"):
					gst_done.call("clear_tracks")
			continue
		var t := clampf(age / fade_sec, 0.0, 1.0)
		var gmat: ShaderMaterial = g["mat"]
		if is_instance_valid(gmat):
			gmat.set_shader_parameter("ghost_alpha", float(g["start_alpha"]) * (1.0 - t * t))
		var move_t := clampf(age / minf(fade_sec, 0.24), 0.0, 1.0)
		(gs as Node2D).position.x = float(g["start_x"]) + float(g["drift_x"]) * (1.0 - pow(1.0 - move_t, 2.4)) * scale_x


func _is_face_micro_active() -> bool:
	if not is_instance_valid(_spine_sprite) or not _spine_sprite.has_method("get_skeleton"):
		return false
	var skel = _spine_sprite.call("get_skeleton")
	if skel == null or not skel.has_method("find_slot"):
		return false
	var micro_slot = skel.call("find_slot", "face_micro_base")
	return (micro_slot != null and micro_slot.call("get_attachment") != null)


func _process(delta: float) -> void:
	if _manual_step_mode:
		return
	step_director(delta)


func _step_damage_impact(dt: float) -> Vector2:
	if _impact_fx_kind == "":
		return Vector2.ZERO
	# The first update's delta predates the hit. Sample the same t=0 pose at
	# every frame rate, then advance recoil, ring and flash on one clock.
	if _impact_first_sample:
		_impact_first_sample = false
	else:
		_impact_fx_t += dt
	if _impact_fx_t >= _impact_fx_dur:
		_end_damage_impact()
		return Vector2.ZERO
	if is_instance_valid(_impact_canvas):
		_impact_canvas.queue_redraw()
	_step_ward()
	if _impact_fx_t >= _impact_shake_dur:
		return Vector2.ZERO
	var u := _impact_fx_t / _impact_shake_dur
	var kick := exp(-4.2 * u) * cos(u * PI * 3.5)
	return _impact_shake_dir * (_impact_shake_amp * kick)


func step_director(delta: float) -> void:
	if not is_instance_valid(_spine_sprite):
		return
	var dt: float = clampf(delta, 0.0, 0.10)

	_sync_vfx_layer_transform(_step_damage_impact(dt))
	_update_ghost_pool(dt)
	_spend_ward_echo(dt)
	if is_instance_valid(_stage_vfx) and _stage_vfx.has_method("update_stage_vfx"):
		_stage_vfx.call("update_stage_vfx", dt)
	if is_instance_valid(_persistent_auras) and _persistent_auras.has_method("update_auras"):
		_persistent_auras.call("update_auras", dt)
	var shake_req := Vector2.ZERO
	if is_instance_valid(_fullscreen_ult) and _fullscreen_ult.has_method("update_ultimate"):
		shake_req = _fullscreen_ult.call("update_ultimate", dt) as Vector2
	_apply_reversible_shake(shake_req)
	if _card_action_lock_timer > 0.0:
		_card_action_lock_timer = maxf(0.0, _card_action_lock_timer - dt)

	if _eye_tracking_enabled and _auto_track_viewport_mouse:
		var vp := get_viewport()
		if is_instance_valid(vp):
			set_look_world_pos(vp.get_mouse_position())

	if not _is_face_micro_active():
		_look_current_norm = Vector2.ZERO
	else:
		var allow_cursor_gaze := _eye_tracking_enabled and not is_card_action_locked() and _last_anim_name in ["idle_loop", "relaxed_loop", "low_health_loop"]
		var desired_look := _look_target_norm if allow_cursor_gaze else Vector2.ZERO
		var gaze_rate := 12.0 if allow_cursor_gaze else 18.0
		_look_current_norm = _look_current_norm.lerp(desired_look, 1.0 - exp(-gaze_rate * dt))

	if _cur_flash > 0.001:
		_cur_flash = maxf(0.0, _cur_flash - dt * 3.4)

	if _prismatic_timer > 0.0 or _rim_override_mode == "prismatic":
		_prismatic_phase += dt * 6.8
		if _rim_override_mode != "prismatic":
			_prismatic_timer = maxf(0.0, _prismatic_timer - dt)
		var cyc := _prismatic_phase / TAU
		_cur_rim = _sample_prismatic_color(cyc)
		_cur_bounce = _sample_prismatic_color(cyc + 0.42)
		_cur_dir = Vector3(cos(_prismatic_phase * 0.9), -sin(_prismatic_phase * 0.9) * 0.72 - 0.18, 0.34).normalized()
		if _rim_override_mode == "prismatic":
			_cur_intensity = 1.06 if _quality_tier >= 2 else (0.82 if _quality_tier == 1 else 0.0)
		elif _prismatic_timer <= 0.0:
			_reset_ambient_target()

	if _rim_override_mode == "auto" and _prismatic_timer <= 0.0:
		if _burst_hold_timer > 0.0:
			_burst_hold_timer = maxf(0.0, _burst_hold_timer - dt)
			if _burst_hold_timer <= 0.0:
				_reset_ambient_target()
		var rate := 1.0 - exp(-5.2 * dt)
		_cur_dir = _cur_dir.lerp(_target_dir, rate).normalized()
		_cur_rim = _cur_rim.lerp(_target_rim, rate)
		_cur_bounce = _cur_bounce.lerp(_target_bounce, rate)
		_cur_intensity = lerpf(_cur_intensity, _target_intensity, rate)

	_apply_rim_uniforms()


func get_fps_audit_snapshot() -> Dictionary:
	var ghost_info := []
	for g in _ghost_pool:
		var gs = g["sprite"]
		var age := float(g["age"])
		var fade_sec := float(g["fade_sec"])
		var t := clampf(age / maxf(0.001, fade_sec), 0.0, 1.0)
		var eased_a := float(g["start_alpha"]) * (1.0 - t * t) if bool(g["active"]) else 0.0
		var px := (gs as Node2D).position.x if (is_instance_valid(gs) and gs is Node2D) else 0.0
		ghost_info.append({"active": bool(g["active"]), "age": age, "eased_alpha": eased_a, "pos_x": px})

	var layer_order := []
	if is_instance_valid(_spine_sprite) and is_instance_valid(_spine_sprite.get_parent()):
		var host := _spine_sprite.get_parent()
		for ch in host.get_children():
			if is_instance_valid(ch) and ch is Node2D:
				layer_order.append({"name": ch.name, "z_index": (ch as Node2D).z_index})
	if is_instance_valid(_vfx_layer):
		for ch in _vfx_layer.get_children():
			if is_instance_valid(ch) and ch is Node2D:
				layer_order.append({"name": "HakimiVfxLayer/" + ch.name, "z_index": (ch as Node2D).z_index})

	return {
		"eye_look": [_look_current_norm.x, _look_current_norm.y],
		"rim_intensity": _cur_intensity,
		"rim_color": [_cur_rim.r, _cur_rim.g, _cur_rim.b],
		"impact_flash": _visible_flash(),
		"last_impact_kind": _last_impact_kind,
		"impact_offset": [_applied_impact_offset.x, _applied_impact_offset.y],
		"lock_timer": _card_action_lock_timer,
		"is_locked": is_card_action_locked(),
		"applied_shake": [_applied_shake_offset.x, _applied_shake_offset.y],
		"layer60_offset": [_fullscreen_ult_layer.offset.x, _fullscreen_ult_layer.offset.y] if is_instance_valid(_fullscreen_ult_layer) else [0.0, 0.0],
		"ghost_pool": ghost_info,
		"stage_vfx": _stage_vfx.call("get_debug_state") if (is_instance_valid(_stage_vfx) and _stage_vfx.has_method("get_debug_state")) else {},
		"persistent_auras": _persistent_auras.call("get_debug_state") if (is_instance_valid(_persistent_auras) and _persistent_auras.has_method("get_debug_state")) else {},
		"fullscreen_ult": _fullscreen_ult.call("get_debug_state") if (is_instance_valid(_fullscreen_ult) and _fullscreen_ult.has_method("get_debug_state")) else {},
		"layer_order": layer_order,
	}


func _exit_tree() -> void:
	_sync_sonic_shiv(false)
	# Only undo our own material. Never overwrite a replacement skin's new material.
	if is_instance_valid(_spine_sprite) and is_instance_valid(_rim_mat) and _spine_sprite.has_method("get_normal_material"):
		if _spine_sprite.call("get_normal_material") == _rim_mat:
			_spine_sprite.call("set_normal_material", _previous_rim)
	_previous_rim = null
	_clear_all_ghosts()
	_end_damage_impact()
	if _applied_impact_offset != Vector2.ZERO:
		_sync_vfx_layer_transform()
	_clear_active_card_rim_latch()
	_cancel_fullscreen_ultimate()
	for layer in [_aura_zone_c_layer, _stage_vfx_back, _aura_zone_a_layer, _aura_zone_b_layer, _stage_vfx_front, _ghost_layer, _vfx_layer, _fullscreen_ult_layer]:
		if is_instance_valid(layer):
			layer.queue_free()
	for ctrl in [_stage_vfx, _persistent_auras, _fullscreen_ult]:
		if is_instance_valid(ctrl):
			ctrl.queue_free()
	_aura_zone_c_layer = null
	_stage_vfx_back = null
	_aura_zone_a_layer = null
	_worn_layer = null
	_aura_zone_b_layer = null
	_stage_vfx_front = null
	_impact_canvas = null
	_ghost_layer = null
	_vfx_layer = null
	_fullscreen_ult_layer = null
	_stage_vfx = null
	_persistent_auras = null
	_fullscreen_ult = null
	_particles_root = null
	_ambient_emitter = null
	_ghost_pool.clear()
	_particle_emitters.clear()
	_add_canvas_mat = null
	_visuals = null
	_spine_sprite = null
	_rim_mat = null

func notify_power_cast(card_id:String) -> void:
	if _persistent_auras_enabled and _quality_tier>0 and is_instance_valid(_persistent_auras):
		# Keep the status clock. Only suppress the duplicate rear fan
		# if this play already owns the foreground and ground print.
		var ink_fan:bool = card_id.strip_edges().to_lower()=="fan_of_knives" and is_instance_valid(_stage_vfx) and _stage_vfx.owns_motion_arc("fan_of_knives")
		_persistent_auras.call("notify_power_cast",card_id,ink_fan)

func set_party_layout(rear_gap:float,front_gap:float) -> void:
	if is_instance_valid(_stage_vfx):
		_stage_vfx.set_party_seats(rear_gap,front_gap)
	if is_instance_valid(_persistent_auras):
		_persistent_auras.call("set_party_layout",rear_gap,front_gap)

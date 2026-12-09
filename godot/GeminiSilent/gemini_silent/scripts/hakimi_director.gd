extends Node
## HakimiDirector (Gate #2C v2 Flagship Production)
## Drives:
##  1) 360-degree normal-assisted cel rim-light ShaderMaterial on SpineSprite.normal_material
##     with Steam Deck 3-tier quality presets (Low=0 / Med=1 / High=2) + `rim_prismatic_overdrive`
##  2) Real-time `HakimiVfxLayer` holographic afterimage clone pool (4 lightweight SpineSprite
##     clones sharing `skeleton_data_res` with zero extra atlas VRAM, `z_index = -1..-4`)
##     responding to Spine event `vfx_ghost_snapshot` (`cyan` / `violet` / `magenta` / `gold`)
##  3) 5 cross-platform `CPUParticles2D` burst emitters (OpenGL 3.3 Compatibility & Forward+ safe)
##     responding to Spine event `vfx_particle_burst` (and alias `vfx_gpu_burst`) + subtle
##     Tier-2 `idle_loop` starlight motes
##  4) Data-driven 92-card Silent Action & Rim-Light Routing (`res://gemini_silent/data/card_action_routes.json`)
##     via `resolve_card_route(card_id)` & `trigger_card_action(card_id)` with active-card rim override
##     latch (prevents shared Spine animations' baked mid-animation `rim_*` events from clobbering
##     custom per-card rim presets), smooth return to `idle_loop`, and 0.30s overwrite protection
##  5) Optional real-time Live2D eye-tracking (strictly active ONLY while System 1
##     `face_micro_base` is attached; hard-clamped relative to setup pose; auto-zeroes on System 2)
##
## Strictly enforces `is_instance_valid()`, `_exit_tree()` cleanup, and `"affects_gameplay": false`!

const RIM_MATERIAL_PATH := "res://gemini_silent/shaders/hakimi_rim_light.tres"
const GHOST_MATERIAL_PATH := "res://gemini_silent/shaders/hakimi_ghost_holo.tres"
const CARD_ROUTES_PATH := "res://gemini_silent/data/card_action_routes.json"
const VALID_CARD_RIMS := ["cyan", "emerald", "gold", "prismatic"]

# Archetype lighting presets: [light_dir, rim_color, bounce_color, peak_intensity, flash]
const RIM_PRESETS := {
	"ambient":   [Vector3(0.45, -0.78, 0.42),  Color(0.54, 0.72, 1.00), Color(0.68, 0.44, 1.00), 0.26, 0.0],
	"neutral":   [Vector3(0.45, -0.78, 0.42),  Color(0.54, 0.72, 1.00), Color(0.68, 0.44, 1.00), 0.00, 0.0],
	"cyan":      [Vector3(0.94, -0.12, 0.32),  Color(0.22, 0.94, 1.00), Color(0.66, 0.36, 1.00), 1.18, 0.0],
	"emerald":   [Vector3(-0.78, 0.56, 0.28),  Color(0.18, 1.00, 0.62), Color(0.78, 0.34, 1.00), 1.22, 0.0],
	"gold":      [Vector3(0.05, -0.94, 0.34),  Color(1.00, 0.88, 0.46), Color(0.82, 0.48, 1.00), 1.16, 0.0],
	"impact":    [Vector3(0.85, -0.25, 0.46),  Color(1.00, 0.92, 1.00), Color(0.76, 0.42, 1.00), 1.30, 0.68],
	"prismatic": [Vector3(0.92, -0.22, 0.32),  Color(0.22, 1.00, 1.00), Color(1.00, 0.49, 0.97), 1.06, 0.0],
}

# Holographic afterimage ghost color presets matching afterimage.png
const GHOST_PRESETS := {
	"cyan":    {"top": Color(0.486, 1.000, 1.000), "bot": Color(0.180, 0.659, 1.000), "boost": 1.16},
	"violet":  {"top": Color(0.761, 0.651, 1.000), "bot": Color(0.482, 0.380, 1.000), "boost": 1.16},
	"magenta": {"top": Color(1.000, 0.612, 0.980), "bot": Color(0.851, 0.275, 0.937), "boost": 1.18},
	"gold":    {"top": Color(1.000, 0.976, 0.820), "bot": Color(1.000, 0.855, 0.560), "boost": 1.14},
}

# Canonical Phase 1 card ID -> Spine card animation name
const CARD_ANIM_MAP := {
	"strike": "card_strike",
	"strike_silent": "card_strike",
	"strikesilent": "card_strike",
	"defend": "card_defend",
	"defend_silent": "card_defend",
	"defendsilent": "card_defend",
	"neutralize": "card_neutralize",
	"survivor": "card_survivor",
	"shiv": "card_shiv",
	"blade_dance": "card_blade_dance",
	"bladedance": "card_blade_dance",
	"deadly_poison": "card_deadly_poison",
	"deadlypoison": "card_deadly_poison",
	"acrobatics": "card_acrobatics",
	"backflip": "card_backflip",
	"after_image": "card_after_image",
	"afterimage": "card_after_image",
}

# Safe built-in fallback routes for the 10 sealed Phase 1 cards if card_action_routes.json is ever unavailable
const FALLBACK_PHASE1_ROUTES := {
	"strike_silent": {"anim": "card_strike", "rim": "cyan"},
	"defend_silent": {"anim": "card_defend", "rim": "gold"},
	"neutralize": {"anim": "card_neutralize", "rim": "cyan"},
	"survivor": {"anim": "card_survivor", "rim": "gold"},
	"shiv": {"anim": "card_shiv", "rim": "cyan"},
	"blade_dance": {"anim": "card_blade_dance", "rim": "prismatic"},
	"deadly_poison": {"anim": "card_deadly_poison", "rim": "emerald"},
	"acrobatics": {"anim": "card_acrobatics", "rim": "gold"},
	"backflip": {"anim": "card_backflip", "rim": "gold"},
	"afterimage": {"anim": "card_after_image", "rim": "prismatic"},
}
const FALLBACK_PHASE1_ALIASES := {
	"strike": "strike_silent",
	"defend": "defend_silent",
	"after_image": "afterimage",
}

const GHOST_POOL_SIZE := 4

var _visuals: Node = null
var _spine_sprite: Node = null
var _rim_mat: ShaderMaterial = null
var _quality_tier: int = 2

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

var _rim_override_mode: String = "auto"  # "auto" | "neutral" | "cyan" | "emerald" | "gold" | "prismatic"
var _burst_hold_timer: float = 0.0
var _card_action_lock_until: float = 0.0
var _last_anim_name: String = "idle_loop"

# Module B-1: Data-driven 92-card route cache + active-card rim override latch
var _card_routes_loaded: bool = false
var _card_routes: Dictionary = {}          # canonical & alias keys -> {"anim": String, "rim": String}
var _card_routes_compact: Dictionary = {}  # underscore-stripped keys -> {"anim": String, "rim": String}
var _canonical_route_count: int = 0
var _active_card_rim_override: String = ""
var _active_card_rim_anim: String = ""
var _active_card_rim_started: bool = false
var _active_rim_preset: String = "ambient"

# Real-time Live2D Eye-Tracking state (strictly yields during System 2 full-face emotions!)
var _eye_tracking_enabled: bool = false
var _look_target_norm: Vector2 = Vector2.ZERO
var _look_current_norm: Vector2 = Vector2.ZERO
var _auto_track_viewport_mouse: bool = false

# HakimiVfxLayer: 4-clone holographic afterimage pool (placed BEFORE SpineSprite in tree order, z_index=0 -> always in front of room BG & behind Hakimi!) + 5 CPUParticles2D bursts
var _ghost_layer: Node2D = null
var _vfx_layer: Node2D = null
var _particles_root: Node2D = null
var _ghost_pool: Array[Dictionary] = []
var _ghost_cursor: int = 0
var _particle_emitters: Dictionary = {}  # id -> {"node": CPUParticles2D, "base_amount": int}
var _ambient_emitter: CPUParticles2D = null
var _add_canvas_mat: CanvasItemMaterial = null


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


func _attach_rim_material() -> void:
	if not is_instance_valid(_spine_sprite):
		return
	if _rim_mat == null and ResourceLoader.exists(RIM_MATERIAL_PATH):
		var loaded = ResourceLoader.load(RIM_MATERIAL_PATH)
		if loaded is ShaderMaterial:
			_rim_mat = loaded.duplicate() as ShaderMaterial
	if is_instance_valid(_rim_mat):
		_rim_mat.set_shader_parameter("quality_tier", _quality_tier)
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

	# Dedicated GhostLayer inserted immediately BEFORE _spine_sprite at z_index=0
	# so translucent clones ALWAYS render in front of room/stage background and cleanly BEHIND Hakimi!
	_ghost_layer = Node2D.new()
	_ghost_layer.name = "HakimiGhostLayer"
	_ghost_layer.z_index = 0
	host.add_child(_ghost_layer)
	if _spine_sprite.get_parent() == host:
		host.move_child(_ghost_layer, _spine_sprite.get_index())

	_vfx_layer = Node2D.new()
	_vfx_layer.name = "HakimiVfxLayer"
	host.add_child(_vfx_layer)

	# 1) Pre-instantiate 4 lightweight SpineSprite holographic afterimage clones (shared skeleton_data_res)
	var skel_data = _spine_sprite.get("skeleton_data_res")
	var base_ghost_mat: ShaderMaterial = null
	if ResourceLoader.exists(GHOST_MATERIAL_PATH):
		var gm = ResourceLoader.load(GHOST_MATERIAL_PATH)
		if gm is ShaderMaterial:
			base_ghost_mat = gm

	_ghost_pool.clear()
	if skel_data != null and is_instance_valid(skel_data):
		for i in range(GHOST_POOL_SIZE):
			var gs = ClassDB.instantiate("SpineSprite")
			if gs == null:
				break
			gs.name = "GhostClone_%d" % (i + 1)
			gs.set("skeleton_data_res", skel_data)
			if gs.has_method("set_update_mode"):
				gs.call("set_update_mode", 2)  # Manual update only on snapshot!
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
				"sprite": gs,
				"mat": gmat,
				"active": false,
				"age": 0.0,
				"fade_sec": 0.45,
				"start_alpha": 0.76,
				"start_x": 0.0,
				"drift_x": -24.0,
			})

	# 2) Build 5 CPUParticles2D burst emitters + gentle idle ambient stardust (OpenGL 3.3 & Forward+ safe)
	_particles_root = Node2D.new()
	_particles_root.name = "ParticlesRoot"
	_particles_root.z_index = 6
	_vfx_layer.add_child(_particles_root)

	_add_canvas_mat = CanvasItemMaterial.new()
	_add_canvas_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var tex_star := _make_star4_texture(32)
	var tex_needle := _make_needle_texture(24, 8)
	var tex_bubble := _make_bubble_texture(28)
	var tex_mote := _make_star4_texture(24)
	var tex_shard := _make_shard_texture(28, 16)

	_register_burst_emitter(
		"burst_starlight_prismatic", tex_star, 26, 0.56, 0.35,
		CPUParticles2D.EMISSION_SHAPE_SPHERE, 115.0, Vector2.ZERO,
		Vector2(0.0, -1.0), 180.0, 130.0, 380.0, Vector2(0.0, 110.0),
		0.30, 0.78, 0.0, 0.0, 0.0,
		[Color(0.973, 0.988, 1.0, 0.85), Color(0.220, 1.0, 1.0, 0.76), Color(1.0, 0.486, 0.973, 0.68), Color(1.0, 0.878, 0.459, 0.45), Color(1.0, 0.486, 0.973, 0.0)]
	)

	_register_burst_emitter(
		"burst_shield_sparks", tex_needle, 32, 0.38, 0.32,
		CPUParticles2D.EMISSION_SHAPE_SPHERE, 22.0, Vector2.ZERO,
		Vector2(0.65, -0.75), 78.0, 220.0, 560.0, Vector2(0.0, 480.0),
		0.55, 1.25, 0.0, 0.0, 0.0,
		[Color(1.0, 0.968, 0.839, 1.0), Color(1.0, 0.878, 0.459, 0.95), Color(1.0, 0.482, 0.161, 0.82), Color(0.902, 0.180, 0.302, 0.45), Color(0.902, 0.180, 0.302, 0.0)]
	)

	_register_burst_emitter(
		"stream_poison_droplets", tex_bubble, 18, 0.68, 0.35,
		CPUParticles2D.EMISSION_SHAPE_RECTANGLE, 0.0, Vector2(85.0, 95.0),
		Vector2(0.25, -0.95), 62.0, 55.0, 175.0, Vector2(0.0, -75.0),
		0.22, 0.52, 0.0, 0.0, 0.0,
		[Color(0.680, 1.0, 0.860, 0.64), Color(0.180, 1.0, 0.620, 0.58), Color(0.549, 0.580, 0.878, 0.40), Color(1.0, 0.486, 0.973, 0.0)]
	)

	_register_burst_emitter(
		"burst_card_stardust", tex_mote, 42, 0.74, 0.36,
		CPUParticles2D.EMISSION_SHAPE_SPHERE, 110.0, Vector2.ZERO,
		Vector2(0.0, -1.0), 180.0, 80.0, 260.0, Vector2(0.0, -45.0),
		0.36, 0.98, 90.0, 160.0, 0.0,
		[Color(1.0, 0.961, 0.761, 1.0), Color(1.0, 0.878, 0.459, 0.95), Color(1.0, 0.486, 0.973, 0.78), Color(0.549, 0.580, 0.878, 0.0)]
	)

	_register_burst_emitter(
		"burst_shatter_shards", tex_shard, 30, 0.48, 0.34,
		CPUParticles2D.EMISSION_SHAPE_SPHERE, 26.0, Vector2.ZERO,
		Vector2(0.85, -0.15), 95.0, 200.0, 520.0, Vector2(0.0, 320.0),
		0.48, 1.25, 0.0, 0.0, 440.0,
		[Color(0.973, 0.988, 1.0, 1.0), Color(0.220, 1.0, 1.0, 0.95), Color(0.902, 0.180, 0.302, 0.80), Color(0.478, 0.125, 0.431, 0.0)]
	)

	# Ultra-gentle idle ambient starlight motes (Tier 2 ONLY, subtle atmospheric sparkle)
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
	var amb_grad := Gradient.new()
	amb_grad.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	amb_grad.colors = PackedColorArray([
		Color(0.55, 0.75, 1.0, 0.0),
		Color(0.55, 0.88, 1.0, 0.38),
		Color(1.0, 0.65, 0.96, 0.30),
		Color(1.0, 0.88, 0.50, 0.0),
	])
	_ambient_emitter.color_ramp = amb_grad
	_ambient_emitter.emitting = (_quality_tier >= 2)
	_particles_root.add_child(_ambient_emitter)

	_sync_vfx_layer_transform()


func _register_burst_emitter(
	id: String,
	tex: Texture2D,
	base_amount: int,
	lifetime_sec: float,
	randomness: float,
	shape: CPUParticles2D.EmissionShape,
	sphere_r: float,
	rect_ext: Vector2,
	dir: Vector2,
	spread_deg: float,
	vel_min: float,
	vel_max: float,
	grav: Vector2,
	scale_min: float,
	scale_max: float,
	tan_min: float,
	tan_max: float,
	ang_vel: float,
	colors: Array[Color]
) -> void:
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

	var grad := Gradient.new()
	var n := colors.size()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in range(n):
		offs.append(float(i) / float(max(1, n - 1)))
		cols.append(colors[i])
	grad.offsets = offs
	grad.colors = cols
	p.color_ramp = grad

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
			var core := clampf((0.92 - d) / 0.72, 0.0, 1.0)
			var halo := exp(-r * r * 5.2) * 0.55
			var a := clampf(core + halo, 0.0, 1.0)
			if r >= 0.96 or a < 0.02:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _make_needle_texture(w: int, h: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var hx := float(w - 1) * 0.5
	var hy := float(h - 1) * 0.5
	for y in range(h):
		for x in range(w):
			var nx := absf((float(x) - hx) / maxf(1.0, hx))
			var ny := absf((float(y) - hy) / maxf(1.0, hy))
			var d := nx * nx + ny * ny * 1.15
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a
			if a < 0.02:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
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
			var ring := exp(-pow((r - 0.68) / 0.16, 2.0)) * 0.95
			var fill := clampf(1.0 - r, 0.0, 1.0) * 0.25
			var spec := exp(-pow(sqrt(pow(dx + 0.28, 2.0) + pow(dy + 0.28, 2.0)) / 0.20, 2.0)) * 0.85
			var a := clampf(ring + fill + spec, 0.0, 1.0)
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
			var d := nx + ny
			var a := clampf((0.92 - d) / 0.22, 0.0, 1.0)
			if a < 0.02:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _sync_vfx_layer_transform() -> void:
	if not is_instance_valid(_spine_sprite) or not (_spine_sprite is Node2D):
		return
	var s2d := _spine_sprite as Node2D
	if is_instance_valid(_particles_root):
		_particles_root.position = s2d.position
		_particles_root.rotation = s2d.rotation
		_particles_root.scale = s2d.scale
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
	# Tier 0 (Low): 0 ghosts, 0 particles (pure original art!)
	# Tier 1 (Med): up to 2 ghosts, 50% particles
	# Tier 2 (High): up to 4 ghosts, 100% particles + ambient idle stardust + prismatic overdrive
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


func _clear_all_ghosts() -> void:
	for g in _ghost_pool:
		g["active"] = false
		var gs = g["sprite"]
		if is_instance_valid(gs) and (gs is Node2D):
			(gs as Node2D).visible = false


func set_quality_tier(tier: int) -> void:
	_quality_tier = clampi(tier, 0, 2)
	if is_instance_valid(_rim_mat):
		_rim_mat.set_shader_parameter("quality_tier", _quality_tier)
	_reset_ambient_target()
	_apply_quality_to_vfx()
	_apply_rim_uniforms()


func get_quality_tier() -> int:
	return _quality_tier


func set_rim_override(mode: String) -> void:
	var m := mode.to_lower()
	if m in ["auto", "neutral", "cyan", "emerald", "gold", "prismatic"]:
		_rim_override_mode = m
		if m == "prismatic":
			_prismatic_timer = 999.0
			_prismatic_dur = 0.56
			_active_rim_preset = "prismatic"
			var p: Array = RIM_PRESETS["prismatic"]
			_cur_dir = p[0]
			_cur_rim = p[1]
			_cur_bounce = p[2]
			_cur_intensity = float(p[3])
			_cur_flash = 0.0
		elif m != "auto":
			_prismatic_timer = 0.0
			_active_rim_preset = m
			var p: Array = RIM_PRESETS[m]
			_cur_dir = p[0]
			_cur_rim = p[1]
			_cur_bounce = p[2]
			_cur_intensity = float(p[3])
			_cur_flash = 0.0
			_target_dir = p[0]
			_target_rim = p[1]
			_target_bounce = p[2]
			_target_intensity = float(p[3])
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
	_cur_dir = p[0]
	_cur_rim = p[1]
	_cur_bounce = p[2]
	_cur_intensity = float(p[3])
	_cur_flash = maxf(_cur_flash, float(p[4]))
	_target_dir = p[0]
	_target_rim = p[1]
	_target_bounce = p[2]
	_target_intensity = float(p[3])
	_burst_hold_timer = maxf(_burst_hold_timer, hold_sec)
	_apply_rim_uniforms()


func trigger_prismatic_overdrive(duration_sec: float = 0.56) -> void:
	if _rim_override_mode != "auto" or _quality_tier <= 0:
		return
	_prismatic_dur = maxf(0.15, duration_sec)
	_prismatic_timer = _prismatic_dur
	_active_rim_preset = "prismatic"
	var p: Array = RIM_PRESETS["prismatic"]
	_cur_dir = p[0]
	_cur_rim = p[1]
	_cur_bounce = p[2]
	_cur_intensity = 1.06 if _quality_tier >= 2 else 0.86
	_target_dir = p[0]
	_target_rim = p[1]
	_target_bounce = p[2]
	_target_intensity = _cur_intensity
	_burst_hold_timer = maxf(_burst_hold_timer, _prismatic_dur)
	_apply_rim_uniforms()


func spawn_ghost_snapshot(payload: String = "cyan|0.78|0.52") -> bool:
	if _quality_tier <= 0 or _ghost_pool.is_empty():
		return false
	if not is_instance_valid(_spine_sprite) or not (_spine_sprite is Node2D):
		return false

	var max_ghosts := 2 if _quality_tier == 1 else GHOST_POOL_SIZE
	max_ghosts = mini(max_ghosts, _ghost_pool.size())
	if max_ghosts <= 0:
		return false

	# Parse "<preset>|<start_alpha>|<fade_sec>[|<drift_x>]" (accepts "|" or ":" delimiters & bare "<preset>")
	var sep := "|" if payload.contains("|") else ":"
	var parts := payload.strip_edges().split(sep, false)
	var preset_key := parts[0].to_lower() if parts.size() >= 1 else "cyan"
	if not GHOST_PRESETS.has(preset_key):
		preset_key = "cyan"
	var start_alpha := float(parts[1]) if parts.size() >= 2 else 0.78
	var fade_sec := float(parts[2]) if parts.size() >= 3 else 0.52
	var drift_x := float(parts[3]) if parts.size() >= 4 else -24.0

	# Query live animation name & exact track_time from main SpineSprite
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

	var slot_idx := _ghost_cursor % max_ghosts
	_ghost_cursor += 1
	var g: Dictionary = _ghost_pool[slot_idx]
	var gs = g["sprite"]
	if not is_instance_valid(gs):
		return false

	var s2d := _spine_sprite as Node2D
	var gs2d := gs as Node2D
	gs2d.position = s2d.position
	gs2d.rotation = s2d.rotation
	gs2d.scale = s2d.scale
	# Keep newest clone cleanly on top of older clones inside _ghost_layer (still strictly behind real Hakimi!)
	if is_instance_valid(_ghost_layer) and gs.get_parent() == _ghost_layer:
		_ghost_layer.move_child(gs, _ghost_layer.get_child_count() - 1)
	# CRITICAL: visible MUST be true BEFORE update_skeleton(0.0) (SpineSprite early-outs when hidden!)
	gs2d.visible = true

	var gskel = gs.call("get_skeleton") if gs.has_method("get_skeleton") else null
	if gskel != null and gskel.has_method("set_to_setup_pose"):
		gskel.call("set_to_setup_pose")

	var gst = gs.call("get_animation_state") if gs.has_method("get_animation_state") else null
	if gst != null:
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

	# Optional Spine coordinates "x,y" (+Y up -> Godot -Y)
	var pos := Vector2(180.0, -480.0)
	if parts.size() >= 2:
		var xy := parts[1].split(",", false)
		if xy.size() >= 2:
			pos = Vector2(float(xy[0]), -float(xy[1]))
	var scale_mult := float(parts[2]) if parts.size() >= 3 else 1.0
	scale_mult = clampf(scale_mult, 0.35, 2.2)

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
	var nx := clampf(delta.x / 320.0, -1.0, 1.0)
	var ny := clampf(-delta.y / 260.0, -1.0, 1.0)
	_look_target_norm = Vector2(nx, ny)


func is_card_action_locked() -> bool:
	var now_sec := float(Time.get_ticks_msec()) * 0.001
	return now_sec < _card_action_lock_until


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
				var routes_dict: Dictionary = parsed["routes"]
				for raw_key in routes_dict.keys():
					var key := str(raw_key).strip_edges().to_lower()
					var entry = routes_dict[raw_key]
					if key == "" or not (entry is Dictionary):
						continue
					var anim_val := str(entry.get("anim", "")).strip_edges()
					var rim_val := str(entry.get("rim", "")).strip_edges().to_lower()
					if anim_val == "":
						continue
					if not (rim_val in VALID_CARD_RIMS):
						rim_val = _default_rim_for_anim_name(anim_val)
					var route := {"anim": anim_val, "rim": rim_val}
					_card_routes[key] = route
					_card_routes_compact[key.replace("_", "")] = route
					_canonical_route_count += 1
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
		"attack", "card_strike", "card_neutralize", "card_shiv":
			return "cyan"
		"card_blade_dance", "card_after_image":
			return "prismatic"
		"cast", "card_deadly_poison":
			return "emerald"
		"card_defend", "card_survivor", "card_acrobatics", "card_backflip":
			return "gold"
		"hurt", "die":
			return "impact"
		_:
			return ""


func _start_hold_for_rim(rim_preset: String) -> float:
	match rim_preset:
		"cyan":
			return 0.40
		"prismatic":
			return 0.62
		"emerald":
			return 0.48
		"gold":
			return 0.45
		"impact":
			return 0.24
		_:
			return 0.42


func _event_hold_for_rim(rim_preset: String) -> float:
	match rim_preset:
		"cyan":
			return 0.38
		"prismatic":
			return 0.56
		"emerald":
			return 0.46
		"gold":
			return 0.44
		"impact":
			return 0.22
		_:
			return 0.40


func _clear_active_card_rim_latch() -> void:
	_active_card_rim_override = ""
	_active_card_rim_anim = ""
	_active_card_rim_started = false


func trigger_card_action(card_id: String) -> bool:
	if not is_instance_valid(_spine_sprite):
		return false
	var route := resolve_card_route(card_id)
	var anim_name := str(route.get("anim", ""))
	if anim_name == "":
		return false
	if not _spine_sprite.has_method("get_animation_state"):
		return false
	var state = _spine_sprite.call("get_animation_state")
	if state == null:
		return false

	var skel = _spine_sprite.call("get_skeleton") if _spine_sprite.has_method("get_skeleton") else null
	if skel != null:
		var data = skel.call("get_data")
		if data != null and data.has_method("find_animation"):
			if data.call("find_animation", anim_name) == null:
				return false

	var routed_rim := str(route.get("rim", "")).strip_edges().to_lower()
	var default_rim := _default_rim_for_anim_name(anim_name)
	if routed_rim in VALID_CARD_RIMS and routed_rim != default_rim:
		_active_card_rim_override = routed_rim
		_active_card_rim_anim = anim_name
		_active_card_rim_started = false
	else:
		_clear_active_card_rim_latch()

	_last_anim_name = anim_name
	state.call("set_animation", anim_name, false, 0)
	state.call("add_animation", "idle_loop", 0.0, true, 0)
	_card_action_lock_until = float(Time.get_ticks_msec()) * 0.001 + 0.30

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
		"attack", "card_strike", "card_neutralize", "card_shiv":
			trigger_rim_preset("cyan", 0.40)
		"card_blade_dance", "card_after_image":
			trigger_prismatic_overdrive(0.62)
		"cast", "card_deadly_poison":
			trigger_rim_preset("emerald", 0.48)
		"card_defend", "card_survivor", "card_acrobatics", "card_backflip":
			trigger_rim_preset("gold", 0.45)
		"hurt", "die":
			trigger_rim_preset("impact", 0.24)
			if anim_name == "die":
				_clear_all_ghosts()
		_:
			pass


func _on_animation_started(_sprite, _state, track_entry) -> void:
	if track_entry == null:
		return
	var anim = track_entry.call("get_animation") if track_entry.has_method("get_animation") else null
	if anim == null:
		return
	var aname := str(anim.call("get_name")) if anim.has_method("get_name") else ""
	if aname == "":
		return
	_last_anim_name = aname

	# Preserve active-card rim override for the exact animation started by trigger_card_action;
	# cleanly clear latch whenever transitioning to idle/relaxed/low_health/hurt/die or another anim.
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

	# Active-card rim override latch: keep custom per-card b1_rim_preset intact when shared
	# sealed Spine animations emit hardcoded mid-animation rim_* events (never overrides impact).
	var has_rim_latch := (_active_card_rim_override != "" and _last_anim_name == _active_card_rim_anim)

	match ename:
		"rim_cyan_slash", "rim_emerald_cast", "rim_gold_ward", "rim_gold_guard", "rim_prismatic_overdrive", "rim_prismatic_burst":
			if has_rim_latch:
				trigger_rim_preset(_active_card_rim_override, _event_hold_for_rim(_active_card_rim_override))
			else:
				match ename:
					"rim_cyan_slash":
						trigger_rim_preset("cyan", 0.38)
					"rim_emerald_cast":
						trigger_rim_preset("emerald", 0.46)
					"rim_gold_ward", "rim_gold_guard":
						trigger_rim_preset("gold", 0.44)
					"rim_prismatic_overdrive", "rim_prismatic_burst":
						trigger_prismatic_overdrive(0.56)
		"rim_impact_flash":
			trigger_rim_preset("impact", 0.22)
		"vfx_ghost_snapshot":
			spawn_ghost_snapshot(payload if payload != "" else "cyan|0.78|0.52")
		"vfx_particle_burst", "vfx_gpu_burst":
			if payload != "":
				trigger_particle_burst(payload)


func _on_before_world_transforms_change(_sprite) -> void:
	if not is_instance_valid(_spine_sprite):
		return
	if not _eye_tracking_enabled and _look_current_norm.length_squared() < 0.0001:
		return
	var skel = _spine_sprite.call("get_skeleton") if _spine_sprite.has_method("get_skeleton") else null
	if skel == null:
		return

	var micro_slot = skel.call("find_slot", "face_micro_base")
	var micro_active := (micro_slot != null and micro_slot.call("get_attachment") != null)
	if not micro_active:
		_look_current_norm = Vector2.ZERO
		return

	var gx := _look_current_norm.x
	var gy := _look_current_norm.y
	if absf(gx) < 0.002 and absf(gy) < 0.002:
		return

	# Hard-clamped iris travel relative to setup pose data (R51-D5 zero empty-track drift)
	var b_ir = skel.call("find_bone", "eye_r_iris")
	if b_ir != null:
		var bd = b_ir.call("get_data")
		var bx := float(bd.call("get_x")) if bd != null else float(b_ir.call("get_x"))
		var by := float(bd.call("get_y")) if bd != null else float(b_ir.call("get_y"))
		b_ir.call("set_x", clampf(float(b_ir.call("get_x")) + gx * 2.15, bx - 4.0, bx + 4.0))
		b_ir.call("set_y", clampf(float(b_ir.call("get_y")) + gy * 1.15, by - 2.5, by + 2.5))
	var b_il = skel.call("find_bone", "eye_l_iris")
	if b_il != null:
		var bd = b_il.call("get_data")
		var bx := float(bd.call("get_x")) if bd != null else float(b_il.call("get_x"))
		var by := float(bd.call("get_y")) if bd != null else float(b_il.call("get_y"))
		b_il.call("set_x", clampf(float(b_il.call("get_x")) + gx * 1.70, bx - 4.0, bx + 4.0))
		b_il.call("set_y", clampf(float(b_il.call("get_y")) + gy * 0.95, by - 2.5, by + 2.5))

	var b_br = skel.call("find_bone", "brow_r")
	if b_br != null:
		var bd = b_br.call("get_data")
		var by := float(bd.call("get_y")) if bd != null else float(b_br.call("get_y"))
		b_br.call("set_y", clampf(float(b_br.call("get_y")) + gy * 0.65, by - 2.5, by + 2.5))
	var b_bl = skel.call("find_bone", "brow_l")
	if b_bl != null:
		var bd = b_bl.call("get_data")
		var by := float(bd.call("get_y")) if bd != null else float(b_bl.call("get_y"))
		b_bl.call("set_y", clampf(float(b_bl.call("get_y")) + gy * 0.50, by - 2.5, by + 2.5))


func _reset_ambient_target() -> void:
	var amb: Array = RIM_PRESETS["ambient"]
	_target_dir = amb[0]
	_target_rim = amb[1]
	_target_bounce = amb[2]
	_target_intensity = 0.0 if _quality_tier <= 0 else (0.16 if _quality_tier == 1 else float(amb[3]))
	if _rim_override_mode == "auto":
		_active_rim_preset = "ambient"


func _sample_prismatic_color(t: float) -> Color:
	var c0 := Color(0.220, 1.000, 1.000)  # Neon Cyan
	var c1 := Color(1.000, 0.486, 0.973)  # Hot Lilac-Magenta
	var c2 := Color(1.000, 0.878, 0.459)  # Star Gold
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
	_rim_mat.set_shader_parameter("rim_intensity", _cur_intensity)
	_rim_mat.set_shader_parameter("impact_flash", _cur_flash)
	_rim_mat.set_shader_parameter("prismatic_overdrive", prism_strength)
	_rim_mat.set_shader_parameter("prismatic_phase", fposmod(_prismatic_phase, TAU))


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
		if age >= fade_sec:
			g["active"] = false
			(gs as Node2D).visible = false
			continue
		var t := clampf(age / fade_sec, 0.0, 1.0)
		var eased_alpha := float(g["start_alpha"]) * (1.0 - t * t)
		var gmat: ShaderMaterial = g["mat"]
		if is_instance_valid(gmat):
			gmat.set_shader_parameter("ghost_alpha", eased_alpha)
		# Smooth ease-out horizontal fan separation (reaches full drift_x within ~0.24s, crisp staggered echelon!)
		var move_t := clampf(age / minf(fade_sec, 0.24), 0.0, 1.0)
		var eased_move := 1.0 - pow(1.0 - move_t, 2.4)
		(gs as Node2D).position.x = float(g["start_x"]) + float(g["drift_x"]) * eased_move * scale_x


func _process(delta: float) -> void:
	if not is_instance_valid(_spine_sprite):
		return

	_sync_vfx_layer_transform()
	_update_ghost_pool(delta)

	if _eye_tracking_enabled and _auto_track_viewport_mouse:
		var vp := get_viewport()
		if is_instance_valid(vp):
			set_look_world_pos(vp.get_mouse_position())

	var desired_look := _look_target_norm if _eye_tracking_enabled else Vector2.ZERO
	_look_current_norm = _look_current_norm.lerp(desired_look, minf(1.0, delta * 12.0))

	if _cur_flash > 0.001:
		_cur_flash = maxf(0.0, _cur_flash - delta * 3.4)

	# Dynamic prismatic overdrive spectrum sweep + orbiting rim light direction
	if _prismatic_timer > 0.0 or _rim_override_mode == "prismatic":
		_prismatic_phase += delta * 6.8
		if _rim_override_mode != "prismatic":
			_prismatic_timer = maxf(0.0, _prismatic_timer - delta)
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
			_burst_hold_timer = maxf(0.0, _burst_hold_timer - delta)
			if _burst_hold_timer <= 0.0:
				_reset_ambient_target()
		var rate := minf(1.0, delta * 5.2)
		_cur_dir = _cur_dir.lerp(_target_dir, rate).normalized()
		_cur_rim = _cur_rim.lerp(_target_rim, rate)
		_cur_bounce = _cur_bounce.lerp(_target_bounce, rate)
		_cur_intensity = lerpf(_cur_intensity, _target_intensity, rate)

	_apply_rim_uniforms()


func _exit_tree() -> void:
	_clear_active_card_rim_latch()
	if is_instance_valid(_ghost_layer):
		_ghost_layer.queue_free()
	if is_instance_valid(_vfx_layer):
		_vfx_layer.queue_free()
	_ghost_layer = null
	_vfx_layer = null
	_particles_root = null
	_ambient_emitter = null
	_ghost_pool.clear()
	_particle_emitters.clear()
	_add_canvas_mat = null
	_visuals = null
	_spine_sprite = null
	_rim_mat = null

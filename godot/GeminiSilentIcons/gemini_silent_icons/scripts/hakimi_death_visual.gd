extends Node2D
## Module C-2 (v1.0.0 RC3) — Hakimi Iridescent Starlight Dissolve Death Animation & Defeat Screen Tableau!
## Upgraded Asymmetric Organic Composition + Rich Ribbon-Surround VFX + Permanent Twin Grounded Comets:
##   - Exact SAME canonical crystal star-dagger model & palette (`hakimi_death_single_dagger.png`, 0 model/color change!)
##   - Phase 1 (0.00s -> 1.32s) : Combat Spine dissolves amidst 5 back + 6 front triple-pass iridescent silk starlight ribbons (炫彩星辉丝带),
##                                120 ribbon-hugging prism shards/sparks/filaments, and 110 rising silhouette stardust motes!
##   - Phase 2 (0.50s -> 1.00s) : Twin crystal star-daggers spin out of the starlight and plunge ASYMMETRICALLY & IRREGULARLY crossed into the earth:
##                                * Back Dagger A: tip (+28, -14), steeper oblique stab (-19.5 deg), scale 0.375 (farther depth)
##                                * Front Dagger B: tip (-42, +14), bolder sweeping slant (+42.5 deg), scale 0.410 (nearer foreground),
##                                  unmistakably intersecting off-center on the blades at (15.6, -48.9) (u=21.0% vs v=44.3%)!
##   - Phase 3 (0.76s -> 1.66s) : Two signature glowing 4-point Gemini COMET STARS fall with luminous comet trails along staggered LONGITUDINAL DEPTH arcs:
##                                * Far Comet Star A (Sapphire-Cyan): lands FARTHER / HIGHER BACK at (-96, -40), perspective radius (12.2px)
##                                * Near Comet Star B (Champagne-Gold-Orchid): lands CLOSER / LOWER FOREGROUND at (+108, +34), foreground radius (18.8px)
##   - Phase 4 (1.66s -> ∞)     : BOTH fallen comet stars REMAIN PERMANENTLY beside the asymmetrically crossed daggers (NEVER fade away!),
##                                surrounded by continuous cyclic pulsing starlight ripples, orbiting micro-star fireflies,
##                                luminous prism halos, shimmering ground mist arcs, and endless rising stardust embers!
## Pure dt-driven (0.0% 30/60/144fps drift, 0 draw_rect, 0 negative z_index, 0 GLSL TIME, 0 leaks, full restore_for_revive()!)

const SINGLE_DAGGER_TEX_PATH := "res://gemini_silent_icons/scenes/hakimi_death_single_dagger.png"
const DISSOLVE_SHADER_PATH := "res://gemini_silent_icons/shaders/hakimi_starlight_dissolve.gdshader"

const DISSOLVE_DUR := 1.32
const DAGGER_A_START := 0.50
const DAGGER_A_LAND := 0.80
const DAGGER_B_START := 0.68
const DAGGER_B_LAND := 1.00
const STAR_A_START := 0.76
const STAR_A_LAND := 1.44
const STAR_B_START := 0.94
const STAR_B_LAND := 1.66

# Asymmetric irregular CROSSED-dagger planting geometry (ZERO left-right symmetry, UNMISTAKABLY intersecting off-center!)
# In Godot (+Y down): rot -19.5 deg leans hilt UP-LEFT (\); rot +42.5 deg leans hilt UP-RIGHT (/).
# Planting Back Dagger A tip at (+28, -14) and Front Dagger B tip at (-42, +14) makes Dagger B slash cleanly
# across Dagger A's lower-mid blade at an irregular off-center intersection (u=21.0% up A vs v=44.3% up B)!
const DAGGER_A_POS := Vector2(28.0, -14.0)    # Back-right deeper ground plane, steeper -19.5 deg (\)
const DAGGER_A_ROT_DEG := -19.5               # Steeper oblique angle
const DAGGER_A_SCALE := 0.375                 # Slightly farther perspective scale

const DAGGER_B_POS := Vector2(-42.0, 14.0)    # Front-left nearer ground plane, bolder +42.5 deg (/)
const DAGGER_B_ROT_DEG := 42.5                # Bolder sweeping irregular slant crossing Dagger A off-center!
const DAGGER_B_SCALE := 0.410                 # Slightly nearer foreground perspective scale

# Asymmetric longitudinal-depth fallen twin comet stars (FAR upper-left vs NEAR lower-right — PERMANENTLY RETAINED!)
const STAR_A_START_POS := Vector2(-126.0, -248.0)
const STAR_A_LAND_POS := Vector2(-96.0, -40.0)   # FARTHER background plane (smaller, cooler atmospheric depth)
const STAR_A_RADIUS := 12.2

const STAR_B_START_POS := Vector2(134.0, -256.0)
const STAR_B_LAND_POS := Vector2(108.0, 34.0)    # NEARER foreground plane (larger, warmer luminous presence)
const STAR_B_RADIUS := 18.8

var _elapsed: float = 0.0
var _manual_step_mode: bool = false
var _play_dissolve: bool = true
var _active: bool = false

var _target_spine: Node = null
var _saved_spine_mat: Variant = null
var _has_saved_spine_mat: bool = false
var _saved_spine_visible: bool = true
var _saved_spine_modulate: Color = Color.WHITE
var _dissolve_mat: ShaderMaterial = null

var _back_fx: Node2D = null
var _dagger_a_sprite: Sprite2D = null
var _dagger_b_sprite: Sprite2D = null
var _front_fx: Node2D = null

var _stardust_seeds: Array[Dictionary] = []
var _ribbon_spark_seeds: Array[Dictionary] = []
var _back_spark_seeds: Array[Dictionary] = []
var _ember_seeds: Array[Dictionary] = []


class DeathStarlightCanvas extends Node2D:
	var owner_node: Node2D = null
	var is_fg: bool = false
	func _draw() -> void:
		if is_instance_valid(owner_node):
			owner_node.call("_draw_death_fx", self, is_fg)


func _ready() -> void:
	name = "HakimiDeathVisual"
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _stardust_seeds.is_empty():
		_init_deterministic_seeds()
	if not is_instance_valid(_back_fx):
		_build_nodes()


func _enter_tree() -> void:
	# Survive NGameOverScreen.MoveCreaturesToDifferentLayerAndDisableUi()'s Node.Reparent() seamlessly!
	# Godot 4 Reparent() calls remove_child -> _exit_tree -> add_child -> _enter_tree (NOT _ready).
	if not _active:
		return
	visible = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not is_instance_valid(_back_fx) or not is_instance_valid(_front_fx):
		_build_nodes()
	if _play_dissolve and _elapsed < DISSOLVE_DUR and is_instance_valid(_target_spine) and _target_spine.get_class() == "SpineSprite" and is_instance_valid(_dissolve_mat):
		_set_spine_normal_material(_target_spine, _dissolve_mat)
	_apply_timeline()


func _exit_tree() -> void:
	# CRITICAL: Never destroy children or strip _dissolve_mat during Node.Reparent()!
	# Only clean up when this node is actually queued for deletion (scene unload / revive).
	if not is_queued_for_deletion():
		return
	_clear_dissolve_material_only()
	_dissolve_mat = null
	_target_spine = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_clear_dissolve_material_only()
		_dissolve_mat = null
		_target_spine = null


func _set_spine_normal_material(spine: Node, mat: Variant) -> void:
	if not is_instance_valid(spine):
		return
	if spine.has_method("set_normal_material"):
		spine.call("set_normal_material", mat)
	else:
		spine.set("normal_material", mat)


func is_healthy() -> bool:
	return (
		_active
		and is_instance_valid(_back_fx)
		and is_instance_valid(_dagger_a_sprite)
		and is_instance_valid(_dagger_b_sprite)
		and is_instance_valid(_front_fx)
	)


func _init_deterministic_seeds() -> void:
	# 1) 110 rising iridescent silhouette stardust & prism streak motes during dissolve
	_stardust_seeds.clear()
	for i in range(110):
		var fi := float(i)
		var h1 := absf(fmod(sin(fi * 12.9898 + 1.23) * 43758.5453, 1.0))
		var h2 := absf(fmod(sin(fi * 78.233 + 4.56) * 24634.6345, 1.0))
		var h3 := absf(fmod(sin(fi * 39.425 + 7.89) * 19532.1234, 1.0))
		_stardust_seeds.append({
			"spawn_t": h1 * 1.08,
			"life": 0.90 + h2 * 1.35,
			"x0": (h3 - 0.5) * 158.0,
			"y0": -12.0 - h2 * 255.0,
			"vx": (h1 - 0.44) * 96.0 + 24.0,
			"vy": -72.0 - h3 * 138.0,
			"rad": 2.3 + h2 * 5.6,
			"col_idx": i % 6,
			"kind": i % 4,  # 0=4-star, 1=diamond prism shard, 2=glowing orb, 3=silk spark streak
			"phase": h3 * TAU,
		})

	# 2) 120 foreground ribbon-hugging dissolve sparkles, crystal shards & shed motes!
	_ribbon_spark_seeds.clear()
	for i in range(120):
		var fi := float(i)
		var h1 := absf(fmod(sin(fi * 23.1407 + 3.11) * 35713.913, 1.0))
		var h2 := absf(fmod(sin(fi * 61.8034 + 5.47) * 29173.421, 1.0))
		var h3 := absf(fmod(sin(fi * 91.2371 + 8.19) * 18437.619, 1.0))
		_ribbon_spark_seeds.append({
			"ribbon_idx": i % 6,
			"u_base": h1,
			"u_speed": 0.24 + h2 * 0.42,
			"offset_r": (h3 - 0.5) * 44.0,
			"offset_y": (h2 - 0.5) * 26.0,
			"rad": 2.0 + h1 * 4.8,
			"kind": i % 3,  # 0=4-star, 1=crystal shard, 2=spark droplet
			"phase": h3 * TAU,
			"col_idx": (i + (i / 6)) % 6,
		})

	# 3) 48 back-layer ribbon-surround shimmering prism motes during dissolve!
	_back_spark_seeds.clear()
	for i in range(48):
		var fi := float(i)
		var h1 := absf(fmod(sin(fi * 17.31 + 1.91) * 27182.818, 1.0))
		var h2 := absf(fmod(sin(fi * 43.79 + 4.13) * 16180.339, 1.0))
		_back_spark_seeds.append({
			"wave_idx": i % 5,
			"u_base": h1,
			"offset_x": (h2 - 0.5) * 48.0,
			"offset_y": (h1 - 0.5) * 32.0,
			"rad": 2.2 + h2 * 4.0,
			"phase": h2 * TAU,
			"col_idx": i % 6,
		})

	# 4) 44 continuous cyclic upward-drifting stardust embers & sparkling flecks around BOTH permanent landed comets!
	_ember_seeds.clear()
	for i in range(44):
		var fi := float(i)
		var h1 := absf(fmod(sin(fi * 19.19 + 2.71) * 31337.1337, 1.0))
		var h2 := absf(fmod(sin(fi * 53.71 + 6.28) * 17291.4142, 1.0))
		var h3 := absf(fmod(sin(fi * 31.41 + 9.42) * 22459.1577, 1.0))
		_ember_seeds.append({
			"is_far": (i % 2 == 0),
			"cycle_offset": h1 * 2.40,
			"life": 1.35 + h2 * 1.25,
			"dx": (h2 - 0.5) * 58.0,
			"dy0": (h3 - 0.5) * 14.0,
			"vy": -28.0 - h1 * 48.0,
			"rad": 1.9 + h2 * 3.8,
			"kind": i % 3,  # 0=4-star, 1=diamond crystal, 2=orb
			"phase": h3 * TAU,
		})


func _build_nodes() -> void:
	# 1) Back layer: ground shadows, buried-tip furrows, impact ripples, back starlight waves + sparks & FAR permanent comet star!
	_back_fx = DeathStarlightCanvas.new()
	_back_fx.name = "DeathStarlightBack"
	_back_fx.owner_node = self
	_back_fx.is_fg = false
	add_child(_back_fx)

	var single_tex: Texture2D = ResourceLoader.load(SINGLE_DAGGER_TEX_PATH) as Texture2D if ResourceLoader.exists(SINGLE_DAGGER_TEX_PATH) else null

	# 2) Back Dagger A (tip (+28, -14), steeper oblique angle -19.5 deg, subtle depth shading)
	_dagger_a_sprite = Sprite2D.new()
	_dagger_a_sprite.name = "PlungeDaggerBack"
	_dagger_a_sprite.centered = false
	_dagger_a_sprite.offset = Vector2(-128.0, -490.0)
	_dagger_a_sprite.texture = single_tex
	_dagger_a_sprite.visible = false
	add_child(_dagger_a_sprite)

	# 3) Front Dagger B (tip (-42, +14), bolder sweeping slant +42.5 deg crossing Dagger A asymmetrically!)
	_dagger_b_sprite = Sprite2D.new()
	_dagger_b_sprite.name = "PlungeDaggerFront"
	_dagger_b_sprite.centered = false
	_dagger_b_sprite.offset = Vector2(-128.0, -490.0)
	_dagger_b_sprite.texture = single_tex
	_dagger_b_sprite.visible = false
	add_child(_dagger_b_sprite)

	# 4) Foreground layer: 6 triple-pass swirling silk ribbons + 120 ribbon sparks + 110 stardust + NEAR permanent comet star & aura VFX!
	_front_fx = DeathStarlightCanvas.new()
	_front_fx.name = "DeathStarlightFront"
	_front_fx.owner_node = self
	_front_fx.is_fg = true
	add_child(_front_fx)


func set_manual_step_mode(enabled: bool) -> void:
	_manual_step_mode = enabled


func start_death(spine_node: Node = null, play_dissolve: bool = true) -> void:
	_elapsed = 0.0
	_play_dissolve = play_dissolve
	_active = true
	visible = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	_target_spine = spine_node
	_has_saved_spine_mat = false

	if not is_instance_valid(_back_fx) or not is_instance_valid(_front_fx):
		if _stardust_seeds.is_empty():
			_init_deterministic_seeds()
		_build_nodes()

	if is_instance_valid(_target_spine):
		if _target_spine is CanvasItem:
			_saved_spine_visible = (_target_spine as CanvasItem).visible
			_saved_spine_modulate = (_target_spine as CanvasItem).modulate
		if _target_spine.get_class() == "SpineSprite":
			_saved_spine_mat = _target_spine.call("get_normal_material") if _target_spine.has_method("get_normal_material") else _target_spine.get("normal_material")
			_has_saved_spine_mat = true
			if play_dissolve and ResourceLoader.exists(DISSOLVE_SHADER_PATH):
				var sh := ResourceLoader.load(DISSOLVE_SHADER_PATH) as Shader
				if sh != null:
					_dissolve_mat = ShaderMaterial.new()
					_dissolve_mat.shader = sh
					_dissolve_mat.set_shader_parameter("u_time", 0.0)
					_dissolve_mat.set_shader_parameter("u_dissolve", 0.0)
					_set_spine_normal_material(_target_spine, _dissolve_mat)
		if not play_dissolve and _target_spine is CanvasItem:
			(_target_spine as CanvasItem).visible = false

	_apply_timeline()


func _clear_dissolve_material_only() -> void:
	if is_instance_valid(_target_spine) and not _target_spine.is_queued_for_deletion() and _has_saved_spine_mat and _target_spine.get_class() == "SpineSprite":
		_set_spine_normal_material(_target_spine, _saved_spine_mat)
	_has_saved_spine_mat = false


func restore_for_revive() -> void:
	_active = false
	if is_instance_valid(_target_spine):
		if _has_saved_spine_mat and _target_spine.get_class() == "SpineSprite":
			_set_spine_normal_material(_target_spine, _saved_spine_mat)
		if _target_spine is CanvasItem:
			(_target_spine as CanvasItem).visible = _saved_spine_visible
			(_target_spine as CanvasItem).modulate = _saved_spine_modulate
	_has_saved_spine_mat = false
	_target_spine = null
	visible = false


func step_death(delta: float) -> void:
	if not _active:
		return
	var dt := clampf(delta, 0.0, 0.10)
	_elapsed += dt
	_apply_timeline()


func _process(delta: float) -> void:
	if _manual_step_mode or not _active:
		return
	step_death(delta)


func _ease_out_cubic(x: float) -> float:
	var t := clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)


func _ease_in_quad(x: float) -> float:
	var t := clampf(x, 0.0, 1.0)
	return t * t


func _get_star_alpha() -> float:
	# Both fallen comet stars remain PERMANENTLY beside the crossed daggers (never fade away!)
	return 1.0


func _apply_timeline() -> void:
	var t := _elapsed

	# 1) Iridescent Starlight Dissolve on combat Spine rig (0.00s -> 1.32s)
	var diss_p := clampf(t / DISSOLVE_DUR, 0.0, 1.0) if _play_dissolve else 1.0
	if is_instance_valid(_dissolve_mat):
		_dissolve_mat.set_shader_parameter("u_time", t)
		_dissolve_mat.set_shader_parameter("u_dissolve", diss_p)

	if is_instance_valid(_target_spine) and _target_spine is CanvasItem:
		var ci := _target_spine as CanvasItem
		if diss_p >= 0.995:
			ci.visible = false
		else:
			ci.visible = true
			if not is_instance_valid(_dissolve_mat):
				ci.modulate = Color(_saved_spine_modulate.r, _saved_spine_modulate.g, _saved_spine_modulate.b, 1.0 - diss_p)

	# 2) Dagger A (back-right deeper ground plane (+28, -14), steeper -19.5 deg oblique stab!)
	if is_instance_valid(_dagger_a_sprite):
		if t < DAGGER_A_START:
			_dagger_a_sprite.visible = false
		else:
			_dagger_a_sprite.visible = true
			var pa := clampf((t - DAGGER_A_START) / (DAGGER_A_LAND - DAGGER_A_START), 0.0, 1.0)
			var fall_p := _ease_in_quad(pa)
			var start_pos := Vector2(-72.0, -310.0)
			var pos := start_pos.lerp(DAGGER_A_POS, fall_p)
			var rot_land := deg_to_rad(DAGGER_A_ROT_DEG)
			var rot := lerpf(rot_land - TAU * 0.95, rot_land, _ease_out_cubic(pa))
			if pa >= 1.0:
				var dt_l := t - DAGGER_A_LAND
				rot += sin(dt_l * 46.0) * exp(-dt_l * 15.0) * 0.068
			_dagger_a_sprite.position = pos
			_dagger_a_sprite.rotation = rot
			_dagger_a_sprite.scale = Vector2(DAGGER_A_SCALE, DAGGER_A_SCALE)
			var a_in := clampf(pa * 3.5, 0.0, 1.0)
			_dagger_a_sprite.modulate = Color(0.89, 0.91, 0.98, a_in)

	# 3) Dagger B (front-left nearer foreground plane (-42, +14), bolder +42.5 deg slant crossing Dagger A off-center!)
	if is_instance_valid(_dagger_b_sprite):
		if t < DAGGER_B_START:
			_dagger_b_sprite.visible = false
		else:
			_dagger_b_sprite.visible = true
			var pb := clampf((t - DAGGER_B_START) / (DAGGER_B_LAND - DAGGER_B_START), 0.0, 1.0)
			var fall_p := _ease_in_quad(pb)
			var start_pos := Vector2(118.0, -298.0)
			var pos := start_pos.lerp(DAGGER_B_POS, fall_p)
			var rot_land := deg_to_rad(DAGGER_B_ROT_DEG)
			var rot := lerpf(rot_land + TAU * 1.05, rot_land, _ease_out_cubic(pb))
			if pb >= 1.0:
				var dt_l := t - DAGGER_B_LAND
				rot -= sin(dt_l * 48.0) * exp(-dt_l * 15.0) * 0.072
			_dagger_b_sprite.position = pos
			_dagger_b_sprite.rotation = rot
			_dagger_b_sprite.scale = Vector2(DAGGER_B_SCALE, DAGGER_B_SCALE)
			var b_in := clampf(pb * 3.5, 0.0, 1.0)
			_dagger_b_sprite.modulate = Color(1.0, 1.0, 1.0, b_in)

	if is_instance_valid(_back_fx):
		_back_fx.queue_redraw()
	if is_instance_valid(_front_fx):
		_front_fx.queue_redraw()


func _draw_star4(c: Node2D, center: Vector2, r: float, col: Color, rot: float = 0.0) -> void:
	var rs := r * 0.24
	var pts := PackedVector2Array()
	for i in range(8):
		var ang := rot + float(i) * PI * 0.25
		var rad := r if (i % 2 == 0) else rs
		pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
	c.draw_colored_polygon(pts, col)


func _draw_diamond_shard(c: Node2D, center: Vector2, rx: float, ry: float, col: Color, rot: float) -> void:
	var cs := cos(rot)
	var sn := sin(rot)
	var raw: Array[Vector2] = [
		Vector2(0.0, -ry),
		Vector2(rx, 0.0),
		Vector2(0.0, ry),
		Vector2(-rx, 0.0),
	]
	var pts := PackedVector2Array()
	for p in raw:
		pts.append(center + Vector2(p.x * cs - p.y * sn, p.x * sn + p.y * cs))
	c.draw_colored_polygon(pts, col)


func _draw_gemini_star(c: Node2D, pos: Vector2, radius: float, outer_col: Color, mid_col: Color, rot: float, alpha_mul: float) -> void:
	if alpha_mul <= 0.005:
		return
	for gi in range(3):
		var gr := radius * (1.85 - float(gi) * 0.30)
		var gpts := PackedVector2Array()
		for j in range(25):
			var a := float(j) / 24.0 * TAU
			gpts.append(pos + Vector2(cos(a), sin(a)) * gr)
		c.draw_colored_polygon(gpts, Color(outer_col.r, outer_col.g, outer_col.b, (0.08 + float(gi) * 0.05) * alpha_mul))
	_draw_star4(c, pos, radius * 1.48, Color(outer_col.r, outer_col.g, outer_col.b, 0.48 * alpha_mul), rot)
	_draw_star4(c, pos, radius * 1.18, Color(outer_col.r, outer_col.g, outer_col.b, 0.96 * alpha_mul), rot)
	_draw_star4(c, pos, radius * 0.78, Color(mid_col.r, mid_col.g, mid_col.b, 0.98 * alpha_mul), rot)
	_draw_star4(c, pos, radius * 0.44, Color(1.0, 1.0, 1.0, 0.99 * alpha_mul), rot)
	var rim := PackedVector2Array()
	for i in range(9):
		var ang := rot + float(i) * PI * 0.25
		var rad := (radius * 1.18) if (i % 2 == 0) else (radius * 0.25)
		rim.append(pos + Vector2(cos(ang), sin(ang)) * rad)
	c.draw_polyline(rim, Color(1.0, 0.98, 0.86, 0.96 * alpha_mul), 1.65, true)


func _draw_grounded_comet_aura(c: Node2D, t: float, land_t: float, land_pos: Vector2, star_pos: Vector2, sc: float, col_primary: Color, col_accent: Color) -> void:
	# Rich permanent VFX swirling around each landed comet star beside the crossed daggers!
	var dt := maxf(0.0, t - land_t)
	var fade_in := clampf(dt / 0.28, 0.0, 1.0)
	if fade_in <= 0.005:
		return

	# 1) Multi-layered breathing luminous ground pool
	var pulse := 0.88 + 0.12 * sin(t * 3.4 + sc * 2.0)
	for li in range(2):
		var rx := (48.0 - float(li) * 16.0) * sc * pulse
		var ry := rx * 0.27
		var gpts := PackedVector2Array()
		for i in range(25):
			var a := float(i) / 24.0 * TAU
			gpts.append(Vector2(land_pos.x + cos(a) * rx, land_pos.y + 5.0 * sc + sin(a) * ry))
		var gcol := col_primary if li == 0 else col_accent
		c.draw_colored_polygon(gpts, Color(gcol.r, gcol.g, gcol.b, (0.16 + float(li) * 0.14) * fade_in))

	# 2) Dual cyclic expanding perspective starlight ripple rings (never stops!)
	for ri in range(2):
		var cyc := fmod(dt + float(ri) * 0.95, 1.90) / 1.90
		var rx := (14.0 + _ease_out_cubic(cyc) * 58.0) * sc
		var ry := rx * 0.27
		var ral := sin(cyc * PI) * (1.0 - cyc * 0.45) * 0.72 * fade_in
		var rpts := PackedVector2Array()
		for i in range(29):
			var a := float(i) / 28.0 * TAU
			rpts.append(Vector2(land_pos.x + cos(a) * rx, land_pos.y + 4.0 * sc + sin(a) * ry))
		var rcol := col_primary if ri == 0 else col_accent
		c.draw_polyline(rpts, Color(rcol.r, rcol.g, rcol.b, ral), (2.2 - cyc * 0.9) * sc, true)

	# 3) Tilted shimmering miniature orbital halo ring + 4 sparkling orbiting satellite fireflies!
	var tilt := -0.22 if sc < 0.9 else 0.26
	var cs_t := cos(tilt)
	var sn_t := sin(tilt)
	var orb_rx := 34.0 * sc
	var orb_ry := 13.0 * sc
	var ring_pts := PackedVector2Array()
	for i in range(29):
		var a := float(i) / 28.0 * TAU + t * 0.9
		var lx := cos(a) * orb_rx
		var ly := sin(a) * orb_ry
		ring_pts.append(star_pos + Vector2(lx * cs_t - ly * sn_t, lx * sn_t + ly * cs_t))
	c.draw_polyline(ring_pts, Color(col_accent.r, col_accent.g, col_accent.b, (0.34 + 0.14 * sin(t * 4.2)) * fade_in), 1.35 * sc, true)

	for si in range(4):
		var ang := t * (1.65 + float(si) * 0.22) * (1.0 if (si % 2 == 0) else -0.82) + float(si) * PI * 0.5
		var rad_mul := 0.82 + float(si % 2) * 0.38
		var lx := cos(ang) * orb_rx * rad_mul
		var ly := sin(ang) * orb_ry * rad_mul - sin(t * 2.8 + float(si)) * 4.0 * sc
		var sp := star_pos + Vector2(lx * cs_t - ly * sn_t, lx * sn_t + ly * cs_t)
		var scol := col_primary if (si % 2 == 0) else col_accent
		var tw := 0.72 + 0.28 * sin(t * 6.5 + float(si) * 1.7)
		var sr := (3.8 + float(si % 2) * 1.6) * sc * tw
		_draw_star4(c, sp, sr * 1.35, Color(scol.r, scol.g, scol.b, 0.85 * fade_in), t * 2.4 + float(si))
		c.draw_circle(sp, sr * 0.42, Color(1.0, 1.0, 1.0, 0.95 * fade_in))

	# 4) Soft vertical starlight shimmer pillar hugging the landed comet
	var pil_h := (42.0 + 10.0 * sin(t * 3.1 + sc)) * sc
	var pil_pts := PackedVector2Array([
		star_pos + Vector2(-4.0 * sc, 4.0 * sc),
		star_pos + Vector2(4.0 * sc, 4.0 * sc),
		star_pos + Vector2(1.4 * sc, -pil_h),
		star_pos + Vector2(-1.4 * sc, -pil_h),
	])
	c.draw_colored_polygon(pil_pts, Color(col_primary.r, col_primary.g, col_primary.b, 0.14 * fade_in))


func _eval_comet_pos(t: float, t0: float, t_land: float, p_start: Vector2, p_land: Vector2, arc_x: float) -> Dictionary:
	if t < t0:
		return {"visible": false, "pos": p_start, "rot": 0.0, "landed": false}
	if t < t_land:
		var u := (t - t0) / (t_land - t0)
		var eased_y := pow(u, 1.38)
		var pos := Vector2(
			lerpf(p_start.x, p_land.x, _ease_out_cubic(u)) + sin(u * PI * 1.75) * arc_x,
			lerpf(p_start.y, p_land.y, eased_y)
		)
		return {"visible": true, "pos": pos, "rot": u * PI * 1.45, "landed": false}
	var dt := t - t_land
	var hop := absf(sin(dt * 8.2)) * exp(-dt * 4.6) * 12.0
	var idle_bob := sin(dt * 2.6 + p_land.x * 0.03) * 2.2
	var tilt := sin(dt * 4.0) * exp(-dt * 2.4) * 0.22 + 0.18 + sin(dt * 1.8) * 0.06
	return {"visible": true, "pos": Vector2(p_land.x, p_land.y - hop + idle_bob), "rot": tilt, "landed": true}


func _draw_comet_tail(c: Node2D, t: float, t0: float, t_land: float, p_start: Vector2, p_land: Vector2, arc_x: float, col: Color, width_px: float, alpha_mul: float) -> void:
	if t < t0 or t > t_land + 0.55 or alpha_mul <= 0.005:
		return
	var fade_after := 1.0 if t <= t_land else clampf(1.0 - (t - t_land) / 0.55, 0.0, 1.0)
	var pts := PackedVector2Array()
	for s_i in range(12):
		var ts := maxf(t0, t - float(s_i) * 0.030)
		var inf := _eval_comet_pos(ts, t0, t_land, p_start, p_land, arc_x)
		pts.append(inf["pos"])
	if pts.size() >= 2:
		c.draw_polyline(pts, Color(col.r, col.g, col.b, 0.28 * fade_after * alpha_mul), width_px * 2.4, true)
		c.draw_polyline(pts, Color(col.r, col.g, col.b, 0.68 * fade_after * alpha_mul), width_px, true)
		c.draw_polyline(pts, Color(1.0, 0.99, 1.0, 0.62 * fade_after * alpha_mul), maxf(1.0, width_px * 0.42), true)


func _eval_fg_ribbon_point(ri: int, u: float, t: float) -> Vector2:
	var phase := t * (2.35 + float(ri % 3) * 0.28) + float(ri) * 1.0472
	var dir := 1.0 if (ri % 2 == 0) else -1.0
	var rx := (68.0 + float(ri) * 16.0 + t * 38.0) * (1.0 - 0.30 * u)
	var wx := cos(u * TAU * 0.78 * dir + phase) * rx
	var wy := -8.0 - u * 288.0 - t * 40.0 + sin(u * PI * 2.4 + phase) * (14.0 + float(ri % 3) * 4.0)
	return Vector2(wx, wy)


func _draw_death_fx(c: Node2D, is_fg: bool) -> void:
	var t := _elapsed
	var star_alpha := _get_star_alpha()
	var palette: Array[Color] = [
		Color(0.22, 0.97, 1.00, 1.0),  # 0: Neon Star-Cyan
		Color(0.48, 0.58, 1.00, 1.0),  # 1: Celestial Sapphire
		Color(0.95, 0.48, 0.98, 1.0),  # 2: Iridescent Orchid
		Color(1.00, 0.88, 0.46, 1.0),  # 3: Champagne Gold
		Color(0.76, 0.96, 1.00, 1.0),  # 4: Ice-Star White-Cyan
		Color(0.98, 0.62, 0.86, 1.0),  # 5: Rose-Nebula Pink
	]

	var sa := _eval_comet_pos(t, STAR_A_START, STAR_A_LAND, STAR_A_START_POS, STAR_A_LAND_POS, -24.0)
	var sb := _eval_comet_pos(t, STAR_B_START, STAR_B_LAND, STAR_B_START_POS, STAR_B_LAND_POS, 22.0)

	if not is_fg:
		# 1) Staggered asymmetric ground shadows & buried-tip soil scars at Dagger A (+28,-14) & Dagger B (-42,+14)!
		if t >= DAGGER_A_LAND:
			var sha := clampf((t - DAGGER_A_LAND) / 0.25, 0.0, 1.0)
			var sh_pts := PackedVector2Array()
			for i in range(29):
				var a := float(i) / 28.0 * TAU
				var lx := cos(a) * 86.0
				var ly := sin(a) * 20.0
				sh_pts.append(Vector2(-4.0 + lx, 0.0 + ly - lx * 0.14))
			c.draw_colored_polygon(sh_pts, Color(0.03, 0.02, 0.09, 0.52 * sha))

			var fa_pts := PackedVector2Array()
			for i in range(17):
				var a := float(i) / 16.0 * TAU
				fa_pts.append(DAGGER_A_POS + Vector2(cos(a) * 16.0, sin(a) * 4.5))
			c.draw_colored_polygon(fa_pts, Color(0.02, 0.01, 0.06, 0.75 * sha))

		if t >= DAGGER_B_LAND:
			var shb := clampf((t - DAGGER_B_LAND) / 0.25, 0.0, 1.0)
			var fb_pts := PackedVector2Array()
			for i in range(17):
				var a := float(i) / 16.0 * TAU
				fb_pts.append(DAGGER_B_POS + Vector2(cos(a) * 19.0, sin(a) * 5.2))
			c.draw_colored_polygon(fb_pts, Color(0.02, 0.01, 0.06, 0.78 * shb))

			# Shimmering iridescent starlight ground arc gently linking Far Star A <-> Crossed Blades <-> Near Star B!
			var ling_a := (0.16 + 0.07 * sin(t * 2.2)) * shb
			var lpts := PackedVector2Array()
			for i in range(37):
				var a := float(i) / 36.0 * TAU
				lpts.append(Vector2(4.0 + cos(a) * 112.0, 0.0 + sin(a) * 28.0))
			c.draw_polyline(lpts, Color(0.48, 0.78, 1.0, ling_a), 1.8, true)

			var mist_pts := PackedVector2Array()
			for i in range(24):
				var u := float(i) / 23.0
				var mp := STAR_A_LAND_POS.lerp(STAR_B_LAND_POS, u)
				mp.y += sin(u * PI) * 14.0 + sin(u * PI * 3.0 + t * 2.1) * 4.5
				mist_pts.append(mp)
			c.draw_polyline(mist_pts, Color(0.55, 0.88, 1.0, (0.14 + 0.06 * sin(t * 2.6)) * shb), 3.6, true)

		# 2) Asymmetric staggered horizontal impact ripples at exact blade landing spots!
		for imp in [[DAGGER_A_LAND, DAGGER_A_POS, 0, 0.88], [DAGGER_B_LAND, DAGGER_B_POS, 2, 1.08]]:
			var t_imp := float(imp[0])
			var cpos: Vector2 = imp[1]
			var ci := int(imp[2])
			var sc_m := float(imp[3])
			if t >= t_imp and t <= t_imp + 0.86:
				var p := (t - t_imp) / 0.86
				var rx := (14.0 + _ease_out_cubic(p) * 94.0) * sc_m
				var ry := rx * 0.25
				var col: Color = palette[ci]
				var al := (1.0 - p) * 0.84
				var rpts := PackedVector2Array()
				for i in range(33):
					var a := float(i) / 32.0 * TAU
					rpts.append(cpos + Vector2(cos(a) * rx, sin(a) * ry))
				c.draw_polyline(rpts, Color(col.r, col.g, col.b, al * 0.38), 6.2 * (1.0 - p * 0.5), true)
				c.draw_polyline(rpts, Color(col.r, col.g, col.b, al), 2.8 * (1.0 - p * 0.5), true)

		# 3) 5 rich back-layer sweeping iridescent starlight waves (wide aura + core + filament) + 48 back sparks!
		if t < 2.28:
			var wave_env := clampf(t / 0.14, 0.0, 1.0) * (1.0 - smoothstep(1.18, 2.24, t))
			for wi in range(5):
				var w_pts := PackedVector2Array()
				var y_base := -14.0 - float(wi) * 52.0 - t * 48.0
				for i in range(28):
					var u := float(i) / 27.0
					var ang := lerpf(-0.35, PI + 0.35, u) + t * (1.45 + float(wi) * 0.24)
					var wx := cos(ang) * (92.0 + float(wi) * 24.0)
					var wy := y_base - u * 116.0 + sin(u * PI * 3.0 + t * 4.2 + float(wi)) * 16.0
					w_pts.append(Vector2(wx, wy))
				var wc: Color = palette[wi % 6]
				var base_w := 5.2 - float(wi) * 0.65
				c.draw_polyline(w_pts, Color(wc.r, wc.g, wc.b, 0.18 * wave_env), base_w * 2.5, true)
				c.draw_polyline(w_pts, Color(wc.r, wc.g, wc.b, 0.48 * wave_env), base_w, true)
				c.draw_polyline(w_pts, Color(1.0, 0.99, 1.0, 0.36 * wave_env), maxf(1.0, base_w * 0.34), true)

			for bs in _back_spark_seeds:
				var wi := int(bs["wave_idx"])
				var u := fmod(float(bs["u_base"]) + t * 0.34, 1.0)
				var ang := lerpf(-0.35, PI + 0.35, u) + t * (1.45 + float(wi) * 0.24)
				var y_base := -14.0 - float(wi) * 52.0 - t * 48.0
				var sx := cos(ang) * (92.0 + float(wi) * 24.0) + float(bs["offset_x"])
				var sy := y_base - u * 116.0 + float(bs["offset_y"])
				var sc_c: Color = palette[int(bs["col_idx"])]
				var tw := (0.65 + 0.35 * sin(t * 7.5 + float(bs["phase"]))) * wave_env * sin(u * PI)
				_draw_star4(c, Vector2(sx, sy), float(bs["rad"]) * 1.45, Color(sc_c.r, sc_c.g, sc_c.b, 0.78 * tw), t * 2.6 + float(bs["phase"]))

		# 4) FAR BACKGROUND COMET STAR A (Sapphire-Cyan, upper-left deeper perspective plane, PERMANENTLY RETAINED!)
		if bool(sa["visible"]):
			_draw_comet_tail(c, t, STAR_A_START, STAR_A_LAND, STAR_A_START_POS, STAR_A_LAND_POS, -24.0, Color(0.24, 0.95, 1.0), 2.6, star_alpha * 0.90)
			if bool(sa["landed"]):
				_draw_grounded_comet_aura(c, t, STAR_A_LAND, STAR_A_LAND_POS, sa["pos"], 0.76, Color(0.22, 0.95, 1.0), Color(0.62, 0.70, 1.0))
			var tw_a := 0.86 + 0.14 * sin(t * 4.6)
			var r_a := STAR_A_RADIUS + 1.5 * sin(t * 3.3)
			_draw_gemini_star(c, sa["pos"], r_a, Color(0.22, 0.95, 1.0), Color(0.56, 0.62, 0.99), float(sa["rot"]), star_alpha * tw_a * 0.92)
	else:
		# 1) 6 rich triple-pass foreground swirling iridescent silk ribbons (炫彩星辉拉丝带) + 120 ribbon-hugging dissolve sparks!
		if t < 2.38:
			var env := clampf(t / 0.15, 0.0, 1.0) * (1.0 - smoothstep(1.22, 2.34, t))
			for ri in range(6):
				var rpts := PackedVector2Array()
				var col: Color = palette[ri % 6]
				for i in range(32):
					var u := float(i) / 31.0
					rpts.append(_eval_fg_ribbon_point(ri, u, t))
				var core_w := 3.8 - float(ri % 3) * 0.55
				# Pass 1: Wide soft iridescent bloom
				c.draw_polyline(rpts, Color(col.r, col.g, col.b, 0.22 * env), core_w * 3.1, true)
				# Pass 2: Vibrant prismatic silk core
				c.draw_polyline(rpts, Color(col.r, col.g, col.b, 0.68 * env), core_w, true)
				# Pass 3: Razor-thin bright white-prism highlight filament (拉丝质感)
				c.draw_polyline(rpts, Color(1.0, 0.98, 1.0, 0.56 * env), maxf(1.0, core_w * 0.36), true)

			# 120 ribbon-hugging prism shards, mini 4-stars, sparkling droplets & shed comet filaments!
			for rs in _ribbon_spark_seeds:
				var ri := int(rs["ribbon_idx"])
				var u := fmod(float(rs["u_base"]) + t * float(rs["u_speed"]), 1.0)
				var base_pt := _eval_fg_ribbon_point(ri, u, t)
				var ph := float(rs["phase"])
				var spread := 0.55 + 0.75 * smoothstep(0.35, 1.65, t)
				var sx := base_pt.x + float(rs["offset_r"]) * spread + sin(t * 5.2 + ph) * 8.0
				var sy := base_pt.y + float(rs["offset_y"]) * spread - t * 14.0
				var col: Color = palette[int(rs["col_idx"])]
				var u_env := sin(u * PI) * env * (0.70 + 0.30 * sin(t * 9.0 + ph))
				if u_env <= 0.01:
					continue
				var r := float(rs["rad"]) * (0.75 + 0.35 * sin(u * PI))
				var kind := int(rs["kind"])
				if kind == 0:
					_draw_star4(c, Vector2(sx, sy), r * 1.65, Color(col.r, col.g, col.b, 0.94 * u_env), t * 3.2 + ph)
					_draw_star4(c, Vector2(sx, sy), r * 0.68, Color(1.0, 1.0, 1.0, 0.96 * u_env), t * 3.2 + ph)
				elif kind == 1:
					_draw_diamond_shard(c, Vector2(sx, sy), r * 0.72, r * 1.55, Color(col.r, col.g, col.b, 0.88 * u_env), t * 3.6 + ph)
					_draw_diamond_shard(c, Vector2(sx, sy), r * 0.32, r * 0.78, Color(1.0, 0.99, 1.0, 0.92 * u_env), t * 3.6 + ph)
				else:
					# Ribbon-shed glowing silk streak
					var prev_pt := _eval_fg_ribbon_point(ri, maxf(0.0, u - 0.045), t)
					var tail := Vector2(prev_pt.x + float(rs["offset_r"]) * spread * 0.85, prev_pt.y + float(rs["offset_y"]) * spread * 0.85 - t * 10.0)
					c.draw_line(tail, Vector2(sx, sy), Color(col.r, col.g, col.b, 0.76 * u_env), maxf(1.2, r * 0.55), true)
					c.draw_circle(Vector2(sx, sy), r * 0.62, Color(1.0, 0.98, 1.0, 0.92 * u_env))

		# 2) 110 rising iridescent silhouette stardust, crystal shards & upward streak motes!
		for sd in _stardust_seeds:
			var st := t - float(sd["spawn_t"])
			var life := float(sd["life"])
			if st <= 0.0 or st >= life:
				continue
			var u := st / life
			var env := sin(u * PI)
			var ph := float(sd["phase"])
			var swirl_x := sin(st * 3.8 + ph) * 20.0 * u
			var px := float(sd["x0"]) + float(sd["vx"]) * st + swirl_x
			var py := float(sd["y0"]) + float(sd["vy"]) * st - 18.0 * st * st
			var col: Color = palette[int(sd["col_idx"])]
			var r := float(sd["rad"]) * (1.0 - 0.42 * u)
			var kind := int(sd["kind"])
			if kind == 0:
				_draw_star4(c, Vector2(px, py), r * 1.65, Color(col.r, col.g, col.b, 0.94 * env), st * 2.4 + ph)
				_draw_star4(c, Vector2(px, py), r * 0.65, Color(1.0, 1.0, 1.0, 0.96 * env), st * 2.4 + ph)
			elif kind == 1:
				_draw_diamond_shard(c, Vector2(px, py), r * 0.65, r * 1.45, Color(col.r, col.g, col.b, 0.86 * env), st * 3.1 + ph)
			elif kind == 3:
				var p_tail := Vector2(px - float(sd["vx"]) * 0.065, py - float(sd["vy"]) * 0.065)
				c.draw_line(p_tail, Vector2(px, py), Color(col.r, col.g, col.b, 0.72 * env), maxf(1.2, r * 0.48), true)
				c.draw_circle(Vector2(px, py), r * 0.62, Color(1.0, 0.99, 1.0, 0.94 * env))
			else:
				c.draw_circle(Vector2(px, py), r * 1.55, Color(col.r, col.g, col.b, 0.28 * env))
				c.draw_circle(Vector2(px, py), r * 0.78, Color(1.0, 0.98, 1.0, 0.92 * env))

		# 3) NEAR FOREGROUND COMET STAR B (Champagne-Gold-Orchid, lower-right closer plane, PERMANENTLY RETAINED!)
		if bool(sb["visible"]):
			_draw_comet_tail(c, t, STAR_B_START, STAR_B_LAND, STAR_B_START_POS, STAR_B_LAND_POS, 22.0, Color(1.0, 0.85, 0.46), 3.6, star_alpha)
			if bool(sb["landed"]):
				_draw_grounded_comet_aura(c, t, STAR_B_LAND, STAR_B_LAND_POS, sb["pos"], 1.08, Color(1.0, 0.84, 0.42), Color(0.95, 0.56, 0.98))
			var tw_b := 0.86 + 0.14 * cos(t * 4.3 + 0.7)
			var r_b := STAR_B_RADIUS + 2.2 * cos(t * 3.1)
			_draw_gemini_star(c, sb["pos"], r_b, Color(1.0, 0.84, 0.42), Color(0.94, 0.56, 0.98), float(sb["rot"]), star_alpha * tw_b)

		# 4) 44 continuous cyclic stardust embers, crystal flecks & glowing sparkles rising forever around BOTH landed comets!
		for em in _ember_seeds:
			var is_far := bool(em["is_far"])
			var land_t := STAR_A_LAND if is_far else STAR_B_LAND
			if t < land_t:
				continue
			var dt_since := t - land_t
			var life := float(em["life"])
			var fade_in := clampf(dt_since / 0.35, 0.0, 1.0)
			var et := fmod(dt_since + float(em["cycle_offset"]), life)
			var u := et / life
			var env := sin(u * PI) * fade_in
			var origin := STAR_A_LAND_POS if is_far else STAR_B_LAND_POS
			var sc_e := 0.78 if is_far else 1.12
			var ph := float(em["phase"])
			var ex := origin.x + float(em["dx"]) * sc_e + sin(et * 3.4 + ph) * 14.0 * sc_e
			var ey := origin.y + float(em["dy0"]) * sc_e + float(em["vy"]) * et * sc_e
			var ecol := Color(0.24, 0.96, 1.0) if is_far else Color(1.0, 0.86, 0.46)
			if int(em["kind"]) == 1:
				ecol = Color(0.68, 0.64, 1.0) if is_far else Color(0.96, 0.56, 0.98)
			var er := float(em["rad"]) * sc_e * (1.0 - 0.42 * u)
			if int(em["kind"]) == 0:
				_draw_star4(c, Vector2(ex, ey), er * 1.55, Color(ecol.r, ecol.g, ecol.b, 0.90 * env), et * 2.2 + ph)
				c.draw_circle(Vector2(ex, ey), er * 0.55, Color(1.0, 1.0, 1.0, 0.94 * env))
			elif int(em["kind"]) == 1:
				_draw_diamond_shard(c, Vector2(ex, ey), er * 0.65, er * 1.35, Color(ecol.r, ecol.g, ecol.b, 0.86 * env), et * 2.8 + ph)
			else:
				c.draw_circle(Vector2(ex, ey), er * 1.35, Color(ecol.r, ecol.g, ecol.b, 0.30 * env))
				c.draw_circle(Vector2(ex, ey), er * 0.65, Color(1.0, 0.98, 1.0, 0.92 * env))


func get_debug_state() -> Dictionary:
	return {
		"active": _active,
		"healthy": is_healthy(),
		"elapsed": _elapsed,
		"dissolve_done": _elapsed >= DISSOLVE_DUR,
		"daggers_crossed": (
			is_instance_valid(_dagger_a_sprite) and _dagger_a_sprite.visible
			and is_instance_valid(_dagger_b_sprite) and _dagger_b_sprite.visible
			and _elapsed >= DAGGER_B_LAND
		),
		"asymmetric_angles_deg": [DAGGER_A_ROT_DEG, DAGGER_B_ROT_DEG],
		"star_depth_y": [STAR_A_LAND_POS.y, STAR_B_LAND_POS.y],
		"star_alpha": _get_star_alpha(),
		"stars_retained": _elapsed >= STAR_B_LAND,
		"ribbon_spark_count": _ribbon_spark_seeds.size(),
		"ember_count": _ember_seeds.size(),
		"has_single_tex": is_instance_valid(_dagger_a_sprite) and _dagger_a_sprite.texture != null,
	}

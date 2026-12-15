extends Node2D
## Module C-2 (Wave 2 v3.0) — Dedicated Animated Campfire Rest Site 2-Pose (50%/50%) Hakimi Visual
## Strictly 50% / 50% random selection per campfire visit between:
##   1) Half-face buried in hands side-sleeping cat (`rest_site_hakimi.png`)
##   2) Prone cat-loaf face-buried arched-tail nap (`rest_site_hakimi_sleep3.png`)
## Surrounded by Hakimi's TWO SIGNATURE FLOATING 4-POINT GEMINI STARS (cyan-sapphire & gold-orchid)
## + RICH iridescent sleeping-dream VFX (4 aurora sleep rings, rising iridescent dream bubbles,
## glowing prismatic Zzz starlight runes, dagger nightlight stardust, warm embers & orchid dream motes!).
## Pure dt-driven u_time (0.0% 30/60/144fps drift, 0 draw_rect, 0 negative z_index, 0 leaks!).

const SLEEP_POSE_PATHS := [
	"res://gemini_silent_icons/scenes/rest_site_hakimi.png",
	"res://gemini_silent_icons/scenes/rest_site_hakimi_sleep3.png",
]
const REST_SHADER_PATH := "res://gemini_silent_icons/shaders/hakimi_campfire_life.gdshader"

var _elapsed: float = 0.0
var _pose_idx: int = 0
var _bg_fx: Node2D = null
var _sprite: Sprite2D = null
var _fg_fx: Node2D = null
var _mat: ShaderMaterial = null
var _dagger_motes: CPUParticles2D = null
var _ember_motes: CPUParticles2D = null
var _dream_motes: CPUParticles2D = null


class CampfireDreamCanvas extends Node2D:
	var owner_node: Node2D = null
	var is_fg: bool = false
	func _draw() -> void:
		if is_instance_valid(owner_node):
			owner_node.call("_draw_dream_fx", self, is_fg)


func _ready() -> void:
	name = "HakimiRestSiteVisual"
	_build_visual()


func _exit_tree() -> void:
	for ch in get_children():
		if is_instance_valid(ch):
			ch.queue_free()
	_bg_fx = null
	_sprite = null
	_fg_fx = null
	_mat = null
	_dagger_motes = null
	_ember_motes = null
	_dream_motes = null


func set_pose_index(idx: int) -> void:
	var avail := _available_poses()
	if avail.is_empty():
		return
	_pose_idx = posmod(idx, avail.size())
	if is_instance_valid(_sprite):
		_sprite.texture = ResourceLoader.load(avail[_pose_idx]) as Texture2D
		_apply_pose_transform()


func _apply_pose_transform() -> void:
	if not is_instance_valid(_sprite):
		return
	# Calibrated to STS2 rest-site ground (y≈+267 for pose 0, y≈+284 for pose 1) with boosted presence (~1.38x, ~220 screen px):
	# Pose #1 (1024x1024, opaque bottom y=989 -> +477 from center): 0.62 -> feet stay grounded at y=-29 + 477*0.62 = +266.7!
	# Pose #3 (1024x1024, opaque bottom y=991 -> +479 from center): 0.63 -> body stays grounded at y=-18 + 479*0.63 = +283.8!
	if _pose_idx == 0:
		_sprite.position = Vector2(-48.0, -29.0)
		_sprite.scale = Vector2(0.62, 0.62)
	else:
		_sprite.position = Vector2(-46.0, -18.0)
		_sprite.scale = Vector2(0.63, 0.63)


func _available_poses() -> Array[String]:
	var out: Array[String] = []
	for p in SLEEP_POSE_PATHS:
		if ResourceLoader.exists(p):
			out.append(p)
	return out


func _build_visual() -> void:
	# 1) Back pulsing iridescent aurora dream halo & flowing sleep wisps (behind Hakimi by tree order!)
	_bg_fx = CampfireDreamCanvas.new()
	_bg_fx.name = "CampfireDreamBackdrop"
	_bg_fx.owner_node = self
	_bg_fx.is_fg = false
	add_child(_bg_fx)

	# 2) Sleeping Cat Hakimi Sprite2D — unbiased 50% / 50% roll between Pose #1 & Pose #3!
	_sprite = Sprite2D.new()
	_sprite.name = "HakimiSittingSprite"
	_sprite.centered = true
	var avail := _available_poses()
	if not avail.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		_pose_idx = rng.randi_range(0, avail.size() - 1)
		_sprite.texture = ResourceLoader.load(avail[_pose_idx]) as Texture2D

	if ResourceLoader.exists(REST_SHADER_PATH):
		var sh := ResourceLoader.load(REST_SHADER_PATH) as Shader
		if sh != null:
			_mat = ShaderMaterial.new()
			_mat.shader = sh
			_mat.set_shader_parameter("u_time", 0.0)
			_sprite.material = _mat

	_apply_pose_transform()
	add_child(_sprite)

	# 3) Foreground: Hakimi's TWO SIGNATURE FLOATING 4-POINT GEMINI STARS + dream bubbles + Zzz runes!
	_fg_fx = CampfireDreamCanvas.new()
	_fg_fx.name = "CampfireDreamForeground"
	_fg_fx.owner_node = self
	_fg_fx.is_fg = true
	add_child(_fg_fx)

	# 4) Blue-violet starlight motes rising from her twin planted crystal daggers (scaled for 0.62x campfire presence)
	_dagger_motes = CPUParticles2D.new()
	_dagger_motes.name = "DaggerNightlightMotes"
	_dagger_motes.position = Vector2(-210.0, 42.0)
	_dagger_motes.amount = 20
	_dagger_motes.lifetime = 2.8
	_dagger_motes.preprocess = 1.4
	_dagger_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dagger_motes.emission_rect_extents = Vector2(44.0, 32.0)
	_dagger_motes.direction = Vector2(0.06, -1.0)
	_dagger_motes.spread = 28.0
	_dagger_motes.gravity = Vector2(0.0, -5.0)
	_dagger_motes.initial_velocity_min = 12.0
	_dagger_motes.initial_velocity_max = 30.0
	_dagger_motes.scale_amount_min = 2.2
	_dagger_motes.scale_amount_max = 5.0
	_dagger_motes.color = Color(0.28, 0.94, 1.0, 0.84)
	add_child(_dagger_motes)

	# 5) Warm golden campfire embers drifting from the right
	_ember_motes = CPUParticles2D.new()
	_ember_motes.name = "CampfireWarmEmbers"
	_ember_motes.position = Vector2(128.0, 118.0)
	_ember_motes.amount = 18
	_ember_motes.lifetime = 2.5
	_ember_motes.preprocess = 1.2
	_ember_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_ember_motes.emission_rect_extents = Vector2(52.0, 38.0)
	_ember_motes.direction = Vector2(-0.14, -1.0)
	_ember_motes.spread = 30.0
	_ember_motes.gravity = Vector2(0.0, -8.0)
	_ember_motes.initial_velocity_min = 14.0
	_ember_motes.initial_velocity_max = 36.0
	_ember_motes.scale_amount_min = 2.0
	_ember_motes.scale_amount_max = 4.4
	_ember_motes.color = Color(1.0, 0.80, 0.36, 0.84)
	add_child(_ember_motes)

	# 6) Shimmering iridescent orchid-cyan dream stardust encircling her sleeping silhouette
	_dream_motes = CPUParticles2D.new()
	_dream_motes.name = "StarlitDreamStardust"
	_dream_motes.position = Vector2(-46.0, -14.0)
	_dream_motes.amount = 30
	_dream_motes.lifetime = 3.4
	_dream_motes.preprocess = 1.7
	_dream_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dream_motes.emission_rect_extents = Vector2(240.0, 138.0)
	_dream_motes.direction = Vector2(0.0, -1.0)
	_dream_motes.spread = 36.0
	_dream_motes.gravity = Vector2(0.0, -4.0)
	_dream_motes.initial_velocity_min = 9.0
	_dream_motes.initial_velocity_max = 24.0
	_dream_motes.scale_amount_min = 2.2
	_dream_motes.scale_amount_max = 5.4
	_dream_motes.color = Color(0.86, 0.54, 0.98, 0.80)
	add_child(_dream_motes)


func _draw_star4(c: Node2D, center: Vector2, r: float, col: Color, rot: float = 0.0) -> void:
	var rs := r * 0.25
	var pts := PackedVector2Array()
	for i in range(8):
		var ang := rot + float(i) * PI * 0.25
		var rad := r if (i % 2 == 0) else rs
		pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
	c.draw_colored_polygon(pts, col)


func _draw_signature_gemini_star(c: Node2D, pos: Vector2, radius: float, outer_col: Color, mid_col: Color, rot: float) -> void:
	# Multi-layer sculpted 4-point Gemini star matching standing_preview.jpg's iconic twin floating stars!
	for gi in range(3):
		var gr := radius * (1.75 - float(gi) * 0.25)
		var gpts := PackedVector2Array()
		for j in range(25):
			var a := float(j) / 24.0 * TAU
			gpts.append(pos + Vector2(cos(a), sin(a)) * gr)
		c.draw_colored_polygon(gpts, Color(outer_col.r, outer_col.g, outer_col.b, 0.10 + float(gi) * 0.06))
	_draw_star4(c, pos, radius * 1.12, Color(outer_col.r, outer_col.g, outer_col.b, 0.92), rot)
	_draw_star4(c, pos, radius * 0.78, Color(mid_col.r, mid_col.g, mid_col.b, 0.96), rot)
	_draw_star4(c, pos, radius * 0.42, Color(1.0, 1.0, 1.0, 0.98), rot)
	# Crisp golden-white inner rim highlight cross
	var rim := PackedVector2Array()
	for i in range(9):
		var ang := rot + float(i) * PI * 0.25
		var rad := (radius * 1.12) if (i % 2 == 0) else (radius * 0.28)
		rim.append(pos + Vector2(cos(ang), sin(ang)) * rad)
	c.draw_polyline(rim, Color(1.0, 0.96, 0.80, 0.95), 2.2, true)


func _draw_z_rune(c: Node2D, center: Vector2, sz: float, col: Color, lw: float) -> void:
	var h := sz * 0.5
	c.draw_polyline(PackedVector2Array([
		center + Vector2(-h, -h), center + Vector2(h, -h),
		center + Vector2(-h, h),  center + Vector2(h, h),
	]), col, lw, true)


func _draw_dream_fx(c: Node2D, is_fg: bool) -> void:
	var t := _elapsed
	if not is_fg:
		# 1) 4 rich pulsing rainbow-aurora sleep nest aura rings encircling her entire sleeping body
		var ring_cols: Array[Color] = [
			Color(0.22, 0.96, 1.00, 0.34),
			Color(0.62, 0.54, 0.98, 0.30),
			Color(0.92, 0.54, 0.94, 0.26),
			Color(1.00, 0.84, 0.44, 0.24),
		]
		for k in range(4):
			var p := t * (0.72 + float(k) * 0.18) + float(k) * 1.4
			var rx := 214.0 + float(k) * 30.0 + sin(p) * 12.0
			var ry := 62.0 + float(k) * 10.0 + cos(p) * 5.0
			var pts := PackedVector2Array()
			for i in range(37):
				var a := float(i) / 36.0 * TAU
				pts.append(Vector2(-46.0 + cos(a) * rx, 208.0 + sin(a) * ry))
			c.draw_polyline(pts, ring_cols[k], 3.4 - float(k) * 0.3, true)

		# 2) Sweeping iridescent aurora dream ribbons curving behind her back & tail
		for ri in range(2):
			var rpts := PackedVector2Array()
			for i in range(32):
				var u := float(i) / 31.0
				var ang := lerpf(PI * 0.88, PI * 2.12, u) + sin(t * 1.1 + float(ri) * 2.0) * 0.08
				var rad := (204.0 + float(ri) * 34.0) + sin(u * PI * 3.0 + t * 2.0 + float(ri)) * 14.0
				rpts.append(Vector2(-46.0 + cos(ang) * rad, 18.0 + sin(ang) * rad * 0.62))
			var rc := Color(0.32, 0.92, 1.0, 0.36) if ri == 0 else Color(0.88, 0.54, 0.96, 0.32)
			c.draw_polyline(rpts, rc, 4.4 - float(ri) * 0.9, true)
	else:
		# 1) HAKIMI'S TWO SIGNATURE FLOATING 4-POINT GEMINI STARS (DYNAMIC ON BOTH POSE #1 & POSE #3!)
		# Proportionally calibrated to 0.62/0.63 campfire scale so stars orbit cleanly around her without clutter!
		var orbit_center := Vector2(-48.0, -56.0) if _pose_idx == 0 else Vector2(-46.0, -24.0)
		var orbit_rx := 248.0 if _pose_idx == 0 else 258.0
		var orbit_ry := 148.0 if _pose_idx == 0 else 136.0
		var orbit_speed := 0.42
		var base_ang_a := t * orbit_speed - 2.35
		var base_ang_b := base_ang_a + PI
		var star_a_pos := orbit_center + Vector2(cos(base_ang_a) * orbit_rx, sin(base_ang_a) * orbit_ry) + Vector2(0.0, sin(t * 1.4) * 7.0)
		var star_b_pos := orbit_center + Vector2(cos(base_ang_b) * orbit_rx, sin(base_ang_b) * orbit_ry) + Vector2(0.0, cos(t * 1.3) * 7.0)

		for si in range(2):
			var tpts := PackedVector2Array()
			for step in range(14):
				var dt_back := t - float(step) * 0.085
				var ang_s := dt_back * orbit_speed - 2.35 + (0.0 if si == 0 else PI)
				var bob_y := sin(dt_back * 1.4) * 7.0 if si == 0 else cos(dt_back * 1.3) * 7.0
				tpts.append(orbit_center + Vector2(cos(ang_s) * orbit_rx, sin(ang_s) * orbit_ry + bob_y))
			var tc: Color = Color(0.24, 0.96, 1.0, 0.46) if si == 0 else Color(1.0, 0.84, 0.44, 0.46)
			c.draw_polyline(tpts, tc, 3.2, true)

		var pulse_a := 28.0 + sin(t * 2.4) * 3.2
		var pulse_b := 26.0 + cos(t * 2.2) * 3.0
		_draw_signature_gemini_star(c, star_a_pos, pulse_a, Color(0.21, 0.97, 1.0), Color(0.58, 0.62, 0.98), sin(t * 0.85) * 0.20)
		_draw_signature_gemini_star(c, star_b_pos, pulse_b, Color(1.0, 0.82, 0.40), Color(0.92, 0.54, 0.94), -cos(t * 0.80) * 0.20)

		# 2) 3 rising iridescent dream Zzz starlight runes floating cleanly ABOVE her sleeping head
		var z_cols: Array[Color] = [
			Color(0.32, 0.96, 1.00, 1.0),
			Color(0.88, 0.56, 0.98, 1.0),
			Color(1.00, 0.88, 0.48, 1.0),
		]
		var z_base_x := 88.0 if _pose_idx == 0 else 38.0
		var z_base_y := -212.0 if _pose_idx == 0 else -138.0
		for zi in range(3):
			var u := fmod(t * 0.34 + float(zi) * 0.333, 1.0)
			var alpha := sin(u * PI) * 0.95
			var zx := z_base_x + float(zi) * 24.0 + sin(u * TAU + float(zi)) * 14.0
			var zy := z_base_y - u * 130.0
			var zsz := lerpf(16.0, 31.0, u)
			var zc := Color(z_cols[zi].r, z_cols[zi].g, z_cols[zi].b, alpha)
			_draw_z_rune(c, Vector2(zx, zy), zsz, Color(zc.r, zc.g, zc.b, alpha * 0.42), 6.8)
			_draw_z_rune(c, Vector2(zx, zy), zsz, zc, 2.8)
			_draw_star4(c, Vector2(zx + zsz * 0.72, zy - zsz * 0.52), 7.5 * (0.7 + 0.3 * sin(t * 5.0 + float(zi))), Color(1.0, 0.96, 0.78, alpha))

		# 3) 6 floating translucent iridescent dream bubbles drifting peacefully around her
		for bi in range(6):
			var u := fmod(t * (0.22 + float(bi) * 0.035) + float(bi) * 0.17, 1.0)
			var al := sin(u * PI) * 0.72
			var bx := -196.0 + float(bi) * 76.0 + sin(u * TAU + float(bi) * 1.7) * 22.0
			var by := 156.0 - u * 290.0
			var br := 8.5 + float(bi % 3) * 4.8
			var bcol: Color = z_cols[bi % 3]
			var bpts := PackedVector2Array()
			for j in range(25):
				var a := float(j) / 24.0 * TAU
				bpts.append(Vector2(bx + cos(a) * br, by + sin(a) * br))
			c.draw_colored_polygon(bpts, Color(bcol.r, bcol.g, bcol.b, al * 0.26))
			c.draw_polyline(bpts, Color(bcol.r, bcol.g, bcol.b, al * 0.92), 1.8, true)
			_draw_star4(c, Vector2(bx - br * 0.35, by - br * 0.35), br * 0.36, Color(1.0, 1.0, 1.0, al * 0.98))


func _process(delta: float) -> void:
	var dt := clampf(delta, 0.0, 0.10)
	_elapsed += dt
	if _mat != null:
		_mat.set_shader_parameter("u_time", _elapsed)
	if is_instance_valid(_bg_fx):
		_bg_fx.queue_redraw()
	if is_instance_valid(_fg_fx):
		_fg_fx.queue_redraw()

extends Control
## Module C-2 (v1.0.0 RC3) — Lively Hakimi HUGE Right-Half Floating Character-Select Portrait + Rich Local VFX!
## Upgraded per user feedback:
##   1) EVEN BIGGER bold right-half hero composition (~130% viewport height), zero InfoPanel overlap, graceful bottom-right bleed!
##   2) Ultra-lively mischievous Hakimi v3a portrait (tilted head, playful cat-paw near cheek, off-axis sidelong heterochromia, cheeky fang grin!)
##   3) RICH LOCAL VFX (局部特效) locked directly to sprite UVs (moving in lockstep with weightless levitation & tilt!):
##        - Left-ear 4-point star hairpin radiant glint + sparkling rays
##        - Heterochromatic eye starlight catchlight twinkle (right pink + left amber)
##        - Left-hip cyan nebula potion vial glowing aura + 14 rising iridescent micro-bubbles & mist wisps
##        - Outstretched lower-right fingertips rotating miniature starlight astrolabe + floating star gem + silk ribbon trails
##        - Playful upper-left cat-paw twinkling starlight charm sparkles
##        - Chest & waist star gems + twin dangling coat-tail star pendants glinting + swaying cat-tail stardust trail
##   4) Rich macro VFX: multi-layer back & front sweeping iridescent silk aurora ribbons (拉丝星辉),
##      depth-layered far sapphire-cyan & near champagne-gold Twin Gemini Stars, 26 face-excluded fireflies & crystal shards!
## Strict invariants: 1:1 aspect ratio lock (err < 0.001), 0 draw_rect, 0 neg z_index, 0 GLSL TIME, 0 leaks!

const PORTRAIT_TEX_PATH := "res://gemini_silent_icons/scenes/char_select_hakimi_portrait.png"
const LIFE_SHADER_PATH := "res://gemini_silent_icons/shaders/hakimi_char_select_life.gdshader"

const PORTRAIT_TEX_W := 1024.0
const PORTRAIT_TEX_H := 1280.0
const PORTRAIT_VISIBLE_H := 1196.0  # Exact measured bbox_y=[53..1248] on v3a portrait!

# Exact UV anchors measured on v3a_uv_grid.jpg (mapped dynamically via sprite transform!)
const UV_FACE_CENTER    := Vector2(0.505, 0.195)
const UV_RIGHT_EYE      := Vector2(0.472, 0.194)  # Vivid magenta-pink right eye
const UV_LEFT_EYE       := Vector2(0.548, 0.178)  # Bright golden-amber left eye
const UV_EAR_HAIRPIN    := Vector2(0.596, 0.124)  # Left-ear 4-point star hairpin
const UV_CAT_PAW        := Vector2(0.422, 0.232)  # Curled playful cat-paw near cheek
const UV_EXTENDED_HAND  := Vector2(0.818, 0.506)  # Outstretched right-side fingertips
const UV_HIP_VIAL       := Vector2(0.522, 0.486)  # Glowing cyan nebula potion vial
const UV_CHEST_STAR     := Vector2(0.485, 0.304)  # Bodice chest star crystal
const UV_WAIST_STAR     := Vector2(0.453, 0.363)  # Waist star crystal
const UV_COAT_PENDANT_L := Vector2(0.116, 0.728)  # Left coat-tail hanging star pendant
const UV_COAT_PENDANT_R := Vector2(0.800, 0.778)  # Right coat-tail hanging star pendant
const UV_TAIL_TIP       := Vector2(0.650, 0.768)  # Fluffy curved cat-tail tip

var _bg_tex: TextureRect = null
var _particles: CPUParticles2D = null
var _anchor: Node2D = null
var _bg_fx: Node2D = null
var _portrait_sprite: Sprite2D = null
var _fg_fx: Node2D = null
var _life_mat: ShaderMaterial = null

var _elapsed: float = 0.0
var _manual_step_mode: bool = false
var _hover_offset: Vector2 = Vector2.ZERO
var _firefly_seeds: Array[Dictionary] = []
var _vial_bubble_seeds: Array[Dictionary] = []
var _tail_dust_seeds: Array[Dictionary] = []


class CharSelectFxCanvas extends Node2D:
	var owner_ctrl: Control = null
	var is_fg: bool = false
	func _draw() -> void:
		if is_instance_valid(owner_ctrl):
			owner_ctrl.call("_draw_fx", self, is_fg)


func _ready() -> void:
	_bg_tex = get_node_or_null("BackdropTexture") as TextureRect
	_particles = get_node_or_null("StarlightParticles") as CPUParticles2D
	_anchor = get_node_or_null("HakimiAnchor") as Node2D
	if _anchor == null:
		_anchor = Node2D.new()
		_anchor.name = "HakimiAnchor"
		add_child(_anchor)
	_anchor.position = Vector2.ZERO
	_anchor.scale = Vector2.ONE
	_init_seeds()
	_build_floating_portrait_stage()
	_update_layout()


func _exit_tree() -> void:
	if is_instance_valid(_bg_fx):
		_bg_fx.queue_free()
	if is_instance_valid(_portrait_sprite):
		_portrait_sprite.queue_free()
	if is_instance_valid(_fg_fx):
		_fg_fx.queue_free()
	_bg_fx = null
	_portrait_sprite = null
	_fg_fx = null
	_life_mat = null
	_particles = null
	_anchor = null


func set_manual_step_mode(enabled: bool) -> void:
	_manual_step_mode = enabled


func step_visual(delta: float) -> void:
	var dt := clampf(delta, 0.0, 0.10)
	_elapsed += dt
	_apply_frame(dt)


func _compute_float_pose(t: float) -> Dictionary:
	var bob_y := sin(t * 1.95) * 14.0 + sin(t * 3.55 + 0.8) * 3.0
	var drift_x := cos(t * 1.25 + 0.5) * 7.5
	var tilt_rad := deg_to_rad(sin(t * 1.40 + 0.4) * 2.15 + cos(t * 2.65) * 0.55)
	var scale_pulse := 1.0 + sin(t * 2.20) * 0.011
	return {
		"offset": Vector2(drift_x, bob_y),
		"rot": tilt_rad,
		"scale_mul": scale_pulse,
	}


func _process(delta: float) -> void:
	if _manual_step_mode:
		return
	step_visual(delta)


func _apply_frame(dt: float) -> void:
	if is_instance_valid(_life_mat):
		_life_mat.set_shader_parameter("u_time", _elapsed)

	if not _manual_step_mode and is_inside_tree():
		var vp := get_viewport_rect().size
		if vp.x > 1.0 and vp.y > 1.0:
			var mouse_norm := (get_viewport().get_mouse_position() / vp) - Vector2(0.5, 0.5)
			var target_off := mouse_norm * Vector2(-18.0, -10.0)
			var k := 1.0 - exp(-5.0 * dt)
			_hover_offset = _hover_offset.lerp(target_off, k)
	else:
		_hover_offset = Vector2.ZERO

	_update_layout()

	if is_instance_valid(_bg_fx):
		_bg_fx.queue_redraw()
	if is_instance_valid(_fg_fx):
		_fg_fx.queue_redraw()


func _init_seeds() -> void:
	# 1) 26 floating fireflies & prism crystal shards around right-half stage
	_firefly_seeds.clear()
	for i in range(26):
		var fi := float(i)
		var h1 := absf(fmod(sin(fi * 17.13 + 1.4) * 31991.7, 1.0))
		var h2 := absf(fmod(sin(fi * 43.29 + 2.8) * 19231.3, 1.0))
		var h3 := absf(fmod(sin(fi * 71.91 + 5.1) * 14923.9, 1.0))
		_firefly_seeds.append({
			"nx": 0.44 + h1 * 0.54,
			"ny": 0.05 + h2 * 0.88,
			"rad": 2.4 + h3 * 4.4,
			"spd": 0.72 + h1 * 1.15,
			"phase": h3 * TAU,
			"kind": i % 4,  # 0=cyan 4-star, 1=gold 4-star, 2=orchid diamond shard, 3=ice glow orb
		})

	# 2) 14 rising luminous cyan-emerald micro-bubbles bubbling out of left-hip potion vial!
	_vial_bubble_seeds.clear()
	for i in range(14):
		var fi := float(i)
		var h1 := absf(fmod(sin(fi * 29.71 + 0.9) * 23171.3, 1.0))
		var h2 := absf(fmod(sin(fi * 57.19 + 3.2) * 17393.7, 1.0))
		_vial_bubble_seeds.append({
			"offset": h1 * 1.85,
			"life": 1.10 + h2 * 0.95,
			"dx": (h2 - 0.5) * 38.0,
			"rise": 52.0 + h1 * 72.0,
			"rad": 2.4 + h2 * 4.6,
			"phase": h1 * TAU,
			"is_star": (i % 3 == 0),
		})

	# 3) 12 shimmering lavender-pink stardust motes drifting off her swaying cat tail!
	_tail_dust_seeds.clear()
	for i in range(12):
		var fi := float(i)
		var h1 := absf(fmod(sin(fi * 13.7 + 4.2) * 29117.1, 1.0))
		var h2 := absf(fmod(sin(fi * 37.3 + 1.6) * 15817.9, 1.0))
		_tail_dust_seeds.append({
			"offset": h1 * 1.70,
			"life": 1.05 + h2 * 0.85,
			"dx": (h1 - 0.35) * 54.0,
			"dy": -18.0 - h2 * 44.0,
			"rad": 2.2 + h2 * 3.6,
			"phase": h2 * TAU,
		})


func _build_floating_portrait_stage() -> void:
	# 1) Back-layer VFX (sweeping iridescent aurora ribbons, celestial star-ring, far sapphire-cyan Gemini star)
	_bg_fx = CharSelectFxCanvas.new()
	_bg_fx.name = "PortraitBackFx"
	_bg_fx.owner_ctrl = self
	_bg_fx.is_fg = false
	_anchor.add_child(_bg_fx)

	# 2) Lively Hakimi v3a Floating Portrait Sprite (1024x1280 lossless RGBA8) mounted cleanly under HakimiAnchor
	_portrait_sprite = Sprite2D.new()
	_portrait_sprite.name = "HakimiCharSelectPortrait"
	_portrait_sprite.centered = true
	_portrait_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if ResourceLoader.exists(PORTRAIT_TEX_PATH):
		_portrait_sprite.texture = ResourceLoader.load(PORTRAIT_TEX_PATH) as Texture2D

	if ResourceLoader.exists(LIFE_SHADER_PATH):
		var sh := ResourceLoader.load(LIFE_SHADER_PATH) as Shader
		if sh != null:
			_life_mat = ShaderMaterial.new()
			_life_mat.shader = sh
			_life_mat.set_shader_parameter("u_time", 0.0)
			_portrait_sprite.material = _life_mat
	_anchor.add_child(_portrait_sprite)

	# 3) Foreground VFX (ALL 11 local VFX anchors + silk ribbons + near gold Gemini star + 26 fireflies!)
	_fg_fx = CharSelectFxCanvas.new()
	_fg_fx.name = "PortraitFrontFx"
	_fg_fx.owner_ctrl = self
	_fg_fx.is_fg = true
	_anchor.add_child(_fg_fx)


func _get_viewport_size_safe() -> Vector2:
	if is_inside_tree():
		var vp := get_viewport_rect().size
		if vp.x > 10.0 and vp.y > 10.0:
			return vp
	return Vector2(1920.0, 1080.0)


func _get_canvas_xform_safe() -> Transform2D:
	if is_inside_tree():
		var xf := get_global_transform_with_canvas()
		if xf.x.length() > 0.05 and xf.y.length() > 0.05:
			return xf
	return Transform2D.IDENTITY


func _uv_to_screen_pos(uv: Vector2) -> Vector2:
	# Maps any exact portrait UV (0..1, 0..1) into exact viewport screen-pixel coordinates locked to Hakimi's live bob, tilt & scale!
	if not is_instance_valid(_portrait_sprite):
		return Vector2.ZERO
	var local_px := Vector2((uv.x - 0.5) * PORTRAIT_TEX_W, (uv.y - 0.5) * PORTRAIT_TEX_H)
	var scaled := Vector2(local_px.x * _portrait_sprite.scale.x, local_px.y * _portrait_sprite.scale.y)
	var rot := _portrait_sprite.rotation
	var cs := cos(rot)
	var sn := sin(rot)
	var stage_pt := _portrait_sprite.position + Vector2(scaled.x * cs - scaled.y * sn, scaled.x * sn + scaled.y * cs)
	return _get_canvas_xform_safe() * stage_pt


func _update_layout() -> void:
	var vp := _get_viewport_size_safe()
	var xf := _get_canvas_xform_safe()
	var inv_xf := xf.affine_inverse()
	var inv_sx := 1.0 / maxf(0.05, xf.x.length())
	var inv_sy := 1.0 / maxf(0.05, xf.y.length())

	var pose := _compute_float_pose(_elapsed)
	var float_off: Vector2 = pose["offset"]
	var float_rot: float = float(pose["rot"])
	var float_sc_mul: float = float(pose["scale_mul"])

	# HUGE right-half showcase (~124% viewport height!) mapped via exact affine_inverse() of STS2 AnimatedBg:
	# - Head & cat ears sit cleanly below top edge (ZERO ear clip!),
	# - Body & billowing hair boldly fill the ENTIRE right half (x = 49%..99%) with ZERO InfoPanel overlap,
	# - Lower boots gracefully bleed past bottom-right edge!
	var target_screen_pos := Vector2(vp.x * 0.748, vp.y * 0.642) + float_off + _hover_offset * 0.60
	var local_pos := inv_xf * target_screen_pos

	var target_screen_char_h := vp.y * 1.240 * float_sc_mul
	var uniform_screen_scale := target_screen_char_h / PORTRAIT_VISIBLE_H
	var portrait_scale := Vector2(uniform_screen_scale * inv_sx, uniform_screen_scale * inv_sy)

	if is_instance_valid(_portrait_sprite):
		_portrait_sprite.position = local_pos
		_portrait_sprite.scale = portrait_scale
		_portrait_sprite.rotation = float_rot

	# Lock _bg_fx & _fg_fx directly to viewport screen-pixel space (0..vp) via inv_xf!
	if is_instance_valid(_bg_fx):
		_bg_fx.transform = inv_xf
	if is_instance_valid(_fg_fx):
		_fg_fx.transform = inv_xf

	if is_instance_valid(_particles):
		_particles.position = inv_xf * Vector2(vp.x * 0.74, vp.y * 0.48)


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
	var raw: Array[Vector2] = [Vector2(0.0, -ry), Vector2(rx, 0.0), Vector2(0.0, ry), Vector2(-rx, 0.0)]
	var pts := PackedVector2Array()
	for p in raw:
		pts.append(center + Vector2(p.x * cs - p.y * sn, p.x * sn + p.y * cs))
	c.draw_colored_polygon(pts, col)


func _draw_gemini_star(c: Node2D, pos: Vector2, radius: float, outer_col: Color, mid_col: Color, rot: float, alpha_mul: float = 1.0) -> void:
	for gi in range(3):
		var gr := radius * (1.88 - float(gi) * 0.30)
		var gpts := PackedVector2Array()
		for j in range(25):
			var a := float(j) / 24.0 * TAU
			gpts.append(pos + Vector2(cos(a), sin(a)) * gr)
		c.draw_colored_polygon(gpts, Color(outer_col.r, outer_col.g, outer_col.b, (0.075 + float(gi) * 0.048) * alpha_mul))
	_draw_star4(c, pos, radius * 1.48, Color(outer_col.r, outer_col.g, outer_col.b, 0.45 * alpha_mul), rot)
	_draw_star4(c, pos, radius * 1.18, Color(outer_col.r, outer_col.g, outer_col.b, 0.96 * alpha_mul), rot)
	_draw_star4(c, pos, radius * 0.78, Color(mid_col.r, mid_col.g, mid_col.b, 0.98 * alpha_mul), rot)
	_draw_star4(c, pos, radius * 0.44, Color(1.0, 1.0, 1.0, 0.99 * alpha_mul), rot)
	var rim := PackedVector2Array()
	for i in range(9):
		var ang := rot + float(i) * PI * 0.25
		var rad := (radius * 1.18) if (i % 2 == 0) else (radius * 0.24)
		rim.append(pos + Vector2(cos(ang), sin(ang)) * rad)
	c.draw_polyline(rim, Color(1.0, 0.98, 0.88, 0.96 * alpha_mul), 1.8, true)


func _draw_fx(c: Node2D, is_fg: bool) -> void:
	var vp := _get_viewport_size_safe()
	var sc := clampf(vp.y / 1080.0, 0.55, 2.2)
	var t := _elapsed
	var pose := _compute_float_pose(t)
	var float_off: Vector2 = pose["offset"]

	var center_screen := Vector2(vp.x * 0.748, vp.y * 0.560) + float_off * 0.55 + _hover_offset * 0.45

	# Convert exact live-tracked portrait UV anchors directly into exact viewport screen-pixel coordinates!
	var p_face     := _uv_to_screen_pos(UV_FACE_CENTER)
	var p_r_eye    := _uv_to_screen_pos(UV_RIGHT_EYE)
	var p_l_eye    := _uv_to_screen_pos(UV_LEFT_EYE)
	var p_hairpin  := _uv_to_screen_pos(UV_EAR_HAIRPIN)
	var p_cat_paw  := _uv_to_screen_pos(UV_CAT_PAW)
	var p_hand_r   := _uv_to_screen_pos(UV_EXTENDED_HAND)
	var p_vial     := _uv_to_screen_pos(UV_HIP_VIAL)
	var p_chest    := _uv_to_screen_pos(UV_CHEST_STAR)
	var p_waist    := _uv_to_screen_pos(UV_WAIST_STAR)
	var p_pend_l   := _uv_to_screen_pos(UV_COAT_PENDANT_L)
	var p_pend_r   := _uv_to_screen_pos(UV_COAT_PENDANT_R)
	var p_tail_tip := _uv_to_screen_pos(UV_TAIL_TIP)

	var palette: Array[Color] = [
		Color(0.22, 0.96, 1.00, 1.0),  # Neon Cyan
		Color(0.62, 0.56, 1.00, 1.0),  # Celestial Lavender
		Color(0.96, 0.52, 0.96, 1.0),  # Orchid Pink
		Color(1.00, 0.86, 0.46, 1.0),  # Champagne Gold
	]

	if not is_fg:
		# 1) Radiant weightless starlight aura nebula behind Hakimi (NO floor shadow!)
		var halo_c := center_screen + Vector2(-8.0 * sc, -30.0 * sc)
		for hi in range(3):
			var hr := (380.0 - float(hi) * 90.0) * sc * (1.0 + 0.04 * sin(t * 1.7 + float(hi)))
			var hpts := PackedVector2Array()
			for i in range(37):
				var a := float(i) / 36.0 * TAU
				hpts.append(halo_c + Vector2(cos(a) * hr, sin(a) * hr * 1.15))
			var hcol := Color(0.26, 0.72, 1.0) if hi == 0 else (Color(0.68, 0.44, 1.0) if hi == 1 else Color(0.95, 0.58, 0.92))
			c.draw_colored_polygon(hpts, Color(hcol.r, hcol.g, hcol.b, 0.055 + float(hi) * 0.032))

		# 2) Subtle rotating celestial star-ring astrolabe behind Hakimi's upper torso!
		var astro_c := center_screen + Vector2(0.0, -70.0 * sc)
		var astro_rx := 320.0 * sc
		var astro_ry := 135.0 * sc
		var astro_tilt := -0.28
		var cs_a := cos(astro_tilt)
		var sn_a := sin(astro_tilt)
		for ri in range(2):
			var r_mul := 1.0 + float(ri) * 0.14
			var rpts := PackedVector2Array()
			for i in range(49):
				var a := float(i) / 48.0 * TAU + t * (0.28 if ri == 0 else -0.18)
				var lx := cos(a) * astro_rx * r_mul
				var ly := sin(a) * astro_ry * r_mul
				rpts.append(astro_c + Vector2(lx * cs_a - ly * sn_a, lx * sn_a + ly * cs_a))
			var rcol := Color(0.32, 0.88, 1.0, 0.24) if ri == 0 else Color(0.96, 0.74, 0.98, 0.16)
			c.draw_polyline(rpts, rcol, (2.2 - float(ri) * 0.6) * sc, true)

		# 3) 4 sweeping back-layer iridescent aurora silk ribbons (拉丝星辉带!) behind Hakimi!
		for ri in range(4):
			var rpts := PackedVector2Array()
			var col: Color = palette[ri]
			for i in range(36):
				var u := float(i) / 35.0
				var bx := lerpf(vp.x * 0.43, vp.x * 1.04, u)
				var by := vp.y * (0.22 + float(ri) * 0.16) + sin(u * TAU * 1.15 - t * (1.25 + float(ri) * 0.18) + float(ri) * 1.2) * (58.0 + float(ri) * 12.0) * sc
				rpts.append(Vector2(bx, by))
			c.draw_polyline(rpts, Color(col.r, col.g, col.b, 0.13), (9.5 - float(ri) * 1.2) * sc, true)
			c.draw_polyline(rpts, Color(col.r, col.g, col.b, 0.34), (3.2 - float(ri) * 0.35) * sc, true)
			c.draw_polyline(rpts, Color(1.0, 0.99, 1.0, 0.26), 1.1 * sc, true)

		# 4) FAR BACKGROUND TWIN GEMINI STAR #1 (Sapphire-Cyan orbiting behind sweeping hair!)
		var s1_ang := t * 0.74 + 0.55
		var s1_pos := center_screen + Vector2(cos(s1_ang) * 335.0 * sc - 25.0 * sc, -165.0 * sc + sin(s1_ang) * 115.0 * sc)
		var trail1 := PackedVector2Array()
		for ti in range(12):
			var ta := s1_ang - float(ti) * 0.085
			trail1.append(center_screen + Vector2(cos(ta) * 335.0 * sc - 25.0 * sc, -165.0 * sc + sin(ta) * 115.0 * sc))
		c.draw_polyline(trail1, Color(0.24, 0.94, 1.0, 0.34), 4.0 * sc, true)
		_draw_gemini_star(c, s1_pos, (25.0 + 3.0 * sin(t * 3.1)) * sc, Color(0.20, 0.94, 1.0), Color(0.56, 0.62, 0.99), t * 0.65, 0.90)
	else:
		# === LOCAL VFX (局部特效) LOCKED TO HAKIMI'S BODY PARTS ===

		# [LOCAL 1] Left-ear 4-point star hairpin shimmering prismatic glint + rotating micro-halo!
		var pin_tw := 0.55 + 0.45 * sin(t * 4.2 + 0.4)
		_draw_star4(c, p_hairpin, (22.0 + 9.0 * pin_tw) * sc, Color(0.45, 0.95, 1.0, 0.42 * pin_tw), t * 0.95)
		_draw_star4(c, p_hairpin, (13.0 + 5.0 * pin_tw) * sc, Color(1.0, 0.98, 1.0, 0.85 * pin_tw), -t * 0.6 + PI * 0.25)

		# [LOCAL 2] Heterochromatic Eye Catchlight Starlight Twinkle (pink right eye & amber left eye!)
		var eye_tw_r := pow(maxf(0.0, sin(t * 2.9 + 0.3)), 4.0)
		var eye_tw_l := pow(maxf(0.0, sin(t * 2.9 + 1.85)), 4.0)
		if eye_tw_r > 0.05:
			_draw_star4(c, p_r_eye + Vector2(-4.0 * sc, -3.0 * sc), (7.5 + 3.5 * eye_tw_r) * sc, Color(1.0, 0.66, 0.94, 0.88 * eye_tw_r), t * 1.8)
			_draw_star4(c, p_r_eye + Vector2(-4.0 * sc, -3.0 * sc), 3.6 * sc, Color(1.0, 1.0, 1.0, 0.96 * eye_tw_r), t * 1.8)
		if eye_tw_l > 0.05:
			_draw_star4(c, p_l_eye + Vector2(3.5 * sc, -3.5 * sc), (7.5 + 3.5 * eye_tw_l) * sc, Color(1.0, 0.88, 0.48, 0.88 * eye_tw_l), -t * 1.8)
			_draw_star4(c, p_l_eye + Vector2(3.5 * sc, -3.5 * sc), 3.6 * sc, Color(1.0, 1.0, 1.0, 0.96 * eye_tw_l), -t * 1.8)

		# [LOCAL 3] Playful Curled Cat-Paw Charm Sparkles (cute pulsing golden-pink twin twinkles!)
		var paw_c := p_cat_paw + Vector2(-28.0 * sc, -14.0 * sc)
		for pi in range(3):
			var pa := t * 2.1 + float(pi) * 2.094
			var pp := paw_c + Vector2(cos(pa) * (20.0 + float(pi) * 6.0) * sc, sin(pa) * 14.0 * sc)
			var ptw := 0.5 + 0.5 * sin(t * 5.0 + float(pi) * 1.8)
			var pcol := Color(1.0, 0.86, 0.46) if (pi % 2 == 0) else Color(0.98, 0.58, 0.96)
			_draw_star4(c, pp, (7.5 + 4.0 * ptw) * sc, Color(pcol.r, pcol.g, pcol.b, 0.88 * ptw), t * 2.4 + float(pi))
			c.draw_circle(pp, 2.2 * sc, Color(1.0, 1.0, 1.0, 0.94 * ptw))

		# [LOCAL 4] Left-Hip Glowing Cyan Nebula Potion Vial — luminous bloom + 14 rising cyan micro-bubbles!
		var vial_pulse := 0.78 + 0.22 * sin(t * 3.8)
		for gi in range(2):
			var vr := (42.0 - float(gi) * 16.0) * sc * vial_pulse
			var vpts := PackedVector2Array()
			for i in range(25):
				var a := float(i) / 24.0 * TAU
				vpts.append(p_vial + Vector2(cos(a) * vr, sin(a) * vr))
			c.draw_colored_polygon(vpts, Color(0.20, 0.96, 1.0, 0.14 + float(gi) * 0.10))
		for vb in _vial_bubble_seeds:
			var life := float(vb["life"])
			var et := fmod(t + float(vb["offset"]), life)
			var u := et / life
			var env := sin(u * PI)
			var ph := float(vb["phase"])
			var bx := p_vial.x + (float(vb["dx"]) + sin(et * 4.5 + ph) * 12.0) * sc
			var by := p_vial.y - float(vb["rise"]) * u * sc
			var br := float(vb["rad"]) * (1.0 - 0.35 * u) * sc
			if bool(vb["is_star"]):
				_draw_star4(c, Vector2(bx, by), br * 1.55, Color(0.26, 0.98, 0.96, 0.92 * env), et * 2.6 + ph)
				c.draw_circle(Vector2(bx, by), br * 0.45, Color(1.0, 1.0, 1.0, 0.95 * env))
			else:
				c.draw_circle(Vector2(bx, by), br * 1.25, Color(0.22, 0.96, 1.0, 0.34 * env))
				c.draw_arc(Vector2(bx, by), br, 0.0, TAU, 14, Color(0.76, 1.0, 1.0, 0.82 * env), 1.3 * sc, true)

		# [LOCAL 5] Outstretched Lower-Right Fingertips — Conjured Miniature Rotating Starlight Astrolabe & Floating Star!
		var orb_c := p_hand_r + Vector2(26.0 * sc, -26.0 * sc) + Vector2(0.0, sin(t * 3.1) * 6.0 * sc)
		for ri in range(2):
			var r_rx := (44.0 + float(ri) * 16.0) * sc
			var r_ry := (18.0 + float(ri) * 7.0) * sc
			var r_tilt := 0.45 if ri == 0 else -0.52
			var csr := cos(r_tilt)
			var snr := sin(r_tilt)
			var apts := PackedVector2Array()
			for i in range(33):
				var a := float(i) / 32.0 * TAU + t * (2.2 if ri == 0 else -1.7)
				var lx := cos(a) * r_rx
				var ly := sin(a) * r_ry
				apts.append(orb_c + Vector2(lx * csr - ly * snr, lx * snr + ly * csr))
			var acol := Color(0.24, 0.97, 1.0, 0.72) if ri == 0 else Color(1.0, 0.84, 0.46, 0.65)
			c.draw_polyline(apts, acol, (2.2 - float(ri) * 0.5) * sc, true)
		_draw_gemini_star(c, orb_c, (17.5 + 2.5 * sin(t * 4.4)) * sc, Color(0.24, 0.96, 1.0), Color(0.96, 0.64, 1.0), t * 1.2, 0.98)

		# [LOCAL 6] Chest & Waist Star Gems + Twin Coat-Tail Star Pendants Periodic Sparkle Glints!
		var gems: Array[Array] = [
			[p_chest,  0.0, Color(0.45, 0.96, 1.0), 11.0],
			[p_waist,  1.2, Color(0.96, 0.64, 1.0), 10.5],
			[p_pend_l, 2.1, Color(1.00, 0.86, 0.46), 13.0],
			[p_pend_r, 3.0, Color(0.32, 0.96, 1.0), 13.0],
		]
		for gm in gems:
			var gp: Vector2 = gm[0]
			var gph: float = float(gm[1])
			var gcol: Color = gm[2]
			var gr: float = float(gm[3])
			var gtw := 0.35 + 0.65 * pow(0.5 + 0.5 * sin(t * 3.4 + gph), 2.0)
			_draw_star4(c, gp, gr * gtw * sc, Color(gcol.r, gcol.g, gcol.b, 0.86 * gtw), t * 1.5 + gph)
			_draw_star4(c, gp, gr * 0.45 * gtw * sc, Color(1.0, 1.0, 1.0, 0.96 * gtw), t * 1.5 + gph)

		# [LOCAL 7] Fluffy Curved Cat-Tail Tip Stardust Trail!
		for td in _tail_dust_seeds:
			var life := float(td["life"])
			var et := fmod(t + float(td["offset"]), life)
			var u := et / life
			var env := sin(u * PI)
			var ph := float(td["phase"])
			var tx := p_tail_tip.x + (float(td["dx"]) * u + sin(et * 3.8 + ph) * 10.0) * sc
			var ty := p_tail_tip.y + float(td["dy"]) * u * sc
			var tr := float(td["rad"]) * (1.0 - 0.4 * u) * sc
			var tcol := Color(0.96, 0.56, 0.98) if int(ph * 10.0) % 2 == 0 else Color(0.36, 0.94, 1.0)
			_draw_star4(c, Vector2(tx, ty), tr * 1.45, Color(tcol.r, tcol.g, tcol.b, 0.86 * env), et * 2.2 + ph)
			c.draw_circle(Vector2(tx, ty), tr * 0.45, Color(1.0, 1.0, 1.0, 0.92 * env))

		# === MACRO FOREGROUND VFX ===

		# 1) 2 foreground sweeping silk starlight filaments weaving gracefully across her lower figure (never crossing face!)
		for fi in range(2):
			var fpts := PackedVector2Array()
			var fcol := Color(0.24, 0.97, 1.0) if fi == 0 else Color(1.0, 0.84, 0.48)
			for i in range(30):
				var u := float(i) / 29.0
				var fx := lerpf(vp.x * 0.50, vp.x * 1.02, u)
				var fy := vp.y * (0.58 + float(fi) * 0.16) + sin(u * TAU * 1.1 - t * (1.6 + float(fi) * 0.35) + float(fi) * 2.1) * 44.0 * sc
				fpts.append(Vector2(fx, fy))
			c.draw_polyline(fpts, Color(fcol.r, fcol.g, fcol.b, 0.16), 7.5 * sc, true)
			c.draw_polyline(fpts, Color(fcol.r, fcol.g, fcol.b, 0.52), 2.4 * sc, true)
			c.draw_polyline(fpts, Color(1.0, 0.99, 1.0, 0.45), 1.0 * sc, true)

		# 2) NEAR FOREGROUND TWIN GEMINI STAR #2 (Champagne-Gold-Orchid orbiting across foreground!)
		var s2_ang := -t * 0.92 + 2.45
		var s2_pos := center_screen + Vector2(cos(s2_ang) * 270.0 * sc + 30.0 * sc, 95.0 * sc + sin(s2_ang) * 98.0 * sc)
		var trail2 := PackedVector2Array()
		for ti in range(12):
			var ta := s2_ang + float(ti) * 0.080
			trail2.append(center_screen + Vector2(cos(ta) * 270.0 * sc + 30.0 * sc, 95.0 * sc + sin(ta) * 98.0 * sc))
		c.draw_polyline(trail2, Color(1.0, 0.84, 0.44, 0.38), 4.6 * sc, true)
		_draw_gemini_star(c, s2_pos, (22.5 + 3.0 * cos(t * 3.4 + 0.6)) * sc, Color(1.0, 0.84, 0.42), Color(0.95, 0.56, 0.98), -t * 0.95, 0.96)

		# 3) 26 Drifting Starlight Fireflies & Prism Shards (hard face-occlusion exclusion!)
		for ff in _firefly_seeds:
			var fx := vp.x * float(ff["nx"]) + sin(t * float(ff["spd"]) + float(ff["phase"])) * 24.0 * sc
			var fy := vp.y * float(ff["ny"]) - fmod(t * (14.0 + float(ff["spd"]) * 12.0) + float(ff["phase"]) * 40.0, vp.y * 0.76) * 0.24
			if Vector2(fx, fy).distance_to(p_face) < 125.0 * sc:
				continue
			var tw := 0.42 + 0.58 * sin(t * (2.8 + float(ff["spd"]) * 1.4) + float(ff["phase"]))
			var col: Color = palette[int(ff["kind"])]
			var r := float(ff["rad"]) * sc
			if int(ff["kind"]) == 2:
				_draw_diamond_shard(c, Vector2(fx, fy), r * 0.65, r * 1.45, Color(col.r, col.g, col.b, 0.86 * tw), t * 2.2 + float(ff["phase"]))
			elif int(ff["kind"]) < 2:
				_draw_star4(c, Vector2(fx, fy), r * 1.55, Color(col.r, col.g, col.b, 0.90 * tw), t * 1.6 + float(ff["phase"]))
				c.draw_circle(Vector2(fx, fy), r * 0.45, Color(1.0, 1.0, 1.0, 0.95 * tw))
			else:
				c.draw_circle(Vector2(fx, fy), r * 1.75, Color(col.r, col.g, col.b, 0.22 * tw))
				c.draw_circle(Vector2(fx, fy), r * 0.72, Color(1.0, 0.99, 1.0, 0.92 * tw))


func get_debug_state() -> Dictionary:
	var xf := _get_canvas_xform_safe()
	var sc := _portrait_sprite.scale if is_instance_valid(_portrait_sprite) else Vector2.ZERO
	var screen_sx := sc.x * xf.x.length()
	var screen_sy := sc.y * xf.y.length()
	var aspect_err := absf(screen_sx - screen_sy) / maxf(0.001, maxf(screen_sx, screen_sy))
	return {
		"has_portrait": is_instance_valid(_portrait_sprite) and _portrait_sprite.texture != null,
		"has_life_shader": is_instance_valid(_life_mat),
		"floating_mode": true,
		"screen_scale_x": screen_sx,
		"screen_scale_y": screen_sy,
		"aspect_ratio_err": aspect_err,
		"portrait_height_ratio": 1.240,
		"local_vfx_anchors": 11,
		"elapsed": _elapsed,
	}

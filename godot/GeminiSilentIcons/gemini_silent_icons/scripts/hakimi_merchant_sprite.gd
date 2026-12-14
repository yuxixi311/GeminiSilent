extends Node2D
## Module C-2 (Wave 2 v3.0) — Dedicated Dynamic Non-Combat Shop/Merchant Hakimi Visual
## Candid 3/4 side-profile crouching sprite peering eagerly at shop relics (ZERO combat stance!)
## surrounded by Hakimi's TWO SIGNATURE FLOATING 4-POINT GEMINI STARS (cyan-sapphire & gold-orchid)
## + RICH FULL-BODY SURROUNDING iridescent prism aurora ribbons, ground rings, orbiting 4-point sparkles,
## gleaming fingertip discovery ripples, and triple starlight particle streams!
## Pure dt-driven u_time (0.0% 30/60/144fps drift, 0 draw_rect, 0 negative z_index, 0 leaks!).

const MERCHANT_TEX_PATH := "res://gemini_silent_icons/scenes/merchant_hakimi.png"
const MERCHANT_SHADER_PATH := "res://gemini_silent_icons/shaders/hakimi_merchant_life.gdshader"

var _elapsed: float = 0.0
var _bg_fx: Node2D = null
var _sprite: Sprite2D = null
var _fg_fx: Node2D = null
var _mat: ShaderMaterial = null
var _spark_gold: CPUParticles2D = null
var _spark_prism: CPUParticles2D = null
var _spark_orchid: CPUParticles2D = null


class MerchantAuraCanvas extends Node2D:
	var owner_node: Node2D = null
	var is_fg: bool = false
	func _draw() -> void:
		if is_instance_valid(owner_node):
			owner_node.call("_draw_merchant_fx", self, is_fg)


func _ready() -> void:
	name = "HakimiMerchantVisual"
	_build_visual()


func _exit_tree() -> void:
	for ch in get_children():
		if is_instance_valid(ch):
			ch.queue_free()
	_bg_fx = null
	_sprite = null
	_fg_fx = null
	_mat = null
	_spark_gold = null
	_spark_prism = null
	_spark_orchid = null


func _build_visual() -> void:
	# 1) Back full-body iridescent aurora halo + dual sweeping prism ribbons
	_bg_fx = MerchantAuraCanvas.new()
	_bg_fx.name = "MerchantPrismBackdrop"
	_bg_fx.owner_node = self
	_bg_fx.is_fg = false
	add_child(_bg_fx)

	# 2) Dynamic 3/4 side-profile crouching Hakimi Sprite2D
	_sprite = Sprite2D.new()
	_sprite.name = "HakimiMerchantSprite"
	_sprite.centered = true
	if ResourceLoader.exists(MERCHANT_TEX_PATH):
		_sprite.texture = ResourceLoader.load(MERCHANT_TEX_PATH) as Texture2D

	if ResourceLoader.exists(MERCHANT_SHADER_PATH):
		var sh := ResourceLoader.load(MERCHANT_SHADER_PATH) as Shader
		if sh != null:
			_mat = ShaderMaterial.new()
			_mat.shader = sh
			_mat.set_shader_parameter("u_time", 0.0)
			_sprite.material = _mat

	_sprite.position = Vector2(-6.0, -122.0)
	_sprite.scale = Vector2(0.255, 0.255)
	add_child(_sprite)

	# 3) Foreground: Hakimi's TWO SIGNATURE FLOATING 4-POINT GEMINI STARS + full-body sparkles + fingertip ping!
	_fg_fx = MerchantAuraCanvas.new()
	_fg_fx.name = "MerchantPrismForeground"
	_fg_fx.owner_node = self
	_fg_fx.is_fg = true
	add_child(_fg_fx)

	# 4) Triple rich full-body iridescent particle streams (Gold + Cyan + Orchid)
	_spark_gold = CPUParticles2D.new()
	_spark_gold.name = "ShopTreasureGoldSparkles"
	_spark_gold.position = Vector2(62.0, -88.0)
	_spark_gold.amount = 24
	_spark_gold.lifetime = 2.1
	_spark_gold.preprocess = 1.0
	_spark_gold.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_spark_gold.emission_sphere_radius = 68.0
	_spark_gold.direction = Vector2(0.22, -1.0)
	_spark_gold.spread = 52.0
	_spark_gold.gravity = Vector2(0.0, -12.0)
	_spark_gold.initial_velocity_min = 18.0
	_spark_gold.initial_velocity_max = 52.0
	_spark_gold.scale_amount_min = 2.4
	_spark_gold.scale_amount_max = 5.6
	_spark_gold.color = Color(1.0, 0.88, 0.42, 0.90)
	add_child(_spark_gold)

	_spark_prism = CPUParticles2D.new()
	_spark_prism.name = "ShopStarlitPrismMotes"
	_spark_prism.position = Vector2(-8.0, -128.0)
	_spark_prism.amount = 28
	_spark_prism.lifetime = 2.6
	_spark_prism.preprocess = 1.3
	_spark_prism.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_spark_prism.emission_rect_extents = Vector2(138.0, 118.0)
	_spark_prism.direction = Vector2(0.0, -1.0)
	_spark_prism.spread = 42.0
	_spark_prism.gravity = Vector2(0.0, -8.0)
	_spark_prism.initial_velocity_min = 14.0
	_spark_prism.initial_velocity_max = 40.0
	_spark_prism.scale_amount_min = 2.2
	_spark_prism.scale_amount_max = 5.2
	_spark_prism.color = Color(0.26, 0.96, 1.0, 0.86)
	add_child(_spark_prism)

	_spark_orchid = CPUParticles2D.new()
	_spark_orchid.name = "ShopOrchidAuraMotes"
	_spark_orchid.position = Vector2(-24.0, -120.0)
	_spark_orchid.amount = 22
	_spark_orchid.lifetime = 2.8
	_spark_orchid.preprocess = 1.4
	_spark_orchid.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_spark_orchid.emission_rect_extents = Vector2(128.0, 108.0)
	_spark_orchid.direction = Vector2(-0.15, -1.0)
	_spark_orchid.spread = 40.0
	_spark_orchid.gravity = Vector2(0.0, -6.0)
	_spark_orchid.initial_velocity_min = 12.0
	_spark_orchid.initial_velocity_max = 34.0
	_spark_orchid.scale_amount_min = 2.2
	_spark_orchid.scale_amount_max = 5.0
	_spark_orchid.color = Color(0.88, 0.54, 0.98, 0.82)
	add_child(_spark_orchid)


func _draw_star4(c: Node2D, center: Vector2, r: float, col: Color, rot: float = 0.0) -> void:
	var rs := r * 0.25
	var pts := PackedVector2Array()
	for i in range(8):
		var ang := rot + float(i) * PI * 0.25
		var rad := r if (i % 2 == 0) else rs
		pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
	c.draw_colored_polygon(pts, col)


func _draw_signature_gemini_star(c: Node2D, pos: Vector2, radius: float, outer_col: Color, mid_col: Color, rot: float) -> void:
	# Hakimi's iconic twin floating 4-point Gemini stars (matching standing_preview.jpg!)
	for gi in range(3):
		var gr := radius * (1.80 - float(gi) * 0.26)
		var gpts := PackedVector2Array()
		for j in range(25):
			var a := float(j) / 24.0 * TAU
			gpts.append(pos + Vector2(cos(a), sin(a)) * gr)
		c.draw_colored_polygon(gpts, Color(outer_col.r, outer_col.g, outer_col.b, 0.12 + float(gi) * 0.06))
	_draw_star4(c, pos, radius * 1.14, Color(outer_col.r, outer_col.g, outer_col.b, 0.94), rot)
	_draw_star4(c, pos, radius * 0.78, Color(mid_col.r, mid_col.g, mid_col.b, 0.96), rot)
	_draw_star4(c, pos, radius * 0.42, Color(1.0, 1.0, 1.0, 0.98), rot)
	var rim := PackedVector2Array()
	for i in range(9):
		var ang := rot + float(i) * PI * 0.25
		var rad := (radius * 1.14) if (i % 2 == 0) else (radius * 0.28)
		rim.append(pos + Vector2(cos(ang), sin(ang)) * rad)
	c.draw_polyline(rim, Color(1.0, 0.96, 0.80, 0.96), 1.8, true)


func _draw_merchant_fx(c: Node2D, is_fg: bool) -> void:
	var t := _elapsed
	if not is_fg:
		# 1) Full-body luminous iridescent ground prism rings
		var g_cols := [
			Color(0.21, 0.97, 1.00, 0.36),
			Color(0.86, 0.53, 0.95, 0.32),
			Color(0.98, 0.84, 0.42, 0.28),
		]
		for k in range(3):
			var phase := t * (1.3 + float(k) * 0.35) + float(k) * 2.1
			var rx := 118.0 + float(k) * 24.0 + sin(phase) * 9.0
			var ry := 30.0 + float(k) * 7.0
			var pts := PackedVector2Array()
			for i in range(33):
				var a := float(i) / 32.0 * TAU
				pts.append(Vector2(-4.0 + cos(a) * rx, -8.0 + sin(a) * ry))
			c.draw_polyline(pts, g_cols[k], 3.2 - float(k) * 0.4, true)

		# 2) Dual full-body sweeping iridescent starlight aura ribbons wrapping completely around Hakimi!
		for ri in range(2):
			var rpts := PackedVector2Array()
			for i in range(36):
				var u := float(i) / 35.0
				var ang := lerpf(-0.4, TAU + 0.2, u) + t * (0.55 if ri == 0 else -0.45)
				var rx := (124.0 + float(ri) * 22.0) + sin(u * PI * 4.0 + t * 2.8) * 10.0
				var ry := (118.0 + float(ri) * 16.0) + cos(u * PI * 3.0 + t * 2.2) * 8.0
				rpts.append(Vector2(-6.0 + cos(ang) * rx, -124.0 + sin(ang) * ry))
			var rc := Color(0.28, 0.94, 1.0, 0.40) if ri == 0 else Color(0.88, 0.54, 0.96, 0.36)
			c.draw_polyline(rpts, rc, 4.2 - float(ri) * 0.8, true)
	else:
		# 1) HAKIMI'S TWO SIGNATURE FLOATING 4-POINT GEMINI STARS orbiting vividly around her whole body!
		var star_a := Vector2(-118.0 + cos(t * 1.45) * 22.0, -188.0 + sin(t * 1.9) * 18.0)
		var star_b := Vector2(106.0 + cos(t * 1.3 + PI) * 20.0, -162.0 + sin(t * 1.7 + 1.1) * 16.0)
		# Crisp glowing motion tails behind both signature stars
		for si in range(2):
			var tpts := PackedVector2Array()
			for step in range(9):
				var dt_b := t - float(step) * 0.06
				var pt := (
					Vector2(-118.0 + cos(dt_b * 1.45) * 22.0, -188.0 + sin(dt_b * 1.9) * 18.0)
					if si == 0 else
					Vector2(106.0 + cos(dt_b * 1.3 + PI) * 20.0, -162.0 + sin(dt_b * 1.7 + 1.1) * 16.0)
				)
				tpts.append(pt)
			var tc := Color(0.24, 0.96, 1.0, 0.52) if si == 0 else Color(1.0, 0.84, 0.42, 0.52)
			c.draw_polyline(tpts, tc, 3.0, true)

		var rad_a := 19.5 + sin(t * 3.2) * 2.5
		var rad_b := 18.0 + cos(t * 2.9) * 2.2
		_draw_signature_gemini_star(c, star_a, rad_a, Color(0.21, 0.97, 1.0), Color(0.58, 0.62, 0.98), sin(t * 1.1) * 0.2)
		_draw_signature_gemini_star(c, star_b, rad_b, Color(1.0, 0.82, 0.40), Color(0.92, 0.54, 0.96), -cos(t * 1.0) * 0.2)

		# 2) Gleaming star-ping discovery ripples right at her pointing right fingertip!
		var tip := Vector2(88.0, -72.0)
		for ring_i in range(2):
			var p := fmod(t * 0.90 + float(ring_i) * 0.5, 1.0)
			var r := 8.0 + p * 38.0
			var al := (1.0 - p) * 0.82
			var col := Color(1.0, 0.88, 0.45, al) if ring_i == 0 else Color(0.28, 0.96, 1.0, al)
			var rpts := PackedVector2Array()
			for j in range(25):
				var a := float(j) / 24.0 * TAU
				rpts.append(tip + Vector2(cos(a), sin(a)) * r)
			c.draw_polyline(rpts, col, 2.4, true)

		# 3) 8 twinkling mini 4-point sparkles encircling her entire body (head, tail, hands & boots!)
		var star_cols := [
			Color(1.00, 0.88, 0.44, 0.94),
			Color(0.21, 0.97, 1.00, 0.92),
			Color(0.88, 0.54, 0.96, 0.90),
		]
		for si in range(8):
			var sp := t * (1.25 + float(si) * 0.18) + float(si) * 0.785
			var sx := -6.0 + cos(sp) * (108.0 + float(si % 3) * 26.0)
			var sy := -126.0 + sin(sp * 1.2) * 102.0
			var sc := (6.0 + float(si % 3) * 3.0) * (0.65 + 0.35 * sin(t * 4.8 + float(si)))
			var col: Color = star_cols[si % 3]
			_draw_star4(c, Vector2(sx, sy), sc, col, sp * 0.4)
			_draw_star4(c, Vector2(sx, sy), sc * 0.45, Color(1.0, 1.0, 1.0, col.a), sp * 0.4)


func _process(delta: float) -> void:
	var dt := clampf(delta, 0.0, 0.10)
	_elapsed += dt
	if _mat != null:
		_mat.set_shader_parameter("u_time", _elapsed)
	if is_instance_valid(_bg_fx):
		_bg_fx.queue_redraw()
	if is_instance_valid(_fg_fx):
		_fg_fx.queue_redraw()

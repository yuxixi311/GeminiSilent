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
var _exiting := false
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
	_exiting = true
	clear_reaction()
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
	# Invisible or subpixel concave stars can collapse during canvas triangulation.
	if r <= 0.25 or col.a <= 0.0:
		return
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
	if _manual:
		return
	step_reaction(delta)
	_step_idle(delta)

func _step_idle(delta: float) -> void:
	var dt := clampf(delta, 0.0, 0.10)
	_elapsed += dt
	if _mat != null:
		_mat.set_shader_parameter("u_time", _elapsed)
	if is_instance_valid(_bg_fx):
		_bg_fx.queue_redraw()
	if is_instance_valid(_fg_fx):
		_fg_fx.queue_redraw()

# WO-002: only strings are resident in idle. Keys and copy mirror the coordinator's catalog.
# Columns: actor, hand prop, accent prop, sound, zh, en.
const REACTIONS := {
	"KINDLE": [
		"res://gemini_silent_icons/scenes/b06_camp_kindle_body.png",
		"res://gemini_silent_icons/scenes/b06_camp_kindle_flame.png",
		"res://gemini_silent_icons/scenes/b06_camp_kindle_embers.png",
		"res://gemini_silent_icons/sfx/b06_sfx_camp_kindle.wav",
		"BONFIRE LIT",
		"BONFIRE LIT"
	],
	"LIFT": [
		"res://gemini_silent_icons/scenes/b06_camp_lift_body.png",
		"res://gemini_silent_icons/scenes/b06_camp_lift_starorb.png",
		"",
		"res://gemini_silent_icons/sfx/b06_sfx_camp_lift.wav",
		"力量 +1！这颗星星才十吨重～",
		"STR +1! Just ten tons of starlight~"
	],
	"SMITH": [
		"res://gemini_silent_icons/scenes/b06_camp_smith_body.png",
		"res://gemini_silent_icons/scenes/b06_camp_smith_card.png",
		"",
		"res://gemini_silent_icons/sfx/b06_sfx_camp_smith.wav",
		"让我看看你真正的样子吧！",
		"Show me your true form!"
	],
	"MEND": [
		"res://gemini_silent_icons/scenes/b06_camp_mend_body.png",
		"res://gemini_silent_icons/scenes/b06_camp_mend_healring.png",
		"",
		"res://gemini_silent_icons/sfx/b06_sfx_camp_mend.wav",
		"治愈术～（放心，这次绝对是正经回血！）",
		"Heal! (100% wholesome healing, promise~)"
	],
	"DIG": [
		"res://gemini_silent_icons/scenes/b06_camp_dig_body.png",
		"res://gemini_silent_icons/scenes/b06_camp_dig_chest.png",
		"",
		"res://gemini_silent_icons/sfx/b06_sfx_camp_dig.wav",
		"哒呐呐呐——！本喵挖到宝贝啦！",
		"Da-na-na-naa! Shiny treasure!"
	],
	"HEAL": [
		"",
		"",
		"",
		"res://gemini_silent_icons/sfx/b06_sfx_camp_heal.wav",
		"再睡五分钟就去爬塔……呼喵～",
		"Five more minutes, then we climb... zzz"
	],
	"COOK": [
		"res://gemini_silent_icons/scenes/b06_camp_cook_body.png",
		"res://gemini_silent_icons/scenes/b06_camp_cook_pot.png",
		"",
		"res://gemini_silent_icons/sfx/b06_sfx_camp_cook.wav",
		"烤得刚刚好！猫猫特制星辉大餐～",
		"So tasty! Chef Hakimi's special~"
	],
	"HATCH": [
		"res://gemini_silent_icons/scenes/b06_camp_hatch_body.png",
		"res://gemini_silent_icons/scenes/b06_camp_hatch_egg.png",
		"",
		"res://gemini_silent_icons/sfx/b06_sfx_camp_hatch.wav",
		"咦？蛋的样子好像……！",
		"Oh? The egg is hatching!"
	],
	"CLONE": [
		"res://gemini_silent_icons/scenes/b06_camp_clone_body.png",
		"",
		"",
		"res://gemini_silent_icons/sfx/b06_sfx_camp_clone.wav",
		"影分身之术！一张变两张～",
		"Shadow Clone! Now there's two of us~"
	],
	"EVOLVE": [
		"res://gemini_silent_icons/scenes/b06_camp_evolve_body.png",
		"",
		"",
		"res://gemini_silent_icons/sfx/b06_sfx_camp_evolve.wav",
		"进化之光！快看它在发光～",
		"Evolution light! Something's changing~"
	],
	"RESTORE": [
		"res://gemini_silent_icons/scenes/b06_camp_restore_body.png",
		"",
		"",
		"res://gemini_silent_icons/sfx/b06_sfx_camp_restore.wav",
		"时光倒流～完好如初啦！",
		"Rewind the stars~ Good as new!"
	]
}
const CONTACT := Vector2(-46, 267)
const FOOT := Vector2(512, 970)
const ACTOR_SCALE := 0.58
const BODY_END := 2.32
const POP := 0.18
const HOLD := 1.90
const FADE := 0.28
const ATTACH := {
	"KINDLE": Vector2(512,-16), "LIFT": Vector2(705,50), "SMITH": Vector2(905,388),
	"MEND": Vector2(810,452), "DIG": Vector2(515,24), "COOK": Vector2(805,855), "HATCH": Vector2(688,395),
	"CLONE": Vector2(330,415), "RESTORE": Vector2(878,255), "EVOLVE": Vector2(515,490)
}
var _opt := ""
var _rt := 0.0
var _manual := false
var _reaction: Node2D
var _stage: Node2D
var _stage_scale := 1.0
var _seat_number := 0
var _caption_natural := 0.0
var _layout_busy := false
var _native_ui_scanned := false
var _native_header: WeakRef
var _native_description: WeakRef
var _header_metric_key: Array = []
var _header_local_ink := Rect2()
var _native_rail_key: Array = []
var _native_rail_wide := false
var _caption_width_limit := 680.0
var _ground_shadow: Sprite2D
var _light_materials: Array[ShaderMaterial] = []
var _mask_materials: Array[ShaderMaterial] = []
var _fire_color := Vector3(1.0,0.66,0.30)
var _rig: Node2D
var _actor: Sprite2D
var _prop: Sprite2D
var _accent: Sprite2D
var _ghost: Sprite2D
var _bubble: Node2D
var _speech: Node2D
var _banner_glow: Label
var _audio: AudioStreamPlayer
var _flash: ShaderMaterial
var _idle_alphas: Array[float] = []

# Per-reaction plates. Only the selected recipe loads pixels. A role contains at most
# seven instances of the same painted texture; their phase comes from elapsed seconds.
const SMITH_PETAL_WIND := [
	Vector2(-167,93),Vector2(-94,-41),Vector2(3,-128),Vector2(102,-118),
	Vector2(195,-54),Vector2(239,37),Vector2(188,141)
]
const PLATE_PATH := "res://gemini_silent_icons/scenes/vfx/b06_vfx_%s.png"
const HONEY := Color("#ffe4af")
const MINT := Color("#a9ffee")
const LILAC := Color("#e5c9ff")
const ICE := Color("#ccedff")
const ROSE := Color("#ff789d")
var _vfx_back: Node2D
var _vfx_front: Node2D
var _marks_by_role: Dictionary = {}
var _plate_textures: Dictionary = {}
var _add_light: CanvasItemMaterial
var _sleep_copy: Sprite2D
var _hatch_parts := {}

func _layer(title:String) -> Node2D:
	var group := Node2D.new()
	group.name = title
	(_reaction if title=="ReactionBubble" else _stage).add_child(group)
	return group

func _plate_texture(key:String) -> Texture2D:
	if not _plate_textures.has(key):
		_plate_textures[key] = _load_opt(PLATE_PATH % key) as Texture2D
	return _plate_textures[key] as Texture2D

func _plates(layer:Node2D, role:String, key:String, count:int, first:Color=Color.WHITE, second:Color=Color.WHITE) -> void:
	var tex := _plate_texture(key)
	if tex == null: return
	var group: Array[Sprite2D] = []
	for i in count:
		var s := _new_sprite(layer,tex,role + str(i+1))
		s.modulate = first if i%2==0 else second
		if key not in ["cloud_puff","petal","heal_petal","dream_butterfly","restore_clock","p5_slash"]:
			s.material = _add_light
		group.append(s)
	_marks_by_role[role] = group

func _tint_plate(role:String, i:int, tint:Color) -> void:
	var batch:Array=_marks_by_role.get(role,[])
	if i<batch.size() and is_instance_valid(batch[i]): batch[i].modulate=tint

func _paint(role:String, i:int, pos:Vector2, size:Vector2, angle:float, alpha:float) -> void:
	if not _marks_by_role.has(role): return
	var s:Sprite2D = _marks_by_role[role][i]
	if not is_instance_valid(s): return
	s.position = pos
	s.scale = size
	s.rotation = angle
	s.modulate.a = clampf(alpha,0.0,1.0)
	s.visible = alpha > 0.001
	if _opt == "KINDLE": _above_caption_clearance(s,-381.0)
	elif _opt=="DIG": _above_caption_clearance(s,-354.0)
	elif _opt=="HATCH": _above_caption_clearance(s,-287.0)
	elif _opt=="LIFT": _above_caption_clearance(s,-343.0)
	elif _opt in ["SMITH","EVOLVE"] and s.material is ShaderMaterial:
		s.material.set_shader_parameter("stage_y",Vector3(s.transform.x.y,s.transform.y.y,s.position.y))
		s.material.set_shader_parameter("stage_x",Vector3(s.transform.x.x,s.transform.y.x,s.position.x))
		s.material.set_shader_parameter("face_center",_rig.transform*((Vector2(505,260) if _opt=="EVOLVE" else Vector2(575,255))-FOOT))
		s.material.set_shader_parameter("with_caption",1.0 if is_instance_valid(_bubble) else 0.0)

func _stamp(role:String, i:int, pos:Vector2, size:float, angle:float, alpha:float) -> void:
	_paint(role,i,pos,Vector2.ONE*size,angle,alpha)

func _event(t:float, start:float, finish:float) -> float:
	return sin(PI*clampf((t-start)/(finish-start),0.0,1.0))

# Shield foreground ink in the selected pose’s source coordinates. The signed
# DIG and HATCH art have different ear silhouettes; backlighting stays intact.
const EXCLUSION_GLSL := """
uniform int u_exclude_count=0;
uniform vec4 u_exclude[13];
uniform float u_exclude_feather=12.0;
uniform vec4 u_own_face;
uniform float u_own_face_enabled=0.0;
varying vec2 v_world;
float rect_gap(vec4 rect) {
	vec2 d=max(rect.xy-v_world,v_world-rect.zw);
	return length(max(vec2(0.0),d))+min(max(d.x,d.y),0.0);
}
float exclusion_alpha() {
	float keep=mix(1.0,smoothstep(u_exclude_feather*0.22,u_exclude_feather,rect_gap(u_own_face)),u_own_face_enabled);
	for(int i=0;i<13;i++){
		if(i>=u_exclude_count) break;
		keep=min(keep,smoothstep(u_exclude_feather*0.22,u_exclude_feather,rect_gap(u_exclude[i])));
	}
	return keep;
}
"""
func _plain_mask_material(additive:bool, protect_own:bool=false) -> ShaderMaterial:
	var sh:=Shader.new()
	sh.code="""
shader_type canvas_item;
render_mode BLEND_HINT;
EXCLUSION_GLSL
varying vec4 v_modulate;
void vertex(){
	v_world=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy;
	v_modulate=COLOR;
}
void fragment(){
	vec4 painted=texture(TEXTURE,UV)*v_modulate;
	painted.a*=exclusion_alpha();
	COLOR=painted;
}
""".replace("BLEND_HINT","blend_add" if additive else "blend_mix").replace("EXCLUSION_GLSL",EXCLUSION_GLSL)
	var mat:=ShaderMaterial.new()
	mat.shader=sh
	mat.set_shader_parameter("u_own_face_enabled",1.0 if protect_own else 0.0)
	_mask_materials.append(mat)
	return mat

func _configure_plain_plate_masks() -> void:
	var add_mat:=_plain_mask_material(true)
	var mix_mat:=_plain_mask_material(false)
	var front_add:=_plain_mask_material(true,true)
	var front_mix:=_plain_mask_material(false,true)
	for role:String in _marks_by_role:
		for plate:Sprite2D in _marks_by_role[role]:
			if not is_instance_valid(plate): continue
			var is_front:=plate.get_parent()==_vfx_front
			if plate.material is ShaderMaterial:
				plate.material.set_shader_parameter("u_own_face_enabled",1.0 if is_front else 0.0)
				if not _mask_materials.has(plate.material): _mask_materials.append(plate.material)
			else:
				var add:bool=plate.material is CanvasItemMaterial and plate.material.blend_mode==CanvasItemMaterial.BLEND_MODE_ADD
				plate.material=(front_add if add else front_mix) if is_front else (add_mat if add else mix_mat)

# All screen-space avoidance is visual-only. Read each live teammate's current
# caption and head bounds without retaining scene references or touching controls.
const CAMP_FACE_RECTS := {
	"KINDLE":Rect2(415,52,200,230),"LIFT":Rect2(407,95,200,215),
	"SMITH":Rect2(470,150,250,220),"MEND":Rect2(365,87,225,228),
	"DIG":Rect2(370,100,270,250),"COOK":Rect2(462,330,225,230),
	"HATCH":Rect2(430,175,220,245),"CLONE":Rect2(310,185,215,215),
	"RESTORE":Rect2(410,85,218,240),"EVOLVE":Rect2(380,158,245,225)
}
func _sync_stage_exclusions() -> void:
	if _mask_materials.is_empty(): return
	var rects:Array[Rect2]=[]
	var world_to_px:=_display_basis()*get_canvas_transform()
	if is_zero_approx(world_to_px.determinant()): return
	var world_from_px:=world_to_px.affine_inverse()
	var choice:=_choice_rect()
	if choice.has_area(): rects.append(world_from_px*choice)
	# Back- and foreground effects also leave the HUD strip clear.
	var screen:=_screen_rect()
	var safe:=_safe_screen_rect()
	if safe.has_area(): rects.append(world_from_px*Rect2(screen.position,Vector2(screen.size.x,safe.position.y-screen.position.y)))
	for visual in _seat_visuals():
		if not is_instance_valid(visual): continue
		var speech:=visual.get_node_or_null("RestOptionReaction/ReactionBubble/Speech") as Node2D
		if is_instance_valid(speech):
			var panel:=speech.get_node_or_null("Panel") as PanelContainer
			if is_instance_valid(panel):
				rects.append(panel.get_global_transform()*Rect2(Vector2.ZERO,panel.size))
				var tail:=speech.get_child(0) as Polygon2D
				if is_instance_valid(tail):
					var poly:=tail.get_global_transform()*tail.polygon
					if not poly.is_empty():
						var tail_box:=Rect2(poly[0],Vector2.ZERO)
						for pt in poly: tail_box=tail_box.expand(pt)
						rects.append(tail_box)
			else: rects.append(speech.get_global_transform()*_caption_bounds(speech))
		if visual==self: continue
		var body:=visual.get_node_or_null("RestOptionReaction/ReactionStage/ContactRig/Body") as Sprite2D
		if is_instance_valid(body) and is_instance_valid(body.texture):
			for id in CAMP_FACE_RECTS:
				if body.texture.resource_path.ends_with("b06_camp_"+String(id).to_lower()+"_body.png"):
					rects.append(body.get_global_transform()*CAMP_FACE_RECTS[id])
					break
		else:
			var sleeper:=visual.get_node_or_null("RestOptionReaction/ReactionStage/ContactRig/DreamSleeper") as Sprite2D
			if not is_instance_valid(sleeper): sleeper=visual.get_node_or_null("HakimiSittingSprite") as Sprite2D
			if is_instance_valid(sleeper) and is_instance_valid(sleeper.texture):
				var head:=Rect2(120,187,260,245) if sleeper.texture.resource_path.ends_with("sleep3.png") else Rect2(510,52,260,250)
				if sleeper.centered: head.position-=sleeper.texture.get_size()*0.5
				rects.append(sleeper.get_global_transform()*head)
	var values:=PackedVector4Array()
	values.resize(13)
	for i in mini(rects.size(),13):
		var rect:Rect2=rects[i]
		values[i]=Vector4(rect.position.x,rect.position.y,rect.end.x,rect.end.y)
	var px_world:=maxf(world_to_px.x.length(),0.01)
	var own:=Rect2()
	if is_instance_valid(_actor):
		own=_actor.get_global_transform()*CAMP_FACE_RECTS.get(_opt,Rect2())
	elif is_instance_valid(_sleep_copy) and is_instance_valid(_sleep_copy.texture):
		var head:=Rect2(120,187,260,245) if _pose_idx==1 else Rect2(510,52,260,250)
		if _sleep_copy.centered: head.position-=_sleep_copy.texture.get_size()*0.5
		own=_sleep_copy.get_global_transform()*head
	var own_bounds:=Vector4(own.position.x,own.position.y,own.end.x,own.end.y)
	for mat in _mask_materials:
		if not is_instance_valid(mat): continue
		mat.set_shader_parameter("u_exclude",values)
		mat.set_shader_parameter("u_exclude_count",mini(rects.size(),13))
		mat.set_shader_parameter("u_exclude_feather",12.0/px_world)
		mat.set_shader_parameter("u_own_face",own_bounds)

func _guard_camp_head(roles:Array) -> void:
	if not is_instance_valid(_vfx_front): return
	var shader:=Shader.new()
	shader.code="""
shader_type canvas_item;
render_mode blend_add;
EXCLUSION_GLSL
uniform vec3 source_x;
uniform vec3 source_y;
uniform vec2 head_center;
uniform vec2 head_extent;
varying vec2 ink_position;
void vertex() {
	vec2 world=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy;
	v_world=world;
	ink_position=vec2(dot(world,source_x.xy)+source_x.z,dot(world,source_y.xy)+source_y.z);
}
void fragment() {
	vec2 d=abs(ink_position-head_center)-head_extent;
	float edge=length(max(d,vec2(0.0)))+min(max(d.x,d.y),0.0)-30.0;
	COLOR.a*=smoothstep(0.0,26.0,edge)*exclusion_alpha();
}
""".replace("EXCLUSION_GLSL",EXCLUSION_GLSL)
	var guard:=ShaderMaterial.new()
	guard.shader=shader
	guard.set_shader_parameter("head_center",Vector2(540,290) if _opt=="HATCH" else Vector2(505,225))
	guard.set_shader_parameter("head_extent",Vector2(84,100) if _opt=="HATCH" else Vector2(105,96))
	_vfx_front.material=guard
	for role in roles:
		for plate in _marks_by_role.get(role,[]):
			if is_instance_valid(plate): plate.material=guard

func _sync_dig_face_guard() -> void:
	if not is_instance_valid(_vfx_front) or not is_instance_valid(_actor): return
	var guard:=_vfx_front.material as ShaderMaterial
	if not guard: return
	var world:=_actor.global_transform
	if is_zero_approx(world.determinant()): return
	var tx:=world.affine_inverse()
	guard.set_shader_parameter("source_x",Vector3(tx.x.x,tx.y.x,tx.origin.x))
	guard.set_shader_parameter("source_y",Vector3(tx.x.y,tx.y.y,tx.origin.y))

# Fade the oversized painted plates before the subtitle and protect the face from
# foreground streaks. Both blend modes only sample the authored RGBA texture.
func _configure_painted_framing(awakening:bool=false) -> void:
	var ink := """
shader_type canvas_item;
render_mode BLEND_HINT;
EXCLUSION_GLSL
uniform float awakening = 0.0;
uniform float plane_spin = 0.0;
uniform vec3 stage_x;
uniform vec3 stage_y;
uniform vec2 face_center;
uniform float with_caption = 1.0;
uniform float protect_face = 0.0;
varying vec2 stage;
void vertex() {
	// Rotate the painted ring in its own plane, BEFORE the fixed ground foreshortening.
	float cs=cos(plane_spin), sn=sin(plane_spin);
	VERTEX=mat2(vec2(cs,sn),vec2(-sn,cs))*VERTEX;
	v_world=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy;
	stage = vec2(dot(stage_x.xy,VERTEX)+stage_x.z,dot(stage_y.xy,VERTEX)+stage_y.z);
}
void fragment() {
	vec4 painted = COLOR;
	float dx = abs(stage.x + 46.0);
	float panel = (1.0-smoothstep(-307.0,-248.0,stage.y)) * (1.0-smoothstep(146.0,205.0,dx));
	float tail = (1.0-smoothstep(-295.0,-249.0,stage.y)) * (1.0-smoothstep(15.0,44.0,dx));
	float ceiling = (1.0-with_caption*max(panel,tail))*smoothstep(-437.0,-397.0,stage.y);
	if (awakening > 0.5) ceiling = mix(1.0,smoothstep(-292.0,-261.0,stage.y),with_caption);
	float distance_from_face = length((stage-face_center)/mix(vec2(123.0,113.0),vec2(111.0,91.0),awakening));
	painted.a *= ceiling * mix(1.0,smoothstep(0.85,1.17,distance_from_face),protect_face)*exclusion_alpha();
	COLOR = painted;
}
"""
	var mix_paint:=Shader.new()
	mix_paint.code=ink.replace("BLEND_HINT","blend_mix").replace("EXCLUSION_GLSL",EXCLUSION_GLSL)
	var add_paint:=Shader.new()
	add_paint.code=ink.replace("BLEND_HINT","blend_add").replace("EXCLUSION_GLSL",EXCLUSION_GLSL)
	for role:String in _marks_by_role:
		for plate:Sprite2D in _marks_by_role[role]:
			if not is_instance_valid(plate): continue
			var mat:=ShaderMaterial.new()
			mat.shader=add_paint if role in ["Aura","Flare","Silk","Shard","Mote"] else mix_paint
			mat.set_shader_parameter("awakening",1.0 if awakening else 0.0)
			mat.set_shader_parameter("protect_face",1.0 if role in ["Brush","Petal","Flare","Shard","Mote"] else 0.0)
			plate.material=mat


# MEND only: preserve the cut-in's original dark manga ink with straight-alpha
# mix, and feather painted light away from the LIVE caption and signed face.
func _configure_mend_framing() -> void:
	var ink:="""
shader_type canvas_item;
render_mode BLEND_HINT;
EXCLUSION_GLSL
uniform vec3 stage_x;
uniform vec3 stage_y;
uniform vec3 source_x;
uniform vec3 source_y;
uniform vec4 panel_bounds;
uniform vec4 tail_bounds;
uniform float with_caption = 0.0;
varying vec2 stage;
varying vec4 tint;
void vertex() {
	v_world=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy;
	stage=vec2(dot(stage_x.xy,VERTEX)+stage_x.z,dot(stage_y.xy,VERTEX)+stage_y.z);
	tint=COLOR;
}
float box_gap(vec2 at,vec4 bounds) {
	vec2 d=max(bounds.xy-at,at-bounds.zw);
	return length(max(vec2(0.0),d))+min(max(d.x,d.y),0.0);
}
void fragment() {
	vec4 painted=texture(TEXTURE,UV)*tint;
	float lettering=min(box_gap(stage,panel_bounds),box_gap(stage,tail_bounds));
	vec2 src=vec2(dot(stage,source_x.xy)+source_x.z,dot(stage,source_y.xy)+source_y.z);
	float head=box_gap(src,vec4(365.0,87.0,590.0,315.0));
	painted.a*=mix(1.0,smoothstep(4.0,21.0,lettering),with_caption)*smoothstep(8.0,55.0,head)*exclusion_alpha();
	COLOR=painted;
}
"""
	var mix_paint:=Shader.new()
	mix_paint.code=ink.replace("BLEND_HINT","blend_mix").replace("EXCLUSION_GLSL",EXCLUSION_GLSL)
	var add_paint:=Shader.new()
	add_paint.code=ink.replace("BLEND_HINT","blend_add").replace("EXCLUSION_GLSL",EXCLUSION_GLSL)
	for role:String in _marks_by_role:
		for plate:Sprite2D in _marks_by_role[role]:
			if not is_instance_valid(plate): continue
			var mat:=ShaderMaterial.new()
			mat.shader=mix_paint if role in ["Cutin","Petal"] else add_paint
			plate.material=mat

func _sync_mend_framing() -> void:
	if not is_instance_valid(_actor) or not is_instance_valid(_rig): return
	# Keep the tail over the live actor while exposing more of the
	# portrait on its opposite flank. Counter-flipped text stays upright.
	var source:=(_rig.transform*_actor.transform).affine_inverse()
	var panel_bounds:=Vector4.ZERO
	var tail_bounds:=Vector4.ZERO
	var with_caption:=0.0
	if is_instance_valid(_bubble) and is_instance_valid(_speech):
		var panel:=_speech.get_node_or_null("Panel") as PanelContainer
		var tail:=_speech.get_child(0) as Polygon2D
		if is_instance_valid(panel) and is_instance_valid(tail):
			var speech_to_stage:=_stage.transform.affine_inverse()*_bubble.transform*_speech.transform
			var box:=speech_to_stage*panel.get_transform()*Rect2(Vector2.ZERO,panel.size)
			panel_bounds=Vector4(box.position.x,box.position.y,box.end.x,box.end.y)
			var tri:=speech_to_stage*tail.transform*tail.polygon
			var tail_rect:=Rect2(tri[0],Vector2.ZERO)
			for point in tri: tail_rect=tail_rect.expand(point)
			tail_bounds=Vector4(tail_rect.position.x,tail_rect.position.y,tail_rect.end.x,tail_rect.end.y)
			with_caption=1.0
	for role:String in _marks_by_role:
		for plate:Sprite2D in _marks_by_role[role]:
			if not is_instance_valid(plate) or not plate.material is ShaderMaterial: continue
			var mat:=plate.material as ShaderMaterial
			mat.set_shader_parameter("stage_x",Vector3(plate.transform.x.x,plate.transform.y.x,plate.position.x))
			mat.set_shader_parameter("stage_y",Vector3(plate.transform.x.y,plate.transform.y.y,plate.position.y))
			mat.set_shader_parameter("source_x",Vector3(source.x.x,source.y.x,source.origin.x))
			mat.set_shader_parameter("source_y",Vector3(source.x.y,source.y.y,source.origin.y))
			mat.set_shader_parameter("panel_bounds",panel_bounds)
			mat.set_shader_parameter("tail_bounds",tail_bounds)
			mat.set_shader_parameter("with_caption",with_caption)

# Do not crop the portrait during the slide-in even in an edge seat. Preserve
# its signed dimensions at the normal stage; translate only the minimum needed.
func _keep_mend_cutin_inside(s:Sprite2D) -> void:
	if not is_instance_valid(s) or not is_instance_valid(_reaction): return
	var stage:=_pixel_transform(_stage)
	if is_zero_approx(stage.determinant()): return
	var safe:=_safe_screen_rect()
	if safe.size.x<=0.0 or safe.size.y<=0.0: return
	var box:=stage*(s.transform*s.get_rect())
	if box.size.x<=0.0 or box.size.y<=0.0: return
	var fit:=minf(1.0,minf(safe.size.x/box.size.x,safe.size.y/box.size.y))
	if fit<1.0:
		s.scale*=fit
		box=stage*(s.transform*s.get_rect())
	var target:=box.position.clamp(safe.position,safe.end-box.size)
	s.position+=stage.affine_inverse().basis_xform(target-box.position)

func _configure_plates() -> void:
	_add_light = CanvasItemMaterial.new()
	_add_light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var back := _vfx_back
	var front := _vfx_front
	match _opt:
		"KINDLE":
			_plates(back,"Aura","heal_orb",1,HONEY)
			_plates(back,"Shaft","godray_beam",1,HONEY)
			_plates(back,"Crest","sun_star",1)
			_plates(front,"Mote","heal_orb",6,Color.CORAL,HONEY)
			_plates(front,"Flare","starburst",1,HONEY)
		"LIFT":
			_plates(back,"Aura","heal_orb",1,Color("#ffc970"))
			_plates(back,"Silk","wind_ribbon",2,Color("#ffcb70"),Color("#64fff2"))
			_plates(front,"Flare","starburst",1)
			_plates(front,"Shard","crystal_spark",5,HONEY,ICE)
			_plates(front,"Mote","heal_orb",2,HONEY)
		"SMITH":
			_plates(back,"Aura","heal_orb",2,Color("#ff2255"),Color("#b73aff"))
			_plates(back,"Sweep","p5_slash",1,Color("#ff969e"))
			_plates(back,"Burst","smith_burst",1,Color.WHITE)
			_plates(front,"Brush","p5_slash",1,Color("#fff0c9"))
			_plates(front,"Flare","starburst",1,Color("#ffe8a3"))
			_plates(front,"Petal","petal",7,Color("#fff2e1"),Color("#ffa0b8"))
			_configure_painted_framing()
		"MEND":
			_plates(back,"Aura","heal_orb",1,Color("#8c2eff"))
			_plates(back,"Crest","sun_star",1,MINT)
			_plates(back,"Cutin","mend_cutin",1)
			_plates(front,"Petal","heal_petal",5,Color("#cffff0"),Color("#fff8ca"))
			_plates(front,"Mote","heal_orb",6,MINT,HONEY)
			_plate_texture("starburst") # sixth mote doubles as the initial palm flash
			_configure_mend_framing()
		"DIG":
			_plates(back,"Shaft","godray_beam",1,HONEY)
			# Gain painted transparency after sampling: vertex RGB >1 clips in LDR.
			# This preserves the four-note envelope and the original gold/white hues.
			if _marks_by_role.has("Shaft"):
				var beam_shader:=Shader.new()
				beam_shader.code=("shader_type canvas_item; render_mode blend_add; uniform float radiant_gain=1.45;"+EXCLUSION_GLSL+"void vertex(){v_world=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy;} void fragment(){COLOR.a=min(1.0,COLOR.a*radiant_gain)*exclusion_alpha();}")
				var beam_material:=ShaderMaterial.new()
				beam_material.shader=beam_shader
				_marks_by_role["Shaft"][0].material=beam_material
			_plates(back,"Aura","heal_orb",1,HONEY)
			_plates(back,"Crest","sun_star",1)
			_plates(front,"Flare","starburst",1)
			_plates(front,"Shard","crystal_spark",6,HONEY)
			_plates(front,"Mote","heal_orb",4,HONEY)
			_guard_camp_head(["Flare","Shard","Mote"])
		"HEAL":
			_plates(back,"Aura","heal_orb",1,LILAC)
			_plates(back,"Crest","sun_star",1,ICE)
			_plates(front,"Wing","dream_butterfly",3,Color("#f3fbff"),Color("#eadfff"))
			_plates(front,"Mote","heal_orb",6,LILAC,HONEY)
			_plates(front,"Shard","crystal_spark",2,ICE)
		"COOK":
			_plates(back,"Aura","heal_orb",1,HONEY)
			_plates(back,"Coals","heal_orb",1,Color("#ff6630"))
			_plates(front,"Vapor","cloud_puff",3,Color("#ffe8bf"),Color("#ffedda"))
			_plates(front,"Mote","heal_orb",5,HONEY)
			_plates(front,"Flare","starburst",2,HONEY)
		"CLONE":
			_plates(back,"Aura","heal_orb",1,LILAC)
			_plates(back,"EchoLight","heal_orb",1,Color("#84bfff"))
			# Put the drifting smoke between the echo and the primary silhouette, so
			# the closer hand-sign anchor cannot wash out the over-the-shoulder eyes.
			_plates(back,"Vapor","cloud_puff",4,LILAC,ICE)
			_plates(back,"Flare","starburst",1,ICE)
			_plates(back,"Shard","crystal_spark",4,LILAC,ICE)
		"RESTORE":
			_plates(back,"Aura","heal_orb",1,HONEY)
			_plates(back,"Silk","wind_ribbon",1,HONEY)
			_plates(front,"Crest","sun_star",1,HONEY)
			_plates(front,"Dial","restore_clock",1)
			_plates(front,"Mote","heal_orb",6,ICE,HONEY)
		"HATCH":
			_plates(back,"Aura","heal_orb",1,LILAC)
			_plates(back,"Shaft","godray_beam",1,LILAC)
			_plates(back,"Crest","sun_star",1,HONEY)
			_plates(back,"Flare","starburst",1)
			_plates(front,"Shard","crystal_spark",6)
			var gems:Array=_marks_by_role.get("Shard",[])
			for i in gems.size(): gems[i].modulate=[Color("#ff86e4"),Color("#65fff3"),Color("#ffda79")][i%3]
			_guard_camp_head(["Shard"])
		"EVOLVE":
			_plates(back,"Circle","evolve_circle",1)
			_plates(back,"Aura","heal_orb",1,MINT)
			_plates(back,"Nova","evolve_nova",1)
			_plates(back,"Pillar","evolve_pillar",1)
			_plates(back,"Silk","wind_ribbon",2,Color("#60ffec"),Color("#ffcb69"))
			_plates(front,"Flare","starburst",1)
			_plates(front,"Shard","crystal_spark",4,ICE,HONEY)
			_plates(front,"Mote","heal_orb",4,MINT,HONEY)
			_configure_painted_framing(true)


func _load_opt(path: String) -> Resource:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return ResourceLoader.load(path)

func _new_sprite(parent: Node2D, tex: Texture2D, title: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = title
	s.texture = tex
	parent.add_child(s)
	return s

# Lazily create the flash material: brightening even dark ink works in LDR.
func _flash_material(sprite: Sprite2D) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
varying vec4 incoming;
void vertex() { incoming = COLOR; }
void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	COLOR = vec4(mix(paint.rgb, vec3(1.0, 0.96, 0.90), flash), paint.a) * incoming;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	sprite.material = mat
	return mat

const REACTION_SHADER_PATH := "res://gemini_silent_icons/shaders/hakimi_campfire_reaction.gdshader"
func _seat_anchor() -> Node:
	var n:=get_parent()
	while is_instance_valid(n):
		if String(n.name) in ["Character_1","Character_2","Character_3","Character_4"]: return n
		n=n.get_parent()
	return null

func _named_seat() -> int:
	var n:=_seat_anchor()
	return int(String(n.name).right(1)) if is_instance_valid(n) else 0

func _refresh_stage() -> void:
	if not is_instance_valid(_stage): return
	var base_stage_scale:=1.0 if _opt=="HEAL" else (1.40 if _opt=="COOK" else 1.345)
	var depth:=0.93 if _seat_number in [3,4] else 1.0
	_stage_scale=base_stage_scale*depth
	var ground:=Vector2(CONTACT.x,267.0 if _pose_idx==0 else 284.0)
	_stage.position=ground*(1.0-_stage_scale)
	_stage.scale=Vector2.ONE*_stage_scale

func _build_ground_shadow() -> void:
	var tex:=_plate_texture("ground_shadow")
	if not tex: return
	_ground_shadow=_new_sprite(_vfx_back,tex,"GroundShadow")
	_ground_shadow.scale=Vector2(1.38,0.42) if _opt=="COOK" else (Vector2(1.80,0.48) if _opt=="HEAL" else Vector2(0.90,0.38))
	_ground_shadow.modulate.a=0.78

# Read only the room's authored colour, never the user's global light or game state.
func _read_fire_color() -> Vector3:
	var natural:=Vector3(1.0,0.66,0.30)
	var seat:=_seat_anchor()
	if not is_instance_valid(seat): return natural
	var group:=seat.get_parent()
	var room:=group.get_parent() if is_instance_valid(group) else null
	for parent in [group,room]:
		if not is_instance_valid(parent): continue
		var fire:Node=parent.find_child("FireLight",true,false)
		if not is_instance_valid(fire): continue
		var hue:=Color.WHITE
		if fire is Light2D: hue=fire.color
		elif fire is CanvasItem: hue=fire.self_modulate
		else: continue
		return natural.lerp(Vector3(clampf(hue.r,0.0,1.0),clampf(hue.g,0.0,1.0),clampf(hue.b,0.0,1.0)),0.25)
	return natural

func _lit_sprite(sprite:Sprite2D, sh:Shader, strength:float, mask_peers:bool=false) -> ShaderMaterial:
	if not is_instance_valid(sprite) or not is_instance_valid(sh): return null
	var mat:=ShaderMaterial.new()
	mat.shader=sh
	mat.set_shader_parameter("u_fire_color",_fire_color)
	mat.set_shader_parameter("u_light_strength",strength)
	mat.set_shader_parameter("u_time",_elapsed)
	sprite.material=mat
	_light_materials.append(mat)
	if mask_peers:
		mat.set_shader_parameter("u_mask_enabled",1.0)
		_mask_materials.append(mat)
	return mat

func _configure_reaction_lighting() -> void:
	var sh:=_load_opt(REACTION_SHADER_PATH) as Shader
	_fire_color=_read_fire_color()
	if sh:
		var body_light:=_lit_sprite(_actor,sh,1.0)
		if _opt=="EVOLVE": _flash=body_light
		if _opt=="CLONE": _lit_sprite(_ghost,sh,0.62,true)
		if _opt in ["DIG","COOK","HATCH","SMITH"]:
			var prop_light:=_lit_sprite(_prop,sh,0.28 if _opt=="SMITH" else 0.82,true)
			if _opt=="SMITH": _flash=prop_light
		if _opt=="HATCH":
			for key in ["shell_top","shell_bottom"]:
				_lit_sprite(_hatch_parts.get(key) as Sprite2D,sh,0.82,true)
	else:
		if _opt=="EVOLVE" and is_instance_valid(_actor): _flash=_flash_material(_actor)
		elif _opt=="SMITH" and is_instance_valid(_prop): _flash=_flash_material(_prop)
	# Emissive objects keep their painted brightness and animation; only the
	# overlapping pixels of a teammate's face or UI are gently occluded.
	if _opt in ["KINDLE","LIFT","MEND"] and is_instance_valid(_prop):
		_prop.material=_plain_mask_material(false,_opt=="KINDLE")
	if _opt=="HATCH":
		var emissive:=_plain_mask_material(false)
		for key in ["egg_crack","spirit"]:
			var part:=_hatch_parts.get(key) as Sprite2D
			if is_instance_valid(part):part.material=emissive

func _step_reaction_lighting() -> void:
	for mat in _light_materials:
		if is_instance_valid(mat): mat.set_shader_parameter("u_time",_elapsed)

func _idle_parts() -> Array:
	return [_sprite, _bg_fx, _fg_fx, _dagger_motes, _ember_motes, _dream_motes]

func play_rest_option_reaction(option_id: String, locale: String = "zhs", allow_bubble: bool = true, allow_sfx: bool = true) -> bool:
	var id := option_id.strip_edges().to_upper()
	if not REACTIONS.has(id) or not is_inside_tree() or not is_instance_valid(_sprite):
		return false
	var row: Array = REACTIONS[id]
	var body := _load_opt(row[0]) as Texture2D
	var prop := _load_opt(row[1]) as Texture2D
	var accent := _load_opt(row[2]) as Texture2D
	# Missing a required picture: do not replace idle or interrupt a healthy reaction.
	if (not str(row[0]).is_empty() and body == null) or (not str(row[1]).is_empty() and prop == null):
		return false
	clear_reaction()
	_opt = id
	_rt = 0.0
	for part in _idle_parts():
		_idle_alphas.append(part.modulate.a if is_instance_valid(part) else 1.0)
	_reaction = Node2D.new()
	_reaction.name = "RestOptionReaction"
	add_child(_reaction)
	_seat_number=_named_seat()
	_stage=Node2D.new()
	_stage.name="ReactionStage"
	_reaction.add_child(_stage)
	_refresh_stage()
	_vfx_back = _layer("PaintedBackdrop")
	_rig = Node2D.new()
	_rig.name = "ContactRig"
	_stage.add_child(_rig)
	_vfx_front = _layer("PaintedForeground")
	_build_ground_shadow()
	_configure_plates()
	_configure_plain_plate_masks()
	if id == "HEAL":
		# Keep the signed-off sleep picture between the new atmosphere and butterfly layers.
		_sleep_copy = _new_sprite(_rig, _sprite.texture, "DreamSleeper")
		_sleep_copy.material = _sprite.material
	if body:
		if id == "CLONE":
			_ghost = _new_sprite(_vfx_back, body, "Echo")
			_vfx_back.move_child(_ghost,mini(3 if is_instance_valid(_ground_shadow) else 2,_vfx_back.get_child_count()-1))
		_actor = _new_sprite(_rig, body, "Body")
		_actor.centered = false
		_actor.position = -FOOT
		# The broad rotating rings pass behind the raised index, not over its paint.
		if id=="LIFT": _actor.z_index=1
	if prop:
		_prop = _new_sprite(_rig, prop, "Prop")
		# Steam rises from behind the cast-iron lip; keep the dish legible at the jump.
		if id=="COOK": _prop.z_index=1
		if id=="HATCH": _build_hatch_parts()
	_configure_reaction_lighting()
	if accent:
		_accent = _new_sprite(_vfx_front, accent, "Accent")
		_accent.material=_plain_mask_material(false,true)
	if allow_bubble:
		var lang := locale.strip_edges().to_lower().replace("_", "-")
		var chinese := lang in ["zhs","zht","zh","chinese","schinese","tchinese"] or lang.begins_with("zh-")
		if id == "KINDLE": _build_bonfire_lit_banner()
		else: _build_bubble(row[4] if chinese else row[5])
	if allow_sfx:
		var clip := _load_opt(row[3]) as AudioStream
		if clip:
			_audio = AudioStreamPlayer.new()
			_audio.name = "RestChime"
			_audio.stream = clip
			_audio.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
			_reaction.add_child(_audio)
			_audio.play()
	step_reaction(0.0)
	return true

# Four matching 256px plates share the signed egg's origin. Build all or none:
# an older asset pack still gets a complete single-egg presentation.
func _build_hatch_parts() -> void:
	var pieces := {}
	for key in ["egg_crack","shell_top","spirit","shell_bottom"]:
		var tex:=_load_opt("res://gemini_silent_icons/scenes/b06_camp_hatch_%s.png" % key) as Texture2D
		if not tex: return
		pieces[key]=tex
	var titles:=["EggCrack","ShellTop","Spirit","ShellBottom"]
	for i in titles.size():
		var key:String=["egg_crack","shell_top","spirit","shell_bottom"][i]
		var piece:=_new_sprite(_rig,pieces[key],titles[i])
		piece.modulate.a=0.0
		_hatch_parts[key]=piece

# The upward impulse stays under the signed caption. Restrict the opaque bounds
# only, not the transparent PNG padding; the half-pixel knee avoids a velocity kink.
func _hatch_ceiling(s:Sprite2D, opaque:Rect2, ceiling:float=-356.0) -> void:
	if not is_instance_valid(s): return
	var r:Rect2=(_rig.transform*s.transform)*opaque
	var d:float=ceiling-r.position.y
	var down:=0.5*(d+sqrt(d*d+0.25))
	s.position=_rig.transform.affine_inverse()*(_rig.transform*s.position+Vector2(0,down))

func _step_hatch_parts(t:float) -> void:
	if _hatch_parts.size()!=4: return
	var crack:Sprite2D=_hatch_parts["egg_crack"]
	var lid:Sprite2D=_hatch_parts["shell_top"]
	var spirit:Sprite2D=_hatch_parts["spirit"]
	var cup:Sprite2D=_hatch_parts["shell_bottom"]
	if not (is_instance_valid(crack) and is_instance_valid(lid) and is_instance_valid(spirit) and is_instance_valid(cup)): return
	# The R7 cupped hands support the bottom of the shell at the signed anchor.
	_hatch_ceiling(_prop,Rect2(-87,-116,173,232),-286.0)
	var opening:=smoothstep(0.92,0.991,t)
	var released:=maxf(0.0,t-0.92)
	var shake:=smoothstep(0.78,0.82,t)*(1.0-smoothstep(0.885,0.92,t))
	var fissure:=smoothstep(0.48,0.82,t)*(1.0-0.17*shake*(0.5+0.5*cos(t*65.0)))
	crack.transform=_prop.transform
	crack.modulate.a=fissure*(1.0-opening)
	_prop.self_modulate.a=1.0-opening
	var bob:=smoothstep(0.98,1.23,t)
	cup.transform=_prop.transform
	cup.position+=Vector2(0.68*sin(released*7.2),1.25*sin(released*6.1))*bob
	cup.rotation+=0.052*sin(released*5.8)*bob
	cup.modulate.a=opening
	var flight:=clampf(released/0.75,0.0,1.0)
	lid.transform=_prop.transform
	lid.position+=Vector2(110*(1.0-pow(1.0-flight,3.2)),-247.0*flight+293.0*flight*flight)
	lid.position+=Vector2(31,-35)*sin(PI*flight)
	var spin_phase:=1.0-pow(1.0-flight,3.85)
	lid.rotation+=1.45*smoothstep(0.0,1.0,spin_phase)
	lid.modulate.a=opening*(1.0-smoothstep(1.36,1.78,t))

	var rise:=clampf(released/0.42,0.0,1.0)
	var back:=1.0+2.21*pow(rise-1.0,3.0)+1.21*pow(rise-1.0,2.0)
	var wing:=smoothstep(1.09,1.39,t)
	var mew:=_strike(t,1.33,0.25,0.10)
	spirit.position=cup.position+Vector2(39*back+3.0*wing*sin(released*4.8),11.0-88*back-wing*(5.0*sin(released*6.3)+2.4*mew))
	var size:=lerpf(0.18,0.56,back)
	spirit.scale=size*Vector2(1.0+0.04*wing*sin(released*9.5),1.0-0.026*wing*sin(released*9.5))
	spirit.rotation=wing*(0.055*sin(released*5.05)+0.028*mew)
	spirit.modulate.a=smoothstep(0.925,1.065,t)
	_hatch_ceiling(spirit,Rect2(-114,-83,228,166),-298.0)

# Captions are independent of the reaction stage. Work in physical canvas pixels
# for lane widths/gutters, then convert only the correction back to the visual root.
func _display_basis() -> Transform2D:
	var screen:=get_viewport().get_screen_transform()
	screen.origin=Vector2.ZERO
	return screen

func _pixel_transform(item:CanvasItem) -> Transform2D:
	return _display_basis()*item.get_global_transform_with_canvas()

func _screen_rect() -> Rect2:
	return _display_basis()*get_viewport_rect()

func _safe_screen_rect() -> Rect2:
	var screen:=_screen_rect()
	var k:=minf(screen.size.x/1920.0,screen.size.y/1080.0)
	var letterbox:=maxf(0.0,(screen.size.y-1080.0*k)*0.5)
	var top:=maxf(12.0,maxf(screen.size.y*0.085,letterbox+100.0*k+8.0))
	return Rect2(screen.position+Vector2(12,top),screen.size-Vector2(24,top+12))

func _choice_rect() -> Rect2:
	var seat:=_seat_anchor()
	if not is_instance_valid(seat): return Rect2()
	var group:=seat.get_parent()
	var room:=group.get_parent() if is_instance_valid(group) else null
	for parent in [room,group]:
		if not is_instance_valid(parent): continue
		var node:=parent.find_child("ChoicesContainer",true,false) as Control
		if is_instance_valid(node):
			var box:=_pixel_transform(node)*Rect2(Vector2.ZERO,node.size)
			if box.has_area(): return box
	var screen:=_screen_rect()
	var k:=minf(screen.size.x/1920.0,screen.size.y/1080.0)
	var origin:=screen.position+Vector2((screen.size.x-1920.0*k)*0.5,(screen.size.y-1080.0*k)*0.5)
	return Rect2(origin+Vector2(561,255)*k,Vector2(799,162.879)*k)

# Header and Description are siblings of ChoicesContainer in ChoicesScreen.
# Cache weak references for this short reaction; no outer-tree scan per frame.
func _find_native_ink_labels() -> void:
	if _native_ui_scanned: return
	_native_ui_scanned=true
	var seat:=_seat_anchor()
	if not is_instance_valid(seat): return
	var group:=seat.get_parent()
	var room:=group.get_parent() if is_instance_valid(group) else null
	if not is_instance_valid(room): return
	var choices:=room.find_child("ChoicesScreen",true,false)
	if not is_instance_valid(choices): return
	var header:=choices.find_child("Header",true,false) as Label
	if is_instance_valid(header): _native_header=weakref(header)
	var description:=choices.find_child("Description",true,false)
	if description is Label or description is RichTextLabel: _native_description=weakref(description)

func _native_label_visible(item:CanvasItem) -> bool:
	if not is_instance_valid(item) or not item.is_visible_in_tree(): return false
	var a:=item.self_modulate.a
	var parent:Node=item
	while parent is CanvasItem:
		a*=parent.modulate.a
		if a<=0.001: return false
		parent=parent.get_parent()
	return a>0.001

func _label_local_ink(label:Label) -> Rect2:
	var font:=label.get_theme_font("font")
	var font_size:=label.get_theme_font_size("font_size")
	var outline:=label.get_theme_constant("outline_size")
	var line_spacing:=label.get_theme_constant("line_spacing")
	var settings:=label.label_settings
	if is_instance_valid(settings):
		if is_instance_valid(settings.font): font=settings.font
		font_size=settings.font_size
		outline=settings.outline_size+settings.shadow_size+ceili(maxf(absf(settings.shadow_offset.x),absf(settings.shadow_offset.y)))
		line_spacing=roundi(settings.line_spacing)
	if not is_instance_valid(font) or font_size<=0 or label.text.strip_edges().is_empty() or label.visible_characters==0: return Rect2()
	var line_count:=maxi(1,label.get_line_count())
	var key:Array=[label.text.hash(),label.visible_characters,font.get_instance_id(),font_size,outline,line_spacing,label.size,line_count,label.horizontal_alignment,label.vertical_alignment,label.uppercase]
	if label==(_native_header.get_ref() if is_instance_valid(_native_header) else null) and key==_header_metric_key: return _header_local_ink
	var measured:=label.text if label.visible_characters<0 else label.text.left(label.visible_characters)
	if label.uppercase: measured=measured.to_upper()
	var width:=0.0
	for line in measured.split(String.chr(10)):
		width=maxf(width,font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1.0,font_size).x)
	width=minf(label.size.x,width)
	var height:=minf(label.size.y,font.get_height(font_size)*line_count+line_spacing*(line_count-1))
	var offset:=Vector2.ZERO
	if label.horizontal_alignment==HORIZONTAL_ALIGNMENT_CENTER:offset.x=(label.size.x-width)*0.5
	elif label.horizontal_alignment==HORIZONTAL_ALIGNMENT_RIGHT:offset.x=label.size.x-width
	if label.vertical_alignment==VERTICAL_ALIGNMENT_CENTER:offset.y=(label.size.y-height)*0.5
	elif label.vertical_alignment==VERTICAL_ALIGNMENT_BOTTOM:offset.y=label.size.y-height
	var ink:=Rect2(offset,Vector2(width,height)).grow(maxf(2.0,float(outline)+2.0))
	if label==(_native_header.get_ref() if is_instance_valid(_native_header) else null):
		_header_metric_key=key
		_header_local_ink=ink
	return ink

func _native_ink_rects() -> Array[Rect2]:
	_find_native_ink_labels()
	var result:Array[Rect2]=[]
	var header:=_native_header.get_ref() as Label if is_instance_valid(_native_header) else null
	if _native_label_visible(header):
		var ink:=_label_local_ink(header)
		if ink.has_area():result.append(_pixel_transform(header)*ink)
	var desc:=_native_description.get_ref() as CanvasItem if is_instance_valid(_native_description) else null
	if not _native_label_visible(desc):return result
	if desc is Label:
		var ink:=_label_local_ink(desc)
		if ink.has_area():result.append(_pixel_transform(desc)*ink)
	elif desc is RichTextLabel:
		# Native rich text is centered, top-aligned and may have a tall empty
		# container. Its laid-out lines, not that container, are the obstacle.
		var width:=minf(desc.size.x,float(desc.get_content_width()))
		var height:=minf(desc.size.y,float(desc.get_content_height()))
		# Deferred rich-text shaping can briefly report zero while a focused
		# description is visible. Reserve a conservative text-line estimate,
		# never the entire empty Description rectangle.
		if (width<=0.0 or height<=0.0) and desc.get_total_character_count()>0:
			var font_size:int=desc.get_theme_font_size("normal_font_size")
			var font:Font=desc.get_theme_font("normal_font")
			if is_instance_valid(font) and font_size>0:
				var estimate:float=float(desc.get_total_character_count())*font_size
				width=minf(desc.size.x,estimate)
				height=minf(desc.size.y,ceilf(estimate/maxf(desc.size.x,1.0))*font.get_height(font_size))
		if width>0.0 and height>0.0:
			var ink:=Rect2(Vector2((desc.size.x-width)*0.5,0.0),Vector2(width,height))
			result.append(_pixel_transform(desc)*ink.grow(float(desc.get_theme_constant("outline_size"))+2.0))
	return result

func _seat_visuals() -> Array:
	var seat:=_seat_anchor()
	if not is_instance_valid(seat): return [self]
	var group:=seat.get_parent()
	if not is_instance_valid(group): return [self]
	var visuals:Array=[]
	for i in range(1,5):
		var anchor:=group.get_node_or_null(NodePath("Character_%d"%i))
		if not is_instance_valid(anchor): continue
		var visual:=anchor.find_child("HakimiRestSiteVisual",true,false)
		if is_instance_valid(visual): visuals.append(visual)
	return visuals if not visuals.is_empty() else [self]

func _bubble_comp() -> float:
	var world_scale:=maxf(global_transform.x.length(),0.01)
	var bubble_comp:=clampf(0.42/world_scale,0.42,1.18)
	# The logical 1920x1200 canvas can be presented at 1280x800. A second
	# physical-pixel correction prevents the logical clamp from shrinking glyphs.
	var px_world:=maxf(_pixel_transform(self).x.length(),0.01)
	return bubble_comp*clampf(0.42/(px_world*bubble_comp),0.5,2.0)

func _caption_lane(choice:Rect2, safe:Rect2) -> Rect2:
	if _seat_number==0 or _seat_visuals().size()<2 or not choice.has_area(): return safe
	var center:=safe.get_center().x
	var left:=clampf(choice.position.x,safe.position.x+safe.size.x*0.22,center-safe.size.x*0.16)
	var right:=clampf(choice.end.x,center+safe.size.x*0.16,safe.end.x-safe.size.x*0.22)
	var xs:Vector2
	match _seat_number:
		1: xs=Vector2(safe.position.x,left-7.0)
		3: xs=Vector2(left+7.0,center-7.0)
		4: xs=Vector2(center+7.0,right-7.0)
		_: xs=Vector2(right+7.0,safe.end.x)
	var top:=maxf(safe.position.y,choice.position.y+8.0) if _seat_number in [1,2] else safe.position.y
	return Rect2(Vector2(xs.x,top),Vector2(maxf(1.0,xs.y-xs.x),maxf(1.0,safe.end.y-top)))

# Search only a handful of rectangle edges; the chosen move stays inside its
# reserved lane and never moves lower than the prior head-safe caption position.
func _clear_caption_position(wanted:Vector2, size:Vector2, lane:Rect2, blockers:Array[Rect2], bottom_limit:float) -> Vector2:
	var lo:=lane.position
	var hi:=Vector2(lane.end.x-size.x,minf(lane.end.y,bottom_limit)-size.y)
	if hi.x<lo.x or hi.y<lo.y:return Vector2(INF,INF)
	var xs:Array[float]=[clampf(wanted.x,lo.x,hi.x),lo.x,hi.x]
	var ys:Array[float]=[clampf(wanted.y,lo.y,hi.y),lo.y,hi.y]
	for block in blockers:
		xs.append(clampf(block.position.x-size.x-2.0,lo.x,hi.x))
		xs.append(clampf(block.end.x+2.0,lo.x,hi.x))
		ys.append(clampf(block.position.y-size.y-2.0,lo.y,hi.y))
		ys.append(clampf(block.end.y+2.0,lo.y,hi.y))
	var best:=Vector2(INF,INF)
	var best_cost:=INF
	for x in xs:
		for y in ys:
			var pos:=Vector2(x,y)
			var box:=Rect2(pos,size)
			var clear:=true
			for block in blockers:
				if box.intersects(block):
					clear=false
					break
			if clear:
				var cost:=pos.distance_squared_to(wanted)
				if cost<best_cost:
					best_cost=cost
					best=pos
	return best

func _upper_caption_rail(choice:Rect2,safe:Rect2) -> Rect2:
	if _seat_number not in [3,4] or not choice.has_area():return Rect2()
	var center:=safe.get_center().x
	var left:=clampf(choice.position.x,safe.position.x+safe.size.x*0.22,center-safe.size.x*0.16)
	var right:=clampf(choice.end.x,center+safe.size.x*0.16,safe.end.x-safe.size.x*0.22)
	var xs:=Vector2(safe.position.x,left-7.0) if _seat_number==3 else Vector2(right+7.0,safe.end.x)
	return Rect2(Vector2(xs.x,safe.position.y),Vector2(xs.y-xs.x,choice.position.y-8.0-safe.position.y))

func _native_caption_blocks(choice:Rect2,ink:Array[Rect2]) -> Array[Rect2]:
	var blocks:Array[Rect2]=[]
	if choice.has_area():blocks.append(choice.grow(6.0))
	for rect in ink:blocks.append(rect.grow(4.0))
	return blocks

func _caption_avoid_native_ink(target:Vector2,size:Vector2,lane:Rect2,safe:Rect2,choice:Rect2,ink:Array[Rect2]) -> Vector2:
	if ink.is_empty():return target
	var hit:=false
	var blocks:=_native_caption_blocks(choice,ink)
	for rect in ink:
		if Rect2(target,size).intersects(rect.grow(4.0)):hit=true
	if not hit:return target
	var found:=_clear_caption_position(target,size,lane,blocks,target.y+size.y+0.01)
	if found.is_finite():return found
	# An inner two-line caption (or full-size banner on small screens)
	# cannot always fit in the short strip between native title and buttons.
	# Its own side's upper outside rail is disjoint from the front LOWER rail.
	var upper:=_upper_caption_rail(choice,safe)
	if upper.has_area():
		found=_clear_caption_position(target,size,upper,blocks,upper.end.y)
		if found.is_finite():return found
	return Vector2(INF,INF)

func _caption_bounds(speech:Node2D) -> Rect2:
	var box:=Rect2()
	var found:=false
	for child in speech.get_children():
		var rect:=Rect2()
		if child is Sprite2D: rect=child.transform*child.get_rect()
		elif child is Control: rect=child.get_transform()*Rect2(Vector2.ZERO,child.size)
		elif child is Polygon2D:
			var poly:PackedVector2Array=child.transform*child.polygon
			if poly.is_empty(): continue
			rect=Rect2(poly[0],Vector2.ZERO)
			for point in poly: rect=rect.expand(point)
		else: continue
		box=box.merge(rect) if found else rect
		found=true
	return box

func _orient_caption() -> void:
	if is_instance_valid(_bubble):
		var sign_x:=-1.0 if global_transform.x.x<0.0 else 1.0
		_bubble.transform=Transform2D(Vector2(sign_x,0),Vector2.DOWN,_bubble.position)

func _legacy_caption_anchor() -> Vector2:
	if _opt=="HEAL": return Vector2(25,-328) if _pose_idx==0 else Vector2(-214,-238)
	match _opt:
		"KINDLE": return Vector2(-46,-378)
		"LIFT","DIG": return Vector2(-46,-372)
		"COOK": return Vector2(-46,-215)
		"HATCH": return Vector2(-46,-305)
		"MEND": return Vector2(-46,-321)
	return Vector2(-46,-310)

func _fit_caption_width(lane:Rect2, immediate:bool=false) -> void:
	var px_base:=maxf(_pixel_transform(self).x.length()*_bubble_comp(),0.01)
	var available:=maxf(100.0,(lane.size.x-8.0)/(px_base*1.065))
	if _opt=="KINDLE":
		var band:=_speech.get_node_or_null("Band") as Sprite2D
		var w:=minf(1000.0,available)
		if is_instance_valid(band): band.scale.x=w/band.texture.get_width()
		for key in ["Glow","Caption"]:
			var lbl:=_speech.get_node_or_null(key) as Label
			if not is_instance_valid(lbl): continue
			var target:=Vector2(minf(760.0,w-12.0),96)
			target.x=maxf(target.x,lbl.get_minimum_size().x)
			lbl.size=target
			lbl.pivot_offset=lbl.size*0.5
			lbl.position=-lbl.pivot_offset
	else:
		var panel:=_speech.get_node_or_null("Panel") as PanelContainer
		if not is_instance_valid(panel): return
		var lbl:=panel.get_node_or_null("Caption") as Label
		if not is_instance_valid(lbl): return
		var cap:=maxf(120.0,minf(_caption_width_limit,available-48.0))
		if _caption_natural>cap and _caption_natural<cap*1.18: cap=minf(cap,_caption_natural*0.73)
		var want:=minf(cap,maxf(240.0,_caption_natural))
		if absf(lbl.custom_minimum_size.x-want)>0.5:
			lbl.custom_minimum_size.x=want
			panel.reset_size()
		if immediate:
			# A three-line inner caption may become two lines when the wider
			# outside rail is needed. Reflow before this frame is drawn.
			lbl.size.x=want
			var height:=lbl.get_minimum_size().y+24.0
			panel.size=Vector2(want+48.0,height)
		var side:=1.0 if global_transform.x.x>=0.0 else -1.0
		var shift:=side*panel.size.x*0.37 if _opt=="MEND" else 0.0
		panel.position=Vector2(-panel.size.x*0.5+shift,-panel.size.y-6.0)

func _layout_caption() -> void:
	if _layout_busy or not is_instance_valid(_bubble) or not is_instance_valid(_speech) or not is_instance_valid(_stage): return
	var safe:=_safe_screen_rect()
	if not safe.has_area(): return
	var choice:=_choice_rect()
	var lane:=_caption_lane(choice,safe)
	var ink:=_native_ink_rects()
	var upper:=_upper_caption_rail(choice,safe)
	var rail_key:Array=[choice,safe,ink]
	var cached_rail:=upper.has_area() and not ink.is_empty() and _native_rail_key==rail_key
	if not cached_rail:
		_native_rail_key.clear()
		_native_rail_wide=false
	_layout_busy=true
	_fit_caption_width(upper if cached_rail and _native_rail_wide else lane)
	var base:=_stage.transform*_legacy_caption_anchor()
	if _seat_number in [1,2]: base+=Vector2(-42,0)
	elif _seat_number in [3,4]: base+=Vector2(52,-24)
	_bubble.position=base
	var root_pixels:=_pixel_transform(_reaction)
	if is_zero_approx(root_pixels.determinant()):
		_layout_busy=false
		return
	var bounds:=_pixel_transform(_speech)*_caption_bounds(_speech)
	var size:=bounds.size
	if not bounds.has_area():
		_layout_busy=false
		return
	var target:=bounds.position.clamp(lane.position,Vector2(maxf(lane.position.x,lane.end.x-size.x),maxf(lane.position.y,lane.end.y-size.y)))
	if choice.has_area() and Rect2(target,size).intersects(choice.grow(6.0)):
		# Keep the caption at its preferred head height when possible by using
		# the reserved outside track. Inner tracks lift above persistent options.
		var above:=choice.position.y-8.0-size.y
		var below:=choice.end.y+8.0
		var ink_limit:=bounds.end.y+2.0
		# The kneeling cook has ample headroom below the native choices:
		# use it instead of sending that caption to the distant upper row.
		if _opt=="COOK":
			var top_ink:=Vector2(CONTACT.x,(267.0 if _pose_idx==0 else 284.0)+ACTOR_SCALE*(330.0-FOOT.y)-20.0)
			ink_limit=maxf(ink_limit,(root_pixels*(_stage.transform*top_ink)).y-10.0)
		var outside:=choice.position.x-8.0-size.x if _seat_number in [1,3] else choice.end.x+8.0
		if below+size.y<=ink_limit and below+size.y<=lane.end.y: target.y=below
		elif lane.size.x==safe.size.x and _seat_number>0 and outside>=lane.position.x and outside+size.x<=lane.end.x:
			target.x=outside
		elif above>=lane.position.y: target.y=above
		elif below+size.y<=lane.end.y: target.y=below
	var adjusted:=_clear_caption_position(target,size,upper,_native_caption_blocks(choice,ink),upper.end.y) if cached_rail else _caption_avoid_native_ink(target,size,lane,safe,choice,ink)
	if adjusted.is_finite():
		target=adjusted
		if upper.has_area() and upper.encloses(Rect2(target,size)) and not lane.encloses(Rect2(target,size)):
			_native_rail_key=rail_key
	else:
		if upper.has_area():
			_fit_caption_width(upper,true)
			bounds=_pixel_transform(_speech)*_caption_bounds(_speech)
			size=bounds.size
			var found:=_clear_caption_position(target,size,upper,_native_caption_blocks(choice,ink),upper.end.y)
			if found.is_finite():
				target=found
				_native_rail_key=rail_key
				_native_rail_wide=true
			else:
				# Do not leave a widened panel stranded in the narrow inner lane.
				_fit_caption_width(lane,true)
				bounds=_pixel_transform(_speech)*_caption_bounds(_speech)
				_native_rail_key.clear()
				_native_rail_wide=false
	_bubble.position+=root_pixels.affine_inverse().basis_xform(target-bounds.position)
	if _opt!="KINDLE":
		var panel:=_speech.get_node_or_null("Panel") as PanelContainer
		var tail:=_speech.get_child(0) as Polygon2D
		if is_instance_valid(panel) and is_instance_valid(tail):
			var px:=_pixel_transform(_speech)
			if not is_zero_approx(px.determinant()):
				# A shifted frame still points toward its own character, not the
				# adjacent player. Keep the triangle attached to the panel.
				var aim:=px.affine_inverse()*(root_pixels*(_stage.transform*_legacy_caption_anchor()))
				tail.position.x=clampf(aim.x,panel.position.x+32.0,panel.position.x+maxf(32.0,panel.size.x-32.0))
	_layout_busy=false

func _new_caption_root() -> void:
	_bubble = _layer("ReactionBubble")
	_bubble.z_index=20
	_speech = Node2D.new()
	_speech.name = "Speech"
	_bubble.add_child(_speech)

func _build_bonfire_lit_banner() -> void:
	_new_caption_root()
	var band := _plate_texture("bonfire_banner")
	if band:
		var ground := _new_sprite(_speech,band,"Band")
		ground.scale = Vector2(1000.0/640.0,118.0/128.0)
	var sys := SystemFont.new()
	sys.font_names = PackedStringArray(["Cinzel","Trajan Pro","Palatino Linotype","Book Antiqua","Georgia","Times New Roman","serif"])
	sys.allow_system_fallback = true
	var roman := FontVariation.new()
	roman.base_font = sys
	roman.spacing_glyph = 7
	for i in 2:
		var l := Label.new()
		l.name = "Glow" if i==0 else "Caption"
		l.text = "BONFIRE LIT"
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size = Vector2(760,96)
		l.pivot_offset = l.size*0.5
		l.position = -l.pivot_offset
		l.add_theme_font_override("font",roman)
		l.add_theme_font_size_override("font_size",72)
		l.add_theme_color_override("font_color",Color("#e88a2e") if i==0 else Color("#f8d488"))
		l.add_theme_constant_override("outline_size",10 if i==0 else 4)
		l.add_theme_color_override("font_outline_color",Color("#90430d99") if i==0 else Color("#32180dec"))
		if i==0:
			l.material = _add_light
			_banner_glow = l
		_speech.add_child(l)
	sync_mirror_state()

func _step_banner(t:float) -> void:
	# Clear the flame. The final screen-space lane is resolved after the pulse.
	_speech.position=Vector2(0,-36*_stage_scale)
	var up:=smoothstep(0.0,0.28,t)
	var hold:=smoothstep(0.28,1.98,t)
	_speech.scale=Vector2.ONE*_bubble_comp()*(0.90+0.10*up+0.05*hold)
	_speech.modulate.a=up*(1.0-smoothstep(1.98,2.36,t))
	if is_instance_valid(_banner_glow):
		var ember:=0.5+0.5*sin(t*4.3)
		_banner_glow.scale=Vector2.ONE*(1.02+0.015*ember)
		var spark:=_strike(t,0.14,0.23,0.07)
		_banner_glow.modulate.a=0.29+0.15*ember+0.38*spark
		_banner_glow.scale*=1.0+0.017*spark

func _strike(t:float, beat:float, tail:float, lead:float=0.036) -> float:
	return smoothstep(beat-lead,beat,t)*(1.0-smoothstep(beat,beat+tail,t))

# x = impact squash; y = flight; z = signed tip (left/right alternate).
func _pot_beats(t:float) -> Vector3:
	var p:=Vector3.ZERO
	for i in 4:
		var start:=0.06+0.20*i
		var strike:=_strike(t,start,0.045,0.033)
		var hop:=_event(t,start,start+0.166)
		p+=Vector3(strike,hop,(1.0 if i%2 else -1.0)*(0.35*strike+hop))
	return p

func _evolution(t:float) -> float:
	return maxf(maxf(0.55*_strike(t,0.28,0.14),0.68*_strike(t,0.64,0.13)),maxf(0.80*_strike(t,0.90,0.14),_strike(t,1.18,0.37,0.062)))

func _fire_scale(t:float) -> float:
	return 0.35+0.65*smoothstep(0.14,0.27,t)+0.12*_strike(t,0.27,0.15,0.09)

# Geometry only constrains the painted sprite; it never produces visual primitives.
func _above_caption_clearance(s:Sprite2D,limit_y:float) -> void:
	if not is_instance_valid(_bubble) or not is_instance_valid(s) or not s.visible: return
	var rect:Rect2=s.transform*s.get_rect()
	s.position.y+=maxf(0.0,limit_y-rect.position.y)


func _build_bubble(line: String) -> void:
	_new_caption_root()
	var tail := Polygon2D.new()
	tail.color = Color("#f6e2b3")
	tail.polygon = PackedVector2Array([Vector2(-23,-11),Vector2(11,24),Vector2(24,-11)])
	_speech.add_child(tail)
	var box := PanelContainer.new()
	box.name = "Panel"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#18132be6")
	style.border_color = Color("#f6e2b3")
	style.set_border_width_all(4)
	style.set_corner_radius_all(22)
	style.shadow_color = Color("#0b071cca")
	style.shadow_size = 6
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	box.add_theme_stylebox_override("panel", style)
	_speech.add_child(box)
	var caption := Label.new()
	caption.name = "Caption"
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "WenQuanYi Zen Hei", "Arial", "sans-serif"])
	font.allow_system_fallback = true
	caption.add_theme_font_override("font", font)
	caption.add_theme_font_size_override("font_size", 44)
	caption.add_theme_color_override("font_color", Color("#fff7e6"))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption_natural=font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,44).x+4.0
	_caption_width_limit=620.0 if _opt=="MEND" else 680.0
	caption.custom_minimum_size.x=clampf(_caption_natural,240.0,_caption_width_limit)
	caption.text = line
	box.add_child(caption)
	box.reset_size()
	# Container layout can wrap CJK after this frame: keep the tail below the panel.
	box.resized.connect(func() -> void:
		if is_instance_valid(box):
			box.position = Vector2(-box.size.x * 0.5, -box.size.y - 6.0)
			if not _layout_busy and is_instance_valid(_speech):
				_layout_caption()
				if _opt=="MEND": _sync_mend_framing()
				_sync_stage_exclusions())
	box.position = Vector2(-box.size.x * 0.5, -box.size.y - 6.0)
	sync_mirror_state()

func hide_reaction_bubble() -> void:
	# Text-only hot toggle. Leave the visual, active sound and player state alone.
	if is_instance_valid(_bubble):
		if _bubble.get_parent() == _reaction and is_instance_valid(_reaction):
			_reaction.remove_child(_bubble)
		_bubble.queue_free()
	_bubble = null
	_speech = null
	_banner_glow = null
	if _opt=="MEND": _sync_mend_framing()
	_sync_stage_exclusions()

func sync_mirror_state() -> void:
	if _opt in ["DIG","HATCH"]: _sync_dig_face_guard()
	_orient_caption()
	if is_instance_valid(_bubble): _layout_caption()
	if _opt=="MEND":
		if _marks_by_role.has("Cutin"): _keep_mend_cutin_inside(_marks_by_role["Cutin"][0])
		_sync_mend_framing()
	_sync_stage_exclusions()

func set_manual_step_mode(enabled: bool) -> void:
	_manual = enabled

func is_reaction_active() -> bool:
	return not _opt.is_empty() and is_instance_valid(_reaction)

func clear_reaction() -> void:
	for i in _idle_alphas.size():
		var part: CanvasItem = _idle_parts()[i]
		if is_instance_valid(part):
			part.modulate.a = _idle_alphas[i]
	_idle_alphas.clear()
	if is_instance_valid(_audio):
		_audio.stop()
		_audio.stream = null
	if is_instance_valid(_reaction):
		# Detach now so two reactions never render together, even in one frame.
		if _reaction.get_parent() == self and not _exiting:
			remove_child(_reaction)
		_reaction.queue_free()
	_opt = ""
	_reaction = null
	_stage = null
	_ground_shadow = null
	_stage_scale=1.0
	_seat_number=0
	_caption_natural=0.0
	_layout_busy=false
	_native_ui_scanned=false
	_native_header=null
	_native_description=null
	_header_metric_key.clear()
	_header_local_ink=Rect2()
	_native_rail_key.clear()
	_native_rail_wide=false
	_light_materials.clear()
	_mask_materials.clear()
	_rig = null
	_actor = null
	_prop = null
	_accent = null
	_ghost = null
	_vfx_back = null
	_vfx_front = null
	_sleep_copy = null
	_hatch_parts.clear()
	_marks_by_role.clear()
	_plate_textures.clear()
	_add_light = null
	_bubble = null
	_speech = null
	_banner_glow = null
	_audio = null
	_flash = null

func step_reaction(delta: float) -> void:
	if _manual:
		_step_idle(delta)
	if not is_reaction_active():
		return
	_rt += maxf(0.0, delta)
	var end := POP+HOLD+FADE if is_instance_valid(_bubble) else BODY_END
	if _rt >= end - 0.00001:
		clear_reaction()
		return
	var t := _rt
	var a := smoothstep(0.0,0.22,t) * (1.0-smoothstep(1.98,BODY_END,t))
	var bounce := sin(PI*clampf(t/0.52,0.0,1.0))
	var contact_y := 267.0 if _pose_idx == 0 else 284.0
	# Scale and lean around the authored foot; the ground contact never slides during the bounce.
	_refresh_stage()
	_rig.position = Vector2(CONTACT.x, contact_y)
	var bend:=0.035*bounce
	var lean:=0.0
	match _opt:
		"KINDLE":
			bend=-0.035*_strike(t,0.12,0.11,0.11)+0.013*_strike(t,0.31,0.16,0.14)
		"COOK":
			var rhythm:=_pot_beats(t)
			bend=-0.026*rhythm.x+0.014*rhythm.y+0.027*_strike(t,0.88,0.23,0.08)
			lean=0.017*rhythm.z
		"DIG":
			bend=-0.020*_strike(t,0.06,0.10)-0.017*_strike(t,0.23,0.10)-0.022*_strike(t,0.40,0.12)+0.003*_strike(t,0.58,0.19,0.07)
		"SMITH":
			bend=0.021*_strike(t,0.05,0.10)-0.025*_strike(t,0.27,0.11)+0.036*_strike(t,0.35,0.20)
			lean=0.026*_strike(t,0.34,0.24)
		"MEND":
			bend=-0.035*_strike(t,0.14,0.12,0.14)+0.025*_strike(t,0.32,0.25,0.12)
			lean=-0.046*_strike(t,0.14,0.12,0.14)+0.108*_strike(t,0.31,0.27,0.15)
		"LIFT":
			bend=0.025*_event(t,0.03,0.36)+0.020*_event(t,0.40,0.74)
			lean=0.008*_event(t,0.03,0.36)-0.006*_event(t,0.40,0.74)
		"CLONE":
			bend=-0.065*_strike(t,0.115,0.075,0.11)+0.041*_strike(t,0.205,0.18,0.07)
		"HATCH":
			bend=0.014*_strike(t,0.12,0.16)-0.016*_strike(t,0.50,0.16)+0.022*_strike(t,0.92,0.20)
		"EVOLVE":
			var recoil:=_evolution(t)
			bend=0.038*recoil
			lean=0.008*recoil*sin((t-0.28)*37.0)
	if _opt!="HEAL":
		# Breathe about the planted foot. The narrow DIG headroom needs only a fine exhale.
		var breath:=smoothstep(0.76,1.26,t)*(0.0015 if _opt=="DIG" else 0.0055)
		bend+=breath*sin((t-1.12)*5.5)
		lean+=breath*0.46*sin((t-1.10)*3.85)
	_rig.scale=ACTOR_SCALE*Vector2(1.0-0.72*bend,1.0+bend)
	_rig.rotation=lean
	if _opt=="MEND":
		# The two painted boots straddle FOOT: tilt above the contact using
		# horizontal shear, not rotation that pushes one sole below the floor.
		var planted:=ACTOR_SCALE*Vector2(1.0-0.72*bend,1.0+bend)
		_rig.transform=Transform2D(Vector2(planted.x,0),Vector2(-sin(lean)*planted.y,planted.y),_rig.position)
	_rig.modulate.a = a
	var parts := _idle_parts()
	for i in _idle_alphas.size():
		var part: CanvasItem = parts[i]
		if is_instance_valid(part):
			var keep := 1.0-a
			if _opt == "HEAL" and part == _bg_fx: keep = 1.0-0.70*a
			part.modulate.a = _idle_alphas[i] * keep
	if is_instance_valid(_sleep_copy) and is_instance_valid(_sprite):
		_sleep_copy.transform = _rig.transform.affine_inverse()*_sprite.transform
		_sleep_copy.texture = _sprite.texture
	if is_instance_valid(_prop):
		var anchor: Vector2 = ATTACH[_opt]
		_prop.position = anchor-FOOT
		match _opt:
			"KINDLE":
				var breath:=smoothstep(0.42,0.67,t)*(0.036*sin(8.1*t)+0.018*sin(15.7*t+0.7))
				_prop.scale=0.54*_fire_scale(t)*Vector2(1.0-breath,1.0+breath)
				_prop.position.y-=20.0*smoothstep(0.26,1.02,t)
				_prop.rotation=0.032*sin(t*5.8)*smoothstep(0.36,0.66,t)
			"LIFT":
				var gyro:=0.5+0.5*sin(6.4*t)
				_prop.scale=0.48*Vector2(1.0-0.034*gyro,1.0+0.021*gyro)
				_prop.position+=Vector2(2.2*sin(5.4*t),-5.2*gyro-3.0*_event(t,0.40,0.74))
				_prop.rotation=2.0*t+0.105*sin(5.8*t)
			"SMITH":
				var snap:=_strike(t,0.05,0.17)
				var brass:=_strike(t,0.34,0.24,0.127)
				var settled:=smoothstep(0.25,0.34,t)
				_prop.scale=Vector2.ONE*(0.50+0.06*settled+0.10*brass)
				_prop.position+=Vector2(3.7*brass*sin(55*t),-9.0*sin(3*t)-7.0*snap)
				_prop.rotation=-0.14+0.14*snap-0.19*brass+0.08*sin(t*3.3)
				if is_instance_valid(_flash): _flash.set_shader_parameter("flash",0.88*brass)
			"MEND":
				_prop.self_modulate=Color("#ae6aec").lerp(Color.WHITE,smoothstep(0.30,0.40,t))
				var push:=0.15+0.85*smoothstep(0.14,0.30,t)+0.12*_strike(t,0.30,0.16,0.09)
				_prop.scale=Vector2.ONE*0.66*push*(1.0+0.035*sin(7.5*t)*smoothstep(0.34,0.53,t))
				_prop.rotation=t*1.8+0.17*_strike(t,0.30,0.20)
			"DIG":
				var climb:=smoothstep(0.05,0.105,t)+smoothstep(0.22,0.275,t)+smoothstep(0.39,0.445,t)
				var reveal:=_strike(t,0.58,0.19,0.064)
				var taps:=_strike(t,0.06,0.09)+_strike(t,0.23,0.09)+_strike(t,0.40,0.10)
				# A smaller starting silhouette buys real space between the ears and caption.
				# Step in visual-root pixels: the actor's squash must not undo the three rises.
				var chest_scale:=0.36+0.035*climb+0.03*smoothstep(0.455,0.54,t)+0.032*reveal+0.025*smoothstep(0.80,0.98,t)
				_prop.scale=Vector2.ONE*chest_scale
				_prop.position.y=(ACTOR_SCALE*(anchor.y-FOOT.y)+12.0-4.6*climb-0.9*reveal)/_rig.scale.y
				_prop.rotation=0.028*sin(t*42.0)*taps+0.031*sin((t-0.58)*35.0)*reveal
			"COOK":
				var rhythm:=_pot_beats(t)
				var finale:=_strike(t,0.88,0.21,0.085)
				var landing:=_strike(t,1.095,0.105,0.045)
				_prop.scale=0.94*Vector2(1.0+0.14*rhythm.x-0.055*rhythm.y-0.06*finale+0.10*landing,1.0-0.18*rhythm.x+0.10*rhythm.y+0.13*finale-0.12*landing)
				_prop.position.y-=(8.5*rhythm.y+24.0*finale)/_rig.scale.y
				_prop.rotation=0.115*rhythm.z+0.055*finale-0.035*landing+0.025*smoothstep(0.95,1.27,t)*sin(t*7.3)
				_prop.position.y+=1.7*smoothstep(0.99,1.35,t)*sin(t*8.2)
			"HATCH":
				var left:=smoothstep(0.065,0.12,t)*(1.0-smoothstep(0.22,0.33,t))
				var right:=smoothstep(0.43,0.50,t)*(1.0-smoothstep(0.59,0.71,t))
				var tremor:=sin(TAU*2.0*clampf((t-0.78)/0.14,0,1))*_event(t,0.78,0.92)
				_prop.rotation=-0.23*left+0.20*right+0.10*tremor
				var crack:=_strike(t,0.92,0.20)
				_prop.scale=0.72*Vector2(1.0+0.043*crack,1.0-0.046*crack)
				_step_hatch_parts(t)
	if is_instance_valid(_accent):
		var lift := Vector2(512,10)-FOOT+Vector2(0,-92.0*fmod(t,1.0))
		_accent.transform = _rig.transform*Transform2D(0.0,Vector2.ONE*0.85,0.0,lift)
		_accent.modulate.a = sin(PI*fmod(t,1.0))*smoothstep(0.14,0.32,t)
		_above_caption_clearance(_accent,-381.0)
	if is_instance_valid(_ghost):
		_ghost.centered = false
		var travel:=smoothstep(0.13,0.38,t)+0.085*_strike(t,0.38,0.20,0.105)
		var drift := -FOOT+Vector2(-210.0*travel,7.0*sin(4.7*t)*smoothstep(0.43,0.72,t))
		_ghost.transform = _rig.transform*Transform2D(0.0,drift)
		_ghost.modulate = Color(0.62,0.59,1,0.52*smoothstep(0.13,0.33,t)*(1.0-smoothstep(1.85,2.25,t)))
	if _opt == "EVOLVE" and is_instance_valid(_actor):
		var pulse:=_evolution(t) if t<1.13 else 0.95*_strike(t,1.18,0.135,0.062)
		if is_instance_valid(_flash):
			_flash.set_shader_parameter("flash",minf(0.95,pulse))
	_step_plates(t,a)
	_step_reaction_lighting()
	if is_instance_valid(_ground_shadow):
		_ground_shadow.position=_rig.position+Vector2(44.0 if _opt=="COOK" else 0.0,-5.0)
	if is_instance_valid(_bubble) and is_instance_valid(_speech):
		_orient_caption()
		if _opt=="KINDLE":
			_step_banner(t)
		else:
			var progress := 1.0-pow(1.0-clampf(t/POP,0.0,1.0),3.0)
			_speech.scale = Vector2.ONE*_bubble_comp()*(0.78+0.22*progress+0.09*sin(PI*progress))
			_speech.modulate.a = progress*(1.0-smoothstep(POP+HOLD,end,t))
		_layout_caption()
	if _opt=="MEND": _sync_mend_framing()
	if _opt in ["DIG","HATCH"]: _sync_dig_face_guard()
	_sync_stage_exclusions()

# All offsets below are visual-root pixels. Follow the live prop/hand rather than
# redrawing a static decal at an old sprite coordinate. No timers or per-frame spawns.
func _step_plates(t:float, envelope:float) -> void:
	if not is_instance_valid(_vfx_back) or not is_instance_valid(_vfx_front) or not is_instance_valid(_rig): return
	_vfx_back.modulate.a = envelope
	_vfx_front.modulate.a = envelope
	var at := _rig.transform*(Vector2(528,530)-FOOT)
	if is_instance_valid(_prop): at = _rig.transform*_prop.position
	var throb := 0.5+0.5*sin(t*4.2)
	match _opt:
		"KINDLE":
			var ignition:=smoothstep(0.14,0.28,t)
			_paint("Aura",0,at+Vector2(0,43),Vector2(1.08,0.96),0,(0.52+0.14*throb)*ignition)
			_paint("Shaft",0,at+Vector2(0,105),Vector2(1.07,0.86),0.07*sin(t),0.76*ignition)
			_stamp("Crest",0,at,(0.33+0.15*ignition+0.025*throb)*_fire_scale(t),0.25+t*0.36,0.83*ignition)
			for i in 6:
				var u:=fposmod(t*0.64+i/6.0,1.0)
				var side:=1.0 if i%2==0 else -1.0
				var p:=at+Vector2(side*(31+70*u)+22*sin(TAU*u+i),142-179*u)
				_stamp("Mote",i,p,0.099+0.105*sin(PI*u),0,0.97*pow(sin(PI*u),0.7)*ignition)
			_stamp("Flare",0,at+Vector2(-24,9),0.21+0.075*throb,t*0.32,_event(t,0.22,0.94)*0.90)
		"LIFT":
			# Keep the full quad of each new effect below the elevated caption.
			_paint("Aura",0,Vector2(-46,_rig.position.y-13),Vector2(1.71,0.51),0,0.54+0.18*throb)
			for i in 2:
				var u:=fposmod(t*0.62+i*0.5,1.0)
				var side:=1.0 if i==0 else -1.0
				_paint("Silk",i,Vector2(-46+side*(49+46*sin(TAU*u)),_rig.position.y-72-284*u),1.08*1.15*Vector2(0.91,0.64+0.10*sin(PI*u)),side*(-1.06+0.28*sin(TAU*u)),0.85*pow(sin(PI*u),0.57))
				_stamp("Mote",i,at+Vector2(side*(26+13*cos(TAU*u)),60-52*u),0.065+0.055*sin(PI*u),0,0.88*sin(PI*u))
			var tip:=_rig.transform*(ATTACH["LIFT"]-FOOT)
			_stamp("Flare",0,tip,0.19+0.11*throb,-t*0.16,0.58+0.41*pow(throb,3))
			for i in 5:
				var u:=fposmod(0.69*t+i/5.0,1.0)
				var side:=1.0 if i%2==0 else -1.0
				_stamp("Shard",i,at+Vector2(side*(32+49*u)+9*sin(i+u*TAU),95-97*u),0.137+0.079*sin(PI*u),side*(-0.4+0.7*u),sin(PI*u)*0.95)
		"SMITH":
			var heat:=smoothstep(0.06,0.32,t)
			var hit:=_strike(t,0.34,0.28,0.128)
			var open:=0.13*heat+0.87*smoothstep(0.207,0.34,t)
			var after:=(1.0-0.48*smoothstep(0.81,1.52,t))*(1.0-smoothstep(2.06,2.32,t))
			var swing:=smoothstep(0.22,0.56,t)
			var slash:=_strike(t,0.34,0.44,0.127)
			var center:=at+Vector2(-91,73)
			_paint("Aura",0,center,Vector2(3.20,2.08)*(0.72+0.38*open+0.15*hit),-0.27,(0.30+0.62*hit)*after)
			_paint("Aura",1,at+Vector2(-10,39),Vector2(2.46,1.93)*(0.64+0.39*open+0.14*hit),0.32,(0.26+0.49*open+0.18*hit)*after)
			_paint("Sweep",0,center+Vector2(-113+174*swing,57-105*swing),1.35*Vector2(0.77+0.23*open,0.89),-0.41,0.94*slash)
			var bloom:=0.25+0.60*open+0.30*_strike(t,0.34,0.29,0.128)
			_stamp("Burst",0,at+Vector2(2,4),bloom,-0.28+0.32*swing+0.20*smoothstep(0.40,1.28,t)+0.12*smoothstep(1.30,2.17,t),(0.68+0.28*hit)*open*after)
			var u:=smoothstep(0.30,0.78,t)
			var cut:=_strike(t,0.365,0.415,0.112)
			_paint("Brush",0,at+Vector2(-40+113*u,-23+56*u),Vector2(0.65+0.30*cut,0.95),0.41,cut)
			var star:=_strike(t,0.35,0.31,0.101)
			_stamp("Flare",0,at+Vector2(28,-9),0.15+0.25*star,-0.24+t*0.44,0.95*star)
			for i in 7:
				var phase:=clampf((t-0.34-i*0.032)/(1.83+0.035*i),0.0,1.0)
				var fan:=(float(i)-3.0)/3.0
				var spread:=1.0-pow(1.0-phase,2.65)
				var curl:=sin(TAU*phase+0.52*i)*sin(PI*phase)
				var drift:Vector2=SMITH_PETAL_WIND[i]*spread+Vector2(47*phase*phase+(13+17*fan)*curl,112*phase*phase+21*fan*curl)
				var p:=at+drift
				var tumble:=0.5+0.5*cos(phase*TAU*1.34+i*0.83)
				var turn:=-1.0 if i%2==0 else 1.0
				_paint("Petal",i,p,Vector2(0.34+0.18*tumble,0.40+0.04*(i%4)),turn*(phase*3.8+i*0.68),pow(maxf(0.0,sin(PI*phase)),0.62)*0.98)

		"MEND":
			var grace:=smoothstep(0.30,0.40,t)
			var arrival:=1.0-pow(1.0-clampf(t/0.42,0.0,1.0),3.0)
			var release:=smoothstep(0.72,1.28,t)
			var cutin_pos:=Vector2(-195.0-28.0*(1.0-arrival)-14.0*release,-245.0+8.0*release)
			_stamp("Cutin",0,cutin_pos,lerpf(0.78,0.82,smoothstep(0.0,0.42,t)),0.0,0.86*arrival*(1.0-release))
			if _marks_by_role.has("Cutin"):
				var portrait:Sprite2D=_marks_by_role["Cutin"][0]
				if is_instance_valid(portrait):
					_keep_mend_cutin_inside(portrait)
					cutin_pos=portrait.position
			# Let the violet shadow linger on the left as the holy ring opens
			# on the right. The same halo returns to the palm after the gag.
			var benevolence:=smoothstep(0.62,1.20,t)
			_tint_plate("Aura",0,Color("#8c2eff").lerp(MINT,benevolence))
			_tint_plate("Crest",0,Color("#8c2eff").lerp(HONEY,grace))
			_tint_plate("Mote",5,Color("#8c2eff").lerp(HONEY,grace))
			_paint("Aura",0,cutin_pos.lerp(at,benevolence),Vector2(2.18,2.08).lerp(Vector2(1.38,1.08),benevolence),-0.2,lerpf(0.77,0.54,benevolence)+0.18*throb)
			_stamp("Crest",0,at,0.53,-t*0.34,0.51+0.19*throb)
			for i in 5:
				var u:=fposmod(0.66*t+i/5.0,1.0)
				var p:=at+Vector2(12+u*(141+14*i),-sin(PI*u)*(42+8*i)-u*14+8*sin(u*TAU+i))
				_paint("Petal",i,p,1.45*Vector2(0.13+0.065*cos(u*TAU+i),0.21+0.02*(i%3)),u*2.5+i*0.7,grace*0.95*pow(sin(PI*u),0.62))
			for i in 6:
				var v:=fposmod(0.56*maxf(0.0,t-0.38),1.0) if i==5 else fposmod(0.56*t+i/6.0+0.13,1.0)
				var glint:=at+Vector2(8+(143+i*9)*v,-(41+6*i)*sin(PI*v)+14*cos(i+v*5))
				if i==5: glint=at+Vector2(188*v,-71*sin(PI*v)+14*sin(v*TAU))
				_stamp("Mote",i,glint,0.095+0.113*sin(PI*v),0,grace*0.98*sin(PI*v))
			# The sixth lamp is the palm flash first, then joins the falling lights.
			# This time-share preserves the two painted cues under the 16-sprite cap.
			if _marks_by_role.has("Mote"):
				var lamp:Sprite2D=_marks_by_role["Mote"][5]
				if is_instance_valid(lamp):
					var tex:=_plate_textures.get("starburst" if t<0.38 else "heal_orb") as Texture2D
					if tex: lamp.texture=tex
					if t<0.38: _stamp("Mote",5,at,0.17+0.19*_event(t,0,0.38),0.2,0.85*_event(t,0,0.38))
		"DIG":
			if not is_instance_valid(_bubble): _sync_dig_face_guard()
			_paint("Shaft",0,at+Vector2(0,154),Vector2(1.57,0.91+0.06*throb),0,0.34+0.16*throb+0.44*_strike(t,0.58,0.38,0.065))
			_paint("Aura",0,at+Vector2(0,35),Vector2(1.06,0.87),0,0.54)
			_stamp("Crest",0,at,0.40+0.22*smoothstep(0.40,0.58,t),0.36*t,0.48+0.49*_strike(t,0.58,0.35))
			var beat:=_strike(t,0.58,0.29,0.063)
			_stamp("Flare",0,at+Vector2(81,-10),0.14+0.21*beat,0.18,0.79*beat)
			for i in 6:
				var u:=clampf((t-0.58-i*0.025)/1.12,0.0,1.0)
				var side:=1 if i%2==0 else -1
				var p:=at+Vector2(side*(33+i*19)*u,-(65+i*11)*sin(PI*u)+(80+i*18)*u)
				_stamp("Shard",i,p,0.18+0.095*sin(PI*u),side*(0.3+u*2.4),pow(sin(PI*u),0.7))
			for i in 4:
				var u:=clampf((t-0.58-i*0.05)/1.18,0.0,1.0)
				_stamp("Mote",i,at+Vector2((i-1.5)*58*u,-74*sin(PI*u)+86*u),0.07+0.09*sin(PI*u),0,sin(PI*u))
		"HEAL":
			# Sleep pose one faces right and pose two faces left. Give the face space.
			var side:=1 if _pose_idx==0 else -1
			var focus:=Vector2(-47,12)
			var glade:=focus+Vector2(-194*side,-184)
			_paint("Aura",0,glade,Vector2(2.15,1.55),0,0.44+0.15*throb)
			_stamp("Crest",0,glade+Vector2(-21*side,24),0.65,-0.18*t,0.24)
			for i in 3:
				var phase:=t*(1.7+0.13*i)+i*2.02
				var p:=glade+Vector2(side*(-64+55*i+24*sin(phase)),-22-23*i+19*sin(phase*2.0+0.19*i))
				var wing:=0.36+0.64*absf(sin(t*(7.6+i)+i+0.22*sin(phase)))
				_paint("Wing",i,p,1.22*Vector2((0.33+0.042*i)*wing,0.33+0.042*i),0.16*sin(phase),0.93+0.07*cos(phase))
			for i in 6:
				var u:=fposmod(t*0.37+i/6.0,1.0)
				_stamp("Mote",i,glade+Vector2((i-2.5)*42+15*sin(TAU*u+i),84-116*u),0.10+0.14*sin(PI*u),0,0.87*sin(PI*u))
			for i in 2:
				var u:=fposmod(t*0.55+i*0.49,1.0)
				_stamp("Shard",i,glade+Vector2((-82+155*i)*side,42-78*u),0.177+0.023*cos(t*3.9+i),0.4+u,0.92*sin(PI*u))
		"COOK":
			var simmer:=0.5+0.5*sin(t*8.2+0.45*sin(t*12.9))
			_paint("Coals",0,at+Vector2(0,49),Vector2(1.27,0.48)*(0.94+0.12*simmer),0,0.68+0.22*simmer)
			_paint("Aura",0,at+Vector2(0,6),Vector2(1.35,0.78),0,0.46+0.11*throb)
			for i in 3:
				var u:=fposmod(t*0.56+i/3.0,1.0)
				var plume:=_strike(t,0.88+i*0.042,0.53,0.055)
				var rise:=smoothstep(0.84,1.31,t)*plume
				_paint("Vapor",i,at+Vector2(4+u*23+16*sin(TAU*u+i),-36-99*u-29*rise),Vector2(0.16+u*0.29,0.19+u*0.29)*(1.08+0.55*plume),-0.13+0.24*sin(PI*u+i),minf(1.0,0.72*sin(PI*u)+0.34*plume))
			for i in 5:
				var u:=fposmod(t*0.75+i/5.0,1.0)
				_stamp("Mote",i,at+Vector2((i-2)*11+19*sin(i+TAU*u),-17-85*u),0.06+0.065*sin(PI*u),0,0.95*sin(PI*u))
			for i in 2:
				var u:=fposmod(t*0.71+i*0.5,1.0)
				_stamp("Flare",i,at+Vector2(-23+50*i,-39-59*u),0.11+0.055*sin(PI*u)+0.236*_strike(t,0.88,0.26),u*0.5,maxf(sin(PI*u)*0.66,_strike(t,0.88,0.26)))
		"CLONE":
			var base:=_rig.transform*(ATTACH["CLONE"]-FOOT)
			var haze:=smoothstep(0.30,0.72,t)*(1.0-smoothstep(1.91,2.23,t))
			var puff:=_strike(t,0.19,0.80,0.06)
			var echo:=base+Vector2(-115*smoothstep(0.13,0.40,t),-66)
			_paint("EchoLight",0,echo,Vector2(1.47,1.95),0.21,0.65*puff+0.31*haze)
			_paint("Aura",0,base,Vector2(1.62,1.32),0,0.21+0.55*puff)
			for i in 4:
				var u:=smoothstep(0.13,0.51,t)+0.08*_strike(t,0.51,0.27)
				var dir:=Vector2.from_angle(-2.85+i*0.84)
				_paint("Vapor",i,base+dir*(24+108*u)+Vector2(-48*u,-17*u+(64.0 if i==0 or i==2 else 0.0)*smoothstep(0.13,0.51,t))+haze*Vector2(12*sin(t*3.6+i),-29*(t-0.40)+9*cos(t*4.7+i)),1.30*Vector2(0.20+0.29*u,0.22+0.34*u),-0.28+i*0.10+0.27*sin(PI*u+i)+0.17*haze*t,0.88*puff+0.36*haze*(0.77+0.23*sin(t*4+i)))
			_stamp("Flare",0,base+Vector2(-23,9),0.13+0.20*puff,-t*0.43,0.77*_strike(t,0.15,0.48,0.02))
			for i in 4:
				var u:=clampf((t-0.16-i*0.025)/0.97,0.0,1.0)
				_stamp("Shard",i,base+Vector2.from_angle(i*1.57-1.12)*(24+104*u),0.09+0.10*sin(PI*u),2.1*u+i,sin(PI*u))
		"RESTORE":
			at=_rig.transform*(ATTACH["RESTORE"]-FOOT)
			var bell:=_strike(t,1.52,0.58,0.13)
			var ticks:=clampf((t-0.145)/0.19,0.0,8.0)
			var fraction:=fposmod(ticks,1.0)
			var u:=(floorf(ticks)+0.40*fraction+0.60*smoothstep(0.0,0.21,fraction))/8.0
			var open:=smoothstep(0.0,0.27,t)+0.13*_strike(t,0.27,0.17,0.08)
			_paint("Aura",0,at,Vector2(1.23,1.14),0,0.41+0.1*throb)
			_paint("Silk",0,at+Vector2(15,18+7*sin(3*t)),Vector2(0.50,0.45),-0.43+0.17*cos(t*2),0.74+0.10*throb+0.16*bell)
			_stamp("Crest",0,at,0.44+0.035*throb,-t*0.30,(0.48+0.28*bell)*open)
			_stamp("Dial",0,at,1.20*(0.25+0.13*open)*(0.98+0.022*throb),-TAU*u,open)
			for i in 6:
				var angle:=TAU*(i/6.0-u)
				_stamp("Mote",i,at+Vector2(cos(angle)*77,sin(angle)*62),0.093+0.077*(0.5+0.5*cos(angle)),0,(0.78+0.20*bell)*open)
		"HATCH":
			_paint("Aura",0,at+Vector2(0,37),Vector2(0.99,1.02),0,0.37+0.16*throb)
			_paint("Shaft",0,at+Vector2(0,105),Vector2(1.01,0.65),-0.07,0.66+0.12*throb)
			if not is_instance_valid(_bubble): _sync_dig_face_guard()
			var u:=clampf((t-0.92)/1.19,0.0,1.0)
			var newborn:=smoothstep(0.96,1.3,t)*(1.0-smoothstep(2.08,2.27,t))
			var pop:=_strike(t,0.92,0.59,0.07)+0.32*newborn*(0.8+0.2*sin(t*6.9))
			_stamp("Crest",0,at+Vector2(0,28),0.17+0.38*pop,t*0.75,0.95*pop)
			_stamp("Flare",0,at+Vector2(92,-7),0.106+0.22*pop,-u*0.38,0.98*pop)
			for i in 6:
				var ang:=i/6.0*TAU-0.45
				var q:=at+Vector2.from_angle(ang)*(24+93*u)+Vector2(10*newborn*sin(t*4+i),92*u*u+6*newborn*cos(t*5+i))
				_stamp("Shard",i,q,0.13+0.127*pop,ang+u*2+0.24*newborn*t,pop)
		"EVOLVE":
			var focus:=_rig.transform*(ATTACH["EVOLVE"]-FOOT)
			var hit:=_evolution(t)
			var winding:=0.37*t+0.34*t*t
			var floor_at:=_rig.position+Vector2(0,-14)
			var circle_open:=smoothstep(0.0,0.28,t)
			_paint("Circle",0,floor_at,Vector2(1.42,0.40)*(0.73+0.27*circle_open),0,circle_open*(0.79+0.12*hit))
			var circles:Array=_marks_by_role.get("Circle",[])
			if not circles.is_empty() and is_instance_valid(circles[0]) and circles[0].material is ShaderMaterial:
				circles[0].material.set_shader_parameter("plane_spin",0.25*t+0.83*t*t)
			var first:=smoothstep(0.25,0.38,t)
			var second:=smoothstep(0.56,0.69,t)
			var third:=smoothstep(0.82,0.96,t)
			var lift:=0.12+0.36*first+0.27*second+0.29*third+0.12*hit
			var wide:=0.47+0.23*first+0.14*second+0.23*third+0.14*hit
			# Pin the last painted row (y=498 in the 512px pillar) to the seal.
			_paint("Pillar",0,floor_at-Vector2(0,242*lift),Vector2(wide,lift),0,first*(0.78+0.17*hit))
			var age:=clampf((t-1.18)/0.16,0.0,1.0)
			var bloom:=1.0+2.1*pow(age-1.0,3.0)+1.1*pow(age-1.0,2.0)
			var nova_alpha:=smoothstep(1.18,1.225,t)*(0.95-0.24*smoothstep(1.30,1.85,t))*(1.0-smoothstep(2.03,2.26,t))
			_stamp("Nova",0,focus+Vector2(0,-1),lerpf(0.22,1.44,bloom),-0.12+0.20*bloom+0.09*maxf(t-1.18,0.0),nova_alpha)
			_paint("Aura",0,focus,Vector2(1.60,1.32),0,0.28+0.18*hit)
			for i in 2:
				var u:=fposmod(winding+i*0.5,1.0)
				_paint("Silk",i,focus+Vector2(61*sin(u*TAU),155-295*u),Vector2(0.85,0.57),(-0.77 if i==0 else 0.77)+0.17*sin(TAU*u),(0.34+0.51*first)*pow(sin(PI*u),0.62))
			_stamp("Flare",0,focus+Vector2(108,-42),0.16+0.39*hit,-t*0.34,hit*(0.48+0.33*third))
			for i in 4:
				for j in 2:
					var idx:=i*2+j
					var u:=fposmod(winding+idx/8.0,1.0)
					var ang:=TAU*(u+idx/8.0)
					var p:=focus+Vector2(cos(ang)*(77+25*sin(PI*u)),125-254*u)
					_stamp("Shard" if j==0 else "Mote",i,p,0.095+0.105*sin(PI*u),ang*0.48,sin(PI*u)*(0.18+0.82*first))

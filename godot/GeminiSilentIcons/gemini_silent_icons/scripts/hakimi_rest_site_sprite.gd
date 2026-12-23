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
		"愿太阳常伴！Long may the sun shine!",
		"Long may the sun shine!"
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
		"Heal! 治愈术～（放心，这次绝对是正经回血！）",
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
		"res://gemini_silent_icons/scenes/b06_camp_kindle_body.png",
		"res://gemini_silent_icons/scenes/b06_camp_cook_pot.png",
		"",
		"res://gemini_silent_icons/sfx/b06_sfx_camp_cook.wav",
		"烤得刚刚好！猫猫特制星辉大餐～",
		"So tasty! Chef Hakimi's special~"
	],
	"HATCH": [
		"res://gemini_silent_icons/scenes/b06_camp_dig_body.png",
		"res://gemini_silent_icons/scenes/b06_camp_hatch_egg.png",
		"",
		"res://gemini_silent_icons/sfx/b06_sfx_camp_hatch.wav",
		"咦？蛋的样子好像……！",
		"Oh? The egg is hatching!"
	],
	"CLONE": [
		"res://gemini_silent_icons/scenes/b06_camp_lift_body.png",
		"",
		"",
		"res://gemini_silent_icons/sfx/b06_sfx_camp_clone.wav",
		"影分身之术！一张变两张～",
		"Shadow Clone! Now there's two of us~"
	],
	"EVOLVE": [
		"res://gemini_silent_icons/scenes/b06_camp_smith_body.png",
		"",
		"",
		"res://gemini_silent_icons/sfx/b06_sfx_camp_evolve.wav",
		"进化之光！快看它在发光～",
		"Evolution light! Something's changing~"
	],
	"RESTORE": [
		"res://gemini_silent_icons/scenes/b06_camp_mend_body.png",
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
const INK_SCALE := 1.42
const BODY_END := 2.32
const POP := 0.18
const HOLD := 1.90
const FADE := 0.28
const GOLD := Color("#ffdc86")
const AQUA := Color("#aaf8ff")
const ORCHID := Color("#cba2ff")
const ATTACH := {
	"KINDLE": Vector2(512,-16), "LIFT": Vector2(762,86), "SMITH": Vector2(825,160),
	"MEND": Vector2(941,252), "DIG": Vector2(512,-28), "COOK": Vector2(805,815), "HATCH": Vector2(512,-16)
}
var _opt := ""
var _rt := 0.0
var _manual := false
var _reaction: Node2D
var _rig: Node2D
var _actor: Sprite2D
var _prop: Sprite2D
var _accent: Sprite2D
var _ghost: Sprite2D
var _ink: Node2D
var _bubble: Node2D
var _speech: Node2D
var _audio: AudioStreamPlayer
var _flash: ShaderMaterial
var _idle_alphas: Array[float] = []

class ReactionInk extends Node2D:
	var artist: Node2D
	func _draw() -> void:
		if is_instance_valid(artist):
			artist.call("_draw_reaction", self)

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
	_rig = Node2D.new()
	_rig.name = "ContactRig"
	_reaction.add_child(_rig)
	if body:
		if id == "CLONE":
			_ghost = _new_sprite(_rig, body, "Echo")
		_actor = _new_sprite(_rig, body, "Body")
		_actor.centered = false
		_actor.position = -FOOT
	if prop:
		_prop = _new_sprite(_rig, prop, "Prop")
	if id == "EVOLVE" and is_instance_valid(_actor):
		_flash = _flash_material(_actor)
	elif id == "SMITH" and is_instance_valid(_prop):
		_flash = _flash_material(_prop)
	if accent:
		_accent = _new_sprite(_rig, accent, "Accent")
	_ink = ReactionInk.new()
	_ink.name = "CelestialInk"
	_ink.set("artist", self)
	_reaction.add_child(_ink)
	if allow_bubble:
		var lang := locale.to_lower().replace("_", "-")
		_build_bubble(row[4] if lang == "zhs" or lang == "zh" or lang.begins_with("zh-") else row[5])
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

func _build_bubble(line: String) -> void:
	_bubble = Node2D.new()
	_bubble.name = "ReactionBubble"
	_reaction.add_child(_bubble)
	# Child handles the spring independently of counter-reflection on its parent.
	_speech = Node2D.new()
	_speech.name = "Speech"
	_bubble.add_child(_speech)
	var tail := Polygon2D.new()
	tail.color = Color("#f6e2b3")
	tail.polygon = PackedVector2Array([Vector2(-10,-5),Vector2(5,11),Vector2(11,-5)])
	_speech.add_child(tail)
	var box := PanelContainer.new()
	box.name = "Panel"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#18132be6")
	style.border_color = Color("#f6e2b3")
	style.set_border_width_all(2)
	style.set_corner_radius_all(11)
	style.shadow_color = Color("#0b071cca")
	style.shadow_size = 3
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	box.add_theme_stylebox_override("panel", style)
	_speech.add_child(box)
	var caption := Label.new()
	caption.name = "Caption"
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "WenQuanYi Zen Hei", "Arial", "sans-serif"])
	font.allow_system_fallback = true
	caption.add_theme_font_override("font", font)
	caption.add_theme_font_size_override("font_size", 19)
	caption.add_theme_color_override("font_color", Color("#fff7e6"))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.custom_minimum_size.x = clampf(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x + 2.0, 115.0, 264.0)
	caption.text = line
	box.add_child(caption)
	box.reset_size()
	# Container layout can wrap CJK after this frame: keep the tail below the panel.
	box.resized.connect(func() -> void:
		if is_instance_valid(box):
			box.position = Vector2(-box.size.x * 0.5, -box.size.y - 3.0))
	box.position = Vector2(-box.size.x * 0.5, -box.size.y - 3.0)
	sync_mirror_state()

func hide_reaction_bubble() -> void:
	# Text-only hot toggle. Leave the visual, active sound and player state alone.
	if is_instance_valid(_bubble):
		if _bubble.get_parent() == _reaction and is_instance_valid(_reaction):
			_reaction.remove_child(_bubble)
		_bubble.queue_free()
	_bubble = null
	_speech = null

func sync_mirror_state() -> void:
	if is_instance_valid(_bubble):
		# Basis test also works when Godot decomposes a negative X into rotation PI and negative Y.
		var sign_x := -1.0 if global_transform.x.x < 0.0 else 1.0
		_bubble.transform = Transform2D(Vector2(sign_x,0), Vector2.DOWN, _bubble.position)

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
	_rig = null
	_actor = null
	_prop = null
	_accent = null
	_ghost = null
	_ink = null
	_bubble = null
	_speech = null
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
	var a := smoothstep(0.0,0.13,t) * (1.0-smoothstep(2.04,BODY_END,t))
	var bounce := sin(PI*clampf(t/0.52,0.0,1.0))
	var contact_y := 267.0 if _pose_idx == 0 else 284.0
	# Scale and lean around the authored foot; the ground contact never slides during the bounce.
	_rig.position = Vector2(CONTACT.x, contact_y)
	_rig.scale = ACTOR_SCALE * Vector2(1.0-0.025*bounce,1.0+0.035*bounce)
	_rig.rotation = (sin(minf(t,0.6)/0.6*PI)*0.065) if _opt == "MEND" else 0.0
	_rig.modulate.a = a
	var parts := _idle_parts()
	for i in _idle_alphas.size():
		var part: CanvasItem = parts[i]
		if is_instance_valid(part):
			var keep := 1.0 if _opt == "HEAL" else 1.0-a
			part.modulate.a = _idle_alphas[i] * keep
	if is_instance_valid(_prop):
		var anchor: Vector2 = ATTACH[_opt]
		_prop.position = anchor-FOOT
		match _opt:
			"KINDLE":
				_prop.scale = Vector2.ONE*(0.54+0.035*sin(t*8.0))
				_prop.position.y -= 20.0*sin(minf(t,1.0)*PI/2.0)
			"LIFT":
				_prop.scale = Vector2.ONE*0.48
				_prop.position.y -= 64.0+8.0*absf(sin(t*5.0))
				_prop.rotation = 2.0*t
			"SMITH":
				_prop.scale = Vector2.ONE*0.50
				_prop.position.y -= sin(t*3.0)*13.0
				_prop.rotation = -0.14+sin(t*3.3)*0.12
				var gleam := exp(-pow((t-0.38)/0.08,2))
				if is_instance_valid(_flash):
					_flash.set_shader_parameter("flash", 0.72*gleam)
			"MEND":
				var pop := 0.32+0.34*smoothstep(0.05,0.30,t)+0.04*sin(t*8.0)
				_prop.scale = Vector2.ONE*pop
				_prop.rotation = t*1.8
			"DIG":
				_prop.scale = Vector2.ONE*0.56
				_prop.rotation = 0.045*sin(t*25.0)*exp(-1.5*t)
			"COOK":
				_prop.scale = Vector2(0.78+0.05*cos(t*12.0),0.78-0.05*cos(t*12.0))
				_prop.position.y -= 7.0*absf(sin(t*6.0))
			"HATCH":
				_prop.scale = Vector2.ONE*0.72
				_prop.rotation = 0.20*sin(TAU*2.0*clampf(t/1.1,0.0,1.0))
	if is_instance_valid(_accent):
		_accent.position = Vector2(512,10)-FOOT+Vector2(0,-92.0*fmod(t,1.0))
		_accent.scale = Vector2.ONE*0.85
		_accent.modulate.a = sin(PI*fmod(t,1.0))
	if is_instance_valid(_ghost):
		_ghost.centered = false
		_ghost.position = -FOOT+Vector2(-210.0*smoothstep(0.22,0.65,t),0)
		_ghost.modulate = Color(0.62,0.59,1,0.52*smoothstep(0.18,0.50,t)*(1.0-smoothstep(1.25,1.75,t)))
	if _opt == "EVOLVE" and is_instance_valid(_actor):
		var pulse := exp(-pow((t-0.53)/0.13,2)) + exp(-pow((t-1.17)/0.16,2))
		if is_instance_valid(_flash):
			_flash.set_shader_parameter("flash", minf(0.90, pulse))
	if is_instance_valid(_ink):
		_ink.modulate.a = a
		_ink.queue_redraw()
	if is_instance_valid(_bubble) and is_instance_valid(_speech):
		sync_mirror_state()
		if _opt == "HEAL":
			# The two sleeping poses face opposite ways. Aim the tail above each ear tip (637,53) / (253,188) in the source art.
			_bubble.position = Vector2(25,-328) if _pose_idx == 0 else Vector2(-214,-238)
		else:
			_bubble.position = Vector2(-46.0,-372.0) if _opt in ["KINDLE","LIFT","DIG","HATCH"] else Vector2(-46.0,-310.0)
		var progress := clampf(t/POP,0.0,1.0)
		_speech.scale = Vector2.ONE*(0.78+0.22*progress+0.09*sin(PI*progress))
		_speech.modulate.a = progress*(1.0-smoothstep(POP+HOLD,end,t))

func _draw_reaction(c: Node2D) -> void:
	if not is_reaction_active() or not is_instance_valid(_rig):
		return
	var t := _rt
	var at := _rig.transform*(Vector2(527,375)-FOOT) # torso origin for CLONE/EVOLVE
	if ATTACH.has(_opt):
		var authored: Vector2 = ATTACH[_opt]
		at = _rig.transform*(authored-FOOT)
	# Scale offsets, line widths, particles and radii together, without moving the attachment.
	# The unchanged sleep art and the explicitly sized pocket watch use their own coordinates.
	if _opt != "HEAL" and _opt != "RESTORE":
		c.draw_set_transform(at,0.0,Vector2.ONE*INK_SCALE)
		at = Vector2.ZERO
	match _opt:
		"KINDLE":
			for i in 2:
				var u := fmod(0.82*t+i*0.5,1.0)
				c.draw_arc(at,25+46*u,0,TAU,48,Color(GOLD,0.62*(1-u)),2.0,true)
		"LIFT":
			for i in 3:
				var u := fmod(t*0.86+float(i)/3.0,1.0)
				c.draw_arc(at+Vector2(-35+34*i,115-98*u),24+20*u,PI*1.05,PI*1.83,18,Color(GOLD,sin(PI*u)),2.7,true)
		"SMITH":
			var u := clampf((t-0.35)/0.30,0,1)
			if u>0.0 and u<1.0:
				var end := at+Vector2(75,-49)*u
				var pts := PackedVector2Array([at+Vector2(-62,49),end+Vector2(-2,-6),end+Vector2(7,-8),at+Vector2(-42,43)])
				c.draw_colored_polygon(pts,Color(Color("#87415f"),sin(PI*u)))
				c.draw_line(pts[0],pts[2],Color(ORCHID,sin(PI*u)),2.0,true)
			_burst(c,at,t-0.35,12,ORCHID)
		"MEND":
			for i in 6:
				var u := fmod(t*0.69+i/6.0,1.0)
				var p := at+Vector2(105*u,-56*sin(PI*u)-23*u+6*sin(i*5.0))
				c.draw_arc(p,3+6*u,0,TAU,16,Color(AQUA,sin(PI*u)),1.5,true)
				_draw_star4(c,p,3.0,Color(GOLD,sin(PI*u)))
		"DIG":
			c.draw_colored_polygon(PackedVector2Array([at+Vector2(0,-52),at+Vector2(-88,108),at+Vector2(88,108)]),Color(GOLD,0.13*smoothstep(0,0.33,t)))
			_burst(c,at,t-0.24,14,GOLD)
		"HEAL":
			var center := Vector2(-45,95)
			for i in 2:
				var u := fmod(t*0.5+i*0.5,1.0)
				c.draw_arc(center,80+75*u,PI*0.91,TAU*1.04,46,Color(AQUA,0.58*sin(PI*u)),3,true)
			for i in 3:
				var u := fmod(t*0.57+i/3.0,1.0)
				_draw_z_rune(c,center+Vector2(40+28*u,-58-63*u),12+12*u,Color(GOLD,sin(PI*u)),2.6)
		"COOK":
			for i in 6:
				var u := fmod(t*0.64+i/6.0,1.0)
				var p := at+Vector2(-28+i*12+8*sin(4*u),-25-56*u)
				var col := Color(GOLD,sin(PI*u)*0.88)
				c.draw_circle(p,3.5,col)
				c.draw_polyline(PackedVector2Array([p+Vector2(3,0),p+Vector2(3,-10),p+Vector2(8,-8)]),col,1.8,true)
		"HATCH":
			var u := clampf((t-1.0)/0.52,0,1)
			_draw_star4(c,at+Vector2(0,-26),32*sin(PI*u)+0.02,Color(1,1,1,sin(PI*u)))
		"CLONE":
			var u := clampf((t-0.18)/0.70,0,1)
			for i in 9:
				var p := at+Vector2.from_angle(TAU*i/9.0)*(12+54*u)+Vector2(0,-19*u)
				c.draw_circle(p,9+6*u,Color(0.88,0.86,1.0,0.56*sin(PI*u)))
		"EVOLVE":
			for i in 14:
				var u := fmod(t*0.7+i/14.0,1)
				var p := at+Vector2(cos(TAU*u+i*2.3)*64,-105*u)
				_draw_star4(c,p,2+5*sin(PI*u),Color(AQUA if i%2==0 else GOLD,sin(PI*u)))
		"RESTORE":
			var center := _rig.transform*(Vector2(915,256)-FOOT)
			var u := clampf(t/1.8,0,1)
			c.draw_arc(center,56,0,TAU,48,GOLD,4.0,true)
			c.draw_arc(center,45,0,TAU,48,Color(GOLD,0.65),2.0,true)
			for i in 12:
				var v := Vector2.from_angle(TAU*(i/12.0-u))
				c.draw_line(center+v*51,center+v*(65 if i%3==0 else 60),GOLD,3.4,true)
			var hand := Vector2.from_angle(-PI/2-TAU*u)
			c.draw_line(center,center+hand*38,GOLD,3.5,true)
			c.draw_line(center,center+hand.rotated(PI/2)*21,ORCHID,2.8,true)
			c.draw_arc(center,62+34*fmod(t,1.0),0,TAU,50,Color(GOLD,0.38*(1-fmod(t,1.0))),2.4,true)

func _burst(c: Node2D, center: Vector2, age: float, count: int, tint: Color) -> void:
	if age <= 0.0 or age >= 1.0:
		return
	for i in count:
		var angle := TAU*float(i)/float(count)+0.31
		var p := center+Vector2.from_angle(angle)*(18+age*(43+i%4*9))+Vector2(0,24*age*age)
		_draw_star4(c,p,2.0+4.0*sin(PI*age),Color(tint,sin(PI*age)),angle)

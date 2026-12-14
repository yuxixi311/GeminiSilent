extends Node
## HakimiCinemaFullscreenUlt (Module B-3 Hakimi Cinema Pilot v2.1 · D-021 — Space 3 CanvasLayer 60)
## 「月下星幕·极光谢幕终章」 v2.1 — 100% HAND/ARM-DRIVEN ANIME FINISHER ATTACK (ZERO TORSO-ATTACHED RIBBONS!)
##   - Act 1  (0.00-0.52s): Deep-space aurora cosmos + zenith Silver-Violet Moonlight Beam + rotating zenith `vfx_hd_06`
##       astrolabe + bright cyan-gold blade-tip charge glints tracked live onto Hakimi's raised hands/daggers!
##   - Act 2A (0.52-0.98s):
##       * Strike 1 (0.54s): Crisp short local right-hand blade-smear (<=110px) -> 2 detached enemy-zone Judgment-Cut rifts (`↘`)!
##       * Strike 2 (0.72s): Crisp short local left-hand cross-slash flash (<=110px) -> 2 opposite Judgment-Cut rifts (`↗`) forming X-lattice!
##       * Strike 3 (0.84s): Both arms sweep wide commanding zenith sky -> 12 sleek motion-stretched `vfx_hd_12` Star-Crystal Shivs
##                           streak diagonally down-right (~52 deg) with crisp thin meteor streaks directly into ALL 3 enemies!
##   - Act 2B (0.98-1.14s): 0.16s Dramatic High-Contrast Anime Impact Frame + blazing 4-point fingertip "Snap!" star glint
##       right off Hakimi's raised LEFT hand while all 4 Judgment-Cut rifts & 12 daggers burn incandescent white-gold!
##   - Act 2C (1.14-1.72s): Full-Screen Prismatic 4-Point Star Supernova (`✦`) + Dual Rainbow-Aurora Shockwave Rings
##       + 6 blazing `vfx_hd_08a` enemy cross-slashes + 70 bursting `vfx_hd_08c` prism shards & `vfx_hd_08b` rose petals
##       + reversible damped micro-shake (0 Viewport.canvas_transform writes)!
##   - Act 3  (1.62-2.35s): Falling starlight snow dissolve around Hakimi's graceful Curtain Call curtsy & dagger flourish!
##   - cancel_immediate(): Single-frame instant reset on `hurt` / `die` / `_exit_tree`!

class UltAddCanvas extends Node2D:
	var owner_ult: Node = null

	func _draw() -> void:
		if owner_ult != null and is_instance_valid(owner_ult):
			owner_ult.call("_draw_ult_overlay", self)


const TEX_CIRCLE    := "res://gemini_silent/vfx_hd/vfx_hd_06_starlight_magic_circle.png"
const TEX_STARBURST := "res://gemini_silent/vfx_hd/vfx_hd_08a_starburst_impact.png"
const TEX_PETAL     := "res://gemini_silent/vfx_hd/vfx_hd_08b_rose_petal.png"
const TEX_SHARD     := "res://gemini_silent/vfx_hd/vfx_hd_08c_crystal_shard.png"
const TEX_SHIV      := "res://gemini_silent/vfx_hd/vfx_hd_12_star_crystal_shiv.png"

const SHD_AURORA    := "res://gemini_silent/shaders/vfx_grand_finale_moonlight_aurora.gdshader"
const SHD_RIFTS     := "res://gemini_silent/shaders/vfx_grand_finale_judgment_rifts.gdshader"
const SHD_SUPERNOVA := "res://gemini_silent/shaders/vfx_grand_finale_supernova.gdshader"
const SHD_PRISM     := "res://gemini_silent/shaders/vfx_prism_shine.gdshader"

const TOTAL_DUR := 2.35
const VOLLEY_SHIV_COUNT := 12
const JUDGMENT_RIFT_COUNT := 4
const PETAL_COUNT := 36
const SHARD_COUNT := 34

var _layer: CanvasLayer = null
var _spine_sprite: Node = null
var _quality_tier: int = 2
var _enemy_hit_cb: Callable = Callable()

var _active: bool = false
var _t: float = 0.0
var _immersion: float = 0.0
var _beam_alpha: float = 0.0
var _impact_contrast: float = 0.0
var _rifts_alpha: float = 0.0
var _supernova_alpha: float = 0.0
var _targets_world: Array = []
var _targets_screen: Array[Vector2] = []
var _hakimi_screen: Vector2 = Vector2(265.0, 420.0)
var _hand_r_screen: Vector2 = Vector2(305.0, 385.0)
var _hand_l_screen: Vector2 = Vector2(335.0, 345.0)
var _hit_fired: Dictionary = {}
var _ult_enemy_hit_count: int = 0
var _peak_volley_visible: int = 0

var _root: Node2D = null
var _aurora_rect: ColorRect = null
var _aurora_mat: ShaderMaterial = null
var _sky_dome: Sprite2D = null
var _sky_dome_mat: ShaderMaterial = null
var _overlay_canvas: UltAddCanvas = null
var _rifts_rect: ColorRect = null
var _rifts_mat: ShaderMaterial = null
var _volley_shivs: Array[Sprite2D] = []
var _supernova_rect: ColorRect = null
var _supernova_mat: ShaderMaterial = null
var _enemy_bursts: Array[Sprite2D] = []
var _petals: Array[Sprite2D] = []
var _shards: Array[Sprite2D] = []


func setup_ultimate(ult_layer: CanvasLayer, spine_sprite: Node, quality_tier: int = 2) -> void:
	_layer = ult_layer
	_spine_sprite = spine_sprite
	_quality_tier = clampi(quality_tier, 0, 2)
	if not is_instance_valid(_layer):
		return

	var tex_circle := ResourceLoader.load(TEX_CIRCLE) as Texture2D
	var tex_burst  := ResourceLoader.load(TEX_STARBURST) as Texture2D
	var tex_petal  := ResourceLoader.load(TEX_PETAL) as Texture2D
	var tex_shard  := ResourceLoader.load(TEX_SHARD) as Texture2D
	var tex_shiv   := ResourceLoader.load(TEX_SHIV) as Texture2D

	var shd_aurora := ResourceLoader.load(SHD_AURORA) as Shader
	var shd_rifts  := ResourceLoader.load(SHD_RIFTS) as Shader
	var shd_super  := ResourceLoader.load(SHD_SUPERNOVA) as Shader
	var shd_prism  := ResourceLoader.load(SHD_PRISM) as Shader

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_root = Node2D.new()
	_root.name = "CinemaGrandFinaleRoot"
	_root.visible = false
	_layer.add_child(_root)

	# 1) Full-Screen Deep Cosmos + Multi-Ribbon Aurora Borealis + Silver-Violet Moonlight Beam
	if shd_aurora != null:
		_aurora_rect = ColorRect.new()
		_aurora_rect.name = "MoonlightAuroraSky"
		_aurora_rect.position = Vector2.ZERO
		_aurora_rect.size = Vector2(1280.0, 720.0)
		_aurora_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_aurora_mat = ShaderMaterial.new()
		_aurora_mat.shader = shd_aurora
		_aurora_mat.set_shader_parameter("u_immersion", 0.0)
		_aurora_mat.set_shader_parameter("u_beam_alpha", 0.0)
		_aurora_mat.set_shader_parameter("u_impact_contrast", 0.0)
		_aurora_mat.set_shader_parameter("u_quality_tier", _quality_tier)
		_aurora_rect.material = _aurora_mat
		_root.add_child(_aurora_rect)

	# 2) Faint Translucent Rotating Zenith Celestial Astrolabe Dome (`vfx_hd_06`)
	if tex_circle != null and shd_prism != null:
		_sky_dome = Sprite2D.new()
		_sky_dome.name = "MoonlightZenithDome"
		_sky_dome.texture = tex_circle
		_sky_dome.visible = false
		_sky_dome_mat = ShaderMaterial.new()
		_sky_dome_mat.shader = shd_prism
		_sky_dome_mat.set_shader_parameter("u_shine_speed", 0.62)
		_sky_dome_mat.set_shader_parameter("u_tint_color", Color(0.84, 0.88, 1.0, 0.72))
		_sky_dome_mat.set_shader_parameter("u_alpha_scale", 0.0)
		_sky_dome.material = _sky_dome_mat
		_root.add_child(_sky_dome)

	# 3) Local Hand Charge/Slash Glints (<=110px strictly at hands!) + Shiv Meteor Streaks + Falling Starlight Snow!
	_overlay_canvas = UltAddCanvas.new()
	_overlay_canvas.name = "MoonlightHandAndStreakAdd"
	_overlay_canvas.owner_ult = self
	_overlay_canvas.material = add_mat
	_root.add_child(_overlay_canvas)

	# 4) 4 Detached Enemy-Zone Anime "Judgment Cut" Dimensional Slash-Rifts (`vfx_grand_finale_judgment_rifts.gdshader`, ZERO Torso Ribbons!)
	if shd_rifts != null:
		_rifts_rect = ColorRect.new()
		_rifts_rect.name = "DetachedJudgmentCutRifts"
		_rifts_rect.position = Vector2.ZERO
		_rifts_rect.size = Vector2(1280.0, 720.0)
		_rifts_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rifts_rect.visible = false
		_rifts_mat = ShaderMaterial.new()
		_rifts_mat.shader = shd_rifts
		_rifts_mat.set_shader_parameter("u_alpha_scale", 0.0)
		_rifts_mat.set_shader_parameter("u_impact_freeze", 0.0)
		_rifts_rect.material = _rifts_mat
		_root.add_child(_rifts_rect)

	# 5) 12 Sleek Blazing Diagonal Moonlight `vfx_hd_12` Star-Crystal Shivs plunging from zenith astrolabe into ALL 3 Enemies!
	_volley_shivs.clear()
	if tex_shiv != null:
		var shiv_mat_cyan: ShaderMaterial = null
		var shiv_mat_gold: ShaderMaterial = null
		if shd_prism != null:
			shiv_mat_cyan = ShaderMaterial.new()
			shiv_mat_cyan.shader = shd_prism
			shiv_mat_cyan.set_shader_parameter("u_shine_speed", 1.5)
			shiv_mat_cyan.set_shader_parameter("u_tint_color", Color(0.84, 0.99, 1.0, 1.0))
			shiv_mat_cyan.set_shader_parameter("u_alpha_scale", 1.0)

			shiv_mat_gold = ShaderMaterial.new()
			shiv_mat_gold.shader = shd_prism
			shiv_mat_gold.set_shader_parameter("u_shine_speed", -1.4)
			shiv_mat_gold.set_shader_parameter("u_tint_color", Color(1.0, 0.92, 0.72, 1.0))
			shiv_mat_gold.set_shader_parameter("u_alpha_scale", 1.0)

		for i in range(VOLLEY_SHIV_COUNT):
			var sv := Sprite2D.new()
			sv.name = "MoonlightVolleyShiv_%02d" % (i + 1)
			sv.texture = tex_shiv
			# vfx_hd_12 points STRAIGHT UP (-Y, tip at y=64 of 1024 -> offset_y = +448 puts razor crystal tip directly at local (0,0)!)
			sv.offset = Vector2(0.0, 448.0)
			if i % 2 == 0 and shiv_mat_cyan != null:
				sv.material = shiv_mat_cyan
			elif shiv_mat_gold != null:
				sv.material = shiv_mat_gold
			sv.visible = false
			_root.add_child(sv)
			_volley_shivs.append(sv)

	# 6) Colossal Prismatic 4-Point Star Supernova (`✦`) + Dual Sweeping Rainbow-Aurora Shockwave Rings!
	if shd_super != null:
		_supernova_rect = ColorRect.new()
		_supernova_rect.name = "PrismaticStarSupernova"
		_supernova_rect.position = Vector2.ZERO
		_supernova_rect.size = Vector2(1280.0, 720.0)
		_supernova_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_supernova_rect.visible = false
		_supernova_mat = ShaderMaterial.new()
		_supernova_mat.shader = shd_super
		_supernova_mat.set_shader_parameter("u_burst_u", 0.0)
		_supernova_mat.set_shader_parameter("u_alpha_scale", 0.0)
		_supernova_rect.material = _supernova_mat
		_root.add_child(_supernova_rect)

	# 7) 6 Pooled Blazing Cross-Slash Starbursts (`vfx_hd_08a`) on ALL 3 Enemies!
	_enemy_bursts.clear()
	if tex_burst != null:
		for i in range(6):
			var bs := Sprite2D.new()
			bs.name = "FinaleEnemyStarburst_%d" % (i + 1)
			bs.texture = tex_burst
			bs.material = add_mat
			bs.visible = false
			_root.add_child(bs)
			_enemy_bursts.append(bs)

	# 8) 36 Sweeping Luminous Gold-Rimmed Rose Petals (`vfx_hd_08b`)
	_petals.clear()
	if tex_petal != null:
		for i in range(PETAL_COUNT):
			var pt := Sprite2D.new()
			pt.name = "FinaleRosePetal_%02d" % (i + 1)
			pt.texture = tex_petal
			pt.visible = false
			_root.add_child(pt)
			_petals.append(pt)

	# 9) 34 Bursting Faceted Ice-Crystal Prism Shards (`vfx_hd_08c`)
	_shards.clear()
	if tex_shard != null:
		for i in range(SHARD_COUNT):
			var sh := Sprite2D.new()
			sh.name = "FinalePrismShard_%02d" % (i + 1)
			sh.texture = tex_shard
			sh.visible = false
			_root.add_child(sh)
			_shards.append(sh)


func set_quality_tier(tier: int) -> void:
	_quality_tier = clampi(tier, 0, 2)
	if is_instance_valid(_aurora_mat):
		_aurora_mat.set_shader_parameter("u_quality_tier", _quality_tier)


func set_enemy_hit_callback(cb: Callable) -> void:
	_enemy_hit_cb = cb


func _bone_screen_pos(skel, xform: Transform2D, s2d: Node2D, bone_name: String, fallback_local: Vector2) -> Vector2:
	var loc := fallback_local
	if skel != null and skel.has_method("find_bone"):
		var b = skel.call("find_bone", bone_name)
		if b != null and b.has_method("get_world_x") and b.has_method("get_world_y"):
			var wx := float(b.call("get_world_x"))
			var wy := float(b.call("get_world_y"))
			var gy := wy if wy < 0.0 else -wy
			loc = Vector2(wx, gy)
	return xform * (s2d.global_position + Vector2(loc.x * s2d.global_scale.x, loc.y * s2d.global_scale.y))


func _refresh_screen_coords() -> Vector2:
	var vp := get_viewport()
	var vp_size := Vector2(1280.0, 720.0)
	var xform := Transform2D.IDENTITY
	if is_instance_valid(vp):
		var vr := vp.get_visible_rect()
		if vr.size.x > 64.0 and vr.size.y > 64.0:
			vp_size = vr.size
		xform = vp.get_canvas_transform()

	for r in [_aurora_rect, _rifts_rect, _supernova_rect]:
		if is_instance_valid(r):
			r.size = vp_size

	if is_instance_valid(_spine_sprite) and (_spine_sprite is Node2D):
		var s2d := _spine_sprite as Node2D
		var skel = _spine_sprite.call("get_skeleton") if _spine_sprite.has_method("get_skeleton") else null
		_hakimi_screen = _bone_screen_pos(skel, xform, s2d, "body_root", Vector2(30.0, -420.0)) + Vector2(10.0, -45.0)
		_hand_r_screen = _bone_screen_pos(skel, xform, s2d, "hand_r", Vector2(95.0, -460.0))
		_hand_l_screen = _bone_screen_pos(skel, xform, s2d, "hand_l", Vector2(145.0, -520.0))
	else:
		_hakimi_screen = Vector2(vp_size.x * 0.21, vp_size.y * 0.54)
		_hand_r_screen = _hakimi_screen + Vector2(40.0, -24.0)
		_hand_l_screen = _hakimi_screen + Vector2(68.0, -58.0)

	_targets_screen.clear()
	for wp in _targets_world:
		if wp is Vector2:
			_targets_screen.append(xform * (wp as Vector2))
	if _targets_screen.is_empty():
		_targets_screen = [
			Vector2(vp_size.x * 0.59, vp_size.y * 0.81),
			Vector2(vp_size.x * 0.73, vp_size.y * 0.81),
			Vector2(vp_size.x * 0.85, vp_size.y * 0.81),
		]
	return vp_size


func trigger_grand_finale(target_world_positions: Array = []) -> void:
	_targets_world = target_world_positions.duplicate()
	_active = true
	_t = 0.0
	_immersion = 0.0
	_beam_alpha = 0.0
	_impact_contrast = 0.0
	_rifts_alpha = 0.0
	_supernova_alpha = 0.0
	_hit_fired.clear()
	_ult_enemy_hit_count = 0
	_peak_volley_visible = 0
	var vp_size := _refresh_screen_coords()
	if is_instance_valid(_root):
		_root.visible = true
	_update_visuals(vp_size)


func cancel_immediate() -> void:
	## Single-frame instant cancel on `hurt` / `die` / `_exit_tree`!
	_active = false
	_t = 0.0
	_immersion = 0.0
	_beam_alpha = 0.0
	_impact_contrast = 0.0
	_rifts_alpha = 0.0
	_supernova_alpha = 0.0
	_hit_fired.clear()
	if is_instance_valid(_root):
		_root.visible = false
	if is_instance_valid(_aurora_mat):
		_aurora_mat.set_shader_parameter("u_immersion", 0.0)
		_aurora_mat.set_shader_parameter("u_beam_alpha", 0.0)
		_aurora_mat.set_shader_parameter("u_impact_contrast", 0.0)
	if is_instance_valid(_rifts_rect):
		_rifts_rect.visible = false
	if is_instance_valid(_supernova_rect):
		_supernova_rect.visible = false
	if is_instance_valid(_sky_dome):
		_sky_dome.visible = false
	for arr in [_volley_shivs, _enemy_bursts, _petals, _shards]:
		for sp in arr:
			if is_instance_valid(sp):
				sp.visible = false


func _env_alpha(t: float, t0: float, t_in: float, t_hold_end: float, t1: float) -> float:
	if t <= t0 or t >= t1:
		return 0.0
	if t < t_in:
		var u := (t - t0) / maxf(0.001, t_in - t0)
		return u * u * (3.0 - 2.0 * u)
	if t > t_hold_end:
		var u := (t1 - t) / maxf(0.001, t1 - t_hold_end)
		return u * u * (3.0 - 2.0 * u)
	return 1.0


func _volley_schedule(si: int, vp_size: Vector2) -> Dictionary:
	var vp_sc := clampf(vp_size.x / 1280.0, 0.45, 1.5)
	var n_t := maxi(1, _targets_screen.size())
	var tgt_idx := si % n_t
	var tgt: Vector2 = _targets_screen[tgt_idx]
	# Heroic ~59-deg diagonal meteor blade plunge strictly from the zenith moonlight astrolabe into Enemy #1/#2/#3 (never near Hakimi!)
	var plunge_ang := deg_to_rad(59.0 + float((si % 3) - 1) * 3.5)
	var dir := Vector2(cos(plunge_ang), sin(plunge_ang))
	var spread_x := (sin(float(si) * 2.41) * 58.0) * vp_sc
	var land := Vector2(clampf(tgt.x + spread_x, vp_size.x * 0.54, vp_size.x - 36.0 * vp_sc), tgt.y - (34.0 + float(si % 4) * 36.0) * vp_sc)
	var raw_start := land - dir * (vp_size.y * 0.90)
	var start_p := Vector2(maxf(raw_start.x, vp_size.x * 0.43), minf(raw_start.y, -20.0 * vp_sc))
	var exact_dir := (land - start_p).normalized()
	var exact_ang := exact_dir.angle()
	var t_launch := 0.80 + float((si * 5) % VOLLEY_SHIV_COUNT) * 0.013
	var t_flight := 0.165
	var t_impact := t_launch + t_flight
	var t_end := 1.24  # Converged daggers hold gleaming through 0.16s Snap Impact Frame then detonate into Supernova!
	return {
		"tgt_idx": tgt_idx, "dir": exact_dir, "ang": exact_ang,
		"start": start_p, "land": land,
		"t_launch": t_launch, "t_flight": t_flight, "t_impact": t_impact, "t_end": t_end,
	}


func update_ultimate(dt: float) -> Vector2:
	if not _active:
		return Vector2.ZERO
	_t += dt
	if _t >= TOTAL_DUR:
		cancel_immediate()
		return Vector2.ZERO
	var vp_size := _refresh_screen_coords()
	return _update_visuals(vp_size)


func _update_visuals(vp_size: Vector2) -> Vector2:
	var t := _t
	var vp_sc := clampf(vp_size.x / 1280.0, 0.45, 1.5)

	# --- ACT 1-3: COSMOS IMMERSION + MOONLIGHT BEAM + 0.16s SNAP IMPACT FRAME (0.98-1.14s) ---
	_immersion = _env_alpha(t, 0.00, 0.30, 1.66, 2.28)
	_beam_alpha = _env_alpha(t, 0.06, 0.28, 1.58, 2.18)
	_impact_contrast = _env_alpha(t, 0.97, 1.00, 1.13, 1.18)

	var hak_uv := Vector2(clampf(_hakimi_screen.x / maxf(1.0, vp_size.x), 0.10, 0.45),
	                      clampf(_hakimi_screen.y / maxf(1.0, vp_size.y), 0.28, 0.72))
	if is_instance_valid(_aurora_rect) and is_instance_valid(_aurora_mat):
		_aurora_rect.visible = (_immersion > 0.002 or _beam_alpha > 0.002)
		_aurora_mat.set_shader_parameter("u_time", t)
		_aurora_mat.set_shader_parameter("u_immersion", _immersion)
		_aurora_mat.set_shader_parameter("u_beam_alpha", _beam_alpha)
		_aurora_mat.set_shader_parameter("u_impact_contrast", _impact_contrast)
		_aurora_mat.set_shader_parameter("u_hakimi_uv", hak_uv)

	# Zenith Celestial Astrolabe Dome (`vfx_hd_06`) in moonlight sky!
	var dome_a := _env_alpha(t, 0.14, 0.40, 1.58, 2.12)
	if is_instance_valid(_sky_dome) and is_instance_valid(_sky_dome_mat):
		_sky_dome.visible = (dome_a > 0.004)
		if _sky_dome.visible:
			var dome_x := lerpf(_hakimi_screen.x + 25.0 * vp_sc, vp_size.x * 0.56, smoothstep(0.55, 0.86, t))
			_sky_dome.position = Vector2(dome_x, vp_size.y * 0.14)
			var sc := lerpf(0.28, 0.68, clampf((t - 0.14) / 0.42, 0.0, 1.0)) * vp_sc
			_sky_dome.scale = Vector2(sc, sc * 0.34)
			_sky_dome.rotation = t * 0.42
			_sky_dome_mat.set_shader_parameter("u_time", t)
			_sky_dome_mat.set_shader_parameter("u_alpha_scale", dome_a * 0.68)

	# --- ACT 2A-2B (0.54-1.26s): 4 DETACHED ENEMY-ZONE JUDGMENT-CUT SLASH-RIFTS (ZERO TORSO RIBBONS!) ---
	_rifts_alpha = _env_alpha(t, 0.53, 0.57, 1.15, 1.28)
	if is_instance_valid(_rifts_rect) and is_instance_valid(_rifts_mat):
		_rifts_rect.visible = (_rifts_alpha > 0.003)
		if _rifts_rect.visible:
			_rifts_mat.set_shader_parameter("u_time", t)
			_rifts_mat.set_shader_parameter("u_rift1", 1.0 - pow(1.0 - clampf((t - 0.54) / 0.12, 0.0, 1.0), 2.5))
			_rifts_mat.set_shader_parameter("u_rift2", 1.0 - pow(1.0 - clampf((t - 0.59) / 0.12, 0.0, 1.0), 2.5))
			_rifts_mat.set_shader_parameter("u_rift3", 1.0 - pow(1.0 - clampf((t - 0.72) / 0.12, 0.0, 1.0), 2.5))
			_rifts_mat.set_shader_parameter("u_rift4", 1.0 - pow(1.0 - clampf((t - 0.77) / 0.12, 0.0, 1.0), 2.5))
			_rifts_mat.set_shader_parameter("u_alpha_scale", _rifts_alpha)
			_rifts_mat.set_shader_parameter("u_impact_freeze", _impact_contrast)

	# --- ACT 2A STRIKE 3 (0.83-1.24s): 12 DIAGONAL MOONLIGHT `vfx_hd_12` STAR-CRYSTAL SHIV VOLLEY! ---
	var cur_volley_vis := 0
	for si in range(_volley_shivs.size()):
		var sv := _volley_shivs[si]
		var sch := _volley_schedule(si, vp_size)
		var t0: float = float(sch["t_launch"])
		var tf: float = float(sch["t_flight"])
		var t_imp: float = float(sch["t_impact"])
		var t_end: float = float(sch["t_end"])
		if t < t0 or t > t_end:
			sv.visible = false
			continue
		sv.visible = true
		cur_volley_vis += 1
		var ang: float = float(sch["ang"])
		# vfx_hd_12 points STRAIGHT UP (-PI/2), so adding +PI/2 points tip strictly along plunge_ang (~52 deg down-right)!
		sv.rotation = ang + PI * 0.5
		if t < t_imp:
			var fu := clampf((t - t0) / tf, 0.0, 1.0)
			sv.position = (sch["start"] as Vector2).lerp(sch["land"] as Vector2, fu * fu)
			# Sleek motion-stretched crystal shiv while streaking at high velocity!
			var sc := (0.172 + float(si % 3) * 0.024) * vp_sc
			sv.scale = Vector2(sc * 0.78, sc * 1.56)
			sv.modulate = Color(1.0, 1.0, 1.0, clampf(fu * 4.5, 0.0, 1.0))
		else:
			sv.position = sch["land"] as Vector2
			var fade_u := clampf((t - 1.14) / maxf(0.01, t_end - 1.14), 0.0, 1.0)
			var sc := (0.165 + float(si % 3) * 0.022) * vp_sc
			sv.scale = Vector2(sc, sc * 1.12)
			# Flare white-gold during the 0.16s Snap Impact Frame right before Supernova detonation!
			var c_imp := Color(1.0, 0.96, 0.82).lerp(Color(1.0, 1.0, 1.0), _impact_contrast)
			sv.modulate = Color(c_imp.r, c_imp.g, c_imp.b, 1.0 - fade_u)
		if sv.material is ShaderMaterial:
			(sv.material as ShaderMaterial).set_shader_parameter("u_time", t)
	_peak_volley_visible = maxi(_peak_volley_visible, cur_volley_vis)

	# --- ACT 2C (1.14-1.78s): COLOSSAL PRISMATIC 4-POINT STAR SUPERNOVA (`✦`) + DUAL SHOCKWAVE RINGS! ---
	var sup_u := clampf((t - 1.14) / 0.64, 0.0, 1.0)
	_supernova_alpha = _env_alpha(t, 1.13, 1.17, 1.40, 1.78)
	var avg_tgt := Vector2(vp_size.x * 0.72, vp_size.y * 0.54)
	if not _targets_screen.is_empty():
		var sx := 0.0
		var sy := 0.0
		for ts in _targets_screen:
			sx += ts.x
			sy += ts.y - 115.0 * vp_sc
		avg_tgt = Vector2(sx / float(_targets_screen.size()), sy / float(_targets_screen.size()))
	if is_instance_valid(_supernova_rect) and is_instance_valid(_supernova_mat):
		_supernova_rect.visible = (_supernova_alpha > 0.003)
		if _supernova_rect.visible:
			_supernova_mat.set_shader_parameter("u_time", t)
			_supernova_mat.set_shader_parameter("u_burst_u", sup_u)
			_supernova_mat.set_shader_parameter("u_alpha_scale", _supernova_alpha)
			_supernova_mat.set_shader_parameter("u_center_uv", Vector2(avg_tgt.x / maxf(1.0, vp_size.x), avg_tgt.y / maxf(1.0, vp_size.y)))

	# --- ENEMY HIT CALLBACKS (`enemy_hit_count == 3`) SYNCED TO JUDGMENT RIFTS, SHIV VOLLEY & SUPERNOVA! ---
	var n_t := _targets_screen.size()
	for ei in range(n_t):
		var t_rift := 0.58 + float(ei) * 0.11
		if t >= t_rift and not _hit_fired.has("gf_rift_%d" % ei):
			_hit_fired["gf_rift_%d" % ei] = true
			_ult_enemy_hit_count += 1
			if _enemy_hit_cb.is_valid():
				_enemy_hit_cb.call(ei, "cyan" if ei % 2 == 0 else "violet")
		var t_shiv := 0.96 + float(ei) * 0.02
		if t >= t_shiv and not _hit_fired.has("gf_shiv_%d" % ei):
			_hit_fired["gf_shiv_%d" % ei] = true
			if _enemy_hit_cb.is_valid():
				_enemy_hit_cb.call(ei, "cyan")
		var t_nova := 1.15 + float(ei) * 0.025
		if t >= t_nova and not _hit_fired.has("gf_nova_%d" % ei):
			_hit_fired["gf_nova_%d" % ei] = true
			if _enemy_hit_cb.is_valid():
				_enemy_hit_cb.call(ei, "gold")

	# 6 Pooled Blazing `vfx_hd_08a` Cross-Slashes directly on ALL 3 Enemies (3 on Rifts/Volley + 3 gigantic on Supernova!)
	for bi in range(_enemy_bursts.size()):
		var bs := _enemy_bursts[bi]
		var ei := bi % maxi(1, n_t)
		var is_nova := (bi >= 3)
		var t0 := (1.14 + float(ei) * 0.025) if is_nova else (0.58 + float(ei) * 0.10)
		var dur := 0.56 if is_nova else 0.34
		var ba := _env_alpha(t, t0, t0 + 0.05, t0 + dur * 0.35, t0 + dur)
		bs.visible = (ba > 0.005)
		if bs.visible:
			var bu := clampf((t - t0) / dur, 0.0, 1.0)
			var tgt: Vector2 = _targets_screen[ei]
			bs.position = tgt + Vector2(0.0, -118.0 * vp_sc)
			var sc := lerpf(0.28, 0.94 if is_nova else 0.56, 1.0 - pow(1.0 - bu, 2.5)) * vp_sc
			bs.scale = Vector2(sc, sc)
			bs.rotation = float(bi) * 0.65 + bu * 0.9
			bs.modulate = Color(1.0, 0.94, 0.68, ba) if is_nova else Color(0.74, 0.97, 1.0, ba)

	# --- 36 SWEEPING LUMINOUS GOLD-RIMMED ROSE PETALS (`vfx_hd_08b`, Act 1-3!) ---
	var pet_a := _env_alpha(t, 0.14, 0.40, 1.78, 2.32)
	var pet_lim := PETAL_COUNT if _quality_tier >= 2 else (14 if _quality_tier == 1 else 0)
	for pi in range(_petals.size()):
		var pt := _petals[pi]
		pt.visible = (pet_a > 0.004 and pi < pet_lim)
		if pt.visible:
			var u := float(pi) / float(PETAL_COUNT)
			var drift_spd := 185.0 if t < 1.55 else 92.0
			var px := fmod(u * (vp_size.x + 120.0) + t * drift_spd * (0.45 if pi % 2 == 0 else -0.25) + 1200.0, vp_size.x + 120.0) - 60.0
			var py := fmod(t * (135.0 + float(pi % 5) * 34.0) + float(pi) * 68.0, vp_size.y + 80.0) - 40.0
			pt.position = Vector2(px, py)
			pt.rotation = t * (3.0 if pi % 2 == 0 else -2.6) + float(pi)
			var sc := (0.11 + float(pi % 4) * 0.028) * vp_sc
			pt.scale = Vector2(sc, sc * (0.62 + 0.38 * absf(cos(t * 4.2 + float(pi)))))
			pt.modulate = Color(1.0, 0.96, 0.94, pet_a * 0.94)

	# --- 34 BURSTING FACETED ICE-CRYSTAL PRISM SHARDS (`vfx_hd_08c`, Supernova Fireworks!) ---
	var sh_a := _env_alpha(t, 1.13, 1.18, 1.58, 2.02)
	var sh_lim := SHARD_COUNT if _quality_tier >= 2 else (12 if _quality_tier == 1 else 0)
	var shard_tints := [Color(0.32, 0.98, 1.0), Color(1.0, 0.52, 0.95), Color(1.0, 0.92, 0.58), Color(0.76, 0.58, 1.0)]
	for si in range(_shards.size()):
		var sh := _shards[si]
		sh.visible = (sh_a > 0.004 and si < sh_lim)
		if sh.visible:
			var su := clampf((t - 1.13) / 0.89, 0.0, 1.0)
			var ang := float(si) * TAU / float(SHARD_COUNT) + sin(float(si)) * 0.14
			var dist := lerpf(22.0, (295.0 + float(si % 5) * 85.0) * vp_sc, 1.0 - pow(1.0 - su, 2.3))
			sh.position = avg_tgt + Vector2(cos(ang) * dist * 1.45, sin(ang) * dist * 0.95 + su * su * 135.0 * vp_sc)
			sh.rotation = ang + t * (6.2 if si % 2 == 0 else -5.6)
			var sc := (0.12 + float(si % 4) * 0.032) * vp_sc * (1.0 - su * 0.25)
			sh.scale = Vector2(sc, sc)
			var tc: Color = shard_tints[si % shard_tints.size()]
			sh.modulate = Color(tc.r, tc.g, tc.b, sh_a * 0.94)

	# --- WEIGHTY REVERSIBLE DAMPED MICRO-SHAKE (0 Viewport.canvas_transform writes!) ---
	var shake := Vector2.ZERO
	if _quality_tier >= 1:
		if t >= 0.55 and t < 0.72:
			var st0 := t - 0.55
			shake = Vector2(sin(46.0 * st0), cos(58.0 * st0)) * (4.5 * exp(-12.0 * st0) * vp_sc)
		elif t >= 0.73 and t < 0.95:
			var st1 := t - 0.73
			shake = Vector2(sin(44.0 * st1), cos(54.0 * st1)) * (5.2 * exp(-11.0 * st1) * vp_sc)
		elif t >= 1.14 and t <= 1.82:
			var st2 := t - 1.14
			shake = Vector2(sin(36.0 * st2 + 0.5), cos(49.0 * st2)) * (13.8 * exp(-6.8 * st2) * vp_sc)

	if is_instance_valid(_overlay_canvas):
		_overlay_canvas.queue_redraw()
	return shake


func _draw_star4(c: CanvasItem, center: Vector2, r_long: float, r_short: float, col: Color, rot: float = 0.0) -> void:
	var pts := PackedVector2Array()
	var base := [
		Vector2(0.0, -r_long), Vector2(r_short, -r_short),
		Vector2(r_long, 0.0), Vector2(r_short, r_short),
		Vector2(0.0, r_long), Vector2(-r_short, r_short),
		Vector2(-r_long, 0.0), Vector2(-r_short, -r_short),
	]
	for p in base:
		pts.append(center + (p as Vector2).rotated(rot))
	c.draw_colored_polygon(pts, col)


func _draw_local_hand_smear(c: CanvasItem, center: Vector2, radius: float, ang_start: float, ang_end: float, col: Color, alpha: float) -> void:
	## Crisp short local blade-smear strictly <= 115px around Hakimi's hand/dagger (ZERO long torso ribbons!)
	if alpha <= 0.005:
		return
	var segs := 14
	var uvs := PackedVector2Array()
	for i in range(segs):
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var a0 := lerpf(ang_start, ang_end, u0)
		var a1 := lerpf(ang_start, ang_end, u1)
		var w0 := sin(u0 * PI) * radius * 0.28
		var w1 := sin(u1 * PI) * radius * 0.28
		var p0_in := center + Vector2(cos(a0), sin(a0)) * (radius - w0)
		var p0_out := center + Vector2(cos(a0), sin(a0)) * (radius + w0 * 0.35)
		var p1_in := center + Vector2(cos(a1), sin(a1)) * (radius - w1)
		var p1_out := center + Vector2(cos(a1), sin(a1)) * (radius + w1 * 0.35)
		var c0 := Color(col.r, col.g, col.b, alpha * sin(u0 * PI))
		var c1 := Color(col.r, col.g, col.b, alpha * sin(u1 * PI))
		var cw0 := Color(1.0, 0.99, 0.94, alpha * sin(u0 * PI) * 1.1)
		var cw1 := Color(1.0, 0.99, 0.94, alpha * sin(u1 * PI) * 1.1)
		c.draw_primitive(PackedVector2Array([p0_in, p1_in, p1_out]), PackedColorArray([c0, c1, cw1]), uvs)
		c.draw_primitive(PackedVector2Array([p0_in, p1_out, p0_out]), PackedColorArray([c0, cw1, cw0]), uvs)


func _draw_ult_overlay(c: UltAddCanvas) -> void:
	if not _active or _quality_tier <= 0:
		return
	var t := _t
	var vp_size := _aurora_rect.size if is_instance_valid(_aurora_rect) else Vector2(1280.0, 720.0)
	var vp_sc := clampf(vp_size.x / 1280.0, 0.45, 1.5)
	var uvs := PackedVector2Array()

	# 1) Act 1 (0.20-0.52s): Bright Cyan-Gold Dual-Blade Charge Glints strictly on Hakimi's raised hands!
	var ch_a := _env_alpha(t, 0.20, 0.32, 0.48, 0.54)
	if ch_a > 0.005:
		var pulse := 0.85 + 0.30 * sin(t * 24.0)
		_draw_star4(c, _hand_l_screen, 36.0 * vp_sc * pulse, 7.5 * vp_sc, Color(0.32, 0.98, 1.0, ch_a * 0.88), t * 2.2)
		_draw_star4(c, _hand_l_screen, 18.0 * vp_sc * pulse, 4.0 * vp_sc, Color(1.0, 0.99, 0.92, ch_a), t * 2.2)
		_draw_star4(c, _hand_r_screen, 32.0 * vp_sc * pulse, 6.8 * vp_sc, Color(1.0, 0.90, 0.52, ch_a * 0.88), -t * 2.4)
		_draw_star4(c, _hand_r_screen, 16.0 * vp_sc * pulse, 3.6 * vp_sc, Color(1.0, 0.99, 0.92, ch_a), -t * 2.4)

	# 2) Act 2A Strike 1 (0.52-0.70s): Crisp Short Local RIGHT-HAND Blade-Smear (radius=104px <= 115px!)
	var s1_a := _env_alpha(t, 0.52, 0.56, 0.64, 0.70)
	if s1_a > 0.005:
		_draw_local_hand_smear(c, _hand_r_screen, 104.0 * vp_sc, -1.30, 0.70, Color(0.24, 0.98, 1.0), s1_a)
		_draw_star4(c, _hand_r_screen + Vector2(60.0, 14.0) * vp_sc, 40.0 * vp_sc, 7.2 * vp_sc, Color(0.95, 0.99, 1.0, s1_a), 0.35)

	# 3) Act 2A Strike 2 (0.70-0.88s): Crisp Short Local LEFT-HAND Reverse Cross-Slash Flash (radius=108px <= 115px!)
	var s2_a := _env_alpha(t, 0.70, 0.74, 0.81, 0.88)
	if s2_a > 0.005:
		_draw_local_hand_smear(c, _hand_l_screen, 108.0 * vp_sc, 0.90, -1.10, Color(1.0, 0.42, 0.94), s2_a)
		_draw_star4(c, _hand_l_screen + Vector2(60.0, -24.0) * vp_sc, 44.0 * vp_sc, 7.8 * vp_sc, Color(1.0, 0.95, 0.82, s2_a), -0.45)

	# 4) Act 2A Strike 3 (0.80-1.15s): Vivid Cyan-Lavender-Gold Meteor Motion Streaks behind all 12 Volley Shivs!
	if t >= 0.80 and t <= 1.15:
		for si in range(VOLLEY_SHIV_COUNT):
			var sch := _volley_schedule(si, vp_size)
			var t0: float = float(sch["t_launch"])
			var tf: float = float(sch["t_flight"])
			var t_imp: float = float(sch["t_impact"])
			if t < t0 or t > t_imp + 0.16:
				continue
			var dir: Vector2 = sch["dir"]
			var perp := Vector2(-dir.y, dir.x)
			var fu := clampf((t - t0) / tf, 0.0, 1.0)
			var tip := (sch["start"] as Vector2).lerp(sch["land"] as Vector2, fu * fu)
			var tail := tip - dir * (260.0 * vp_sc)
			var sa := 1.0 if t < t_imp else clampf(1.0 - (t - t_imp) / 0.16, 0.0, 1.0)
			var col := Color(0.24, 0.98, 1.0) if si % 3 == 0 else (Color(0.82, 0.56, 1.0) if si % 3 == 1 else Color(1.0, 0.90, 0.50))
			var c0 := Color(col.r, col.g, col.b, 0.0)
			var c1 := Color(1.0, 0.99, 0.94, sa * 0.92)
			var c_halo := Color(col.r, col.g, col.b, sa * 0.55)
			c.draw_primitive(PackedVector2Array([tail - perp * 2.0, tail + perp * 2.0, tip + perp * 11.0 * vp_sc]), PackedColorArray([c0, c0, c_halo]), uvs)
			c.draw_primitive(PackedVector2Array([tail - perp * 2.0, tip + perp * 11.0 * vp_sc, tip - perp * 11.0 * vp_sc]), PackedColorArray([c0, c_halo, c_halo]), uvs)
			c.draw_primitive(PackedVector2Array([tail - perp * 1.0, tail + perp * 1.0, tip + perp * 4.5 * vp_sc]), PackedColorArray([c0, c0, c1]), uvs)
			c.draw_primitive(PackedVector2Array([tail - perp * 1.0, tip + perp * 4.5 * vp_sc, tip - perp * 4.5 * vp_sc]), PackedColorArray([c0, c1, c1]), uvs)

	# 5) Act 2B Snap Beat (0.95-1.18s): Iconic Blazing 4-Point Star Glint sparking right off Hakimi's raised LEFT fingertips!
	var sn_a := _env_alpha(t, 0.95, 0.99, 1.13, 1.19)
	if sn_a > 0.005:
		var sn_u := clampf((t - 0.95) / 0.24, 0.0, 1.0)
		var ring_r := lerpf(10.0, 84.0, 1.0 - pow(1.0 - sn_u, 2.2)) * vp_sc
		var finger_pos := _hand_l_screen + Vector2(14.0, -18.0) * vp_sc
		c.draw_arc(finger_pos, ring_r, 0.0, TAU, 32, Color(1.0, 0.93, 0.58, sn_a * (1.0 - sn_u * 0.55) * 0.95), 3.4, true)
		c.draw_arc(finger_pos, ring_r * 0.62, 0.0, TAU, 24, Color(0.36, 0.98, 1.0, sn_a * (1.0 - sn_u * 0.65) * 0.85), 2.2, true)
		_draw_star4(c, finger_pos, 82.0 * vp_sc, 11.5 * vp_sc, Color(1.0, 0.90, 0.50, sn_a * 0.95), sn_u * 0.45)
		_draw_star4(c, finger_pos, 58.0 * vp_sc, 8.2 * vp_sc, Color(0.38, 0.98, 1.0, sn_a * 0.90), sn_u * 0.45 + 0.785)
		_draw_star4(c, finger_pos, 42.0 * vp_sc, 6.4 * vp_sc, Color(1.0, 1.0, 1.0, sn_a), sn_u * 0.45)

	# 6) Act 2C-3 (1.20-2.32s): Falling Luminous Starlight Snow
	var snow_a := _env_alpha(t, 1.20, 1.44, 1.88, 2.32)
	if snow_a > 0.005 and _quality_tier >= 2:
		for si in range(44):
			var sx := fmod(float(si) * 173.0 + sin(t * 1.6 + float(si)) * 34.0 + 1280.0, vp_size.x)
			var sy := fmod((t - 1.20) * (95.0 + float(si % 5) * 28.0) + float(si) * 41.0, vp_size.y)
			var tw := 0.45 + 0.55 * sin(t * 5.0 + float(si) * 2.1)
			var sr := (2.2 + float(si % 3) * 1.4) * vp_sc
			var sc := Color(0.84, 0.96, 1.0) if si % 2 == 0 else Color(1.0, 0.92, 0.68)
			c.draw_circle(Vector2(sx, sy), sr, Color(sc.r, sc.g, sc.b, snow_a * tw * 0.82))


func get_debug_state() -> Dictionary:
	return {
		"active": _active,
		"fullscreen_visible": (is_instance_valid(_root) and _root.visible),
		"elapsed_sec": _t,
		"immersion": _immersion,
		"beam_alpha": _beam_alpha,
		"impact_contrast": _impact_contrast,
		"rifts_alpha": _rifts_alpha,
		"supernova_alpha": _supernova_alpha,
		"enemy_hit_count": _ult_enemy_hit_count,
		"body_attached_ribbons": 0,
		"judgment_slash_count": JUDGMENT_RIFT_COUNT,
		"moonlight_shiv_volley_count": _peak_volley_visible,
	}

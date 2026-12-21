extends Node
## R38: one opening cut, followed by an uninterrupted curtain call.
## The ordinary kill-show route starts this clock when numbers are released.
const StageLight := preload("res://gemini_silent/scripts/hakimi_sky_scenes.gd")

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

	_immersion = .74*_env_alpha(t,0.,.098,.48,1.92)
	_beam_alpha = .87*_env_alpha(t,0.,.065,.31,1.48)
	_impact_contrast = .21*_env_alpha(t,.005,.089,.158,.224)
	var hak_uv := Vector2(clampf(_hakimi_screen.x / maxf(1.0, vp_size.x), 0.10, 0.45),
	                      clampf(_hakimi_screen.y / maxf(1.0, vp_size.y), 0.28, 0.72))
	if is_instance_valid(_aurora_rect) and is_instance_valid(_aurora_mat):
		_aurora_rect.visible = (_immersion > 0.002 or _beam_alpha > 0.002)
		_aurora_mat.set_shader_parameter("u_time", t)
		_aurora_mat.set_shader_parameter("u_immersion", _immersion)
		_aurora_mat.set_shader_parameter("u_beam_alpha", _beam_alpha)
		_aurora_mat.set_shader_parameter("u_impact_contrast", _impact_contrast)
		_aurora_mat.set_shader_parameter("u_hakimi_uv", hak_uv)

	# Fold the previous three attack phases into a single cut. A hurt
	# interrupt still goes through cancel_immediate and clears every pool.
	if is_instance_valid(_sky_dome):_sky_dome.visible=false
	if is_instance_valid(_rifts_rect):_rifts_rect.visible=false
	if is_instance_valid(_supernova_rect):_supernova_rect.visible=false
	_rifts_alpha=0.
	_supernova_alpha=0.
	var a := _env_alpha(t,.013,.101,.158,.293)
	for i:int in _targets_screen.size():
		var tag := "gf_draw_%d" % i
		if t>=.109 and not _hit_fired.has(tag):
			_hit_fired[tag]=true
			_ult_enemy_hit_count+=1
			if _enemy_hit_cb.is_valid():_enemy_hit_cb.call(i,"gold")
	for i:int in _enemy_bursts.size():
		var spark := _enemy_bursts[i]
		spark.visible=i<_targets_screen.size() and a>.01
		if spark.visible:
			spark.position=_targets_screen[i]+Vector2(0.,12.*vp_sc)
			spark.scale=Vector2(.51,.128)*vp_sc
			spark.rotation=-.21
			spark.modulate=Color(.95,.82,.71,a*.62)
	# The petals start in the wings and descend under one continuous
	# drift, leaving the hero clear for the animated bow.
	var count := 25 if _quality_tier>=2 else 12
	for i:int in _petals.size():
		var petal := _petals[i]
		var k := float(i)
		var v := clampf((t-.018*(i%8))/(1.39+.106*(i%9)),0.,1.)
		var opacity := _env_alpha(v,0.,.087,.66,1.)
		petal.visible=i<count and opacity>.006
		if not petal.visible:continue
		var wind := sin(k*3.1+v*5.32)
		var x := (.034+.925*fposmod(k*.618034,1.))*vp_size.x
		var y := (.012+.111*(i%3)+v*(.46+.48*v))*vp_size.y
		petal.position=Vector2(x+(wind*57.-86.*v)*vp_sc,y)
		petal.rotation=k+3.15*v+.63*wind
		var sc := (.105+.035*(i%4))*vp_sc
		petal.scale=Vector2(sc,sc*(.29+.66*absf(cos(k+v*5.))))
		var mask := smoothstep(83.*vp_sc,149.*vp_sc,petal.position.distance_to(_hakimi_screen))
		petal.modulate=Color(.98,.92,.88,opacity*mask*.88)
	if is_instance_valid(_overlay_canvas):_overlay_canvas.queue_redraw()
	return Vector2.ZERO


func _draw_ult_overlay(c:UltAddCanvas) -> void:
	if not _active or _quality_tier<=0:return
	var z := clampf(_aurora_rect.size.x/1280.,.45,1.5) if is_instance_valid(_aurora_rect) else 1.
	StageLight.curtain(c,_targets_screen,_t,z)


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
		"judgment_slash_count": 0,
		"moonlight_shiv_volley_count": _peak_volley_visible,
	}

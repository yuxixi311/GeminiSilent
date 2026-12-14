extends Node
## HakimiCinemaStageVfx (Module B-3 Full Rollout — ALL 92 Routes + 3 Aliases D-021 Mechanic-Boundary VFX!)
## 100% pure elapsed_sec delta-time renderer (30/60/144/240fps deterministic!)
## STRICTLY ZERO banned assets (01/02/05/07/09/09b/09c_unsplit), ZERO draw_rect, ZERO built-in GLSL TIME!
##
## P-006 Law Compliance:
##   - Law 1 (Mechanic Boundary): ALL 50 `enemy_hit_allowed == false` cards strictly enforce `enemy_hit_count == 0`!
##     ALL 42 `enemy_hit_allowed == true` cards interact cleanly with real enemy coordinates (incl. Advisory #2
##     empty-target fallback to `all_enemy_world_positions[0]` for RandomEnemy `memento_mori`/`ricochet` and
##     AoE fan for `shiv` under `FanOfKnivesPower`, plus Advisory #3 single-target golden reticle `0` poison on `flanking`!).
##   - Law 2 (Hand-Driven): Local hand glints <= 130px + independent enemy-zone blade strikes & starbursts (0 torso ribbons!).
##   - Law 4 (Shield Scope): `vfx_hd_03_star_prism_shield.png` strictly reserved for genuine Shield/Block cards (NEVER Cloak & Dagger!).
##   - Law 5 (Translucent Gas): All poison waves/clouds strictly peak alpha <= 0.50 + FBM haze veil, `hose_stream_nodes == 0`!
##   - Law 8 (Tier S/A/B Restraint): Crisp visual budget scaling by `luxury_tier` (`tier_s` / `tier_a` / `tier_b`).

class CinemaStageCanvas extends Node2D:
	var owner_vfx: Node = null
	var layer_id: String = "front"

	func _draw() -> void:
		if owner_vfx != null and is_instance_valid(owner_vfx):
			owner_vfx.call("_draw_stage_canvas", self, layer_id)


const TEX_PRISM_SHIELD  := "res://gemini_silent/vfx_hd/vfx_hd_03_star_prism_shield.png"
const TEX_POISON_WAVE   := "res://gemini_silent/vfx_hd/vfx_hd_04_poison_nebula_wave.png"
const TEX_MAGIC_CIRCLE  := "res://gemini_silent/vfx_hd/vfx_hd_06_starlight_magic_circle.png"
const TEX_STARBURST     := "res://gemini_silent/vfx_hd/vfx_hd_08a_starburst_impact.png"
const TEX_ROSE_PETAL    := "res://gemini_silent/vfx_hd/vfx_hd_08b_rose_petal.png"
const TEX_CRYSTAL_SHARD := "res://gemini_silent/vfx_hd/vfx_hd_08c_crystal_shard.png"
const TEX_TOXIC_FOG     := "res://gemini_silent/vfx_hd/vfx_hd_10_toxic_fog_plume.png"
const TEX_PRISM_CLOAK   := "res://gemini_silent/vfx_hd/vfx_hd_11_refractive_prism_cloak.png"
const TEX_CRYSTAL_SHIV  := "res://gemini_silent/vfx_hd/vfx_hd_12_star_crystal_shiv.png"

const SHD_POLAR_RING    := "res://gemini_silent/shaders/vfx_polar_aurora_ring.gdshader"
const SHD_TOXIC_FOG     := "res://gemini_silent/shaders/vfx_toxic_fog_bank.gdshader"
const SHD_TOXIC_HAZE    := "res://gemini_silent/shaders/vfx_toxic_haze_veil.gdshader"
const SHD_PRISM_CLOAK   := "res://gemini_silent/shaders/vfx_prism_cloak_veil.gdshader"
const SHD_PRISM_SHINE   := "res://gemini_silent/shaders/vfx_prism_shine.gdshader"
const SHD_WRAITH_ATMO   := "res://gemini_silent/shaders/vfx_wraith_atmosphere.gdshader"

# Exact genuine Shield/Block cards eligible for `vfx_hd_03_star_prism_shield.png` (NEVER cloak_and_dagger!)
const SHIELD_CARDS := {
	"deflect": true, "dodge_and_roll": true, "defend_silent": true, "survivor": true,
	"blur": true, "fade": true, "mirage": true, "untouchable": true, "hand_trick": true,
	"escape_plan": true, "anticipate": true, "sidestep": true, "speedster": true,
	"leg_sweep": true, "dash": true,
}

# Exact stealth/cloak veil cards (excluding cloak_and_dagger which has its dedicated locked v2.2 beat!)
const CLOAK_STEALTH_CARDS := {
	"shadowmeld": true, "shadow_step": true, "sneaky": true, "backflip": true,
}

# Exact Shiv-conjure cards -> how many hovering flank crystal Shivs appear in self-space (enemy_hit == 0!)
const CONJURE_SHIV_COUNTS := {
	"fan_of_knives": 4, "storm_of_steel": 5, "blade_of_ink": 3,
	"infinite_blades": 2, "hidden_daggers": 2, "blade_dance": 3,
	"blade_symphony": 3, "phantom_blades": 3, "up_my_sleeve": 2, "accuracy": 2,
}

# Exact poison-mist enemy-interacting cards (hazy translucent <= 0.50, 0 hose; NEVER flanking!)
const POISON_ENEMY_CARDS := {
	"noxious_fumes": true, "corrosive_wave": true, "outbreak": true, "malaise": true,
	"deadly_poison": true, "bouncing_flask": true, "bubble_bubble": true, "haze": true,
	"poisoned_stab": true, "snakebite": true,
}

# Exact animation durations for all 55 clips (clean fallback = 1.25s)
const ANIM_DURATIONS := {
	"card_grand_finale": 2.35, "card_serpent_form": 1.65, "card_wraith_form": 1.60,
	"card_noxious_fumes": 1.45, "card_cloak_and_dagger": 1.50,
	"card_bullet_time": 1.65, "card_burst": 1.50, "card_nightmare": 1.65, "card_fan_of_knives": 1.60,
	"card_adrenaline": 1.35, "card_suppress": 1.45, "card_well_laid_plans": 1.45,
	"card_tools_of_the_trade": 1.35, "card_blade_of_ink": 1.45, "card_the_hunt": 1.50,
	"card_corrosive_wave": 1.45, "card_envenom": 1.40, "card_outbreak": 1.60, "card_malaise": 1.45,
	"card_abrasive": 1.35, "card_shadowmeld": 1.40, "card_storm_of_steel": 1.55,
	"card_knife_trap": 1.50, "card_assassinate": 1.35, "card_murder": 1.60,
	"card_shadow_step": 1.40, "card_infinite_blades": 1.40, "card_leg_sweep": 1.35,
	"card_leading_strike": 1.25, "card_deflect": 1.20, "card_hidden_daggers": 1.25,
	"card_footwork": 1.30, "card_dodge_and_roll": 1.30, "card_prepared": 1.20,
	"card_master_planner": 1.30, "card_tracking": 1.25, "card_flanking": 1.30, "card_sneaky": 1.25,
	"card_strike": 0.90, "card_defend": 0.90, "card_neutralize": 0.95, "card_survivor": 0.95,
	"card_shiv": 0.85, "card_blade_dance": 1.05, "card_deadly_poison": 1.00,
	"card_acrobatics": 0.95, "card_backflip": 0.95, "card_after_image": 1.05,
	"attack": 0.85, "cast": 0.95,
}

var _back_root: Node2D = null
var _zone_b_root: Node2D = null   # Foreground Zone B (z=+3): Prism Cloak, Prism Shield, Conjured Shivs!
var _front_root: Node2D = null    # CombatTargetVfxLayer (z=+5): Half-Screen Toxic Fog + Enemy Impacts!
var _spine_sprite: Node = null
var _auras_ctrl: Node = null
var _quality_tier: int = 2
var _extended_vfx_enabled: bool = true
var _enemy_hit_cb: Callable = Callable()

# Active route dispatch state
var _active_card_key: String = ""
var _active_anim: String = ""
var _active_rim: String = "cyan"
var _active_tier: String = "tier_b"
var _active_class: String = ""
var _active_enemy_hit_allowed: bool = false
var _active_target_mode: String = "none"
var _active_mode: String = ""     # Internal renderer mode
var _elapsed_sec: float = 0.0
var _duration_sec: float = 0.0
var _use_fullscreen_finale: bool = true
var _targets_local: Array[Vector2] = []
var _hit_fired: Dictionary = {}

# Quantitative Audit Telemetry
var _cloak_peak_visibility: float = 0.0
var _shiv_conjure_peak_count: int = 0
var _effect_enemy_hit_count: int = 0
var _noxious_fog_peak_alpha: float = 0.0
var _shield_visible_ever: bool = false

var _tex: Dictionary = {}
var _shd: Dictionary = {}
var _add_mat: CanvasItemMaterial = null

var _back_canvas: CinemaStageCanvas = null
var _zone_b_canvas: CinemaStageCanvas = null
var _front_canvas: CinemaStageCanvas = null

# Back shockwaves + astrolabes + quantum veil
var _cast_rings: Array[Dictionary] = []
var _back_circle_a: Sprite2D = null
var _back_circle_b: Sprite2D = null
var _back_circle_mat_a: ShaderMaterial = null
var _back_circle_mat_b: ShaderMaterial = null
var _back_wraith_veil: MeshInstance2D = null
var _back_wraith_veil_mat: ShaderMaterial = null

# Zone B: 20x20 Refractive Prism Cloak + Star Prism Shield + 5 Pooled Conjured Shivs!
var _cloak_mesh: MeshInstance2D = null
var _cloak_mat: ShaderMaterial = null
var _shield_sprite: Sprite2D = null
var _shield_mat: ShaderMaterial = null
var _conjured_shivs: Array[Dictionary] = []  # 5 pooled vfx_hd_12 Shivs + tip glints!

# Front: Ethereal Haze Veil + 6 Translucent Toxic Fog Banks + 6 Flying Strike Blades + 6 Bursts + 26 Shards + 18 Petals
var _toxic_haze_veil: MeshInstance2D = null
var _toxic_haze_mat: ShaderMaterial = null
var _fog_banks: Array[Dictionary] = []
var _attack_blades: Array[Dictionary] = []  # 6 pooled independent enemy-space flying crystal blades!
var _burst_pool: Array[Sprite2D] = []
var _shard_pool: Array[Sprite2D] = []
var _petal_pool: Array[Sprite2D] = []


static func build_grid_mesh(width_px: float, height_px: float, cols: int = 20, rows: int = 20) -> ArrayMesh:
	var c := maxi(2, cols)
	var r := maxi(2, rows)
	var hw := width_px * 0.5
	var hh := height_px * 0.5
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for y in range(r + 1):
		var v := float(y) / float(r)
		for x in range(c + 1):
			var u := float(x) / float(c)
			verts.append(Vector2(lerpf(-hw, hw, u), lerpf(-hh, hh, v)))
			uvs.append(Vector2(u, v))
	var stride := c + 1
	for y in range(r):
		for x in range(c):
			var i0 := y * stride + x
			var i1 := i0 + 1
			var i2 := i0 + stride
			var i3 := i2 + 1
			indices.append(i0); indices.append(i1); indices.append(i3)
			indices.append(i0); indices.append(i3); indices.append(i2)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _load_assets() -> void:
	var tmap := {
		"shield": TEX_PRISM_SHIELD, "poison_wave": TEX_POISON_WAVE, "circle": TEX_MAGIC_CIRCLE,
		"burst": TEX_STARBURST, "petal": TEX_ROSE_PETAL, "shard": TEX_CRYSTAL_SHARD,
		"toxic_fog": TEX_TOXIC_FOG, "cloak": TEX_PRISM_CLOAK, "shiv": TEX_CRYSTAL_SHIV,
	}
	for k in tmap.keys():
		if ResourceLoader.exists(tmap[k]):
			_tex[k] = ResourceLoader.load(tmap[k]) as Texture2D

	var smap := {
		"ring": SHD_POLAR_RING, "fog": SHD_TOXIC_FOG, "haze": SHD_TOXIC_HAZE,
		"cloak": SHD_PRISM_CLOAK, "prism": SHD_PRISM_SHINE, "wraith": SHD_WRAITH_ATMO,
	}
	for k in smap.keys():
		if ResourceLoader.exists(smap[k]):
			_shd[k] = ResourceLoader.load(smap[k]) as Shader


func _make_prism_mat(tint: Color = Color.WHITE, shine_spd: float = 0.9) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shd.get("prism")
	m.set_shader_parameter("u_shine_speed", shine_spd)
	m.set_shader_parameter("u_shine_width", 0.15)
	m.set_shader_parameter("u_pulse_intensity", 0.22)
	m.set_shader_parameter("u_tint_color", tint)
	m.set_shader_parameter("u_alpha_scale", 0.0)
	return m


func setup_stage_vfx(back_layer: Node2D, zone_b_layer: Node2D, front_layer: Node2D, spine_sprite: Node, auras_ctrl: Node, quality_tier: int = 2) -> void:
	_back_root = back_layer
	_zone_b_root = zone_b_layer
	_front_root = front_layer
	_spine_sprite = spine_sprite
	_auras_ctrl = auras_ctrl
	_quality_tier = clampi(quality_tier, 0, 2)
	_load_assets()

	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# 1) BACK LAYER (z=0)
	if is_instance_valid(_back_root):
		_back_canvas = CinemaStageCanvas.new()
		_back_canvas.name = "CinemaBackCanvas"
		_back_canvas.owner_vfx = self
		_back_canvas.layer_id = "back"
		_back_canvas.material = _add_mat
		_back_root.add_child(_back_canvas)

		if _shd.has("wraith"):
			_back_wraith_veil = MeshInstance2D.new()
			_back_wraith_veil.name = "CastWraithSurgeVeil"
			_back_wraith_veil.mesh = build_grid_mesh(960.0, 980.0, 2, 2)
			_back_wraith_veil.position = Vector2(24.0, -490.0)
			_back_wraith_veil.visible = false
			_back_wraith_veil_mat = ShaderMaterial.new()
			_back_wraith_veil_mat.shader = _shd["wraith"]
			_back_wraith_veil_mat.set_shader_parameter("u_alpha_scale", 0.0)
			_back_wraith_veil_mat.set_shader_parameter("u_quality_tier", _quality_tier)
			_back_wraith_veil.material = _back_wraith_veil_mat
			_back_root.add_child(_back_wraith_veil)

		if _tex.has("circle") and _shd.has("prism"):
			_back_circle_a = Sprite2D.new()
			_back_circle_a.name = "CastBackCircleOuter"
			_back_circle_a.texture = _tex["circle"]
			_back_circle_a.visible = false
			_back_circle_mat_a = _make_prism_mat(Color(0.72, 0.96, 1.0, 0.92), 0.78)
			_back_circle_a.material = _back_circle_mat_a
			_back_root.add_child(_back_circle_a)

			_back_circle_b = Sprite2D.new()
			_back_circle_b.name = "CastBackCircleInner"
			_back_circle_b.texture = _tex["circle"]
			_back_circle_b.visible = false
			_back_circle_mat_b = _make_prism_mat(Color(0.95, 0.74, 1.0, 0.88), -0.92)
			_back_circle_b.material = _back_circle_mat_b
			_back_root.add_child(_back_circle_b)

		_cast_rings.clear()
		if _shd.has("ring"):
			for ri in range(3):
				var rm := MeshInstance2D.new()
				rm.name = "CastPolarShockRing_%d" % (ri + 1)
				rm.mesh = build_grid_mesh(1120.0, 1120.0, 2, 2)
				rm.position = Vector2(14.0, -555.0)
				rm.visible = false
				var rmat := ShaderMaterial.new()
				rmat.shader = _shd["ring"]
				rmat.set_shader_parameter("u_alpha_scale", 0.0)
				rmat.set_shader_parameter("u_ring_width", 0.095)
				rm.material = rmat
				_back_root.add_child(rm)
				_cast_rings.append({"mesh": rm, "mat": rmat})

	# 2) FOREGROUND ZONE B (z=+3)
	if is_instance_valid(_zone_b_root):
		_zone_b_canvas = CinemaStageCanvas.new()
		_zone_b_canvas.name = "CinemaZoneBCanvas"
		_zone_b_canvas.owner_vfx = self
		_zone_b_canvas.layer_id = "zone_b"
		_zone_b_canvas.material = _add_mat
		_zone_b_root.add_child(_zone_b_canvas)

		if _tex.has("cloak") and _shd.has("cloak"):
			_cloak_mesh = MeshInstance2D.new()
			_cloak_mesh.name = "RefractivePrismCloakMesh"
			_cloak_mesh.mesh = build_grid_mesh(760.0, 760.0, 20, 20)
			_cloak_mesh.texture = _tex["cloak"]
			_cloak_mesh.position = Vector2(58.0, -430.0)
			_cloak_mesh.visible = false
			_cloak_mat = ShaderMaterial.new()
			_cloak_mat.shader = _shd["cloak"]
			_cloak_mat.set_shader_parameter("u_reveal", 0.0)
			_cloak_mat.set_shader_parameter("u_dissolve", 0.0)
			_cloak_mat.set_shader_parameter("u_billow_amp", 14.0)
			_cloak_mat.set_shader_parameter("u_alpha_scale", 0.0)
			_cloak_mat.set_shader_parameter("u_quality_tier", _quality_tier)
			_cloak_mesh.material = _cloak_mat
			_zone_b_root.add_child(_cloak_mesh)

		# Genuine Shield/Block cards ONLY (`vfx_hd_03_star_prism_shield.png`)!
		if _tex.has("shield") and _shd.has("prism"):
			_shield_sprite = Sprite2D.new()
			_shield_sprite.name = "StarPrismShieldWard"
			_shield_sprite.texture = _tex["shield"]
			_shield_sprite.visible = false
			_shield_mat = _make_prism_mat(Color(0.94, 0.96, 1.0, 0.94), 1.05)
			_shield_sprite.material = _shield_mat
			_zone_b_root.add_child(_shield_sprite)

		# 5 Pooled Conjured Ice-Crystal Shivs (`vfx_hd_12`) + Tip-Glint Starbursts!
		_conjured_shivs.clear()
		if _tex.has("shiv") and _shd.has("prism"):
			for si in range(5):
				var sp := Sprite2D.new()
				sp.name = "ConjuredCrystalShiv_%d" % (si + 1)
				sp.texture = _tex["shiv"]
				sp.visible = false
				var smat := _make_prism_mat(Color(0.92, 0.99, 1.0, 1.0), 1.35 if si % 2 == 0 else -1.25)
				sp.material = smat
				_zone_b_root.add_child(sp)
				var glint: Sprite2D = null
				if _tex.has("burst"):
					glint = Sprite2D.new()
					glint.name = "ConjuredShivTipGlint_%d" % (si + 1)
					glint.texture = _tex["burst"]
					glint.material = _add_mat
					glint.visible = false
					_zone_b_root.add_child(glint)
				_conjured_shivs.append({"sprite": sp, "mat": smat, "glint": glint})

	# 3) FRONT LAYER (CombatTargetVfxLayer, z=+5)
	if is_instance_valid(_front_root):
		_front_canvas = CinemaStageCanvas.new()
		_front_canvas.name = "CinemaFrontCanvas"
		_front_canvas.owner_vfx = self
		_front_canvas.layer_id = "front"
		_front_canvas.material = _add_mat
		_front_root.add_child(_front_canvas)

		if _shd.has("haze"):
			_toxic_haze_veil = MeshInstance2D.new()
			_toxic_haze_veil.name = "HalfScreenToxicEtherealHaze"
			_toxic_haze_veil.mesh = build_grid_mesh(2350.0, 1080.0, 2, 2)
			_toxic_haze_veil.position = Vector2(1420.0, -390.0)
			_toxic_haze_veil.visible = false
			_toxic_haze_mat = ShaderMaterial.new()
			_toxic_haze_mat.shader = _shd["haze"]
			_toxic_haze_mat.set_shader_parameter("u_scroll_x", 0.28)
			_toxic_haze_mat.set_shader_parameter("u_alpha_scale", 0.0)
			_toxic_haze_mat.set_shader_parameter("u_quality_tier", _quality_tier)
			_toxic_haze_veil.material = _toxic_haze_mat
			_front_root.add_child(_toxic_haze_veil)

		_fog_banks.clear()
		if _tex.has("toxic_fog") and _shd.has("fog"):
			for fi in range(6):
				var sp := Sprite2D.new()
				sp.name = "HalfScreenToxicFogBank_%d" % (fi + 1)
				sp.texture = _tex["toxic_fog"] if fi < 4 else _tex.get("poison_wave", _tex["toxic_fog"])
				sp.visible = false
				var fmat := ShaderMaterial.new()
				fmat.shader = _shd["fog"]
				fmat.set_shader_parameter("u_scroll_x", 0.34 + float(fi % 3) * 0.12)
				fmat.set_shader_parameter("u_scroll_y", -0.06)
				fmat.set_shader_parameter("u_warp_amp", 0.034)
				fmat.set_shader_parameter("u_density_boost", 0.90)
				fmat.set_shader_parameter("u_alpha_scale", 0.0)
				fmat.set_shader_parameter("u_quality_tier", _quality_tier)
				sp.material = fmat
				_front_root.add_child(sp)
				_fog_banks.append({"sprite": sp, "mat": fmat, "is_crest": (fi >= 4)})

		# 6 Pooled Independent Enemy-Space Crystal Strike Blades (`vfx_hd_12`)
		_attack_blades.clear()
		if _tex.has("shiv") and _shd.has("prism"):
			for ai in range(6):
				var ab := Sprite2D.new()
				ab.name = "EnemySpaceCrystalBlade_%d" % (ai + 1)
				ab.texture = _tex["shiv"]
				ab.offset = Vector2(0.0, 448.0)  # Razor crystal tip at local (0,0)!
				ab.visible = false
				var am := _make_prism_mat(Color(0.86, 0.98, 1.0, 1.0), 1.45)
				ab.material = am
				_front_root.add_child(ab)
				_attack_blades.append({"sprite": ab, "mat": am})

		_burst_pool.clear()
		if _tex.has("burst"):
			for bi in range(6):
				var bs := Sprite2D.new()
				bs.name = "CinemaStageBurst_%d" % (bi + 1)
				bs.texture = _tex["burst"]
				bs.material = _add_mat
				bs.visible = false
				_front_root.add_child(bs)
				_burst_pool.append(bs)

		_shard_pool.clear()
		if _tex.has("shard"):
			for si in range(26):
				var sh := Sprite2D.new()
				sh.name = "CinemaStageShard_%02d" % (si + 1)
				sh.texture = _tex["shard"]
				sh.visible = false
				_front_root.add_child(sh)
				_shard_pool.append(sh)

		_petal_pool.clear()
		if _tex.has("petal"):
			for pi in range(18):
				var pt := Sprite2D.new()
				pt.name = "CinemaStagePetal_%02d" % (pi + 1)
				pt.texture = _tex["petal"]
				pt.visible = false
				_front_root.add_child(pt)
				_petal_pool.append(pt)


func set_quality_tier(tier: int) -> void:
	_quality_tier = clampi(tier, 0, 2)
	for m in [_cloak_mat, _back_wraith_veil_mat, _toxic_haze_mat]:
		if is_instance_valid(m):
			m.set_shader_parameter("u_quality_tier", _quality_tier)
	for fb in _fog_banks:
		(fb["mat"] as ShaderMaterial).set_shader_parameter("u_quality_tier", _quality_tier)


func set_extended_vfx_enabled(enabled: bool) -> void:
	_extended_vfx_enabled = enabled
	if not enabled:
		clear_active()


func set_enemy_hit_callback(cb: Callable) -> void:
	_enemy_hit_cb = cb


func _resolve_enemy_targets(target_world_positions: Array, all_enemy_world_positions: Array) -> void:
	_targets_local.clear()
	if not _active_enemy_hit_allowed:
		return  # STRICT LAW 1: Pure skill/defense/conjure/draw cards NEVER resolve enemy targets!

	var want_all := (_active_target_mode == "all_enemies")
	# Layer 3 Advisory #2: Dynamic FanOfKnives Shiv AoE fan when target_positions is empty!
	if _active_card_key == "shiv" and target_world_positions.is_empty() and not all_enemy_world_positions.is_empty():
		want_all = true

	var chosen_world: Array = []
	if want_all:
		chosen_world = all_enemy_world_positions if not all_enemy_world_positions.is_empty() else target_world_positions
	else:
		# Layer 3 Advisory #2: Single-enemy & RandomEnemy (`memento_mori`, `ricochet`) clean fallback to all_enemy[0]!
		if not target_world_positions.is_empty():
			chosen_world = [target_world_positions[0]]
		elif not all_enemy_world_positions.is_empty():
			chosen_world = [all_enemy_world_positions[0]]

	if is_instance_valid(_front_root):
		for wp in chosen_world:
			if wp is Vector2:
				_targets_local.append(_front_root.to_local(wp as Vector2))

	if _targets_local.is_empty():
		if want_all:
			_targets_local = [Vector2(1170.0, 0.0), Vector2(1585.0, 0.0), Vector2(1965.0, 0.0)]
		else:
			_targets_local = [Vector2(1170.0, 0.0)]


func _hide_all_nodes() -> void:
	for n in [_back_circle_a, _back_circle_b, _back_wraith_veil, _cloak_mesh, _shield_sprite, _toxic_haze_veil]:
		if is_instance_valid(n):
			n.visible = false
	for cr in _cast_rings:
		if is_instance_valid(cr["mesh"]):
			(cr["mesh"] as Node2D).visible = false
	for sh in _conjured_shivs:
		if is_instance_valid(sh["sprite"]):
			(sh["sprite"] as Node2D).visible = false
		if is_instance_valid(sh["glint"]):
			(sh["glint"] as Node2D).visible = false
	for fb in _fog_banks:
		if is_instance_valid(fb["sprite"]):
			(fb["sprite"] as Node2D).visible = false
	for ab in _attack_blades:
		if is_instance_valid(ab["sprite"]):
			(ab["sprite"] as Node2D).visible = false
	for bs in _burst_pool:
		if is_instance_valid(bs):
			bs.visible = false
	for sh in _shard_pool:
		if is_instance_valid(sh):
			sh.visible = false
	for pt in _petal_pool:
		if is_instance_valid(pt):
			pt.visible = false


func clear_active() -> void:
	_active_card_key = ""
	_active_anim = ""
	_active_mode = ""
	_elapsed_sec = 0.0
	_duration_sec = 0.0
	_hit_fired.clear()
	_hide_all_nodes()
	for cv in [_back_canvas, _zone_b_canvas, _front_canvas]:
		if is_instance_valid(cv):
			cv.queue_redraw()


func _select_visual_mode() -> String:
	if _active_anim == "card_grand_finale":
		return "grand_finale"
	if _active_card_key == "serpent_form" or _active_anim == "card_serpent_form":
		return "serpent_form"
	if _active_card_key == "wraith_form" or _active_anim == "card_wraith_form":
		return "wraith_form"
	if _active_card_key == "cloak_and_dagger" or _active_anim == "card_cloak_and_dagger":
		return "cloak_and_dagger"
	if _active_card_key == "noxious_fumes" or _active_anim == "card_noxious_fumes":
		return "noxious_fumes"
	# Layer 3 Advisory #3: flanking is strictly a single-target golden reticle (0 poison fog!)
	if _active_card_key == "flanking" or _active_anim == "card_flanking":
		return "flanking_reticle"
	if _active_enemy_hit_allowed:
		if POISON_ENEMY_CARDS.has(_active_card_key):
			return "poison_aoe" if _active_target_mode == "all_enemies" else "poison_single"
		return "attack_enemies"
	# STRICT PURE SELF / DEFENSE / CONJURE / DRAW / POWER CARDS (enemy_hit_count == 0!)
	if SHIELD_CARDS.has(_active_card_key):
		return "self_shield"
	if CLOAK_STEALTH_CARDS.has(_active_card_key):
		return "self_stealth_cloak"
	if CONJURE_SHIV_COUNTS.has(_active_card_key) or _active_class == "skill_conjure_shiv":
		return "self_conjure_shivs"
	if _active_class == "skill_draw_cycle":
		return "self_draw_cycle"
	return "self_power_buff"


func trigger_for_route(route_info: Dictionary, target_world_positions: Array = [], all_enemy_world_positions: Array = [], use_fullscreen_finale: bool = true) -> void:
	clear_active()
	if not _extended_vfx_enabled:
		return
	_active_card_key = str(route_info.get("card_key", "")).strip_edges().to_lower()
	_active_anim = str(route_info.get("anim", "")).strip_edges()
	_active_rim = str(route_info.get("rim", "cyan")).strip_edges().to_lower()
	_active_tier = str(route_info.get("luxury_tier", "tier_b")).strip_edges().to_lower()
	_active_class = str(route_info.get("mechanic_boundary_class", "skill_power_buff")).strip_edges().to_lower()
	_active_enemy_hit_allowed = bool(route_info.get("enemy_hit_allowed", false))
	_active_target_mode = str(route_info.get("target_mode", "none")).strip_edges().to_lower()
	if _active_anim == "":
		return
	_duration_sec = float(ANIM_DURATIONS.get(_active_anim, 1.25))
	_elapsed_sec = 0.0
	_use_fullscreen_finale = use_fullscreen_finale
	_cloak_peak_visibility = 0.0
	_shiv_conjure_peak_count = 0
	_effect_enemy_hit_count = 0
	_noxious_fog_peak_alpha = 0.0
	_shield_visible_ever = false
	_active_mode = _select_visual_mode()
	_resolve_enemy_targets(target_world_positions, all_enemy_world_positions)

	if _active_mode == "serpent_form" and is_instance_valid(_auras_ctrl) and _auras_ctrl.has_method("trigger_serpent_cast_flare"):
		_auras_ctrl.call("trigger_serpent_cast_flare")
	_update_nodes_for_time()


func trigger_for_animation(anim_name: String, target_world_positions: Array = [], use_fullscreen_finale: bool = true) -> void:
	var fallback_card := anim_name.substr(5) if anim_name.begins_with("card_") else anim_name
	var hit_ok := (anim_name in ["card_grand_finale", "card_noxious_fumes", "card_strike", "card_shiv", "card_neutralize", "card_deadly_poison", "attack"])
	var tmode := "all_enemies" if anim_name in ["card_grand_finale", "card_noxious_fumes"] else ("single_enemy" if hit_ok else "none")
	trigger_for_route({
		"card_key": fallback_card, "anim": anim_name, "rim": "cyan",
		"luxury_tier": "tier_s" if anim_name in ["card_serpent_form", "card_wraith_form", "card_noxious_fumes", "card_cloak_and_dagger", "card_grand_finale"] else "tier_b",
		"mechanic_boundary_class": "attack_single" if hit_ok else "skill_power_buff",
		"enemy_hit_allowed": hit_ok, "target_mode": tmode,
	}, target_world_positions, target_world_positions, use_fullscreen_finale)


func update_stage_vfx(dt: float) -> void:
	if _active_mode == "":
		return
	_elapsed_sec += dt
	if _elapsed_sec >= _duration_sec:
		clear_active()
		return
	_update_nodes_for_time()


func _fire_hit_once(key: String, enemy_idx: int, tint_name: String) -> void:
	if not _active_enemy_hit_allowed:
		return  # Double safety lock: Law 1 can NEVER fire enemy hits on pure skills!
	if _hit_fired.has(key):
		return
	_hit_fired[key] = true
	_effect_enemy_hit_count += 1
	if _enemy_hit_cb.is_valid():
		_enemy_hit_cb.call(enemy_idx, tint_name)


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


func _rim_tint_color() -> Color:
	match _active_rim:
		"emerald":   return Color(0.24, 0.98, 0.70, 1.0)
		"gold":      return Color(1.00, 0.90, 0.56, 1.0)
		"prismatic": return Color(0.84, 0.62, 1.00, 1.0)
		_:           return Color(0.32, 0.97, 1.00, 1.0)


func _update_nodes_for_time() -> void:
	_hide_all_nodes()
	if _quality_tier <= 0 or not _extended_vfx_enabled:
		return
	var t := _elapsed_sec
	match _active_mode:
		"serpent_form":       _update_serpent_cast(t)
		"wraith_form":        _update_wraith_cast(t)
		"noxious_fumes":      _update_noxious_halfscreen_fog(t)
		"cloak_and_dagger":   _update_cloak_and_dagger_pure_skill(t)
		"grand_finale":
			if not _use_fullscreen_finale:
				_update_grand_finale_local_fallback(t)
		"self_shield":        _update_self_shield(t)
		"self_stealth_cloak": _update_self_stealth_cloak(t)
		"self_conjure_shivs": _update_self_conjure_shivs(t)
		"self_draw_cycle":    _update_self_draw_cycle(t)
		"self_power_buff":    _update_self_power_buff(t)
		"poison_aoe":         _update_noxious_halfscreen_fog(t)
		"poison_single":      _update_poison_single(t)
		"flanking_reticle":   _update_flanking_reticle(t)
		"attack_enemies":     _update_attack_enemies(t)
	for cv in [_back_canvas, _zone_b_canvas, _front_canvas]:
		if is_instance_valid(cv):
			cv.queue_redraw()


# --- LOCKED v2.2 #01 SERPENT FORM ---
func _update_serpent_cast(t: float) -> void:
	var a := _env_alpha(t, 0.22, 0.42, 1.15, 1.58)
	if is_instance_valid(_back_circle_a):
		_back_circle_a.visible = (a > 0.005)
		if _back_circle_a.visible:
			_back_circle_a.position = Vector2(20.0, -540.0)
			var sc := lerpf(0.35, 0.78, 1.0 - pow(1.0 - clampf((t - 0.22) / 0.45, 0.0, 1.0), 2.4))
			_back_circle_a.scale = Vector2(sc, sc)
			_back_circle_a.rotation = t * 0.72
			_back_circle_mat_a.set_shader_parameter("u_time", t)
			_back_circle_mat_a.set_shader_parameter("u_tint_color", Color(0.72, 0.96, 1.0, 0.84))
			_back_circle_mat_a.set_shader_parameter("u_alpha_scale", a * 0.78)
	for ri in range(_cast_rings.size()):
		var t0 := 0.34 + float(ri) * 0.16
		var ru := clampf((t - t0) / 0.85, 0.0, 1.0)
		var show_r := (t >= t0 and t <= t0 + 0.85)
		var rm: MeshInstance2D = _cast_rings[ri]["mesh"]
		var rmat: ShaderMaterial = _cast_rings[ri]["mat"]
		rm.visible = show_r
		if show_r:
			rm.position = Vector2(14.0, -555.0)
			rmat.set_shader_parameter("u_time", t + float(ri) * 0.6)
			rmat.set_shader_parameter("u_progress", 1.0 - pow(1.0 - ru, 2.0))
			rmat.set_shader_parameter("u_alpha_scale", sin(ru * PI) * 0.78)


# --- LOCKED v2.2 #02 WRAITH FORM ---
func _update_wraith_cast(t: float) -> void:
	var a := _env_alpha(t, 0.24, 0.44, 1.12, 1.54)
	var g := 1.0 - pow(1.0 - clampf((t - 0.24) / 0.42, 0.0, 1.0), 2.3)
	if is_instance_valid(_back_wraith_veil) and is_instance_valid(_back_wraith_veil_mat):
		_back_wraith_veil.visible = (a > 0.005)
		if _back_wraith_veil.visible:
			_back_wraith_veil.scale = Vector2(lerpf(0.65, 1.15, g), lerpf(0.65, 1.15, g))
			_back_wraith_veil_mat.set_shader_parameter("u_time", t)
			_back_wraith_veil_mat.set_shader_parameter("u_alpha_scale", a * 0.90)
	if is_instance_valid(_back_circle_a):
		_back_circle_a.visible = (a > 0.005)
		if _back_circle_a.visible:
			_back_circle_a.position = Vector2(24.0, -515.0)
			var sc := lerpf(0.28, 0.84, g)
			_back_circle_a.scale = Vector2(sc, sc)
			_back_circle_a.rotation = t * 0.50
			_back_circle_mat_a.set_shader_parameter("u_time", t)
			_back_circle_mat_a.set_shader_parameter("u_tint_color", Color(0.66, 0.96, 1.0, 0.90))
			_back_circle_mat_a.set_shader_parameter("u_alpha_scale", a * 0.85)
	if is_instance_valid(_back_circle_b):
		_back_circle_b.visible = (a > 0.005)
		if _back_circle_b.visible:
			_back_circle_b.position = Vector2(24.0, -515.0)
			var sc := lerpf(0.20, 0.56, g)
			_back_circle_b.scale = Vector2(sc, sc)
			_back_circle_b.rotation = -t * 0.72
			_back_circle_mat_b.set_shader_parameter("u_time", t)
			_back_circle_mat_b.set_shader_parameter("u_tint_color", Color(0.96, 0.72, 1.0, 0.86))
			_back_circle_mat_b.set_shader_parameter("u_alpha_scale", a * 0.80)


# --- LOCKED v2.2 #03 NOXIOUS FUMES + POISON AoE ROLLING HAZY MIST (peak alpha <= 0.50, 0 hose!) ---
func _update_noxious_halfscreen_fog(t: float) -> void:
	if _targets_local.is_empty():
		return
	var n_t := _targets_local.size()
	var tgt0: Vector2 = _targets_local[0]
	var tgt1: Vector2 = _targets_local[mini(1, n_t - 1)]
	var tgt2: Vector2 = _targets_local[mini(2, n_t - 1)]
	var dur := maxf(0.95, _duration_sec)
	var u_scale := dur / 1.45

	var veil_a := _env_alpha(t, 0.20 * u_scale, 0.42 * u_scale, 1.00 * u_scale, dur - 0.03)
	if is_instance_valid(_toxic_haze_veil) and is_instance_valid(_toxic_haze_mat):
		_toxic_haze_veil.visible = (veil_a > 0.005)
		if _toxic_haze_veil.visible:
			var vu := 1.0 - pow(1.0 - clampf((t - 0.20 * u_scale) / (0.48 * u_scale), 0.0, 1.0), 2.2)
			_toxic_haze_veil.position = Vector2(lerpf(760.0, (tgt0.x + tgt2.x) * 0.50, vu), -395.0)
			_toxic_haze_veil.scale = Vector2(lerpf(0.55, 1.08, vu), lerpf(0.75, 1.06, vu))
			_toxic_haze_mat.set_shader_parameter("u_time", t)
			_toxic_haze_mat.set_shader_parameter("u_alpha_scale", veil_a * 0.30)

	var bank_cfgs := [
		{"t0": 0.22, "x_start": 340.0, "x_end": tgt0.x - 160.0, "y": -370.0, "sx": 1.38, "sy": 1.54, "cap": 0.46},
		{"t0": 0.28, "x_start": 520.0, "x_end": tgt0.x + 210.0, "y": -445.0, "sx": 1.50, "sy": 1.66, "cap": 0.48},
		{"t0": 0.36, "x_start": 740.0, "x_end": tgt1.x + 160.0, "y": -410.0, "sx": 1.52, "sy": 1.64, "cap": 0.46},
		{"t0": 0.42, "x_start": 940.0, "x_end": tgt2.x + 120.0, "y": -385.0, "sx": 1.48, "sy": 1.58, "cap": 0.44},
		{"t0": 0.26, "x_start": 440.0, "x_end": tgt1.x - 80.0,  "y": -295.0, "sx": 1.34, "sy": 1.18, "cap": 0.36},
		{"t0": 0.38, "x_start": 780.0, "x_end": tgt2.x + 80.0,  "y": -280.0, "sx": 1.32, "sy": 1.16, "cap": 0.34},
	]
	for bi in range(mini(_fog_banks.size(), bank_cfgs.size())):
		var fb: Dictionary = _fog_banks[bi]
		var cfg: Dictionary = bank_cfgs[bi]
		var sp: Sprite2D = fb["sprite"]
		var fm: ShaderMaterial = fb["mat"]
		var t0 := float(cfg["t0"]) * u_scale
		var a := _env_alpha(t, t0, t0 + 0.16 * u_scale, 0.98 * u_scale, dur - 0.04)
		sp.visible = (a > 0.005)
		if not sp.visible:
			continue
		var ease_u := 1.0 - pow(1.0 - clampf((t - t0) / (0.46 * u_scale), 0.0, 1.0), 2.3)
		sp.position = Vector2(lerpf(float(cfg["x_start"]), float(cfg["x_end"]), ease_u), float(cfg["y"]) + sin(t * 2.8 + float(bi) * 1.4) * 18.0)
		sp.scale = Vector2(lerpf(float(cfg["sx"]) * 0.55, float(cfg["sx"]), ease_u), lerpf(float(cfg["sy"]) * 0.55, float(cfg["sy"]), ease_u))
		var eff_alpha := a * float(cfg["cap"])
		_noxious_fog_peak_alpha = maxf(_noxious_fog_peak_alpha, eff_alpha)
		fm.set_shader_parameter("u_time", t + float(bi) * 0.7)
		fm.set_shader_parameter("u_alpha_scale", eff_alpha)

	for ei in range(n_t):
		var t_hit := (0.42 + float(ei) * 0.09) * u_scale
		if t >= t_hit:
			_fire_hit_once("nox_e%d" % ei, ei, "emerald" if ei % 2 == 0 else "violet")


# --- SINGLE-TARGET HAZY POISON MIST (`malaise`, `deadly_poison`, `poisoned_stab`, `bubble_bubble`, `snakebite`) ---
func _update_poison_single(t: float) -> void:
	if _targets_local.is_empty():
		return
	var tgt: Vector2 = _targets_local[0]
	var dur := maxf(0.85, _duration_sec)
	var a := _env_alpha(t, dur * 0.22, dur * 0.38, dur * 0.74, dur - 0.04)
	if is_instance_valid(_toxic_haze_veil) and is_instance_valid(_toxic_haze_mat):
		_toxic_haze_veil.visible = (a > 0.005)
		if _toxic_haze_veil.visible:
			_toxic_haze_veil.position = tgt + Vector2(0.0, -320.0)
			_toxic_haze_veil.scale = Vector2(0.42, 0.62)
			_toxic_haze_mat.set_shader_parameter("u_time", t)
			_toxic_haze_mat.set_shader_parameter("u_alpha_scale", a * 0.28)
	for bi in range(mini(2, _fog_banks.size())):
		var fb: Dictionary = _fog_banks[bi]
		var sp: Sprite2D = fb["sprite"]
		var fm: ShaderMaterial = fb["mat"]
		sp.visible = (a > 0.005)
		if sp.visible:
			var sc := 0.88 if bi == 0 else 0.72
			sp.position = tgt + Vector2(float(bi) * 45.0 - 20.0, -290.0 - float(bi) * 85.0)
			sp.scale = Vector2(sc, sc * 1.08)
			var ea := a * (0.46 if bi == 0 else 0.40)
			_noxious_fog_peak_alpha = maxf(_noxious_fog_peak_alpha, ea)
			fm.set_shader_parameter("u_time", t + float(bi))
			fm.set_shader_parameter("u_alpha_scale", ea)
	if t >= dur * 0.40:
		_fire_hit_once("ps_e0", 0, "emerald")


# --- LAYER 3 ADVISORY #3: FLANKING SINGLE-TARGET GOLDEN RETICLE (0 POISON FOG!) ---
func _update_flanking_reticle(t: float) -> void:
	if _targets_local.is_empty():
		return
	var tgt: Vector2 = _targets_local[0]
	var dur := maxf(0.95, _duration_sec)
	var ba := _env_alpha(t, dur * 0.28, dur * 0.40, dur * 0.72, dur - 0.06)
	if _burst_pool.size() > 0:
		var bs := _burst_pool[0]
		bs.visible = (ba > 0.005)
		if bs.visible:
			bs.position = tgt + Vector2(0.0, -275.0)
			var sc := lerpf(0.36, 0.96, clampf((t - dur * 0.28) / (dur * 0.28), 0.0, 1.0))
			bs.scale = Vector2(sc, sc)
			bs.rotation = t * 1.8
			bs.modulate = Color(1.40, 1.16, 0.56, ba)
	if t >= dur * 0.42:
		_fire_hit_once("flank_e0", 0, "gold")


# --- LOCKED v2.2 #04 CLOAK & DAGGER PURE SKILL (`enemy_hit_count == 0`, NEVER SHIELD!) ---
func _update_cloak_and_dagger_pure_skill(t: float) -> void:
	var cloak_a := _env_alpha(t, 0.08, 0.16, 0.96, 1.12)
	var rev_u := clampf((t - 0.08) / 0.24, 0.0, 1.0)
	var diss_u := clampf((t - 0.78) / 0.30, 0.0, 1.0)
	_cloak_peak_visibility = maxf(_cloak_peak_visibility, cloak_a * rev_u * (1.0 - diss_u))
	if is_instance_valid(_cloak_mesh) and is_instance_valid(_cloak_mat):
		_cloak_mesh.visible = (cloak_a > 0.005 and diss_u < 0.995)
		if _cloak_mesh.visible:
			var sc := lerpf(0.86, 1.02, 1.0 - pow(1.0 - rev_u, 2.4))
			_cloak_mesh.position = Vector2(46.0 - 20.0 * (1.0 - rev_u), -420.0 + sin(t * 4.5) * 6.0)
			_cloak_mesh.scale = Vector2(sc, sc)
			_cloak_mat.set_shader_parameter("u_time", t)
			_cloak_mat.set_shader_parameter("u_reveal", 1.0 - pow(1.0 - rev_u, 2.2))
			_cloak_mat.set_shader_parameter("u_dissolve", diss_u)
			_cloak_mat.set_shader_parameter("u_alpha_scale", cloak_a * 0.96)

	var sh_a := _env_alpha(t, 0.76, 0.84, 1.08, 1.38)
	var sh_lim := mini(22, _shard_pool.size()) if _quality_tier >= 2 else mini(10, _shard_pool.size())
	for si in range(sh_lim):
		var sh := _shard_pool[si]
		sh.visible = (sh_a > 0.005)
		if sh.visible:
			var su := clampf((t - 0.76) / 0.62, 0.0, 1.0)
			var ang := float(si) * TAU / float(sh_lim) + 0.25
			var rad := lerpf(85.0, 380.0 + float(si % 4) * 65.0, 1.0 - pow(1.0 - su, 2.2))
			sh.position = Vector2(40.0, -430.0) + Vector2(cos(ang) * rad * 1.15, sin(ang) * rad * 0.85 - su * 60.0)
			sh.rotation = ang + t * (4.5 if si % 2 == 0 else -4.2)
			var sc := (0.16 + float(si % 3) * 0.055) * (1.0 - su * 0.35)
			sh.scale = Vector2(sc, sc)
			sh.modulate = Color(0.32, 0.98, 1.0, sh_a) if si % 2 == 0 else Color(0.84, 0.52, 1.0, sh_a)

	var shiv_cfgs := [
		{"t0": 0.82, "base": Vector2(-215.0, -395.0), "rot": -0.34},
		{"t0": 0.87, "base": Vector2(265.0, -425.0),  "rot":  0.38},
	]
	_update_conjured_shiv_list(t, shiv_cfgs, 1.28, 1.48, 0.36)


func _update_conjured_shiv_list(t: float, shiv_cfgs: Array, t_hold_end: float, t_end: float, max_sc: float) -> void:
	var cur_vis := 0
	for si in range(mini(_conjured_shivs.size(), shiv_cfgs.size())):
		var sd: Dictionary = _conjured_shivs[si]
		var cfg: Dictionary = shiv_cfgs[si]
		var sp: Sprite2D = sd["sprite"]
		var smat: ShaderMaterial = sd["mat"]
		var glint: Sprite2D = sd["glint"]
		var t0 := float(cfg["t0"])
		var sa := _env_alpha(t, t0, t0 + 0.12, t_hold_end, t_end)
		sp.visible = (sa > 0.005)
		if sp.visible:
			cur_vis += 1
			var pop_e := 1.0 - pow(1.0 - clampf((t - t0) / 0.16, 0.0, 1.0), 3.0)
			var bob := sin((t - t0) * 6.0 + float(si) * 1.8) * 14.0
			sp.position = (cfg["base"] as Vector2) + Vector2(0.0, lerpf(42.0, 0.0, pop_e) + bob)
			sp.rotation = float(cfg["rot"]) + sin((t - t0) * 4.2 + float(si)) * 0.06
			var sc := lerpf(0.14, max_sc, pop_e)
			sp.scale = Vector2(sc, sc)
			smat.set_shader_parameter("u_time", t)
			smat.set_shader_parameter("u_alpha_scale", sa)
			if is_instance_valid(glint):
				var ga := _env_alpha(t, t0, t0 + 0.06, t0 + 0.18, t0 + 0.42)
				glint.visible = (ga > 0.005)
				if glint.visible:
					glint.position = sp.position + Vector2(0.0, -440.0 * sc).rotated(sp.rotation)
					var gsc := lerpf(0.18, 0.56, sin(clampf((t - t0) / 0.42, 0.0, 1.0) * PI))
					glint.scale = Vector2(gsc, gsc)
					glint.rotation = t * 2.2
					glint.modulate = Color(0.84, 0.99, 1.0, ga)
	_shiv_conjure_peak_count = maxi(_shiv_conjure_peak_count, cur_vis)


# --- PURE SELF SHIELD CARDS (`vfx_hd_03_star_prism_shield.png`, enemy_hit == 0!) ---
func _update_self_shield(t: float) -> void:
	var dur := maxf(0.85, _duration_sec)
	var sa := _env_alpha(t, dur * 0.14, dur * 0.28, dur * 0.74, dur - 0.04)
	if is_instance_valid(_shield_sprite) and is_instance_valid(_shield_mat):
		_shield_sprite.visible = (sa > 0.005)
		if _shield_sprite.visible:
			_shield_visible_ever = true
			var u := clampf((t - dur * 0.14) / (dur * 0.24), 0.0, 1.0)
			var sc := lerpf(0.36, 0.72 if _active_tier != "tier_b" else 0.64, 1.0 - pow(1.0 - u, 2.6))
			_shield_sprite.position = Vector2(248.0, -455.0 + sin(t * 5.0) * 6.0)
			_shield_sprite.scale = Vector2(sc * 0.72, sc)
			_shield_mat.set_shader_parameter("u_time", t)
			_shield_mat.set_shader_parameter("u_tint_color", _rim_tint_color().lerp(Color.WHITE, 0.45))
			_shield_mat.set_shader_parameter("u_alpha_scale", sa * 0.94)


# --- PURE SELF STEALTH CLOAK CARDS (`shadowmeld`, `shadow_step`, `sneaky`, `backflip`, enemy_hit == 0!) ---
func _update_self_stealth_cloak(t: float) -> void:
	var dur := maxf(0.90, _duration_sec)
	var ca := _env_alpha(t, dur * 0.12, dur * 0.28, dur * 0.72, dur - 0.05)
	var rev_u := clampf((t - dur * 0.12) / (dur * 0.24), 0.0, 1.0)
	var diss_u := clampf((t - dur * 0.64) / (dur * 0.32), 0.0, 1.0)
	if is_instance_valid(_cloak_mesh) and is_instance_valid(_cloak_mat):
		_cloak_mesh.visible = (ca > 0.005 and diss_u < 0.995)
		if _cloak_mesh.visible:
			_cloak_mesh.position = Vector2(36.0, -420.0)
			_cloak_mesh.scale = Vector2(0.88, 0.88)
			_cloak_mat.set_shader_parameter("u_time", t)
			_cloak_mat.set_shader_parameter("u_reveal", rev_u)
			_cloak_mat.set_shader_parameter("u_dissolve", diss_u)
			_cloak_mat.set_shader_parameter("u_alpha_scale", ca * 0.46)


# --- PURE SELF SHIV CONJURE CARDS (`fan_of_knives`, `storm_of_steel`, `blade_of_ink`, `infinite_blades`, `hidden_daggers`, `blade_dance`..., enemy_hit == 0!) ---
func _update_self_conjure_shivs(t: float) -> void:
	var dur := maxf(0.95, _duration_sec)
	var cnt := int(CONJURE_SHIV_COUNTS.get(_active_card_key, 2))
	var presets := [
		{"t0": dur * 0.28, "base": Vector2(-215.0, -415.0), "rot": -0.34},
		{"t0": dur * 0.33, "base": Vector2( 255.0, -435.0), "rot":  0.38},
		{"t0": dur * 0.38, "base": Vector2(  22.0, -760.0), "rot":  0.08},
		{"t0": dur * 0.42, "base": Vector2(-150.0, -680.0), "rot": -0.22},
		{"t0": dur * 0.46, "base": Vector2( 185.0, -695.0), "rot":  0.26},
	]
	_update_conjured_shiv_list(t, presets.slice(0, mini(cnt, presets.size())), dur * 0.82, dur - 0.04, 0.34 if _active_tier == "tier_s" else 0.29)


# --- PURE SELF DRAW / CYCLE CARDS (`nightmare`, `adrenaline`, `tools_of_the_trade`, `prepared`, `acrobatics`..., enemy_hit == 0!) ---
func _update_self_draw_cycle(t: float) -> void:
	var dur := maxf(0.90, _duration_sec)
	var a := _env_alpha(t, dur * 0.16, dur * 0.34, dur * 0.74, dur - 0.04)
	if _active_card_key == "nightmare" and is_instance_valid(_back_wraith_veil) and is_instance_valid(_back_wraith_veil_mat):
		_back_wraith_veil.visible = (a > 0.005)
		if _back_wraith_veil.visible:
			_back_wraith_veil.scale = Vector2(0.92, 0.92)
			_back_wraith_veil_mat.set_shader_parameter("u_time", t)
			_back_wraith_veil_mat.set_shader_parameter("u_alpha_scale", a * 0.48)
	if is_instance_valid(_back_circle_a):
		_back_circle_a.visible = (a > 0.005)
		if _back_circle_a.visible:
			_back_circle_a.position = Vector2(20.0, -490.0)
			var sc := lerpf(0.24, 0.62 if _active_tier == "tier_s" else 0.48, clampf((t - dur * 0.16) / (dur * 0.30), 0.0, 1.0))
			_back_circle_a.scale = Vector2(sc, sc)
			_back_circle_a.rotation = t * 0.85
			_back_circle_mat_a.set_shader_parameter("u_time", t)
			_back_circle_mat_a.set_shader_parameter("u_tint_color", _rim_tint_color())
			_back_circle_mat_a.set_shader_parameter("u_alpha_scale", a * 0.68)


# --- PURE SELF POWER / BUFF CARDS (`bullet_time`, `burst`, `well_laid_plans`, `envenom`, `abrasive`, `footwork`, `master_planner`, `tracking`, `afterimage`..., enemy_hit == 0!) ---
func _update_self_power_buff(t: float) -> void:
	var dur := maxf(0.90, _duration_sec)
	var a := _env_alpha(t, dur * 0.16, dur * 0.34, dur * 0.74, dur - 0.04)
	if is_instance_valid(_back_circle_a):
		_back_circle_a.visible = (a > 0.005)
		if _back_circle_a.visible:
			_back_circle_a.position = Vector2(18.0, -520.0)
			var sc := lerpf(0.26, 0.68 if _active_tier == "tier_s" else 0.52, clampf((t - dur * 0.16) / (dur * 0.32), 0.0, 1.0))
			_back_circle_a.scale = Vector2(sc, sc)
			_back_circle_a.rotation = t * (0.16 if _active_card_key == "bullet_time" else 0.65)
			_back_circle_mat_a.set_shader_parameter("u_time", t)
			_back_circle_mat_a.set_shader_parameter("u_tint_color", _rim_tint_color())
			_back_circle_mat_a.set_shader_parameter("u_alpha_scale", a * (0.72 if _active_tier == "tier_s" else 0.56))
	if _active_tier != "tier_b" and _cast_rings.size() > 0:
		var rm: MeshInstance2D = _cast_rings[0]["mesh"]
		var rmat: ShaderMaterial = _cast_rings[0]["mat"]
		var ru := clampf((t - dur * 0.22) / (dur * 0.58), 0.0, 1.0)
		rm.visible = (t >= dur * 0.22 and t <= dur * 0.80)
		if rm.visible:
			rm.position = Vector2(18.0, -520.0)
			rmat.set_shader_parameter("u_time", t)
			rmat.set_shader_parameter("u_progress", 1.0 - pow(1.0 - ru, 2.0))
			rmat.set_shader_parameter("u_alpha_scale", sin(ru * PI) * 0.64)


# --- SINGLE & AoE ENEMY ATTACKS (`suppress`, `the_hunt`, `knife_trap`, `assassinate`, `murder`, `leg_sweep`, `leading_strike`, `shiv`, `strike_silent`, `memento_mori`, `ricochet`, `dagger_spray`...) ---
func _update_attack_enemies(t: float) -> void:
	if _targets_local.is_empty():
		return
	var dur := maxf(0.80, _duration_sec)
	var n_t := _targets_local.size()
	var tint := _rim_tint_color()
	var is_heavy := (_active_tier != "tier_b")

	# Dual-purpose attack+block cards (`leg_sweep`, `dash`) ALSO pop crisp `vfx_hd_03` shield on recovery!
	if SHIELD_CARDS.has(_active_card_key):
		var sh_a := _env_alpha(t, dur * 0.46, dur * 0.58, dur * 0.80, dur - 0.04)
		if is_instance_valid(_shield_sprite) and is_instance_valid(_shield_mat):
			_shield_sprite.visible = (sh_a > 0.005)
			if _shield_sprite.visible:
				_shield_visible_ever = true
				_shield_sprite.position = Vector2(215.0, -455.0)
				_shield_sprite.scale = Vector2(0.32, 0.52)
				_shield_mat.set_shader_parameter("u_time", t)
				_shield_mat.set_shader_parameter("u_tint_color", Color(1.0, 0.92, 0.62, 1.0))
				_shield_mat.set_shader_parameter("u_alpha_scale", sh_a * 0.86)

	for ei in range(mini(n_t, _burst_pool.size())):
		var tgt: Vector2 = _targets_local[ei]
		var t_strike := dur * 0.30 + float(ei) * 0.07
		var t_imp := t_strike + 0.16

		# Independent enemy-space diagonal crystal blade plunge (ZERO torso-attached ribbons!)
		if ei < _attack_blades.size():
			var ab_d: Dictionary = _attack_blades[ei]
			var sp: Sprite2D = ab_d["sprite"]
			var sm: ShaderMaterial = ab_d["mat"]
			var ba := _env_alpha(t, t_strike, t_strike + 0.04, t_imp + 0.10, t_imp + 0.24)
			sp.visible = (ba > 0.005)
			if sp.visible:
				var fu := clampf((t - t_strike) / 0.16, 0.0, 1.0)
				var ang := deg_to_rad(52.0 if ei % 2 == 0 else 44.0)
				var dir := Vector2(cos(ang), sin(ang))
				var land := tgt + Vector2(0.0, -245.0)
				var start_p := land - dir * 480.0
				sp.position = start_p.lerp(land, fu * fu)
				sp.rotation = ang + PI * 0.5
				var sc := 0.44 if is_heavy else 0.36
				sp.scale = Vector2(sc * 0.85, sc * (1.35 if fu < 1.0 else 1.0))
				sm.set_shader_parameter("u_time", t)
				sm.set_shader_parameter("u_tint_color", tint.lerp(Color.WHITE, 0.4))
				sm.set_shader_parameter("u_alpha_scale", ba)

		# Blazing `vfx_hd_08a` cross-slash starburst directly on target!
		var bs := _burst_pool[ei]
		var burst_a := _env_alpha(t, t_imp - 0.02, t_imp + 0.04, t_imp + 0.18, t_imp + 0.40)
		bs.visible = (burst_a > 0.005)
		if bs.visible:
			var bu := clampf((t - (t_imp - 0.02)) / 0.42, 0.0, 1.0)
			bs.position = tgt + Vector2(0.0, -275.0)
			var sc := lerpf(0.36, 1.12 if is_heavy else 0.82, 1.0 - pow(1.0 - bu, 2.4))
			bs.scale = Vector2(sc, sc)
			bs.rotation = float(ei) * 0.7 + bu * 0.9
			bs.modulate = Color(minf(1.5, tint.r * 1.35 + 0.22), minf(1.5, tint.g * 1.35 + 0.22), minf(1.5, tint.b * 1.35 + 0.22), burst_a)

		if t >= t_imp:
			_fire_hit_once("atk_e%d" % ei, ei, _active_rim if _active_rim in ["cyan", "gold", "emerald"] else "violet")

	# Bursting prism shards at primary enemy impact
	var sh_t0 := dur * 0.42
	var sh_a := _env_alpha(t, sh_t0, sh_t0 + 0.06, sh_t0 + 0.24, sh_t0 + 0.46)
	var sh_n := mini(12 if is_heavy else 6, _shard_pool.size())
	var tgt0: Vector2 = _targets_local[0] + Vector2(0.0, -275.0)
	for si in range(sh_n):
		var sh := _shard_pool[si]
		sh.visible = (sh_a > 0.005)
		if sh.visible:
			var su := clampf((t - sh_t0) / 0.46, 0.0, 1.0)
			var ang := float(si) * TAU / float(sh_n) + 0.3
			var rad := lerpf(24.0, 265.0, 1.0 - pow(1.0 - su, 2.2))
			sh.position = tgt0 + Vector2(cos(ang) * rad, sin(ang) * rad * 0.85)
			sh.rotation = ang + t * 5.0
			var sc := 0.22 * (1.0 - su * 0.35)
			sh.scale = Vector2(sc, sc)
			sh.modulate = Color(tint.r, tint.g, tint.b, sh_a)


# --- GRAND FINALE LOCAL FALLBACK (when EnableFullScreenFinisherEffects == false) ---
func _update_grand_finale_local_fallback(t: float) -> void:
	var n_t := _targets_local.size()
	var a := _env_alpha(t, 0.60, 0.85, 1.65, 2.20)
	if is_instance_valid(_back_circle_a):
		_back_circle_a.visible = (a > 0.005)
		if _back_circle_a.visible:
			_back_circle_a.position = Vector2(120.0, -560.0)
			_back_circle_a.scale = Vector2(0.75, 0.75)
			_back_circle_a.rotation = t * 0.75
			_back_circle_mat_a.set_shader_parameter("u_time", t)
			_back_circle_mat_a.set_shader_parameter("u_tint_color", Color(0.95, 0.88, 1.0, 0.90))
			_back_circle_mat_a.set_shader_parameter("u_alpha_scale", a * 0.82)
	if t >= 0.98:
		for ei in range(n_t):
			_fire_hit_once("gf_loc_%d" % ei, ei, "gold")
	var b_a := _env_alpha(t, 0.96, 1.08, 1.38, 1.72)
	for ei in range(mini(n_t, _burst_pool.size())):
		var bs := _burst_pool[ei]
		bs.visible = (b_a > 0.005)
		if bs.visible:
			bs.position = _targets_local[ei] + Vector2(0.0, -280.0)
			var sc := lerpf(0.42, 1.28, clampf((t - 0.96) / 0.45, 0.0, 1.0))
			bs.scale = Vector2(sc, sc)
			bs.rotation = t * 1.4 + float(ei)
			bs.modulate = Color(1.0, 0.92, 0.62, b_a)
	for pi in range(_petal_pool.size()):
		var pt := _petal_pool[pi]
		pt.visible = (a > 0.005)
		if pt.visible:
			pt.position = Vector2(lerpf(-120.0, 2100.0, float(pi) / float(_petal_pool.size())) + sin(t * 2.5 + float(pi)) * 75.0, -900.0 + fmod(t * 360.0 + float(pi) * 110.0, 960.0))
			pt.rotation = t * 3.0 + float(pi)
			pt.scale = Vector2(0.28, 0.28)
			pt.modulate = Color(1.0, 0.96, 0.94, a * 0.90)


func _draw_stage_canvas(c: CinemaStageCanvas, layer_id: String) -> void:
	if _active_mode == "" or _quality_tier <= 0 or not _extended_vfx_enabled:
		return
	var t := _elapsed_sec
	var dur := maxf(0.80, _duration_sec)
	if _active_mode == "cloak_and_dagger" and layer_id == "zone_b":
		var ba := _env_alpha(t, 0.20, 0.34, 0.72, 0.92)
		if ba > 0.005:
			var center := Vector2(46.0, -425.0)
			var pulse := 1.0 + 0.04 * sin(t * 8.0)
			var rx := 265.0 * pulse
			var ry := 345.0 * pulse
			var pts := PackedVector2Array([
				center + Vector2(0.0, -ry), center + Vector2(rx, -ry * 0.36),
				center + Vector2(rx * 0.88, ry * 0.48), center + Vector2(0.0, ry),
				center + Vector2(-rx * 0.88, ry * 0.48), center + Vector2(-rx, -ry * 0.36),
				center + Vector2(0.0, -ry),
			])
			c.draw_polyline(pts, Color(0.45, 0.92, 1.0, ba * 0.56), 4.5, true)
			c.draw_polyline(pts, Color(0.95, 0.98, 1.0, ba * 0.72), 1.8, true)
	elif (_active_mode == "noxious_fumes" or _active_mode == "poison_aoe") and layer_id == "front":
		var fa := _env_alpha(t, 0.30, 0.48, dur * 0.72, dur - 0.05)
		if fa > 0.005:
			var n_bok := 26 if _quality_tier >= 2 else 12
			for bi in range(n_bok):
				var life := fmod((t - 0.30) * (0.78 + float(bi % 4) * 0.20) + float(bi) * 0.21, 1.0)
				var bx := lerpf(340.0, 2240.0, float(bi) / float(n_bok)) + sin(t * 2.8 + float(bi) * 1.7) * 42.0
				var by := lerpf(-45.0, -760.0, life)
				var ba := fa * sin(life * PI)
				var br := (14.0 + float(bi % 5) * 9.5) * (0.7 + 0.5 * life)
				var bc := Color(0.22, 0.98, 0.70) if bi % 2 == 0 else Color(0.74, 0.42, 1.0)
				c.draw_circle(Vector2(bx, by), br * 1.45, Color(bc.r, bc.g, bc.b, ba * 0.14))
				c.draw_circle(Vector2(bx, by), br * 0.85, Color(bc.r, bc.g, bc.b, ba * 0.28))
				c.draw_circle(Vector2(bx, by), br * 0.36, Color(0.86, 1.0, 0.94, ba * 0.56))
	elif _active_mode == "self_shield" and layer_id == "zone_b":
		var sa := _env_alpha(t, dur * 0.14, dur * 0.28, dur * 0.74, dur - 0.04)
		if sa > 0.005:
			var center := Vector2(248.0, -455.0 + sin(t * 5.0) * 6.0)
			var rx := 155.0
			var ry := 228.0
			var pts := PackedVector2Array([
				center + Vector2(0.0, -ry), center + Vector2(rx, -ry * 0.42),
				center + Vector2(rx * 0.92, ry * 0.44), center + Vector2(0.0, ry),
				center + Vector2(-rx * 0.92, ry * 0.44), center + Vector2(-rx, -ry * 0.42),
				center + Vector2(0.0, -ry),
			])
			c.draw_polyline(pts, Color(0.42, 0.94, 1.0, sa * 0.62), 6.0, true)
			c.draw_polyline(pts, Color(1.0, 0.94, 0.72, sa * 0.80), 2.4, true)
	elif _active_mode == "flanking_reticle" and layer_id == "front" and not _targets_local.is_empty():
		var ra := _env_alpha(t, dur * 0.22, dur * 0.36, dur * 0.74, dur - 0.06)
		if ra > 0.005:
			var tgt := _targets_local[0] + Vector2(0.0, -275.0)
			var r_out := lerpf(195.0, 128.0, clampf((t - dur * 0.22) / (dur * 0.26), 0.0, 1.0))
			c.draw_arc(tgt, r_out, 0.0, TAU, 36, Color(1.0, 0.88, 0.44, ra * 0.94), 6.0, true)
			c.draw_arc(tgt, r_out * 0.64, 0.0, TAU, 28, Color(0.30, 0.98, 1.0, ra * 0.88), 3.6, true)
			for ti in range(4):
				var ang := float(ti) * PI * 0.5 + PI * 0.25 + t * 0.6
				var p0 := tgt + Vector2(cos(ang), sin(ang)) * (r_out * 0.74)
				var p1 := tgt + Vector2(cos(ang), sin(ang)) * (r_out * 1.28)
				c.draw_line(p0, p1, Color(1.0, 0.94, 0.66, ra * 0.96), 5.0, true)
			# Crisp golden 4-point lock star at target center
			var s_r := 46.0 * (0.8 + 0.2 * sin(t * 14.0))
			c.draw_colored_polygon(PackedVector2Array([
				tgt + Vector2(0.0, -s_r), tgt + Vector2(s_r * 0.22, -s_r * 0.22),
				tgt + Vector2(s_r, 0.0),  tgt + Vector2(s_r * 0.22, s_r * 0.22),
				tgt + Vector2(0.0, s_r),  tgt + Vector2(-s_r * 0.22, s_r * 0.22),
				tgt + Vector2(-s_r, 0.0), tgt + Vector2(-s_r * 0.22, -s_r * 0.22),
			]), Color(1.0, 0.95, 0.68, ra * 0.92))
	elif _active_mode == "attack_enemies" and layer_id == "front" and not _targets_local.is_empty():
		var col := _rim_tint_color()
		var is_heavy := (_active_tier != "tier_b")
		for ei in range(mini(_targets_local.size(), 4)):
			var t_imp := dur * 0.30 + float(ei) * 0.07 + 0.16
			var sa := _env_alpha(t, t_imp - 0.04, t_imp + 0.03, t_imp + 0.16, t_imp + 0.34)
			if sa > 0.005:
				var tgt := _targets_local[ei] + Vector2(0.0, -270.0)
				var slen := 260.0 if is_heavy else 185.0
				var ang1 := deg_to_rad(46.0 if ei % 2 == 0 else -42.0)
				var d1 := Vector2(cos(ang1), sin(ang1)) * slen
				var n1 := Vector2(-sin(ang1), cos(ang1))
				# Blazing anime diagonal slash-rift + luminous halo directly across enemy (0 torso connection!)
				c.draw_colored_polygon(PackedVector2Array([
					tgt - d1, tgt + n1 * (36.0 * sa), tgt + d1, tgt - n1 * (36.0 * sa),
				]), Color(col.r, col.g, col.b, sa * 0.56))
				c.draw_colored_polygon(PackedVector2Array([
					tgt - d1 * 0.92, tgt + n1 * (12.0 * sa), tgt + d1 * 0.92, tgt - n1 * (12.0 * sa),
				]), Color(1.0, 0.98, 1.0, sa * 0.96))
				if is_heavy:
					var ang2 := ang1 - PI * 0.52
					var d2 := Vector2(cos(ang2), sin(ang2)) * (slen * 0.72)
					var n2 := Vector2(-sin(ang2), cos(ang2))
					c.draw_colored_polygon(PackedVector2Array([
						tgt - d2, tgt + n2 * (24.0 * sa), tgt + d2, tgt - n2 * (24.0 * sa),
					]), Color(0.45, 0.96, 1.0, sa * 0.52))
					c.draw_colored_polygon(PackedVector2Array([
						tgt - d2 * 0.9, tgt + n2 * (8.5 * sa), tgt + d2 * 0.9, tgt - n2 * (8.5 * sa),
					]), Color(1.0, 1.0, 1.0, sa * 0.92))
	elif _active_mode == "attack_enemies" and layer_id == "zone_b":
		# Crisp short local hand weapon-tip glint <= 125px (ZERO torso-attached ribbons!)
		var ga := _env_alpha(t, dur * 0.24, dur * 0.32, dur * 0.44, dur * 0.54)
		if ga > 0.005:
			var col := _rim_tint_color()
			var c_pt := Vector2(165.0, -455.0)
			c.draw_arc(c_pt, 108.0, -1.15, 0.75, 16, Color(col.r, col.g, col.b, ga * 0.78), 6.5, true)
			c.draw_arc(c_pt, 108.0, -1.15, 0.75, 16, Color(1.0, 0.99, 0.94, ga * 0.92), 2.4, true)


func get_debug_state() -> Dictionary:
	return {
		"active_card_key": _active_card_key,
		"active_effect": _active_mode,
		"active_tier": _active_tier,
		"enemy_hit_allowed": _active_enemy_hit_allowed,
		"elapsed_sec": _elapsed_sec,
		"cloak_peak_visibility": _cloak_peak_visibility,
		"shiv_conjure_count": _shiv_conjure_peak_count,
		"enemy_hit_count": _effect_enemy_hit_count,
		"resolved_target_count": _targets_local.size(),
		"hose_stream_nodes": 0,
		"noxious_fog_peak_alpha": snappedf(_noxious_fog_peak_alpha, 0.001),
		"shield_visible_ever": _shield_visible_ever,
		"local_fallback_active": (_active_mode == "grand_finale" and not _use_fullscreen_finale),
	}

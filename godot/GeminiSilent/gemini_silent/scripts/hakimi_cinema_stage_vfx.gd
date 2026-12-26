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

	func _init() -> void:
		# Stabilize fine brushwork when the camera scales the art down.
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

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
const PARADE_STEEL := preload("res://gemini_silent/vfx_hd/hakimi_moonsteel.png")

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
	"blade_symphony": 3, "up_my_sleeve": 2,
}

# Exact poison-mist enemy-interacting cards (hazy translucent <= 0.50, 0 hose; NEVER flanking!)
const POISON_ENEMY_CARDS := {
	"noxious_fumes": true, "corrosive_wave": true, "outbreak": true,
	"deadly_poison": true, "bouncing_flask": true, "bubble_bubble": true, "haze": true,
	"poisoned_stab": true, "snakebite": true,
}

# Exact animation durations for all 55 clips (clean fallback = 1.25s)
const ANIM_DURATIONS := {
	"card_grand_finale": 2.35, "card_serpent_form": 1.65, "card_wraith_form": 1.60,
	"card_noxious_fumes": 1.45, "card_cloak_and_dagger": 1.50,
	"card_brew_accelerant": 1.28,
	"card_brew_poisoned_stab": 1.04,
	"card_brew_deadly_poison": 1.32,
	"card_brew_bouncing_flask": 1.2,
	"card_brew_bubble_bubble": 1.4,
	"card_brew_haze": 1.32,
	"card_brew_snakebite": 1.22,
	"card_wear_accuracy": 1.25, "card_wear_phantom_blades": 1.42, "card_wear_serpent_form": 1.72,
	"card_wear_tracking": 1.25, "card_wear_well_laid_plans": 1.45,
	"card_wear_burst": 1.50, "card_wear_blur": 1.14,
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
	"card_light_strike": 0.66, "card_heavy_predator": 0.96,
	"card_combo_skewer": 0.51, "card_combo_return": 0.52, "card_combo_drive": 0.61,
	"card_strike": 0.90, "card_defend": 0.90, "card_neutralize": 0.95, "card_survivor": 0.95,
	"card_shiv": 0.85, "card_blade_dance": 1.05, "card_deadly_poison": 1.00,
	"card_acrobatics": 0.95, "card_backflip": 0.95, "card_backflip_star": 0.96, "card_after_image": 1.05,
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
var _paper_mat: ShaderMaterial
# Suppress only the near-transparent underpaint in the atlas, before
# applying vertex opacity. Leave highlights and animated fades intact.
const PAPER_INK := """
shader_type canvas_item;
void fragment() {
    float coverage = texture(TEXTURE, UV).a;
    COLOR.a *= smoothstep(0.075, 0.18, coverage);
}
"""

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
var _conjured_shivs: Array[Dictionary] = []  # 5 pooled moonsteel props + tip glints!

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
		"toxic_fog": TEX_TOXIC_FOG, "cloak": TEX_PRISM_CLOAK,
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

	var cutout := Shader.new()
	cutout.code = PAPER_INK
	_paper_mat = ShaderMaterial.new()
	_paper_mat.shader = cutout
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
			_back_root.add_child(_cloak_mesh)

		# Genuine Shield/Block cards ONLY (`vfx_hd_03_star_prism_shield.png`)!
		if _tex.has("shield") and _shd.has("prism"):
			_shield_sprite = Sprite2D.new()
			_shield_sprite.name = "StarPrismShieldWard"
			_shield_sprite.texture = _tex["shield"]
			_shield_sprite.visible = false
			_shield_mat = _make_prism_mat(Color(0.94, 0.96, 1.0, 0.94), 1.05)
			_shield_mat.set_shader_parameter("u_pulse_intensity",.078)
			_shield_mat.set_shader_parameter("u_shine_width",.082)
			_shield_sprite.material = _shield_mat
			_zone_b_root.add_child(_shield_sprite)

		# 5 Pooled Conjured moonsteel props + Tip-Glint Starbursts!
		_conjured_shivs.clear()
		if is_instance_valid(PARADE_STEEL):
			for si in range(5):
				var sp := Sprite2D.new()
				sp.name = "ConjuredCrystalShiv_%d" % (si + 1)
				_moon_view(sp, 0.0)
				sp.visible = false
				_zone_b_root.add_child(sp)
				var glint: Sprite2D = null
				if _tex.has("burst"):
					glint = Sprite2D.new()
					glint.name = "ConjuredShivTipGlint_%d" % (si + 1)
					glint.texture = _tex["burst"]
					glint.material = _add_mat
					glint.visible = false
					_zone_b_root.add_child(glint)
				_conjured_shivs.append({"sprite": sp, "glint": glint})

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

		# 6 Pooled Independent Enemy-Space moonsteel props
		_attack_blades.clear()
		if is_instance_valid(PARADE_STEEL):
			for ai in range(6):
				var ab := Sprite2D.new()
				ab.name = "EnemySpaceCrystalBlade_%d" % (ai + 1)
				_moon_view(ab, 0.0)
				ab.offset = Vector2(0.0, 302.0)  # Tile center 320 minus tip 18. Position is the tip.
				ab.visible = false
				_front_root.add_child(ab)
				_attack_blades.append({"sprite": ab})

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
			if bs.region_enabled:
				bs.region_enabled = false
				bs.texture = _tex["burst"]
	for sh in _shard_pool:
		if is_instance_valid(sh):
			sh.visible = false
	for pt in _petal_pool:
		if is_instance_valid(pt):
			pt.visible = false


# Skill scenes measure the available lane without registering attack targets.
# Cast anchors never enter the attack list or its fallback targets.
const BINDS := preload("res://gemini_silent/scripts/hakimi_bind_scenes.gd")
const WAVES := preload("res://gemini_silent/scripts/hakimi_wave_scenes.gd")
const EDGES := preload("res://gemini_silent/scripts/hakimi_edge_scenes.gd")
const HUNT := preload("res://gemini_silent/scripts/hakimi_hunt_scenes.gd")
const INK_CAST := preload("res://gemini_silent/scripts/hakimi_ink_scenes.gd")
const VIOLET := preload("res://gemini_silent/scripts/hakimi_violet_scenes.gd")
const MOON := preload("res://gemini_silent/scripts/hakimi_moonlit_scenes.gd")
const DEAL := preload("res://gemini_silent/scripts/hakimi_deal_scenes.gd")
const DEAL_KEYS := ["acrobatics", "expertise", "prepared", "survivor", "nightmare", "calculated_gamble"]
const COLORLESS := preload("res://gemini_silent/scripts/hakimi_colorless_scenes.gd")
const KEEL := preload("res://gemini_silent/scripts/hakimi_keel_scenes.gd")
const KEEL_KEYS := ["hidden_daggers", "storm_of_steel", "shadow_step", "knife_trap", "reflex", "tactician", "neutral_voyage"]
const MOON_KEYS := ["deflect","dodge_and_roll","blur","shadowmeld","mirage"]
var _mirror_earned := -1.
const VIOLET_KEYS := ["cloak_and_dagger", "up_my_sleeve", "pinpoint", "adrenaline", "bullet_time"]
const INK_KEYS := ["memento_mori", "murder", "the_hunt", "blade_of_ink", "fan_of_knives"]
const SKY := preload("res://gemini_silent/scripts/hakimi_sky_scenes.gd")
const STORM := preload("res://gemini_silent/scripts/hakimi_storm_scenes.gd")
const SKY_ROW := ["dagger_spray", "flick_flack", "echoing_slash"]
const SKY_KEYS := ["dagger_spray", "flick_flack", "echoing_slash", "finisher", "leading_strike"]
var _sky_serial := 0
var _sky_beat := -1
var _sky_count := 0
var _sky_gifts: Array[float] = []
var _release_points: Array[Vector2] = []


func _deal_plant() -> Vector2:
	if is_instance_valid(_spine_sprite) and _spine_sprite.has_method("get_skeleton"):
		var sk=_spine_sprite.call("get_skeleton")
		if is_instance_valid(sk) and sk.has_method("find_bone"):
			var joint=sk.call("find_bone","leg_l_foot")
			if is_instance_valid(joint) and joint.has_method("local_to_world"):
				var pos:Vector2=joint.call("local_to_world",Vector2.ZERO)
				if pos.is_finite():return pos
	return Vector2(134.,-42.)

func _blade_wrist() -> Vector2:
	if is_instance_valid(_spine_sprite) and _spine_sprite.has_method("get_skeleton"):
		var sk = _spine_sprite.call("get_skeleton")
		if is_instance_valid(sk) and sk.has_method("find_bone"):
			var joint = sk.call("find_bone","hand_l")
			if is_instance_valid(joint) and joint.has_method("local_to_world"):
				var pos:Vector2 = joint.call("local_to_world",Vector2(16.,0.))
				if pos.is_finite(): return pos
	return Vector2(202.,-474.)

const SWIFT := preload("res://gemini_silent/scripts/hakimi_swift_scenes.gd")
const HUNT_KEYS := ["slice","dash","pounce","suppress","assassinate","dagger_throw","predator"]
const EDGE_KEYS := ["neutralize","sucker_punch","backstab","precise_cut","strangle"]
var _cut_count := -1
const BIND_KEYS := ["leg_sweep", "malaise", "expose"]
const WAVE_KEYS := ["piercing_wail", "shockwave"]
var _cast_points: Array[Vector2] = []
var _cast_tension := 1
const STEPS := preload("res://gemini_silent/scripts/hakimi_step_scenes.gd")
const BLADES := preload("res://gemini_silent/scripts/hakimi_blade_scenes.gd")
const STEP_KEYS := ["sidestep", "anticipate", "escape_plan"]
const LOCAL_POWER_KEYS := ["infinite_blades", "noxious_fumes", "speedster"]
const WARDS := preload("res://gemini_silent/scripts/hakimi_ward_scenes.gd")
const WARD_KEYS := ["hand_trick", "untouchable"]
const BLADE_KEYS := ["blade_dance", "blade_symphony"]
var _scene_reach := 1650.0
var _front_seat := 0.0
var _rear_seat := 0.0
var _guarded_at := -1.0
const APOTHECARY := preload("res://gemini_silent/scripts/hakimi_apothecary_scenes.gd")
const APOTHECARY_KEYS := ["bubble_bubble", "concoct", "corrosive_wave", "fade", "flanking", "outbreak"]
var _dose_points: Array[Vector2] = []
var _dose_times: Array[float] = []

func apothecary_dose(key:String, world:Vector2) -> void:
	if key != _active_card_key or _active_mode!="skill_scene" or not _extended_vfx_enabled or _quality_tier<=0:return
	if key not in ["bubble_bubble","outbreak"] or not is_instance_valid(_front_root):return
	if world.is_zero_approx() or not world.is_finite():return
	var point := _front_root.to_local(world)
	if not point.is_finite():return
	for existing in _dose_points:
		if existing.distance_squared_to(point)<144.:return
	_dose_points.append(point)
	_dose_times.append(_elapsed_sec)

func is_apothecary(key:String) -> bool:
	return (_active_mode=="skill_scene" and _active_card_key==key and key in APOTHECARY_KEYS
			and _extended_vfx_enabled and _quality_tier>0 and is_instance_valid(_front_canvas))


func set_party_seats(rear: float, gap: float) -> void:
	_rear_seat = 3.0 * rear if is_finite(rear) and rear > 0.0 else 0.0
	_front_seat = 3.0 * gap if is_finite(gap) and gap > 0.0 else 0.0

func confirm_escape_guard() -> void:
	if _active_card_key == "escape_plan" and _guarded_at < 0.0:
		_guarded_at = _elapsed_sec

func _measure_scene(positions: Array) -> void:
	_scene_reach = 1870.0
	for position in positions:
		if position is Vector2 and position.is_finite():
			var distance := _front_root.to_local(position).x
			if distance > 0.0:
				_scene_reach = minf(_scene_reach, distance - 295.0)
	if _front_seat > 0.0:
		_scene_reach = minf(_scene_reach, _front_seat - 190.0)
	_scene_reach = maxf(_scene_reach, 760.0)


# These arcs carry the hand or foot through the whole gesture. Keep
# the legacy Spine echo for any route without its own active arc.
func owns_motion_arc(key: String) -> bool:
	if key in ["dagger_throw","predator"] and _cast_points.is_empty():
		return false
	return ((key in ["blade_dance", "blade_symphony", "leg_sweep"] or key in EDGE_KEYS or key in HUNT_KEYS or key in SKY_KEYS or key in INK_KEYS or key in VIOLET_KEYS or key in MOON_KEYS or key in DEAL_KEYS or key in KEEL_KEYS)
			and _active_mode == "skill_scene" and key == _active_card_key
			and _extended_vfx_enabled and _quality_tier > 0 and is_instance_valid(_front_canvas))


func has_target_arc(key: String) -> bool:
	return (key in HUNT_KEYS or key in SKY_KEYS or key in INK_KEYS or key in VIOLET_KEYS) and not _cast_points.is_empty() and owns_motion_arc(key)


func has_ward(key: String) -> bool:
	return (_active_mode == "skill_scene" and key == _active_card_key and key in WARD_KEYS
			and _extended_vfx_enabled and _quality_tier > 0 and is_instance_valid(_front_canvas))

# Ink attacks share the per-cast generation. An automatic target is
# supplied only by a real damage callback, not a screen position guess.
func ink_serial(key: String) -> int:
	return _sky_serial if (key in INK_KEYS or key in VIOLET_KEYS or key in MOON_KEYS or key in DEAL_KEYS or key in KEEL_KEYS) and owns_motion_arc(key) else 0


func ink_mark(serial: int, at: Vector2) -> void:
	if serial <= 0 or serial != ink_serial("memento_mori") or _sky_beat >= 0:
		return
	if not at.is_finite() or at.is_zero_approx() or not is_instance_valid(_front_root):
		return
	_cast_points.assign([_front_root.to_local(at)])
	_targets_local.assign(_cast_points)
	_sky_beat = 0
	_elapsed_sec = 0.


func ink_gift(key: String, serial: int, count: int) -> void:
	if key not in ["calculated_gamble", "expertise", "blade_of_ink", "fan_of_knives", "up_my_sleeve", "cloak_and_dagger", "hidden_daggers", "storm_of_steel"] or serial <= 0 or serial != ink_serial(key):
		return
	if count <= _sky_count or _sky_gifts.size() >= 10:
		return
	_sky_count = count
	_sky_gifts.append(_elapsed_sec)
	if key in VIOLET_KEYS: _release_points.append(_blade_wrist())


func sky_serial(key: String) -> int:
	return _sky_serial if key in SKY_KEYS and has_target_arc(key) else 0


func _sky_points(points: Array) -> Array[Vector2]:
	var local: Array[Vector2] = []
	for point in points:
		if point is Vector2 and point.is_finite() and not point.is_zero_approx():
			local.append(_front_root.to_local(point))
			if _active_card_key not in SKY_ROW:
				break
	return local


func sky_beat(key: String, serial: int, beat: int, fresh: Array = []) -> bool:
	if serial <= 0 or serial != sky_serial(key) or beat < 0:
		return false
	# A second vault trigger belongs to the same sweep. Echo waits for
	# an actual second contact, and Finisher may have no beats at all.
	if beat <= _sky_beat or (beat > 0 and key in ["flick_flack", "leading_strike"]):
		return true
	if not fresh.is_empty():
		var updated := _sky_points(fresh)
		if updated.is_empty():
			return false
		_cast_points = updated
		_targets_local.assign(updated)
	_sky_beat = beat
	_elapsed_sec = 0.
	return true


func sky_shiv(serial: int, count: int) -> void:
	if serial <= 0 or serial != sky_serial("leading_strike") or count <= _sky_count:
		return
	if _sky_gifts.size() < 6:
		_sky_gifts.append(_elapsed_sec)
	_sky_count = count


func clear_active() -> void:
	_flank_age=1.
	_last_bounce=Vector2.INF
	if _active_card_key in ["ricochet","flechettes"] and is_instance_valid(_front_canvas):
		_front_canvas.material=_add_mat
		_front_canvas.z_index=0
	_dose_points.clear()
	_dose_times.clear()
	_sky_serial += 1
	_sky_beat = -1
	_sky_count = 0
	_sky_gifts.clear()
	_release_points.clear()
	_mirror_earned = -1.
	_cast_points.clear()
	_cut_count = -1
	_cast_tension = 1
	if (_active_card_key == "blade_dance" or COLORLESS.KEYS.has(_active_card_key)) and is_instance_valid(_back_canvas):
		_back_canvas.material = _add_mat
	_guarded_at = -1.0
	_throw_beat = -1
	if (_active_mode == "skill_scene" or _active_card_key == "envenom") and is_instance_valid(_front_canvas):
		_front_canvas.material = _add_mat
		_front_canvas.z_index = 0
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


# These cues own their target list, which can deliberately remain empty.
func _uses_cast_points() -> bool:
	if _active_card_key in APOTHECARY_KEYS: return true
	return (_active_card_key in EDGE_KEYS or _active_card_key in HUNT_KEYS or _active_card_key in SKY_KEYS
			or _active_card_key in INK_KEYS or _active_card_key in VIOLET_KEYS or _active_card_key in MOON_KEYS or _active_card_key in DEAL_KEYS or _active_card_key in KEEL_KEYS)


func _select_visual_mode() -> String:
	if COLORLESS.KEYS.has(_active_card_key):
		return "colorless_scene"
	if _active_card_key in LOCAL_POWER_KEYS:
		return "skill_scene"
	if _uses_cast_points():
		return "skill_scene"
	if _active_card_key in BIND_KEYS or _active_card_key in WAVE_KEYS:
		return "skill_scene"
	if _active_card_key in STEP_KEYS or _active_card_key in BLADE_KEYS or _active_card_key in WARD_KEYS:
		return "skill_scene"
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
	# Fade shares After Image: its Spine barrier is already visible during the crouch.
	# Skip both the foreground sprite and its Zone B outline for this route only.
	if _active_card_key == "backflip" and _active_anim == "card_backflip_star":
		# The native track supplies the guard and the two cards. Keep the face clear.
		return "flip_native"
	if _active_card_key == "fade" and _active_anim == "card_after_image":
		return "fade_native"
	if _active_card_key == "blur":
		return "blur_echo"
	if SHIELD_CARDS.has(_active_card_key):
		return "self_shield"
	if CLOAK_STEALTH_CARDS.has(_active_card_key):
		return "self_stealth_cloak"
	# These two powers enhance an existing blade; neither creates Shivs.
	if _active_anim in ["card_wear_accuracy","card_wear_phantom_blades"]:
		return "edge_native"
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
	# This cast equips its owner. Later poison, damage and cards use the native proc hooks.
	if _active_card_key in LOCAL_POWER_KEYS:
		_active_enemy_hit_allowed = false
		_active_target_mode = "none"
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
	if _quality_tier>0 and _active_mode=="skill_scene" and is_instance_valid(_auras_ctrl) and _auras_ctrl.get("_auras_enabled"):
		var scenery = _auras_ctrl.get("_constellation")
		if is_instance_valid(scenery) and scenery.has_method("reserve_cast_space"):
			scenery.reserve_cast_space(.63 if _active_card_key in ["nightmare","mirage","shadowmeld"] else .42)
	# Keep refracted shadows on bright backgrounds, isolated to this cast.
	if (_active_mode == "skill_scene" or _active_card_key == "envenom") and is_instance_valid(_front_canvas):
		_front_canvas.material = _paper_mat if _active_card_key in ["expertise", "speedster", "blur", "nightmare"] else null
		# Wide casts share the combatants' drawing plane. Let the game's
		# numbers, health bars and icons paint above them. Keep real hit
		# callbacks and the actor's own effects on their original layers.
		if _uses_cast_points() or _active_card_key in ["malaise","shockwave"]:
			_front_canvas.z_index = -_front_root.z_index
	elif _active_anim == "card_brew_bouncing_flask":
		_launch28 = Vector2(326., -567.)
	if _active_mode == "colorless_scene":
		# All ink is behind the caster. Keep ally/debuff cast anchors separate
		# from the enemy impact list; neither asks the game for an outcome.
		_duration_sec = 1.15
		_active_enemy_hit_allowed = _active_enemy_hit_allowed and _active_target_mode in ["single_enemy", "all_enemies"]
		if is_instance_valid(_back_canvas):
			_back_canvas.material = null
			var anchors := all_enemy_world_positions if _active_target_mode == "all_enemies" else target_world_positions
			if _active_target_mode in ["single_enemy", "all_enemies", "debuff_one", "party_one", "party_all"]:
				for wp in anchors:
					if wp is Vector2 and wp.is_finite():
						var local := _back_canvas.to_local(wp)
						if local.is_finite() and not _cast_points.has(local):
							_cast_points.append(local)
							if _active_target_mode in ["single_enemy", "debuff_one", "party_one"]:
								break
		_targets_local.clear()
		if _active_enemy_hit_allowed:
			_targets_local.assign(_cast_points)
		_update_nodes_for_time()
		return
	if _active_mode == "skill_scene" and is_instance_valid(_front_root):
		if _active_card_key in APOTHECARY_KEYS:
			_active_enemy_hit_allowed = false
			if _active_card_key in ["fade","concoct","flanking"]:
				_cast_points = _sky_points(target_world_positions)
		elif (_active_card_key in INK_KEYS or _active_card_key in VIOLET_KEYS or _active_card_key in MOON_KEYS or _active_card_key in DEAL_KEYS or _active_card_key in KEEL_KEYS):
			_active_enemy_hit_allowed = false
			_duration_sec = 1.85
			if _active_card_key in ["murder","the_hunt","pinpoint","knife_trap"]:
				_cast_points = _sky_points(target_world_positions)
		elif _active_card_key in SKY_KEYS:
			_active_enemy_hit_allowed = false
			# These two cards begin outside AttackCommand.Execute. Their
			# later native cue (if any) must not restart the first arc.
			if _active_card_key in ["flick_flack", "echoing_slash"]:
				_sky_beat = 0
			_duration_sec = maxf(1.7, _duration_sec)
			_cast_points = _sky_points(all_enemy_world_positions if _active_card_key in SKY_ROW else target_world_positions)
		elif _active_card_key in BIND_KEYS or _active_card_key in WAVE_KEYS:
			_active_enemy_hit_allowed = false
			_cast_tension = maxi(0, int(route_info.get("tension", 1)))
			var group := _active_card_key in WAVE_KEYS
			var points := all_enemy_world_positions if group else target_world_positions
			for point in points:
				if point is Vector2 and point.is_finite():
					_cast_points.append(_front_root.to_local(point))
					if not group:
						break
		elif _active_card_key in EDGE_KEYS or _active_card_key in HUNT_KEYS:
			_cut_count = int(route_info.get("hand_count",-1))
			if not target_world_positions.is_empty():
				var at = target_world_positions[0]
				if at is Vector2 and at.is_finite() and not at.is_zero_approx():
					_cast_points.append(_front_root.to_local(at))
		else:
			_measure_scene(all_enemy_world_positions)
		if _active_card_key == "blade_dance" and is_instance_valid(_back_canvas):
			_back_canvas.material = null
	# Aim is for the near half of the cast only. Do not inherit the generic
	# fallback enemy coordinates. Contact still requires the validated beat.
	if _active_card_key=="flechettes" and is_instance_valid(_front_root):
		_cast_points=_sky_points(target_world_positions)
	# A missing single target must never pick a different enemy or the fallback slot.
	if _uses_cast_points():
		_targets_local.assign(_cast_points)
	else:
		_resolve_enemy_targets(target_world_positions, all_enemy_world_positions)

	if _active_mode == "serpent_form" and is_instance_valid(_auras_ctrl) and _auras_ctrl.has_method("trigger_serpent_cast_flare"):
		_auras_ctrl.call("trigger_serpent_cast_flare")
	_update_nodes_for_time()


func trigger_for_animation(anim_name: String, target_world_positions: Array = [], use_fullscreen_finale: bool = true) -> void:
	var fallback_card := anim_name.substr(5) if anim_name.begins_with("card_") else anim_name
	var hit_ok := (anim_name in ["card_grand_finale", "card_noxious_fumes", "card_strike", "card_light_strike", "card_heavy_predator", "card_combo_skewer", "card_combo_return", "card_combo_drive", "card_shiv", "card_neutralize", "card_deadly_poison", "attack"])
	var tmode := "all_enemies" if anim_name in ["card_grand_finale", "card_noxious_fumes"] else ("single_enemy" if hit_ok else "none")
	trigger_for_route({
		"card_key": fallback_card, "anim": anim_name, "rim": "cyan",
		"luxury_tier": "tier_s" if anim_name in ["card_serpent_form", "card_wraith_form", "card_noxious_fumes", "card_cloak_and_dagger", "card_grand_finale"] else "tier_b",
		"mechanic_boundary_class": "attack_single" if hit_ok else "skill_power_buff",
		"enemy_hit_allowed": hit_ok, "target_mode": tmode,
	}, target_world_positions, target_world_positions, use_fullscreen_finale)


func update_stage_vfx(dt: float) -> void:
	if _flank_age<.32:
		_flank_age+=dt
		if is_instance_valid(_front_canvas):_front_canvas.queue_redraw()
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
	if _active_mode == "colorless_scene":
		if is_instance_valid(_back_canvas): _back_canvas.queue_redraw()
		return
	# clear_active already hid pooled sprites at the transition. Skill scenes
	# draw only these canvases and never need to walk the sprite pool per tick.
	if _active_mode == "skill_scene":
		if is_instance_valid(_front_canvas):
			_front_canvas.queue_redraw()
		if _active_card_key == "blade_dance" and is_instance_valid(_back_canvas):
			_back_canvas.queue_redraw()
		return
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
		"blur_echo", "fade_native", "edge_native": pass
		"self_shield":        _update_self_shield(t)
		"self_stealth_cloak": _update_self_stealth_cloak(t)
		"self_conjure_shivs": _update_self_conjure_shivs(t)
		"self_draw_cycle":    _update_self_draw_cycle(t)
		"self_power_buff":    _update_self_power_buff(t)
		"poison_aoe":
			if not _active_anim.begins_with("card_brew_"):
				_update_noxious_halfscreen_fog(t)
			else:
				# Keep the existing stage callback; changing a painted plume must
				# never suppress a route's normal combat presentation signal.
				for ei in range(_targets_local.size()):
					if t>=(.42+.09*ei)*maxf(.95,_duration_sec)/1.45:
						_fire_hit_once("nox_e%d" % ei,ei,"emerald" if ei%2==0 else "violet")
		"poison_single":      _update_poison_single(t)
		"flanking_reticle":   _update_flanking_reticle(t)
		"attack_enemies":     _update_attack_enemies(t)
	for cv in [_back_canvas, _zone_b_canvas, _front_canvas]:
		if is_instance_valid(cv):
			cv.queue_redraw()


# --- LOCKED v2.2 #01 SERPENT FORM ---
func _update_serpent_cast(t: float) -> void:
	var a := _env_alpha(t, 0.22, 0.42, 0.88, 1.29)
	if is_instance_valid(_back_circle_a):
		_back_circle_a.visible = (a > 0.005)
		if _back_circle_a.visible:
			_back_circle_a.position = Vector2(20.0, -540.0)
			var sc := lerpf(0.35, 0.78, 1.0 - pow(1.0 - clampf((t - 0.22) / 0.45, 0.0, 1.0), 2.4))
			_back_circle_a.scale = Vector2(sc, sc)
			_back_circle_a.rotation = t * 0.72
			_back_circle_mat_a.set_shader_parameter("u_time", t)
			_back_circle_mat_a.set_shader_parameter("u_tint_color", Color(0.72, 0.96, 1.0, 0.84))
			_back_circle_mat_a.set_shader_parameter("u_alpha_scale", a * 0.46)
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
			rmat.set_shader_parameter("u_alpha_scale", sin(ru * PI) * 0.13)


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


# --- SINGLE-TARGET HAZY POISON MIST (`deadly_poison`, `poisoned_stab`, `bubble_bubble`, `snakebite`) ---
func _update_poison_single(t: float) -> void:
	if _targets_local.is_empty():
		return
	var tgt: Vector2 = _targets_local[0]
	var dur := maxf(0.85, _duration_sec)
	var a := _env_alpha(t, dur * 0.22, dur * 0.38, dur * 0.74, dur - 0.04)
	if _active_anim.begins_with("card_brew_"):a*=.44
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
			_cloak_mesh.position = Vector2(-91.0 - 20.0 * (1.0 - rev_u), -420.0 + sin(t * 4.5) * 6.0)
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


# The visible blade rotates from the same clasp as the status embroidery.
# Departure and return use separate trajectories. The recovery follows the
# current silk position, including during a concurrent power update.
func _moon_view(blade:Sprite2D, roll:float) -> void:
	if not is_instance_valid(blade):
		return
	if blade.texture!=PARADE_STEEL:
		blade.texture=PARADE_STEEL
		blade.region_enabled=true
		blade.region_filter_clip_enabled=true
		blade.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var frame:=clampi(roundi(7.+7.*roll),0,14)
	blade.region_rect=Rect2((frame%4)*256.,floorf(frame*.25)*640.,256.,640.)

func _parade_blade(sp:Sprite2D, glint:Sprite2D, cfg:Dictionary, idx:int, t:float, spawn:float, release:float, end:float, scale_limit:float) -> void:
	if not is_instance_valid(sp):
		return
	var span:=maxf(.065,release-spawn)
	var open:=smoothstep(0.,minf(.19,span*.85),t-spawn)
	var close:=smoothstep(release,end,t)
	var u:=clampf((t-spawn)/maxf(.001,end-spawn),0.,1.)
	var leave:=open*(1.-close)
	var visible_alpha:=smoothstep(0.,.086,t-spawn)*(1.-smoothstep(.44,1.,close))
	sp.visible=visible_alpha>.005
	if not sp.visible:
		return
	var theta:=float(cfg["rot"])
	var room:=float(cfg["room"])
	var beat:=sin(PI*u)
	var orient:=theta-.06+.135*sin((t-spawn)*5.2+idx*.88)
	var sheet:=lerpf(-1.52,orient,leave)-.10*sin(PI*close)
	var phase:=(t-spawn)*6.8+idx*.73
	var aim:=cfg["base"] as Vector2
	aim+=Vector2(11.*sin(phase),13.*cos(phase*.92))
	var start:=Vector2(maxf(_mouth.x,-876.*room),_mouth.y)
	var hinge:=start.lerp(aim,leave)
	hinge+=Vector2((-41.*sin(PI*open)-62.*sin(PI*close))*room,-42.*sin(PI*open)+49.*sin(PI*close))
	var roll:=sin(phase-1.18)*(.87+.11*beat)
	var length_px:=(294. if scale_limit>.21 else 266.)*(.61+.39*leave)*(.38+.62*room)
	var scale_factor:=length_px/640.
	_moon_view(sp,roll)
	sp.scale=Vector2.ONE*scale_factor
	sp.position=hinge+Vector2(0.,-85.*scale_factor).rotated(sheet)
	sp.rotation=sheet
	sp.modulate=Color(1.,1.,1.,visible_alpha)
	if is_instance_valid(glint):
		var shine:=_env_alpha(u,.08,.2,.25,.54)
		glint.visible=shine>.005
		if glint.visible:
			glint.position=hinge+Vector2(0.,-length_px*lerpf(.11,.56,smoothstep(.05,.46,u))).rotated(sheet)
			glint.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			glint.scale=Vector2.ONE*(.044+.044*shine)
			glint.rotation=sheet+.38+u
			glint.modulate=Color(1.,.89,.76,shine*.32)

func _update_conjured_shiv_list(t: float, shiv_cfgs: Array, t_hold_end: float, t_end: float, max_sc: float) -> void:
	var cur_vis := 0
	var fan := _active_mode == "self_conjure_shivs"
	for si in range(mini(_conjured_shivs.size(), shiv_cfgs.size())):
		var sd: Dictionary = _conjured_shivs[si]
		var cfg: Dictionary = shiv_cfgs[si]
		var sp: Sprite2D = sd["sprite"]
		var glint: Sprite2D = sd["glint"]
		var t0 := float(cfg["t0"])
		if fan:
			_parade_blade(sp,glint,cfg,si,t,t0,t_hold_end,t_end,max_sc)
			if is_instance_valid(sp) and sp.visible:
				cur_vis+=1
			continue
		if not is_instance_valid(sp):
			continue
		var sa := _env_alpha(t, t0, t0 + 0.12, t_hold_end, t_end)
		sp.visible = (sa > 0.005)
		if sp.visible:
			cur_vis += 1
			var pop_e := 1.0 - pow(1.0 - clampf((t - t0) / 0.16, 0.0, 1.0), 3.0)
			var bob := sin((t - t0) * 6.0 + float(si) * 1.8) * 14.0
			sp.position = (cfg["base"] as Vector2) + Vector2(0.0, lerpf(42.0, 0.0, pop_e) + bob)
			sp.rotation = float(cfg["rot"]) + sin((t - t0) * 4.2 + float(si)) * 0.06
			# Keep the two opposing cloak angles, birth times, hover path and glint.
			var sc := lerpf(0.14, max_sc, pop_e)
			_moon_view(sp, (.83 if si==0 else -.83)*sin((t-t0)*6.4-.84))
			sp.scale=Vector2(1.31,1.46)*sc
			sp.modulate=Color(.91,.97,1.,sa)
			if is_instance_valid(glint):
				var ga := _env_alpha(t, t0, t0 + 0.06, t0 + 0.18, t0 + 0.42)
				glint.visible = (ga > 0.005)
				if glint.visible:
					glint.position = sp.position + Vector2(0.0, -440.0 * sc).rotated(sp.rotation)
					var gsc := lerpf(0.18, 0.56, sin(clampf((t - t0) / 0.42, 0.0, 1.0) * PI))
					glint.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
					glint.scale = Vector2(gsc,gsc)*.47
					glint.rotation = t * 2.2
					glint.modulate=Color(.92,.96,1.,ga*.68)
	_shiv_conjure_peak_count = maxi(_shiv_conjure_peak_count, cur_vis)


# --- PURE SELF SHIELD CARDS (`vfx_hd_03_star_prism_shield.png`, enemy_hit == 0!) ---
func _brace_progress(v:float) -> float:
	# Open edge first, recoil without confirming a hit, fold back to the wrist.
	return smoothstep(.14,.39,v)*(1.-smoothstep(.71,.97,v))

func _ward_at(t:float) -> Vector2:
	if _active_card_key=="defend_silent":
		var v:=t/maxf(.85,_duration_sec)
		var q:=_brace_progress(v)
		var carry:=smoothstep(.24,.38,v)*(1.-smoothstep(.38,.51,v))
		return Vector2(235.+134.*q+29.*carry,-366.-86.*q-34.*sin(q*PI))
	var step:=0.0
	if _active_anim=="card_backflip" or _active_card_key=="dash":
		step = 194.0*smoothstep(.04,.31,t)*(1.0-smoothstep(.78,1.12,t))
	return Vector2(278.+step,-440.+sin(t*5.)*6.+step*.23)

func _update_self_shield(t: float) -> void:
	var dur := maxf(0.85, _duration_sec)
	var sa := _env_alpha(t, dur * 0.14, dur * 0.28, dur * 0.74, dur - 0.04)
	if is_instance_valid(_shield_sprite) and is_instance_valid(_shield_mat):
		_shield_sprite.visible = (sa > 0.005)
		if _shield_sprite.visible:
			_shield_visible_ever = true
			var u := clampf((t - dur * 0.14) / (dur * 0.24), 0.0, 1.0)
			var sc := lerpf(0.36, 0.72 if _active_tier != "tier_b" else 0.64, 1.0 - pow(1.0 - u, 2.6))
			_shield_sprite.position = _ward_at(t)
			var settle:=smoothstep(.25,.65,u)
			var drift:=sin(PI*clampf(t/dur,0.,1.))
			_shield_sprite.scale = Vector2(sc*(.49+.36*settle),sc)*(.91+.09*drift)
			_shield_sprite.rotation = lerpf(-.22,.043,settle)-.055*drift
			if _active_card_key=="defend_silent":
				var v:=t/dur
				var q:=_brace_progress(v)
				_shield_sprite.scale=Vector2(sc*(.22+.78*q),sc*(.91+.12*q))
				_shield_sprite.rotation=lerpf(-.42,.055,q)+.099*smoothstep(.27,.39,v)*(1.-smoothstep(.39,.52,v))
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
func uses_woven_fan() -> bool:
	return (_active_mode in ["self_conjure_shivs", "skill_scene"] and _active_anim=="card_blade_dance"
			and _extended_vfx_enabled and _quality_tier>0 and _conjured_shivs.size()>=3)

func _update_self_conjure_shivs(t: float) -> void:
	var dur := maxf(0.95, _duration_sec)
	var cnt := int(CONJURE_SHIV_COUNTS.get(_active_card_key, 2))
	# Each blade unfolds towards the outside of the mantle, never over the face.
	# One origin per cast, even while the character completes her own pose.
	if (t<dur*.28 or t>dur*.76) and is_instance_valid(_auras_ctrl):
		_mouth = _auras_ctrl.call("scabbard_at")
	var room:=1.
	if is_instance_valid(_auras_ctrl):
		var screen=_auras_ctrl.get("_constellation")
		if is_instance_valid(screen):
			var gap:=float(screen.get("_rear"))
			if gap>0.:
				room=clampf((gap-87.)/382.,.32,1.)
	var plume:=[]
	for i in cnt:
		var u:=float(i)/maxf(1.,cnt-1)
		var theta:=lerpf(-1.02,.79,u)*(.67 if cnt<3 else 1.)
		var end:=Vector2(-699.,-136.)+Vector2(sin(theta)*294.,-cos(theta)*103.)
		end.x*=room
		end.y+=float(i%2)*44.*(1.-room)
		var t0:=dur*(.266+.048*i)
		if _active_card_key in ["fan_of_knives","infinite_blades"]:
			t0=maxf(t0,.427+.039*i)
		plume.append({"t0":t0,"base":end,"rot":minf(theta*.88,.45),"room":room})
	_update_conjured_shiv_list(t,plume,dur*.82,dur-.04,.226 if cnt<4 else .199)

var _mouth:=Vector2(-487,-401)

func _update_self_draw_cycle(t: float) -> void:
	var dur := maxf(0.90, _duration_sec)
	var a := _env_alpha(t, dur * 0.16, dur * 0.34, dur * 0.74, dur - 0.04)
	if _active_card_key == "nightmare" and is_instance_valid(_back_wraith_veil) and is_instance_valid(_back_wraith_veil_mat):
		_back_wraith_veil.visible = (a > 0.005)
		if _back_wraith_veil.visible:
			_back_wraith_veil.scale = Vector2(0.92, 0.92)
			_back_wraith_veil_mat.set_shader_parameter("u_time", t)
			_back_wraith_veil_mat.set_shader_parameter("u_alpha_scale", a * 0.48)


# --- PURE SELF POWER / BUFF CARDS (`bullet_time`, `burst`, `well_laid_plans`, `envenom`, `abrasive`, `footwork`, `master_planner`, `tracking`, `afterimage`..., enemy_hit == 0!) ---
func _update_self_power_buff(_t:float) -> void:
	# The constellation owns the authored per-card opening.
	# Keep the body animation even if the player has disabled its ornaments.
	pass

# --- SINGLE & AoE ENEMY ATTACKS (`suppress`, `the_hunt`, `knife_trap`, `assassinate`, `murder`, `leading_strike`, `shiv`, `strike_silent`, `memento_mori`, `ricochet`, `dagger_spray`...) ---
const CONTACT_LEADS := {
	"card_light_strike": 0.02,
	"card_heavy_predator": 0.035,
	"card_combo_skewer": 0.0,
	"card_combo_return": 0.0,
	"card_combo_drive": 0.0,
}

func _shiv_flight_active() -> bool:
	# Only this card owns the native projectile. A pose family can outlive its flight.
	return (_active_card_key == "shiv" and _active_anim == "card_shiv" and _targets_local.size() == 1
		and is_instance_valid(_spine_sprite) and bool(_spine_sprite.get_meta("hakimi_shiv_flight", false)))


# A non-zero serial identifies one play. Beat zero arms it, later beats
# come exclusively from that play's resolved damage, including a block.
var _throw_serial := 0
var _throw_beat := -1
var _last_bounce := Vector2.INF
var _flank_age := 1.
var _flank_at := Vector2.ZERO
var _flank_entry := -1.

func rebound_live() -> bool:
	return _throw_beat>=0 and _active_card_key=="ricochet" and _active_mode=="attack_enemies" and _quality_tier>0 and _extended_vfx_enabled and is_instance_valid(_front_canvas)

func flank_closed(at:Vector2,source:Vector2) -> void:
	if not _extended_vfx_enabled or _quality_tier<=0 or not is_instance_valid(_front_root) or not is_instance_valid(_front_canvas):return
	if not at.is_finite() or not source.is_finite() or at.is_zero_approx():return
	_flank_at=_front_root.to_local(at)
	_flank_entry=signf(_front_root.to_local(source).x-_flank_at.x)
	_flank_age=0.
	_front_canvas.queue_redraw()


func throw_contact(key: String, serial: int, beat: int, world: Vector2) -> int:
	if key != _active_card_key or key not in ["flechettes", "ricochet"] or _active_mode != "attack_enemies":
		return 0
	if not _extended_vfx_enabled or _quality_tier <= 0 or not _active_enemy_hit_allowed or not is_instance_valid(_front_root):
		return 0
	if serial == 0 and beat == 0 and _throw_beat < 0:
		_targets_local.clear()
		_throw_serial += 1
		_throw_beat = 0
		_last_bounce=Vector2.INF
		if key in ["ricochet","flechettes"] and is_instance_valid(_front_canvas):
			_front_canvas.material=null
			_front_canvas.z_index=-_front_root.z_index
		return _throw_serial
	if _throw_beat < 0 or serial != _throw_serial or beat <= _throw_beat or not world.is_finite():
		return 0
	var point := _front_root.to_local(world)
	if not point.is_finite():
		return 0
	_last_bounce=_targets_local[0] if key=="ricochet" and _throw_beat>0 and not _targets_local.is_empty() else Vector2.INF
	_targets_local.clear()
	_targets_local.append(point)
	_throw_beat = beat
	_elapsed_sec = 0.0
	_fire_hit_once("throw_%d" % beat, 0, _active_rim)
	_update_nodes_for_time()
	return serial


func _draw_throw_contact(c: CinemaStageCanvas, t: float) -> void:
	if _active_card_key=="ricochet" and _throw_beat>0 and not _targets_local.is_empty():
		STORM.rebound(c,_targets_local[0],_last_bounce,_throw_beat,t)
		return
	if _active_card_key!="flechettes":return
	if _throw_beat==0:
		if t<.24 and not _cast_points.is_empty():
			_prime41(c,t,_cast_points[0])
	elif _throw_beat>0 and t<.296 and not _targets_local.is_empty():
		# Only the first confirmed beat finishes the brush drag. A
		# repeated beat must not launch another shaft from the hand.
		if _throw_beat==1 and t<.089 and not _cast_points.is_empty():
			_dart_wake42(c,_cast_points[0],INF,smoothstep(.0,.089,t),1.)
		_land41(c,t,_targets_local[0],_throw_beat)


# Only the two painted flights separate. One shaft, with no inferred hit count.
const DartArt41 := preload("res://gemini_silent/scripts/hakimi_relics.gd")

func _dart41(c:CinemaStageCanvas,tip:Vector2,angle:float,span:float,fan:float,roll:float,a:float) -> void:
	if a<.008 or span<12.:return
	var axis:=Vector2.from_angle(angle)
	var mid:=tip-axis*(.5*span)
	var notch:=tip-axis*(.73*span)
	DartArt41.streak(c,mid,span*1.14,span*.24,angle,.84*a,2)
	for k:int in 2:
		var side:=-1. if k==0 else 1.
		var plume:=axis.rotated(side*(.093+.68*fan))
		var size:=span*(.29+.29*fan)
		DartArt41.streak(c,notch-plume*size*.42,size,span*(.093+.106*fan),plume.angle(),a*(.63+.34*fan),k,k==0)
	DartArt41.blade(c,mid,angle,span,roll,.42,a,true)
	_fleck(c,6,notch,Vector2.ONE*(span*.16),angle,a*.86)


# The primary attack resolves very early. Open at the wrist, tuck in the
# fins and bank below the native card. Stop well short without a callback.
func _prime41(c:CinemaStageCanvas,t:float,aim:Vector2) -> void:
	if not aim.is_finite() or absf(aim.x)<490.:return
	var side:=signf(aim.x)
	var d:=absf(aim.x)
	var hand:=_blade_wrist()
	var origin:=Vector2(side*clampf(hand.x*side,163.,336.),clampf(hand.y,-497.,-277.))
	var open:=smoothstep(.0,.058,t)
	var cast:=smoothstep(.096,.161,t)
	var alpha:=smoothstep(.0,.028,t)*(1.-smoothstep(.137,.222,t))
	var span:=minf(476.,d*.242)*(.38+.62*open)
	var splay:=open*(1.-smoothstep(.105,.154,t))
	var turn:=-.43+.62*open+.14*sin(PI*cast)
	var axis:=Vector2(side*cos(turn),sin(turn))
	var held:=origin+axis*(span*.84)
	var tip:=held.lerp(origin.lerp(aim,.82),cast)+Vector2(0.,103.*sin(PI*cast))
	# Keep the old opening and endpoint. Lower the middle of the arc
	# towards the foot plane as the native card rises out of the lane.
	if cast>.014:
		var room:=smoothstep(1220.,2120.,d)
		var dip:=room*smoothstep(.014,.285,cast)*(1.-smoothstep(.661,.992,cast))
		tip.y=lerpf(tip.y,-24.,dip)
		var bank:=turn-.34*dip-.17*room*sin(PI*smoothstep(.50,1.,cast))
		axis=Vector2(side*cos(bank),sin(bank))
		_dart_wake42(c,aim,absf(tip.x)-span*.18,0.,alpha*smoothstep(.078,.49,cast))
	if _front_seat>0. and side>0.:
		alpha*=smoothstep(165.,425.,absf(tip.x-span*.5-_front_seat))
	_dart41(c,tip,axis.angle(),span,splay,1.-1.64*open,alpha)


# One low, painted crescent. The light edge bows down in the atlas.
# Mirror X only, clip short lanes and keep both ends off the HUD.
func _dart_wake42(c:CinemaStageCanvas,aim:Vector2,front:float,close:float,a:float) -> void:
	if a<.006 or not aim.is_finite():return
	var side:=signf(aim.x)
	var d:=absf(aim.x)
	var seat:=_front_seat if side>0. else _rear_seat
	var start:=maxf(602.,seat+354. if seat>0. else 0.)
	var end:=minf(front,minf(2540.,d*.658))
	var path:=end-start
	if path<154.:return
	var opacity:=a*(1.-close)*smoothstep(154.,567.,path)
	var length:=path*(1.-.63*close)
	var width:=minf(143.,length*.133)*(1.-.45*close)
	var center:=Vector2(side*(end-length*.5),-68.-width*.09)
	var dims:=Vector2(side*length,width)
	DartArt41.image(c,DartArt41.BRUSH,DartArt41.DARK,center,dims*Vector2(1.,1.36),0.,opacity*.78)
	DartArt41.image(c,DartArt41.BRUSH,DartArt41.SILVER,center,dims,0.,opacity*.89,Vector2(.5,.5),Color("d4e1fa"))


# This function begins on AfterDamageGiven, including fully blocked hits.
# Repeated beats get distinct approach angles without replaying the hand.
func _land41(c:CinemaStageCanvas,t:float,hit:Vector2,beat:int) -> void:
	if not hit.is_finite() or absf(hit.x)<85.:return
	var side:=signf(hit.x)
	var z:=clampf(absf(hit.x)/1430.,.18,1.)
	var lane:=float((beat-1)%3)
	var fold:=smoothstep(.033,.164,t)
	var out:=smoothstep(.092,.296,t)
	var a:=1.-smoothstep(.132,.295,t)
	var fan:=sin(PI*smoothstep(.0,.186,t))
	var axis:=Vector2(side,.255-.17*lane-.16*fold).normalized()
	var tip:=hit-axis*(28.+51.*out)*z
	var span:=(695.-63.*fold-292.*out)*z
	var n:=axis.orthogonal()*side
	var cut:=minf(1130.*z,absf(hit.x)*.52)
	if _front_seat>0. and side>0.:
		var room:=maxf(0.,hit.x-_front_seat-226.)
		span=minf(span,room*.88)
		cut=minf(cut,room)
	if span<21.:return
	# Start at the actual target. Split the wet trail away from the bevel
	# and draw it back into the notch without a second strike.
	for j:int in 2:
		var sign_y:=-1. if j==0 else 1.
		var end:=tip-axis*(span*.57)
		var tail:=tip-axis*cut+n*sign_y*(46.+118.*fan)*z
		var mid:=(tail+end)*.5+n*sign_y*158.*fan*z
		_wash(c,tail.lerp(end,fold),mid.lerp(end,fold),end,25.*z, .81*(1.-fold),Color("67568c"),Color("ffe7b0") if j==0 else Color("9ce7f5"))
	_dart41(c,tip,axis.angle(),span,.12+.84*fan,.68-1.49*fold,a)
	var spark:=smoothstep(.0,.108,t)
	_fleck(c,7,tip-axis*17.*z,Vector2.ONE*(125.-54.*spark)*z,axis.angle(),.83*(1.-spark))


func _update_attack_enemies(t: float) -> void:
	if _throw_beat >= 0:
		return
	if _targets_local.is_empty():
		return
	var dur := maxf(0.80, _duration_sec)
	var n_t := _targets_local.size()
	var tint := _rim_tint_color()
	var is_heavy := (_active_tier != "tier_b" or _active_anim == "card_heavy_predator")
	# Match the contact poses. Keep one hit per target, including Skewer,
	# whose subsequent strokes each start a separate real attack.
	var lead: float = CONTACT_LEADS.get(_active_anim, dur * 0.30)
	# Keep these five knife poses below the native rising damage numbers.
	# Other attacks retain their own entry angle, height and timing.
	var close_cut := CONTACT_LEADS.has(_active_anim)
	var contact_y := -48.0 if close_cut else -275.0
	# Deliver the spark on the target. The incoming blade stops on the near
	# edge, leaving the centre free for the previous falling number.
	var volley := close_cut and _active_anim.begins_with("card_combo_")
	var flight := _shiv_flight_active()

	# Dual-purpose attack+block cards (`dash`) ALSO pop crisp `vfx_hd_03` shield on recovery!
	if SHIELD_CARDS.has(_active_card_key):
		var sh_a := _env_alpha(t, dur * 0.46, dur * 0.58, dur * 0.80, dur - 0.04)
		if is_instance_valid(_shield_sprite) and is_instance_valid(_shield_mat):
			_shield_sprite.visible = (sh_a > 0.005)
			if _shield_sprite.visible:
				_shield_visible_ever = true
				_shield_sprite.position = Vector2(363., -398.) if _active_card_key=="dash" else Vector2(215., -455.)
				_shield_sprite.scale = Vector2(0.32, 0.52)
				_shield_mat.set_shader_parameter("u_time", t)
				_shield_mat.set_shader_parameter("u_tint_color", Color(1.0, 0.92, 0.62, 1.0))
				_shield_mat.set_shader_parameter("u_alpha_scale", sh_a * 0.86)

	for ei in range(mini(n_t, _burst_pool.size())):
		var tgt: Vector2 = _targets_local[ei]
		var t_strike := lead + float(ei) * 0.07
		var t_imp := t_strike + 0.16

		# Independent enemy-space diagonal crystal blade plunge (ZERO torso-attached ribbons!)
		if not flight and ei < _attack_blades.size():
			var ab_d: Dictionary = _attack_blades[ei]
			var sp: Sprite2D = ab_d["sprite"]
			var ba := _env_alpha(t, t_strike, t_strike + 0.04, t_imp + 0.10, t_imp + 0.24)
			if volley:
				ba = _env_alpha(t, t_strike, t_strike + 0.04, t_imp - 0.036, t_imp + 0.028)
			if is_instance_valid(sp):
				sp.visible = (ba > 0.005)
			if is_instance_valid(sp) and sp.visible:
				var fu := clampf((t - t_strike) / 0.16, 0.0, 1.0)
				var ang := deg_to_rad(52.0 if ei % 2 == 0 else 44.0)
				if close_cut:
					ang = deg_to_rad(18.0 if is_heavy else 10.0)
				var dir := Vector2(cos(ang), sin(ang))
				var land := tgt + Vector2(-188.0 if volley else 0.0, contact_y if close_cut else -245.0)
				var start_p := land - dir * (205.0 if close_cut else 480.0)
				sp.position = start_p.lerp(land, fu * fu)
				sp.rotation = ang + PI * 0.5
				var sc := 0.29 if volley else (0.44 if is_heavy else 0.36)
				# Roll about the tip. Land, time, direction and hit callbacks stay the same.
				var roll:=sin(4.56*fu-.91+.57*ei+3.*maxf(0.,t-t_imp))
				_moon_view(sp,.94*roll)
				sp.scale=Vector2(sc*1.31,sc*1.5*(1.35 if fu<1. else 1.))
				sp.modulate=Color(tint.lerp(Color.WHITE,.75),ba)

		# Blazing `vfx_hd_08a` cross-slash starburst directly on target!
		var bs := _burst_pool[ei]
		var burst_a := _env_alpha(t, t_imp - 0.02, t_imp + 0.04, t_imp + 0.18, t_imp + 0.40)
		bs.visible = not flight and burst_a > 0.005
		if bs.visible:
			var bu := clampf((t - (t_imp - 0.02)) / 0.42, 0.0, 1.0)
			bs.position = tgt + Vector2(0.0, contact_y)
			# A warm four-point flare from the same painted night as the character.
			# Keep the hit center fixed while the glint unfurls along the stroke.
			var spin:=smoothstep(.06,.78,bu)
			var sc:=lerpf(.43,.97 if is_heavy else .76,1.-pow(1.-bu,3.))
			bs.texture=FOLIO_INK
			bs.region_enabled=true
			bs.region_rect=FOLIO_CLIPS[6 if ei%2==0 else 7]
			bs.scale=Vector2(sc*(.71+.28*spin),sc)
			bs.rotation=.42-.53*spin+.43*float(ei)
			bs.modulate=Color(Color("fff0e1").lerp(tint,.19),burst_a*(.83-.23*spin))

		if t >= t_imp:
			_fire_hit_once("atk_e%d" % ei, ei, _active_rim if _active_rim in ["cyan", "gold", "emerald"] else "violet")

	# The flight carries its own flash. The normal hit callback above still runs.
	if flight:
		return
	# Bursting prism shards at primary enemy impact
	var sh_t0 := lead + minf(dur * 0.12, 0.16) if close_cut else dur * 0.42
	var sh_a := _env_alpha(t, sh_t0, sh_t0 + 0.06, sh_t0 + 0.24, sh_t0 + 0.46)
	var sh_n := mini(8 if is_heavy else 5, _shard_pool.size())
	var tgt0: Vector2 = _targets_local[0] + Vector2(0.0, contact_y)
	for si in range(sh_n):
		var sh := _shard_pool[si]
		sh.visible = (sh_a > 0.005)
		if sh.visible:
			var su := clampf((t - sh_t0) / 0.46, 0.0, 1.0)
			var ang := float(si) * TAU / float(sh_n) + .28 + .27*sin(2.63*si)
			var rad := lerpf(37., 224.+31.*sin(7.4*si),1.-pow(1.-su,2.2))
			sh.position = tgt0 + Vector2(cos(ang) * rad, sin(ang) * rad * (0.32 if close_cut else 0.85))
			sh.rotation = ang + t * 5.0
			var sc := 0.22 * (1.0 - su * 0.35)
			sh.scale = Vector2(sc, sc)
			sh.modulate=Color(Color("c7aedb").lerp(Color("f8ddc0"),.5+.5*sin(4.*si)),sh_a*.66)


# --- GRAND FINALE LOCAL FALLBACK (when EnableFullScreenFinisherEffects == false) ---
func _update_grand_finale_local_fallback(t: float) -> void:
	var n_t := _targets_local.size()
	var a := _env_alpha(t,.01,.128,.66,1.68)
	for ei in range(n_t):
		if t>=.085:_fire_hit_once("gf_loc_%d" % ei,ei,"gold")
	var shine := _env_alpha(t,.008,.076,.168,.36)
	for ei in range(mini(n_t,_burst_pool.size())):
		var burst := _burst_pool[ei]
		burst.visible=shine>.005
		if burst.visible:
			burst.position=_targets_local[ei]+Vector2(0.,-27.)
			burst.rotation=-.48+.08*ei
			burst.scale=Vector2(.74,.19)*(.75+.25*shine)
			burst.modulate=Color(.93,.86,.78,shine*.68)
	for pi in range(_petal_pool.size()):
		var pt := _petal_pool[pi]
		pt.visible = (a > 0.005)
		if pt.visible:
			pt.position = Vector2(lerpf(-120.0, 2100.0, float(pi) / float(_petal_pool.size())) + sin(t * 2.5 + float(pi)) * 75.0, -900.0 + fmod(t * 360.0 + float(pi) * 110.0, 960.0))
			pt.rotation = t * 3.0 + float(pi)
			pt.scale = Vector2(0.28, 0.28)
			pt.modulate = Color(1.0, 0.96, 0.94, a * 0.90)


# Each stroke has a broad, quiet shoulder and a narrow, moving gleam.
# The strip ends fade into the painted texture, even at low sampling rates.
const FOLIO_INK := preload("res://gemini_silent/vfx_hd/hakimi_star_folio.png")
const FOLIO_CLIPS := [Rect2(8,24,411,380),Rect2(439,31,395,355),Rect2(869,38,362,356),Rect2(8,451,399,319),Rect2(413,434,421,361),Rect2(858,435,374,361),Rect2(26,833,387,387),Rect2(444,833,367,387),Rect2(865,831,348,370)]
func _fleck(c:CinemaStageCanvas,idx:int,center:Vector2,span:Vector2,angle:float,light:float,tint:=Color.WHITE) -> void:
	if light<.003:return
	c.draw_set_transform(center,angle)
	c.draw_texture_rect_region(FOLIO_INK,Rect2(-span*.5,span),FOLIO_CLIPS[idx],Color(tint,light))
	c.draw_set_transform(Vector2.ZERO)

func _wash(c:CinemaStageCanvas,start:Vector2,bend:Vector2,finish:Vector2,width:float,weight:float,ink:Color,pearl:Color) -> void:
	if weight<.003:return
	var n:=10 if _quality_tier>1 else 6
	var xy:=PackedVector2Array()
	var colors:=PackedColorArray()
	var order:=PackedInt32Array()
	for i in range(n+1):
		var q:=float(i)/n
		var edge:=maxf(0.,sin(PI*q))
		var mid:=start.lerp(bend,q).lerp(bend.lerp(finish,q),q)
		var norm:=(bend-start).lerp(finish-bend,q).normalized().orthogonal()
		var shoulder:=norm*(width*edge*(1.22-.54*q))
		var pigment:=ink.lerp(pearl,q)
		xy.append(mid-shoulder)
		xy.append(mid-shoulder*.12)
		xy.append(mid+shoulder*.21)
		xy.append(mid+shoulder)
		colors.append(Color(ink,0.))
		colors.append(Color(pigment,weight*edge*.59))
		colors.append(Color(pearl,weight*edge*.91))
		colors.append(Color(ink,0.))
		if i<n:
			for j in 3:
				var k:=i*4+j
				order.append_array(PackedInt32Array([k,k+1,k+4,k+1,k+5,k+4]))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),order,xy,colors)

func _page_turn(c:CinemaStageCanvas,t:float,dur:float) -> void:
	var beat:=clampf(t/dur,.0,1.)
	var a:=_env_alpha(beat,.14,.30,.61,.92)
	if a<.005:return
	var surge:=_active_card_key=="adrenaline"
	var dark:=_active_card_key=="nightmare"
	var pull:=_active_card_key in ["prepared","tactician","reflex","tools_of_the_trade"]
	var fold:=_active_card_key=="calculated_gamble"
	var way:=1. if pull else -1.
	var count:=2 if pull or _quality_tier<2 else 3
	var tint:=Color("ddb6ff") if dark else Color("f6c78f") if surge else Color("b5c9ef")
	var moon:=Color("ede6ff")
	var origin:=Vector2(-136.,-279.)
	var summit:=Vector2(-355.,-620. if surge else -504.)
	var far:=Vector2(-248.,-713. if surge else -580.)
	_wash(c,origin,summit,far,31.,a*.49,tint,moon)
	for i in count:
		var v:=clampf((beat-.14-.068*i)*1.57,0.,1.)
		var phase:=1.-v if pull else v
		var center:=origin.lerp(summit,phase).lerp(summit.lerp(far,phase),phase)
		center+=Vector2((i-.9)*76.,(i-1)*34.)*sin(PI*phase)
		var tilt:=(.78-phase*1.85+.23*i)*way
		var flip:=.21+.79*absf(cos(PI*(v+.20*i))) if fold else .87+.11*sin(5.*v+i)
		var size:=(121. if surge else 107.)*(.66+.44*sin(PI*v))
		_fleck(c,8,center,Vector2(flip,1.16)*size,tilt,a*(.46+.32*sin(PI*v)),tint)
		_fleck(c,6 if surge else 7,center+Vector2(28.,-38.).rotated(tilt),Vector2.ONE*(29.+16.*sin(PI*v)),tilt,a*.92)
	if dark:_fleck(c,4,far,Vector2(169.,135.),.25,a*.56)

func _ward_ink(c:CinemaStageCanvas,at:Vector2,t:float,a:float,span:float) -> void:
	var wave:=smoothstep(.08,.63,t)
	var gold:=Color("f8c68e")
	var iris:=Color("b9b4ef")
	var pale:=Color("fff3d5")
	var side:=Vector2(span*.62,span*.95)
	if _active_card_key=="defend_silent":
		var q:=_brace_progress(t)
		side.x*=.18+.95*q
		wave=smoothstep(.19,.51,t)*(1.-smoothstep(.70,.94,t))
		a*=.34+.66*q
	for i in [-1.,1.]:
		var x:=side.x*float(i)
		var lower:=at+Vector2(0.,side.y)
		var turning:=at+Vector2(x*1.47,side.y*.4)
		var crest:=at+Vector2(x,-side.y*.68)
		_wash(c,lower,turning,crest,14.,a*.70,iris,gold)
		var point:=lower.lerp(turning,wave).lerp(turning.lerp(crest,wave),wave)
		_fleck(c,6,point,Vector2.ONE*(22.+24.*wave),float(i)*.32,a*.88,pale)
	_fleck(c,7,at,Vector2.ONE*(92.-30.*wave),.1,a*.49)

# Short, player-side substitutes only when the status costume is switched off.
# They never reach a target and never claim a card, block or damage result.
func _draw_local_power(c: CinemaStageCanvas, t: float) -> void:
	var a := _env_alpha(t, .0, .062, .49, .72) if _active_card_key == "speedster" else _env_alpha(t, .03, .17, .46, .72)
	if a < .005:
		return
	var u := smoothstep(.03, .69, t)
	var lift := sin(PI * u)
	var z := clampf(_scene_reach / 1100., .66, 1.)
	var pale := Color("ecfffc")
	match _active_card_key:
		"infinite_blades":
			# A scabbard closes over a returning pair of glints. Nothing is dealt.
			var clasp := Vector2(414., -281. - 42. * lift) * z
			_fleck(c, 3, clasp, Vector2(278., 173.) * z, .04 - .19 * lift, a * .97)
			for side: float in [-1., 1.]:
				var end := clasp + Vector2(side * 152., -67.) * z
				var hinge := clasp + Vector2(0., -33.) * z
				var arch := Vector2(side * 86., -150.) * z
				_wash(c, hinge, hinge + arch, end, 18. * z, .72 * a, Color("9672ce"), pale)
				_wash(c, end, end - arch * .59, hinge, 13. * z, .53 * a, Color("87cafa"), pale)
				var pos := hinge + Vector2(side * 152. * lift, -34. * lift - 49. * side * sin(TAU * u)) * z
				_fleck(c, 7, pos, Vector2(48., 106.) * z, side * (.62 - u), .94 * a)
		"noxious_fumes":
			# Keep the opening vapour wound around the stopper, away from enemies.
			var glass := Vector2(373., -243. - 19. * lift) * z
			var lip := glass + Vector2(36., -77.) * z
			for i in 3:
				var f := clampf((t - .061 * i) / .49, 0., 1.)
				var curl := Vector2(57. * sin(f * TAU + 2.06 * i), -152. * f) * z
				var tint := Color("83dac6") if i != 1 else Color("aaa4ef")
				_ink28(c, BREW_MIST, lip + curl, Vector2(267., 157.) * z, f - .65, tint, .38 * a * sin(PI * f))
			_fleck(c, 2, glass, Vector2(196., 199.) * z, -.14, .95 * a)
			_fleck(c, 7, lip, Vector2.ONE * (38. + 43. * lift) * z, t, .83 * a)
		"speedster":
			DEAL.flight(c,t,z,a)
			# Three low foot wakes shorten on the rebound. No shield or enemy stroke.
			for i in 3:
				var f := smoothstep(.041 * i, .52 + .041 * i, t)
				var toe := Vector2(169. + f * (446. - 55. * i), -77. - 37. * i) * z
				var heel := Vector2(57. + 302. * u * u, -94. - 15. * i) * z
				var arc := heel.lerp(toe, .56) + Vector2(0., 52. - 44. * i) * z
				_wash(c, heel, arc, toe, (21. - 4. * i) * z, a*.64, Color("46999e"), pale)
				_fleck(c, 7, toe, Vector2(97., 55.) * z, -.13 * i, a)

func _draw_stage_canvas(c: CinemaStageCanvas, layer_id: String) -> void:
	if layer_id=="front" and _flank_age<.32 and _quality_tier>0 and _extended_vfx_enabled:
		EDGES.close_flank(c,_flank_at,_flank_age,_flank_entry)
	if _active_mode == "" or _quality_tier <= 0 or not _extended_vfx_enabled:
		return
	var t := _elapsed_sec
	var dur := maxf(0.80, _duration_sec)
	if _active_mode == "colorless_scene":
		if layer_id == "back": COLORLESS.paint(c, _active_card_key, t, _quality_tier, _cast_points, _front_seat, _rear_seat)
		return
	if _active_mode == "skill_scene":
		# Both layers sample the same play clock. Never leave a far arc
		# on the foreground canvas after the corresponding blade has crossed.
		if _active_card_key in APOTHECARY_KEYS:
			if layer_id=="front":
				var palm := _blade_wrist()
				if _active_card_key=="bubble_bubble" and is_instance_valid(_spine_sprite):
					palm = _tap_point28("potion_flask_hand",Vector2(0.,25.))
				APOTHECARY.paint(c,_active_card_key,t,palm,_cast_points,_dose_points,_dose_times,_quality_tier,-_rear_seat if _rear_seat>0. else _front_seat)
			return
		if _active_card_key == "blade_dance" and layer_id in ["front", "back"]:
			BLADES.paint(c, _active_card_key, t, dur, _quality_tier, _scene_reach, _rear_seat, layer_id == "back")
		elif layer_id == "front":
			if _active_card_key in LOCAL_POWER_KEYS:
				# The swallow marks the cast. The outfit owns the lasting speed buff.
				if _active_card_key == "speedster" or not is_instance_valid(_auras_ctrl) or not _auras_ctrl.get("_auras_enabled"):
					_draw_local_power(c, t)
			elif _active_card_key in DEAL_KEYS:
				DEAL.paint(c, _active_card_key, t, _quality_tier, _blade_wrist(), _sky_gifts)
			elif _active_card_key in KEEL_KEYS:
				var grip:=_deal_plant() if _active_card_key=="tactician" else (_blade_wrist() if _active_card_key=="reflex" else Vector2.ZERO)
				KEEL.paint(c, _active_card_key, t, _quality_tier, _cast_points, _sky_gifts, grip)
			elif _active_card_key in MOON_KEYS:
				var wrist := _blade_wrist() if _active_card_key=="deflect" else Vector2.ZERO
				MOON.paint(c,_active_card_key,t,wrist,_mirror_earned)
			elif _active_card_key in VIOLET_KEYS:
				var hand := _blade_wrist() if _active_card_key in ["up_my_sleeve","cloak_and_dagger","adrenaline"] else Vector2.ZERO
				VIOLET.paint(c, _active_card_key, t, _quality_tier, _cast_points, _sky_gifts, hand, _release_points)
			elif _active_card_key in INK_KEYS:
				INK_CAST.paint(c, _active_card_key, t, _quality_tier, _cast_points, _sky_gifts)
			elif _active_card_key in ["dagger_spray", "flick_flack"]:
				SKY.paint(c, _active_card_key, t, dur, _quality_tier, _cast_points, _sky_beat)
			elif _active_card_key in SKY_KEYS:
				STORM.paint(c, _active_card_key, t, _quality_tier, _cast_points, _sky_beat, _sky_gifts)
			elif _active_card_key in ["dagger_throw","predator"]:
				SWIFT.paint(c, _active_card_key, t, _cast_points, _spine_sprite, _front_seat)
			elif _active_card_key in HUNT_KEYS:
				HUNT.paint(c, _active_card_key, t, dur, _quality_tier, _cast_points)
			elif _active_card_key in EDGE_KEYS:
				EDGES.paint(c, _active_card_key, t, dur, _quality_tier, _cast_points, _cut_count)
			elif _active_card_key in BIND_KEYS:
				BINDS.paint(c, _active_card_key, t, dur, _quality_tier, _cast_points, _cast_tension)
			elif _active_card_key in WAVE_KEYS:
				WAVES.paint(c, _active_card_key, t, dur, _quality_tier, _cast_points)
			elif _active_card_key in STEP_KEYS:
				STEPS.paint(c, _active_card_key, t, dur, _quality_tier, _scene_reach, _guarded_at)
			elif _active_card_key in WARD_KEYS:
				WARDS.paint(c, _active_card_key, t, dur, _quality_tier, _scene_reach, _rear_seat)
			else:
				BLADES.paint(c, _active_card_key, t, dur, _quality_tier, _scene_reach, _rear_seat)
		return
	if _throw_beat >= 0:
		if layer_id == "front":
			_draw_throw_contact(c, t)
		return
	# Dedicated contact cues already supply the glint. A delayed generic
	# slash here would cross the number and imply an extra swing.
	if CONTACT_LEADS.has(_active_anim) or _shiv_flight_active():
		return
	if _active_card_key == "envenom":
		if layer_id == "front":
			INK_CAST.coat(c,t)
		return
	if _active_anim.begins_with("card_brew_") and layer_id=="front":
		_brew28(c,t)
		return
	if layer_id=="back" and _active_mode=="self_draw_cycle":
		# The worn layer already owns this opening while enabled.
		if _active_card_key=="tools_of_the_trade" and is_instance_valid(_auras_ctrl) and _auras_ctrl.get("_auras_enabled"):
			return
		_page_turn(c,t,dur)
	elif layer_id=="back" and _active_mode=="self_power_buff":
		if _active_card_key in ["bullet_time","concoct"] or not is_instance_valid(_auras_ctrl) or not _auras_ctrl.get("_auras_enabled"):
			var turn:=_env_alpha(t/dur,.12,.29,.49,.8)
			var slow:=_active_card_key=="bullet_time"
			var center:=Vector2(-242.,-488.+31.*cos(t*5.))
			_fleck(c,1 if slow else 2,center,Vector2(185.,175.),t*.68,turn*.81)
			_wash(c,center+Vector2(35.,99.),center+Vector2(-174.,23.),center+Vector2(-75.,-111.),16.,turn*.53,Color("8ea4ed"),Color("ffe6cd"))
	elif _active_mode == "cloak_and_dagger" and layer_id == "back":
		var ba:=_env_alpha(t,.20,.34,.72,.92)
		if ba>.005:
			_fleck(c,4,Vector2(-152.,-406.),Vector2(427.,362.),.31-t*.53,.66*ba)
			_wash(c,Vector2(-72.,-148.),Vector2(-530.,-235.),Vector2(-302.,-590.),21.,ba*.76,Color("9767cf"),Color("ffe4ce"))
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
			var span:=220.*(_shield_sprite.scale.y/.72) if is_instance_valid(_shield_sprite) else 204.
			_ward_ink(c,_ward_at(t),t/dur,sa,span)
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
# Two brush cuts stay local to the resolved target. No gameplay callbacks here.
				var swing:=clampf((t-t_imp+.045)/.383,0.,1.)
				var ease:=smoothstep(.04,.82,swing)
				var ice:=Color("dae5ff")
				var rose:=Color("d5aaf2").lerp(col,.23)
				var tilt:=lerpf(-.09,.07,ease)
				var bend:=tgt+n1*(33.+16.*ease)
				var behind:=tgt-d1*(1.-ease*.18)
				var point:=tgt+d1*(.68+ease*.55)
				_wash(c,behind,bend,point,32.*sa,sa*.78,rose,ice)
				_wash(c,behind+n1*7.,bend+n1*7.,point,9.*sa,sa,ice,Color("fff3dd"))
				_fleck(c,6,behind.lerp(bend,ease).lerp(bend.lerp(point,ease),ease),Vector2(69.,82.),tilt,.76*sa)
				if is_heavy:
					var cross:=n1*slen*.68
					_wash(c,tgt-cross,tgt-d1*.19,tgt+cross,21.*sa,sa*.84,Color("b49ada"),Color("fae5cf"))
	elif _active_mode == "attack_enemies" and layer_id == "zone_b":
		# Crisp short local hand weapon-tip glint <= 125px (ZERO torso-attached ribbons!)
		var ga := _env_alpha(t, dur * 0.24, dur * 0.32, dur * 0.44, dur * 0.54)
		if ga > 0.005:
			var col := _rim_tint_color()
			var c_pt := Vector2(165.0, -455.0)
			_wash(c,c_pt+Vector2(38.,-92.),c_pt+Vector2(144.,-24.),c_pt+Vector2(52.,72.),16.,ga*.89,col,Color("ffeacf"))
			_fleck(c,6,c_pt+Vector2(95.,-12.),Vector2(54.,63.),t,ga*.79)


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
		"colorless_anchor_count": _cast_points.size() if _active_mode == "colorless_scene" else 0,
		"hose_stream_nodes": 0,
		"noxious_fog_peak_alpha": snappedf(_noxious_fog_peak_alpha, 0.001),
		"shield_visible_ever": _shield_visible_ever,
		"local_fallback_active": (_active_mode == "grand_finale" and not _use_fullscreen_finale),
	}

# R28. Use world positions in the same local Spine frame as the combat layer.
# No damage, power or target-selection events are dispatched here.
const BREW_DROP:=preload("res://gemini_silent/vfx_hd/vfx_hd_13b_accelerant_drop.png")
const BREW_MIST:=preload("res://gemini_silent/vfx_hd/vfx_hd_10_toxic_fog_plume.png")
const BREW_ATLAS:=preload("res://gemini_silent/vfx_hd/hakimi_voyage.png")
const BREW_AMETHYST:=Color("9176c9")
const BREW_TEA:=Color("a8ee93")
const BREW_MINT:=Color("61edd5")
const BREW_LIGHT:=Color("fff2c3")
var _launch28:=Vector2(326.,-567.)

func _tap_point28(bone_name:String,at:Vector2) -> Vector2:
	var sk=_spine_sprite.call("get_skeleton")
	var joint=sk.call("find_bone",bone_name)
	if not is_instance_valid(joint):return Vector2(274.,-405.)
	return joint.call("local_to_world",at)

func _ink28(c:CinemaStageCanvas,img:Texture2D,where:Vector2,span:Vector2,angle:float,col:Color,a:float) -> void:
	if a<.004:return
	c.draw_set_transform(where,angle)
	var r:=Rect2(-.5*span,span)
	if img==BREW_ATLAS:
		c.draw_texture_rect_region(img,r,Rect2(866,522,444,477),Color(col,a))
	else:c.draw_texture_rect(img,r,false,Color(col,a))
	c.draw_set_transform(Vector2.ZERO)

func _pearl28(c:CinemaStageCanvas,pt:Vector2,r:float,amount:float,tilt:float) -> void:
	if amount<=.006 or r<=1.:return
	# Two refracting edges, a dark reflected foot and one off-centre glint.
	c.draw_circle(pt,r,Color(BREW_AMETHYST,amount*.24),true,-1.,true)
	var d:=Vector2(r,0.).rotated(tilt)
	var v:=d.orthogonal()
	_wash(c,pt-d,pt+v*1.84,pt+d,6.4+.16*r,amount,BREW_AMETHYST,BREW_MINT)
	_wash(c,pt-d,pt-v*1.89,pt+d,5.3+.14*r,amount,BREW_MINT,BREW_LIGHT)
	_fleck(c,7,pt-v*.63-d*.41,Vector2.ONE*r*.98,tilt,amount,BREW_LIGHT)

func _brew28(c:CinemaStageCanvas,t:float) -> void:
	if not is_instance_valid(_spine_sprite) or not _active_enemy_hit_allowed or _targets_local.is_empty():return
	# Let hakimi_poison_impact own the confirmed hitbox. A guessed second
	# plume over a short enemy would paint directly over its intent.
	if _active_card_key=="snakebite" or _active_card_key=="deadly_poison" or _active_card_key=="haze":return
	if _active_card_key=="bouncing_flask" and t>=.759:return
	var low:=_quality_tier<2
	var lip:=_tap_point28("potion_flask_hand",Vector2(0.,25.))
	match _active_card_key:
		"poisoned_stab":
			# The costume follows the blade. Enemy fog and contact run separately.
			return
		"bouncing_flask":
			# Only the wrist toss is cosmetic. Native projectiles own every
			# random target, rebound and landing (including late bounces).
			if t<.47:
				_launch28=lip+Vector2(0.,24.)
				if t<.089:return
				var wind := _env_alpha(t,.089,.272,.371,.47)
				_fleck(c,7,lip+Vector2(13.,-8.),Vector2.ONE*(51.+47.*wind),t*2.,.79*wind,BREW_TEA)
				return
			var u := clampf((t-.47)/.289,0.,1.)
			var lift := 4.*u*(1.-u)
			var spin := smoothstep(.018,.951,u)
			var opacity := 1.-smoothstep(.533,1.,u)
			var reach := 186. if (_rear_seat>0. or _front_seat>0.) else 277.
			var pos := _launch28+Vector2(reach*u,-146.*lift-34.*u)
			var swell := .697+.44*lift
			var size := Vector2(149.,160.)*swell
			var turn := -.471+3.61*spin
			_ink28(c,BREW_ATLAS,pos,size,turn,Color("b8ffdf"),opacity)
			# Rotate the reflected facet with the painted glass, not the canvas.
			var rim := pos+Vector2(31.,-15.).rotated(turn)*swell
			_fleck(c,7,rim,size*.46,turn,opacity*(.23+.58*lift),BREW_LIGHT)
		"bubble_bubble":
			if t<.14 or t>1.23:return
			for i in 3:
				var age:=t-float([.18,.409,.646][i])
				if age<0. or age>.53:continue
				var u:=age/.53
				var b:=Vector2(49.+i*35.+u*81.,-167.*u+38.*sin(5.4*u+i))
				var p:=lip+b
				var radius:=(31.+14.*i)*(.57+.61*smoothstep(0.,.32,u))
				_pearl28(c,p,radius,_env_alpha(u,0.,.18,.57,.76),-.46+i*.193)
				var kick:=smoothstep(.55,.91,u)
				if kick>.01:
					for j in (3 if low else 5):
						var ray:=Vector2.RIGHT.rotated(j*2.41+.17*i)
						_fleck(c,7,p+ray*radius*(.71+kick),Vector2.ONE*41.*(1.-kick),kick,.92*(1.-kick),BREW_TEA)

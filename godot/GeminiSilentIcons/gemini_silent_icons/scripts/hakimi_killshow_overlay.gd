extends CanvasLayer
## Module C-2 (Wave 2 v4.4) — High-Tempo 7.33s Piecewise 1.50x Combat + Dazzling Kill-Explosion Omni Sakuga + 60fps Ambient Loop VFX + Right-Third Atlus Settlements (CanvasLayer 90)
## Choreography:
##   t = 0.00s .. settlement_t : 100% UNOBSTRUCTED 30fps piecewise 1.50x high-tempo explosive Omni combat (`action.ogv`) + synced -14 LUFS Stereo WAV + crisp 60fps detonation shockwave accent!
##   t = settlement_t .. 7.33s : Live 60fps underfoot prism ripples + 18 face-excluded fireflies + Right-Third Atlus Telemetry Settlement (`x = 57%..97%`, 0 overlap!):
##                               - kill_shiv         (det=4.25s, card=5.95s, dur=7.333s) : Staggered One-by-One Shiv Impales -> Prismatic Starlight Explosion + P5 Speed-Cut
##                               - kill_poison       (det=4.48s, card=5.95s, dur=7.333s) : Rapid Galaxy-Sphere Blitz -> Nebula-Venom Supernova Explosion + P3R Liquid-Glass
##                               - kill_grand_finale (det=4.14s, card=6.10s, dur=7.333s) : 3-Hit Astrolabe Blitz -> Golden-Rose Supernova Explosion + Metaphor Royal Plaque
##   t = 7.33s .. 10.60s       : Zero-black-frame dual-player pre-warmed seamless handoff to pixel-locked ambient ping-pong `loop.ogv`!
## Strict Invariants:
##   ZERO box-primitive draws | ZERO negative `z_index` | ZERO built-in GLSL `TIME` | 0.000% 30/60/144fps drift
##   Strict GDScript 4 typing | Click/Space/ESC instant skip after 0.50s grace | 0 leaked nodes on `_exit_tree()`!

signal kill_show_finished(kill_show_id: String)

const BASE_RES_DIR := "res://gemini_silent_icons/kill_show"
const LIVING_PORTRAIT_SHADER := "res://gemini_silent_icons/shaders/hakimi_living_portrait.gdshader"
const AUTO_DISMISS_DEFAULT_SEC := 10.60
const CLICK_GUARD_SEC := 0.50
const ACTION_DUR_SEC := 7.3333
const LOOP_PRECUE_LEAD_SEC := 0.12

const KILL_CONFIGS := {
	"kill_shiv": {
		"style": "atlus_p5_speedcut",
		"headline": "ALL-OUT SHIV FINISHER // 飞刀绝杀",
		"headline_en": "ALL-OUT SHIV FINISHER // HAKIMI",
		"footer_tag": "★  GEMINI SILENT · 哈基米星晶绝杀  ★",
		"footer_tag_en": "★  HAKIMI · STARLIT BLADE FINISHER  ★",
		"accent_a": Color(0.902, 0.118, 0.302, 1.0),  # #E61E4D Persona 5 Crimson-Red
		"accent_b": Color(0.208, 0.969, 1.000, 1.0),  # #35F7FF Electric Star-Cyan
		"gold":     Color(0.961, 0.816, 0.380, 1.0),  # #F5D061 Star-Gold
		"panel_bg": Color(0.051, 0.067, 0.188, 0.95), # #0D1130 Deep Midnight-Indigo
		"detonation_t": 3.85,
		"detonation_center": Vector2(0.52, 0.50),
		"card_start": 5.60,
		"action_dur": 7.0000,
		"auto_dismiss": 10.25,
		"foot_anchor": Vector2(0.365, 0.945),
		"foot_rx_frac": 0.145,
	},
	"kill_poison": {
		"style": "atlus_p3r_liquid_glass",
		"headline": "NEBULA VENOM MELTDOWN // 星云剧毒终结",
		"headline_en": "NEBULA VENOM MELTDOWN // HAKIMI",
		"footer_tag": "◆  哈基米 · 星云炼金剧毒清算  ◆",
		"footer_tag_en": "◆  NEBULA ALCHEMY RECKONING · HAKIMI  ◆",
		"accent_a": Color(0.235, 0.933, 1.000, 1.0),  # #3CEEFF P3R Liquid Cyan
		"accent_b": Color(0.169, 0.498, 1.000, 1.0),  # #2B7FFF Deep Cobalt Glow
		"gold":     Color(0.220, 0.941, 0.706, 1.0),  # #38F0B4 Luminous Venom-Mint
		"panel_bg": Color(0.024, 0.094, 0.165, 0.87), # #06182A Frosted Cobalt-Teal Glass
		"detonation_t": 3.95,
		"detonation_center": Vector2(0.38, 0.52),
		"card_start": 5.60,
		"action_dur": 7.0000,
		"auto_dismiss": 10.25,
		"foot_anchor": Vector2(0.420, 0.935),
		"foot_rx_frac": 0.165,
	},
	"kill_grand_finale": {
		"style": "atlus_metaphor_astrolabe",
		"headline": "GRAND FINALE ENCORE // 极光终幕谢幕",
		"headline_en": "GRAND FINALE ENCORE // HAKIMI",
		"footer_tag": "★  哈基米 · 华丽收场星夜终幕  ★",
		"footer_tag_en": "★  THE GRAND FINALE · HAKIMI CURTAIN CALL  ★",
		"accent_a": Color(0.839, 0.816, 1.000, 1.0),  # #D6D0FF Moonlight Silver-Violet
		"accent_b": Color(0.910, 0.231, 0.392, 1.0),  # #E83B64 Royal Crimson-Rose
		"gold":     Color(1.000, 0.910, 0.588, 1.0),  # #FFE896 Antique Gold-Leaf
		"panel_bg": Color(0.043, 0.039, 0.122, 0.93), # #0B0A1F Velvet-Indigo
		"detonation_t": 4.12,
		"detonation_center": Vector2(0.62, 0.52),
		"card_start": 6.05,
		"action_dur": 7.3333,
		"auto_dismiss": 10.60,
		"foot_anchor": Vector2(0.315, 0.938),
		"foot_rx_frac": 0.158,
	},
}

var _locale_code: String = ""
var _auto_dismiss_custom: bool = false

var _manual_step_mode: bool = false
var _auto_dismiss_sec: float = AUTO_DISMISS_DEFAULT_SEC
var _active: bool = false
var _kill_id: String = ""
var _metric_value: int = 0
var _lethal_damage: int = 0
var _overkill_damage: int = 0
var _combo_damage: int = 0
var _tier_rank: String = "S"
var _has_combo_sub: bool = false
var _is_overkill: bool = false
var _chip_count: int = 2
var _elapsed: float = 0.0
var _has_video: bool = false
var _loop_precued: bool = false
var _loop_started: bool = false
var _fade_alpha: float = 0.0
var _card_spring: float = 0.0
var _card_overshoot: float = 0.0
var _ambient_env: float = 0.0
var _hero_spring: float = 0.0
var _eye_spring: float = 0.0

var _root_ctrl: Control = null
var _loop_video_player: VideoStreamPlayer = null
var _video_player: VideoStreamPlayer = null
var _loop_stream: VideoStream = null
var _hero_tex_rect: TextureRect = null
var _hero_shader_mat: ShaderMaterial = null
var _ambient_vfx_canvas: Control = null
var _vector_canvas: Control = null
var _motes_canvas: Control = null
var _card_root: Control = null
var _lbl_en: Label = null
var _lbl_tier: Label = null
var _lbl_header: Label = null
var _lbl_combo_sub: Label = null
var _lbl_footer: Label = null
var _lbl_skip: Label = null
var _chip_keys: Array[Label] = []
var _chip_vals: Array[Label] = []
var _sfx_player: AudioStreamPlayer = null
var _voice_player: AudioStreamPlayer = null
var _font_bold: Font = null
var _font_reg: Font = null


class KillShowVectorCanvas extends Control:
	var owner_ov: CanvasLayer = null
	var pass_name: String = "vectors"
	func _draw() -> void:
		if is_instance_valid(owner_ov):
			match pass_name:
				"vectors":
					owner_ov.call("_draw_atlus_settlement", self)
				"ambient":
					owner_ov.call("_draw_victory_ambient_vfx", self)
				_:
					owner_ov.call("_draw_settlement_sparkles", self)


func _init() -> void:
	name = "HakimiKillShowOverlay"
	layer = 90


func _load_font(path: String) -> Font:
	if FileAccess.file_exists(path):
		var ff := FontFile.new()
		ff.load_dynamic_font(path)
		return ff
	return ThemeDB.fallback_font


func _ready() -> void:
	_font_bold = _load_font("C:/Windows/Fonts/msyhbd.ttc")
	_font_reg = _load_font("C:/Windows/Fonts/msyh.ttc")
	_build_ui()
	visible = false


func _exit_tree() -> void:
	_stop_media()
	_active = false
	_ambient_env = 0.0
	_chip_keys.clear()
	_chip_vals.clear()
	for ch in get_children():
		if is_instance_valid(ch):
			ch.queue_free()
	_ambient_vfx_canvas = null


func _make_label(font: Font, size_px: int, outline_px: int, outline_col: Color) -> Label:
	var lbl := Label.new()
	lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_outline_color", outline_col)
	lbl.add_theme_constant_override("outline_size", outline_px)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


func _build_ui() -> void:
	_root_ctrl = Control.new()
	_root_ctrl.name = "KillShowRoot"
	_root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root_ctrl)

	# 1A) Pre-warmed seamless ambient loop player underneath (0-frame black gap on handoff!)
	_loop_video_player = VideoStreamPlayer.new()
	_loop_video_player.name = "OmniAmbientLoopBackdrop"
	_loop_video_player.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loop_video_player.expand = true
	_loop_video_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loop_video_player.visible = false
	_root_ctrl.add_child(_loop_video_player)

	# 1B) Primary 10.0s Gemini Omni 1.2 Flash anime combat player (100% unobstructed until settlement_t!)
	_video_player = VideoStreamPlayer.new()
	_video_player.name = "OmniAnimeActionBackdrop"
	_video_player.set_anchors_preset(Control.PRESET_FULL_RECT)
	_video_player.expand = true
	_video_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_video_player.finished.connect(_on_action_video_finished)
	_root_ctrl.add_child(_video_player)

	# 2) Optional fallback-only Hero Splash (NEVER rendered when Omni .ogv is present!)
	_hero_tex_rect = TextureRect.new()
	_hero_tex_rect.name = "FallbackHeroSplashPortrait"
	_hero_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_tex_rect.visible = false
	if ResourceLoader.exists(LIVING_PORTRAIT_SHADER):
		var shd := ResourceLoader.load(LIVING_PORTRAIT_SHADER) as Shader
		if shd != null:
			_hero_shader_mat = ShaderMaterial.new()
			_hero_shader_mat.shader = shd
			_hero_shader_mat.set_shader_parameter("u_time", 0.0)
			_hero_shader_mat.set_shader_parameter("u_shimmer_strength", 0.24)
			_hero_tex_rect.material = _hero_shader_mat
	_root_ctrl.add_child(_hero_tex_rect)

	# 2B) Subtle Live 60fps Victory Loop Ambient VFX (horizontal underfoot ripples + 18 face-excluded fireflies!)
	#     Placed strictly AFTER video/hero and BEFORE right-third Atlus card (ZERO negative z_index!)
	var amb_mat := CanvasItemMaterial.new()
	amb_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_ambient_vfx_canvas = KillShowVectorCanvas.new()
	_ambient_vfx_canvas.name = "VictoryLoopAmbientVfx"
	_ambient_vfx_canvas.owner_ov = self
	_ambient_vfx_canvas.pass_name = "ambient"
	_ambient_vfx_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ambient_vfx_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ambient_vfx_canvas.material = amb_mat
	_root_ctrl.add_child(_ambient_vfx_canvas)

	# 3) Live Vector Atlus Settlement Backdrop (Right-Third x=57%..97%, pure polygon/polyline vectors!)
	_vector_canvas = KillShowVectorCanvas.new()
	_vector_canvas.name = "AtlusSettlementVectorArt"
	_vector_canvas.owner_ov = self
	_vector_canvas.pass_name = "vectors"
	_vector_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vector_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(_vector_canvas)

	# 4) Settlement Card Typography & Telemetry Chips
	_card_root = Control.new()
	_card_root.name = "SettlementCardTextRoot"
	_card_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_root.visible = false
	_root_ctrl.add_child(_card_root)

	var dark_out := Color(0.02, 0.03, 0.09, 0.96)
	_lbl_en = _make_label(_font_bold, 18, 4, dark_out)
	_card_root.add_child(_lbl_en)

	_lbl_tier = _make_label(_font_bold, 26, 5, dark_out)
	_lbl_tier.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_root.add_child(_lbl_tier)

	_lbl_header = _make_label(_font_bold, 36, 8, dark_out)
	_card_root.add_child(_lbl_header)

	_chip_keys.clear()
	_chip_vals.clear()
	for _i in range(3):
		var lk := _make_label(_font_bold, 20, 4, dark_out)
		var lv := _make_label(_font_bold, 34, 6, dark_out)
		lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_card_root.add_child(lk)
		_card_root.add_child(lv)
		_chip_keys.append(lk)
		_chip_vals.append(lv)

	_lbl_combo_sub = _make_label(_font_bold, 18, 4, dark_out)
	_lbl_combo_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_combo_sub.visible = false
	_card_root.add_child(_lbl_combo_sub)

	_lbl_footer = _make_label(_font_bold, 16, 4, dark_out)
	_card_root.add_child(_lbl_footer)

	# 5) Subtle Additive Settlement Edge Sparkles (Strictly right-third around the Atlus card!)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_motes_canvas = KillShowVectorCanvas.new()
	_motes_canvas.name = "AtlusSettlementSparkles"
	_motes_canvas.owner_ov = self
	_motes_canvas.pass_name = "motes"
	_motes_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_motes_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_motes_canvas.material = add_mat
	_root_ctrl.add_child(_motes_canvas)

	_lbl_skip = _make_label(_font_reg, 18, 4, Color(0.02, 0.03, 0.08, 0.85))
	_lbl_skip.add_theme_color_override("font_color", Color(0.86, 0.93, 1.0, 0.72))
	_lbl_skip.text = "[点击 / Space / Esc 立即跳过]"
	_root_ctrl.add_child(_lbl_skip)

	# 6) Native AudioStreamWAV SFX + Optional Voice Players
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "KillShowSfxPlayer"
	add_child(_sfx_player)

	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "KillShowVoicePlayer"
	add_child(_voice_player)


func set_locale(locale_code: String) -> void:
	_locale_code = locale_code.strip_edges().to_lower()


func _is_chinese_locale() -> bool:
	var loc := _locale_code
	if loc == "":
		loc = TranslationServer.get_locale().strip_edges().to_lower()
	return loc.begins_with("zh")


func set_manual_step_mode(enabled: bool) -> void:
	_manual_step_mode = enabled


func set_auto_dismiss_sec(sec: float) -> void:
	_auto_dismiss_custom = true
	_auto_dismiss_sec = maxf(2.0, sec)


func is_active() -> bool:
	return _active


func _stop_media() -> void:
	# The fallback still belongs to the last show, including on replacement.
	if is_instance_valid(_hero_tex_rect):
		_hero_tex_rect.texture = null
	if is_instance_valid(_video_player):
		_video_player.stop()
		_video_player.stream = null
		_video_player.visible = true
	if is_instance_valid(_loop_video_player):
		_loop_video_player.stop()
		_loop_video_player.stream = null
		_loop_video_player.visible = false
	_loop_stream = null
	_has_video = false
	_loop_precued = false
	_loop_started = false
	if is_instance_valid(_sfx_player):
		_sfx_player.stop()
		_sfx_player.stream = null
	if is_instance_valid(_voice_player):
		_voice_player.stop()
		_voice_player.stream = null


func _format_overkill(overkill_val: int) -> String:
	var is_zh := _is_chinese_locale()
	if overkill_val > 0:
		return ("+%d 溢出" % overkill_val) if is_zh else ("+%d OVERKILL" % overkill_val)
	return "精准零溢" if is_zh else "EXACT LETHAL"


func play_kill_show(kill_show_id: String, metric_value: int = 0, lethal_damage: int = 0, overkill_damage: int = 0, combo_damage: int = 0) -> bool:
	if not KILL_CONFIGS.has(kill_show_id):
		return false
	_stop_media()
	_kill_id = kill_show_id
	_metric_value = metric_value
	_lethal_damage = maxi(0, lethal_damage)
	_overkill_damage = maxi(0, overkill_damage)
	_combo_damage = maxi(0, combo_damage)
	_is_overkill = (_overkill_damage > 0)
	_has_combo_sub = false
	_elapsed = 0.0
	_fade_alpha = 0.0
	_card_spring = 0.0
	_card_overshoot = 0.0
	_ambient_env = 0.0
	_hero_spring = 0.0
	_eye_spring = 0.0
	_active = true
	visible = true

	var cfg: Dictionary = KILL_CONFIGS[kill_show_id]
	var kdir := "%s/%s" % [BASE_RES_DIR, kill_show_id]

	# Load VideoStreamTheora action.ogv + loop.ogv (dual-player pre-warmed seamless handoff!)
	var act_path := "%s/action.ogv" % kdir
	var loop_path := "%s/loop.ogv" % kdir
	if ResourceLoader.exists(loop_path):
		_loop_stream = ResourceLoader.load(loop_path) as VideoStream
	if ResourceLoader.exists(act_path):
		var act_stream := ResourceLoader.load(act_path) as VideoStream
		if act_stream != null and is_instance_valid(_video_player):
			_has_video = true
			_video_player.visible = true
			_video_player.stream = act_stream
			_video_player.loop = false
			_video_player.play()
			if _loop_stream != null and is_instance_valid(_loop_video_player):
				_loop_video_player.stream = _loop_stream
				_loop_video_player.loop = true
				_loop_video_player.visible = false
	elif _loop_stream != null and is_instance_valid(_loop_video_player):
		_has_video = true
		_loop_started = true
		_loop_precued = true
		_video_player.visible = false
		_loop_video_player.visible = true
		_loop_video_player.stream = _loop_stream
		_loop_video_player.loop = true
		_loop_video_player.play()

	# Load fallback hero_splash ONLY if video stream is unavailable
	if not _has_video:
		var hero_path := "%s/hero_splash.png" % kdir
		if ResourceLoader.exists(hero_path):
			_hero_tex_rect.texture = ResourceLoader.load(hero_path) as Texture2D
		if is_instance_valid(_hero_shader_mat):
			_hero_shader_mat.set_shader_parameter("u_accent_color", cfg["accent_a"])
			_hero_shader_mat.set_shader_parameter("u_time", 0.0)
	else:
		_hero_tex_rect.visible = false

	# Configure v4.5 Bilingual Atlus Tiered Telemetry Copy & Styling (zh=哈基米 / en=Hakimi)!
	var is_zh := _is_chinese_locale()
	if not _auto_dismiss_custom and cfg.has("auto_dismiss"):
		_auto_dismiss_sec = float(cfg["auto_dismiss"])
	_lbl_skip.text = "[点击 / Space / Esc 立即跳过]" if is_zh else "[Click / Space / Esc to Skip]"
	_lbl_en.text = String(cfg["headline"]) if is_zh else String(cfg["headline_en"])
	_lbl_footer.text = String(cfg["footer_tag"]) if is_zh else String(cfg["footer_tag_en"])
	_lbl_combo_sub.visible = false
	_lbl_combo_sub.text = ""

	var overkill_col := Color(1.0, 0.36, 0.48, 1.0) if _is_overkill else Color(0.28, 0.96, 0.74, 1.0)
	if kill_show_id == "kill_shiv":
		var shiv_count := maxi(1, _metric_value)
		var lethal_show := _lethal_damage if _lethal_damage > 0 else _combo_damage
		if shiv_count >= 10:
			_tier_rank = "SSS+"
			_lbl_header.text = "万刃归宗・哈基米光速屠神！" if is_zh else "MYRIAD BLADES · HAKIMI!"
		elif shiv_count >= 6:
			_tier_rank = "SS"
			_lbl_header.text = "狂岚刀舞・无双星刃连斩！" if is_zh else "STARLIGHT BLADE BARRAGE!"
		else:
			_tier_rank = "S"
			_lbl_header.text = "千刃瞬闪・星晶绝杀！" if is_zh else "STAR-CRYSTAL FINISHER!"

		_chip_count = 3
		_lbl_en.add_theme_color_override("font_color", Color(1.0, 0.42, 0.56, 1.0))
		_lbl_tier.text = _tier_rank
		_lbl_tier.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84, 1.0))
		_lbl_header.add_theme_color_override("font_color", cfg["gold"])
		_lbl_footer.add_theme_color_override("font_color", Color(0.76, 0.84, 1.0, 0.86))

		_chip_keys[0].text = "小刀连斩" if is_zh else "SHIV CHAIN"
		_chip_vals[0].text = ("×%d 刀" % shiv_count) if is_zh else ("×%d SHIVS" % shiv_count)
		_chip_keys[0].add_theme_color_override("font_color", Color(0.78, 0.86, 1.0, 0.95))
		_chip_vals[0].add_theme_color_override("font_color", cfg["accent_b"])

		_chip_keys[1].text = "斩杀伤害" if is_zh else "FINISHER DMG"
		_chip_vals[1].text = str(lethal_show) if lethal_show > 0 else "—"
		_chip_keys[1].add_theme_color_override("font_color", Color(0.78, 0.86, 1.0, 0.95))
		_chip_vals[1].add_theme_color_override("font_color", cfg["gold"])

		if _combo_damage > lethal_show and lethal_show > 0:
			_has_combo_sub = true
			_lbl_combo_sub.visible = true
			_lbl_combo_sub.text = ("本回合飞刀总伤 %d" % _combo_damage) if is_zh else ("TURN SHIV TOTAL %d" % _combo_damage)
			_lbl_combo_sub.add_theme_color_override("font_color", Color(1.0, 0.58, 0.72, 1.0))

		_chip_keys[2].text = "伤害溢出" if is_zh else "OVERKILL"
		_chip_vals[2].text = _format_overkill(_overkill_damage)
		_chip_keys[2].add_theme_color_override("font_color", Color(0.78, 0.86, 1.0, 0.95))
		_chip_vals[2].add_theme_color_override("font_color", Color(1.0, 0.82, 0.36, 1.0) if _is_overkill else overkill_col)
		_chip_keys[2].visible = true
		_chip_vals[2].visible = true

	elif kill_show_id == "kill_poison":
		var poison_dmg := maxi(_metric_value, _lethal_damage)
		if poison_dmg >= 100:
			_tier_rank = "SSS+"
			_lbl_header.text = "银河死域・终极剧毒核爆！" if is_zh else "GALACTIC VENOM SUPERNOVA!"
		elif poison_dmg >= 50:
			_tier_rank = "SS"
			_lbl_header.text = "霓虹炼金・超载星云毒爆！" if is_zh else "OVERLOADED NEBULA MELTDOWN!"
		else:
			_tier_rank = "S"
			_lbl_header.text = "星云剧毒・甜蜜融解！" if is_zh else "STARLIGHT VENOM DISSOLVE!"

		_chip_count = 2
		_lbl_en.add_theme_color_override("font_color", cfg["accent_a"])
		_lbl_tier.text = "RANK " + _tier_rank
		_lbl_tier.add_theme_color_override("font_color", Color(0.92, 1.0, 0.99, 1.0))
		_lbl_header.add_theme_color_override("font_color", cfg["gold"])
		_lbl_footer.add_theme_color_override("font_color", Color(0.56, 0.82, 1.0, 0.88))

		_chip_keys[0].text = "单次毒爆结算" if is_zh else "POISON LETHAL"
		_chip_vals[0].text = str(poison_dmg) if poison_dmg > 0 else "—"
		_chip_keys[0].add_theme_color_override("font_color", Color(0.68, 0.90, 0.98, 0.95))
		_chip_vals[0].add_theme_color_override("font_color", cfg["accent_a"])

		_chip_keys[1].text = "伤害溢出" if is_zh else "OVERKILL"
		_chip_vals[1].text = _format_overkill(_overkill_damage)
		_chip_keys[1].add_theme_color_override("font_color", Color(0.68, 0.90, 0.98, 0.95))
		_chip_vals[1].add_theme_color_override("font_color", overkill_col)

		_chip_keys[2].visible = false
		_chip_vals[2].visible = false
		_chip_keys[2].text = ""
		_chip_vals[2].text = ""

	else:
		var finale_dmg := maxi(_lethal_damage, _metric_value)
		_tier_rank = "RANK SSS"
		_lbl_header.text = "零牌库谢幕・星夜极光安可！" if is_zh else "ZERO-DRAW AURORA ENCORE!"

		_chip_count = 2
		_lbl_en.add_theme_color_override("font_color", cfg["accent_a"])
		_lbl_tier.text = _tier_rank
		_lbl_tier.add_theme_color_override("font_color", cfg["gold"])
		_lbl_header.add_theme_color_override("font_color", cfg["gold"])
		_lbl_footer.add_theme_color_override("font_color", Color(1.0, 0.50, 0.64, 0.92))

		_chip_keys[0].text = "终幕斩杀伤害" if is_zh else "FINALE LETHAL"
		_chip_vals[0].text = str(finale_dmg) if finale_dmg > 0 else "—"
		_chip_keys[0].add_theme_color_override("font_color", Color(0.86, 0.84, 1.0, 0.95))
		_chip_vals[0].add_theme_color_override("font_color", cfg["gold"])

		_chip_keys[1].text = "伤害溢出" if is_zh else "OVERKILL"
		_chip_vals[1].text = _format_overkill(_overkill_damage)
		_chip_keys[1].add_theme_color_override("font_color", Color(0.86, 0.84, 1.0, 0.95))
		_chip_vals[1].add_theme_color_override("font_color", Color(1.0, 0.52, 0.66, 1.0) if _is_overkill else overkill_col)

		_chip_keys[2].visible = false
		_chip_vals[2].visible = false
		_chip_keys[2].text = ""
		_chip_vals[2].text = ""

	# Native synced Gemini Omni Stereo WAV SFX (+ optional voice.wav)
	var wav_path := "%s/%s.wav" % [kdir, kill_show_id]
	if ResourceLoader.exists(wav_path):
		var wav := ResourceLoader.load(wav_path) as AudioStream
		if wav != null and is_instance_valid(_sfx_player):
			_sfx_player.stream = wav
			_sfx_player.play()

	var voice_path := "%s/voice.wav" % kdir
	if ResourceLoader.exists(voice_path):
		var vwav := ResourceLoader.load(voice_path) as AudioStream
		if vwav != null and is_instance_valid(_voice_player):
			_voice_player.stream = vwav
			_voice_player.play()

	_update_layout(0.0)
	return true


func dismiss_kill_show() -> void:
	if not _active:
		return
	var finished_id := _kill_id
	_active = false
	_ambient_env = 0.0
	_stop_media()
	visible = false
	if is_instance_valid(_hero_tex_rect):
		_hero_tex_rect.visible = false
	if is_instance_valid(_card_root):
		_card_root.visible = false
	kill_show_finished.emit(finished_id)


func _switch_to_loop_seamless() -> void:
	if _loop_started or _loop_stream == null:
		return
	_loop_started = true
	if is_instance_valid(_loop_video_player):
		_loop_video_player.visible = true
		if not _loop_video_player.is_playing():
			_loop_video_player.stream = _loop_stream
			_loop_video_player.loop = true
			_loop_video_player.play()
	if is_instance_valid(_video_player):
		_video_player.visible = false
		_video_player.stop()


func _on_action_video_finished() -> void:
	if not _active:
		return
	_switch_to_loop_seamless()


func _input(event: InputEvent) -> void:
	if not _active or _elapsed < CLICK_GUARD_SEC:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			dismiss_kill_show()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		dismiss_kill_show()
		get_viewport().set_input_as_handled()
		return


func _process(delta: float) -> void:
	if _manual_step_mode or not _active:
		return
	step_overlay(delta)


func step_overlay(delta: float) -> void:
	if not _active:
		return
	var dt := clampf(delta, 0.0, 0.10)
	_elapsed += dt
	var cfg: Dictionary = KILL_CONFIGS[_kill_id]
	var card_t0 := float(cfg["card_start"])
	var act_dur := float(cfg["action_dur"])

	# Pre-warm ambient loop player quietly underneath right before action.ogv finishes -> 0 black frames!
	if _has_video and not _loop_precued and _elapsed >= (act_dur - LOOP_PRECUE_LEAD_SEC) and _loop_stream != null and is_instance_valid(_loop_video_player):
		_loop_precued = true
		_loop_video_player.visible = true
		_loop_video_player.loop = true
		_loop_video_player.play()

	if _has_video and not _loop_started and _elapsed >= act_dur - 0.025:
		_switch_to_loop_seamless()

	# Exact closed-form continuous exponential springs (0.000% framerate drift across 30/60/144fps!)
	var fade_in := 1.0 - exp(-22.0 * maxf(0.0, _elapsed))
	var fade_out := clampf((_auto_dismiss_sec - _elapsed) / 0.35, 0.0, 1.0) if _elapsed >= _auto_dismiss_sec - 0.35 else 1.0
	_fade_alpha = fade_in * fade_out

	if _elapsed < card_t0:
		_card_spring = 0.0
		_card_overshoot = 0.0
	else:
		var tc := _elapsed - card_t0
		_card_spring = 1.0 - exp(-12.5 * tc)
		_card_overshoot = exp(-9.5 * tc) * sin(15.5 * tc)

	var ambient_t0 := card_t0 - 0.15
	_ambient_env = 0.0 if _elapsed < ambient_t0 else (1.0 - exp(-4.5 * (_elapsed - ambient_t0)))

	# Keep hero_spring/eye_spring = 0.0 in Omni mode (never cover Omni anime!); fallback only when no video
	_eye_spring = 0.0
	_hero_spring = 0.0 if _has_video else (1.0 - exp(-11.0 * maxf(0.0, _elapsed)))
	if not _has_video and is_instance_valid(_hero_shader_mat):
		_hero_shader_mat.set_shader_parameter("u_time", _elapsed)

	_update_layout(dt)

	if _elapsed >= _auto_dismiss_sec:
		dismiss_kill_show()


func _update_layout(_dt: float) -> void:
	if not is_instance_valid(_root_ctrl):
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1920.0, 1080.0)
	var sx := vp.x / 1920.0
	var sy := vp.y / 1080.0
	var s := minf(sx, sy)

	_root_ctrl.modulate.a = _fade_alpha

	# Fallback Hero Splash ONLY when video is absent
	if not _has_video and _hero_spring > 0.01:
		_hero_tex_rect.visible = true
		var hh := 1020.0 * s
		var hw := hh * (1400.0 / 1080.0)
		_hero_tex_rect.position = Vector2(-120.0 * sx, vp.y - hh + 20.0 * sy)
		_hero_tex_rect.size = Vector2(hw, hh)
		_hero_tex_rect.modulate.a = clampf(_hero_spring, 0.0, 1.0)
	else:
		_hero_tex_rect.visible = false

	# Right-Third Atlus Telemetry Settlement Typography (`x = 57%..97%`, 0 overlap on left-center Hakimi!)
	var card_vis := (_card_spring > 0.02)
	_card_root.visible = card_vis
	if card_vis:
		var slide_x := (1.0 - _card_spring) * (440.0 * sx) - _card_overshoot * (20.0 * sx)
		var style := String(KILL_CONFIGS[_kill_id]["style"])
		var x0 := vp.x * 0.57 + slide_x
		var x1 := vp.x * 0.97 + slide_x

		if style == "atlus_p5_speedcut":
			var y0 := vp.y * 0.222
			var inner_l := x0 + 42.0 * sx
			var inner_r := x1 - 36.0 * sx
			var val_w := 430.0 * sx

			_lbl_en.position = Vector2(inner_l + 6.0 * sx, y0 + 26.0 * sy)
			_lbl_en.rotation = deg_to_rad(-1.6)
			_lbl_en.add_theme_font_size_override("font_size", maxi(13, int(round(17.0 * s))))

			_lbl_tier.position = Vector2(inner_r - 122.0 * sx, y0 + 16.0 * sy)
			_lbl_tier.size = Vector2(118.0 * sx, 46.0 * sy)
			_lbl_tier.rotation = deg_to_rad(-3.0)
			_lbl_tier.add_theme_font_size_override("font_size", maxi(18, int(round(28.0 * s))))

			_lbl_header.position = Vector2(inner_l - 2.0 * sx, y0 + 68.0 * sy)
			_lbl_header.rotation = deg_to_rad(-1.6)
			_lbl_header.add_theme_font_size_override("font_size", maxi(22, int(round(36.0 * s))))

			var chip_ys: Array[float] = [y0 + 158.0 * sy, y0 + 244.0 * sy, y0 + (366.0 if _has_combo_sub else 334.0) * sy]
			for ci in range(3):
				var cy := chip_ys[ci]
				var lk := _chip_keys[ci]
				var lv := _chip_vals[ci]
				lk.rotation = deg_to_rad(-1.0)
				lv.rotation = deg_to_rad(-1.0)
				lk.position = Vector2(inner_l + 14.0 * sx, cy + 16.0 * sy)
				lk.add_theme_font_size_override("font_size", maxi(14, int(round(20.0 * s))))
				lv.position = Vector2(inner_r - val_w - 14.0 * sx, cy + (12.0 if ci == 2 and not _is_overkill else 8.0) * sy)
				lv.size = Vector2(val_w, 50.0 * sy)
				var vfs := 26.0 if (ci == 2 and not _is_overkill) else (30.0 if ci == 2 else 34.0)
				lv.add_theme_font_size_override("font_size", maxi(18, int(round(vfs * s))))

			if _has_combo_sub:
				_lbl_combo_sub.position = Vector2(inner_r - val_w - 14.0 * sx, y0 + 318.0 * sy)
				_lbl_combo_sub.size = Vector2(val_w, 30.0 * sy)
				_lbl_combo_sub.rotation = deg_to_rad(-1.0)
				_lbl_combo_sub.add_theme_font_size_override("font_size", maxi(13, int(round(18.0 * s))))

			_lbl_footer.position = Vector2(inner_l + 10.0 * sx, y0 + 474.0 * sy)
			_lbl_footer.rotation = deg_to_rad(-1.0)
			_lbl_footer.add_theme_font_size_override("font_size", maxi(12, int(round(16.0 * s))))

		elif style == "atlus_p3r_liquid_glass":
			var gx0 := vp.x * 0.57 + slide_x * 0.86
			var gx1 := vp.x * 0.97 + slide_x * 0.86
			var gy0 := vp.y * 0.230
			var inner_l := gx0 + 62.0 * sx
			var inner_r := gx1 - 36.0 * sx
			var val_w := 430.0 * sx

			_lbl_en.position = Vector2(inner_l, gy0 + 28.0 * sy)
			_lbl_en.rotation = 0.0
			_lbl_en.add_theme_font_size_override("font_size", maxi(13, int(round(16.0 * s))))

			_lbl_tier.position = Vector2(inner_r - 150.0 * sx, gy0 + 18.0 * sy)
			_lbl_tier.size = Vector2(146.0 * sx, 38.0 * sy)
			_lbl_tier.rotation = 0.0
			_lbl_tier.add_theme_font_size_override("font_size", maxi(15, int(round(20.0 * s))))

			_lbl_header.position = Vector2(inner_l - 2.0 * sx, gy0 + 70.0 * sy)
			_lbl_header.rotation = 0.0
			_lbl_header.add_theme_font_size_override("font_size", maxi(22, int(round(36.0 * s))))

			var chip_ys: Array[float] = [gy0 + 174.0 * sy, gy0 + 290.0 * sy]
			for ci in range(2):
				var cy := chip_ys[ci]
				var lk := _chip_keys[ci]
				var lv := _chip_vals[ci]
				lk.rotation = 0.0
				lv.rotation = 0.0
				lk.position = Vector2(inner_l + 18.0 * sx, cy + 28.0 * sy)
				lk.add_theme_font_size_override("font_size", maxi(15, int(round(21.0 * s))))
				lv.position = Vector2(inner_r - val_w - 18.0 * sx, cy + (14.0 if ci == 0 else 22.0) * sy)
				lv.size = Vector2(val_w, 60.0 * sy)
				var vfs := 44.0 if ci == 0 else (30.0 if _is_overkill else 25.0)
				lv.add_theme_font_size_override("font_size", maxi(18, int(round(vfs * s))))

			_lbl_footer.position = Vector2(inner_l, gy0 + 448.0 * sy)
			_lbl_footer.rotation = 0.0
			_lbl_footer.add_theme_font_size_override("font_size", maxi(12, int(round(15.0 * s))))

		else:
			var mx0 := vp.x * 0.57 + slide_x * 0.90
			var mx1 := vp.x * 0.97 + slide_x * 0.90
			var my0 := vp.y * 0.222
			var inner_l := mx0 + 68.0 * sx
			var inner_r := mx1 - 44.0 * sx
			var val_w := 420.0 * sx

			_lbl_en.position = Vector2(inner_l, my0 + 36.0 * sy)
			_lbl_en.rotation = 0.0
			_lbl_en.add_theme_font_size_override("font_size", maxi(13, int(round(16.0 * s))))

			_lbl_tier.position = Vector2(inner_r - 140.0 * sx, my0 + 28.0 * sy)
			_lbl_tier.size = Vector2(138.0 * sx, 38.0 * sy)
			_lbl_tier.rotation = 0.0
			_lbl_tier.add_theme_font_size_override("font_size", maxi(15, int(round(20.0 * s))))

			_lbl_header.position = Vector2(inner_l - 2.0 * sx, my0 + 78.0 * sy)
			_lbl_header.rotation = 0.0
			_lbl_header.add_theme_font_size_override("font_size", maxi(22, int(round(36.0 * s))))

			var chip_ys: Array[float] = [my0 + 182.0 * sy, my0 + 298.0 * sy]
			for ci in range(2):
				var cy := chip_ys[ci]
				var lk := _chip_keys[ci]
				var lv := _chip_vals[ci]
				lk.rotation = 0.0
				lv.rotation = 0.0
				lk.position = Vector2(inner_l + 18.0 * sx, cy + 28.0 * sy)
				lk.add_theme_font_size_override("font_size", maxi(15, int(round(21.0 * s))))
				lv.position = Vector2(inner_r - val_w - 18.0 * sx, cy + (14.0 if ci == 0 else 22.0) * sy)
				lv.size = Vector2(val_w, 60.0 * sy)
				var vfs := 44.0 if ci == 0 else (30.0 if _is_overkill else 25.0)
				lv.add_theme_font_size_override("font_size", maxi(18, int(round(vfs * s))))

			_lbl_footer.position = Vector2(inner_l, my0 + 456.0 * sy)
			_lbl_footer.rotation = 0.0
			_lbl_footer.add_theme_font_size_override("font_size", maxi(12, int(round(16.0 * s))))

		_card_root.modulate.a = clampf(_card_spring * 1.18, 0.0, 1.0)

	_lbl_skip.position = Vector2(vp.x - 295.0 * sx, vp.y - 44.0 * sy)
	_lbl_skip.add_theme_font_size_override("font_size", maxi(12, int(round(18.0 * s))))
	if is_instance_valid(_ambient_vfx_canvas):
		_ambient_vfx_canvas.queue_redraw()
	if is_instance_valid(_vector_canvas):
		_vector_canvas.queue_redraw()
	if is_instance_valid(_motes_canvas):
		_motes_canvas.queue_redraw()


func _draw_star4(c: Control, center: Vector2, r: float, col: Color, rot: float = 0.0) -> void:
	var rs := r * 0.21
	var pts := PackedVector2Array()
	for i in range(8):
		var a := rot + float(i) * (PI * 0.25)
		var rad := r if i % 2 == 0 else rs
		pts.append(center + Vector2(cos(a) * rad, sin(a) * rad))
	c.draw_colored_polygon(pts, col)


func _draw_star8_spiky(c: Control, center: Vector2, r_outer: float, r_inner: float, col: Color, rot: float) -> void:
	var pts := PackedVector2Array()
	for i in range(16):
		var a := rot + float(i) * (TAU / 16.0)
		var rad := r_outer * (1.0 if i % 4 == 0 else 0.78) if i % 2 == 0 else r_inner
		pts.append(center + Vector2(cos(a) * rad, sin(a) * rad))
	c.draw_colored_polygon(pts, col)


func _draw_diamond(c: Control, center: Vector2, rx: float, ry: float, col: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([
		center + Vector2(0.0, -ry),
		center + Vector2(rx, 0.0),
		center + Vector2(0.0, ry),
		center + Vector2(-rx, 0.0),
	]), col)


func _draw_chamfer_chip(c: Control, x0: float, y0: float, x1: float, y1: float, ch: float, fill_col: Color, border_col: Color, bw: float) -> void:
	var poly := PackedVector2Array([
		Vector2(x0 + ch, y0), Vector2(x1, y0), Vector2(x1, y1 - ch),
		Vector2(x1 - ch, y1), Vector2(x0, y1), Vector2(x0, y0 + ch),
	])
	c.draw_colored_polygon(poly, fill_col)
	var lp := PackedVector2Array(poly)
	lp.append(poly[0])
	c.draw_polyline(lp, border_col, bw, true)


func _draw_slanted_chip(c: Control, x0: float, y0: float, x1: float, y1: float, skew_x: float, tilt_y: float, fill_col: Color, border_col: Color, bw: float) -> void:
	var poly := PackedVector2Array([
		Vector2(x0 + skew_x, y0),
		Vector2(x1, y0 - tilt_y),
		Vector2(x1 - skew_x * 0.5, y1 - tilt_y),
		Vector2(x0, y1),
	])
	c.draw_colored_polygon(poly, fill_col)
	var lp := PackedVector2Array(poly)
	lp.append(poly[0])
	c.draw_polyline(lp, border_col, bw, true)


func _draw_wave_ribbon(c: Control, x_start: float, x_end: float, y_base: float, amp: float, thickness: float, phase: float, freq: float, col_fill: Color, col_edge: Color, edge_w: float) -> void:
	const SEGS := 36
	var top_pts := PackedVector2Array()
	var bot_pts := PackedVector2Array()
	for i in range(SEGS + 1):
		var u := float(i) / float(SEGS)
		var x := lerpf(x_start, x_end, u)
		var env := sin(clampf(u, 0.0, 1.0) * PI)
		var y_mid := y_base + sin(u * freq + phase) * amp + cos(u * freq * 0.55 - phase * 0.7) * (amp * 0.32)
		var half_t := thickness * (0.28 + 0.72 * env)
		top_pts.append(Vector2(x, y_mid - half_t))
		bot_pts.append(Vector2(x, y_mid + half_t))
	var poly := PackedVector2Array()
	for p in top_pts:
		poly.append(p)
	for i in range(bot_pts.size() - 1, -1, -1):
		poly.append(bot_pts[i])
	c.draw_colored_polygon(poly, col_fill)
	c.draw_polyline(top_pts, col_edge, edge_w, true)
	c.draw_polyline(bot_pts, Color(col_edge.r, col_edge.g, col_edge.b, col_edge.a * 0.55), edge_w * 0.75, true)


func _draw_atlus_settlement(c: Control) -> void:
	if not _active or _card_spring <= 0.015 or not KILL_CONFIGS.has(_kill_id):
		return
	var cfg: Dictionary = KILL_CONFIGS[_kill_id]
	var vp := c.size
	if vp.x <= 1.0:
		return
	var sx := vp.x / 1920.0
	var sy := vp.y / 1080.0
	var s := minf(sx, sy)
	var a := clampf(_card_spring, 0.0, 1.0)
	var style := String(cfg["style"])
	var slide_x := (1.0 - _card_spring) * (440.0 * sx) - _card_overshoot * (20.0 * sx)
	var acc_a: Color = cfg["accent_a"]
	var acc_b: Color = cfg["accent_b"]
	var gold: Color  = cfg["gold"]
	var pbg: Color   = cfg["panel_bg"]

	if style == "atlus_p5_speedcut":
		# =========================================================================
		# STYLE 1: Persona 5 Speed-Cut Red-Indigo-Gold (`kill_shiv`, x = 57%..97%)
		# =========================================================================
		var x0 := vp.x * 0.57 + slide_x
		var x1 := vp.x * 0.97 + slide_x
		var y0 := vp.y * 0.222
		var y1 := y0 + 528.0 * sy

		# 1) Corner P5 red/gold speed-cut wedges strictly on right third
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(vp.x * 0.66, 0.0), Vector2(vp.x, 0.0),
			Vector2(vp.x, 52.0 * sy), Vector2(vp.x * 0.70, 18.0 * sy),
		]), Color(pbg.r, pbg.g, pbg.b, a * 0.88))
		c.draw_line(Vector2(vp.x * 0.66, 0.0), Vector2(vp.x * 0.70, 18.0 * sy), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.96), 4.0 * s, true)
		c.draw_line(Vector2(vp.x * 0.70, 18.0 * sy), Vector2(vp.x, 52.0 * sy), Color(gold.r, gold.g, gold.b, a * 0.92), 3.2 * s, true)

		# 2) Back blazing Persona 5 Crimson-Red (#E61E4D) sharp jagged comic shard!
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(x0 + 34.0 * sx, y0 - 22.0 * sy),
			Vector2(x1 + 26.0 * sx, y0 - 46.0 * sy),
			Vector2(x1 + 14.0 * sx, y1 - 8.0 * sy),
			Vector2(x0 - 22.0 * sx, y1 + 26.0 * sy),
			Vector2(x0 - 4.0 * sx, y0 + 250.0 * sy),
		]), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.94))

		# 3) Mid Star-Gold (#F5D061) razor speed-cut frame!
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(x0 + 14.0 * sx, y0 - 8.0 * sy),
			Vector2(x1 + 10.0 * sx, y0 - 28.0 * sy),
			Vector2(x1 + 4.0 * sx, y1 - 28.0 * sy),
			Vector2(x0 - 28.0 * sx, y1 + 6.0 * sy),
		]), Color(gold.r, gold.g, gold.b, a * 0.96))

		# 4) Main Deep Midnight-Indigo (#0D1130) jagged comic banner polygon!
		var main_poly := PackedVector2Array([
			Vector2(x0 + 24.0 * sx, y0 + 2.0 * sy),
			Vector2(x1, y0 - 18.0 * sy),
			Vector2(x1 - 8.0 * sx, y1 - 38.0 * sy),
			Vector2(x0 + 260.0 * sx, y1 - 6.0 * sy),
			Vector2(x0 + 232.0 * sx, y1 - 18.0 * sy),
			Vector2(x0 - 14.0 * sx, y1 - 2.0 * sy),
		])
		c.draw_colored_polygon(main_poly, Color(pbg.r, pbg.g, pbg.b, a * 0.96))

		# Crisp electric cyan & white slash accents along upper razor edge
		c.draw_line(Vector2(x0 + 24.0 * sx, y0 + 2.0 * sy), Vector2(x1, y0 - 18.0 * sy), Color(acc_b.r, acc_b.g, acc_b.b, a * 0.92), 3.2 * s, true)
		c.draw_line(Vector2(x0 - 14.0 * sx, y1 - 2.0 * sy), Vector2(x0 + 24.0 * sx, y0 + 2.0 * sy), Color(gold.r, gold.g, gold.b, a * 0.95), 3.6 * s, true)

		# 5) Tier Rank Stamp Polygon (top-right blazing crimson-gold stamp!)
		var tx0 := x1 - 160.0 * sx
		var ty0 := y0 + 10.0 * sy
		_draw_slanted_chip(c, tx0, ty0, x1 - 30.0 * sx, ty0 + 50.0 * sy, 12.0 * sx, 6.0 * sy,
			Color(acc_a.r, acc_a.g, acc_a.b, a * 0.96), Color(gold.r, gold.g, gold.b, a), 3.0 * s)

		# 6) 3 Crisp Slanted Telemetry Readout Chips!
		var inner_l := x0 + 36.0 * sx
		var inner_r := x1 - 34.0 * sx
		var chip_ys: Array[float] = [y0 + 154.0 * sy, y0 + 240.0 * sy, y0 + (362.0 if _has_combo_sub else 330.0) * sy]
		var chip_cols: Array[Color] = [
			Color(0.09, 0.14, 0.30, a * 0.92),
			Color(0.11, 0.12, 0.28, a * 0.92),
			Color(0.32, 0.06, 0.16, a * 0.95) if _is_overkill else Color(0.06, 0.22, 0.22, a * 0.92),
		]
		var border_cols: Array[Color] = [
			Color(acc_b.r, acc_b.g, acc_b.b, a * 0.92),
			Color(gold.r, gold.g, gold.b, a * 0.92),
			Color(1.0, 0.76, 0.30, a) if _is_overkill else Color(0.28, 0.96, 0.74, a * 0.92),
		]
		for ci in range(3):
			var cy := chip_ys[ci]
			_draw_slanted_chip(c, inner_l, cy, inner_r, cy + 68.0 * sy, 14.0 * sx, 9.0 * sy, chip_cols[ci], border_cols[ci], 2.8 * s)

		if _has_combo_sub:
			_draw_slanted_chip(c, inner_l + 240.0 * sx, y0 + 314.0 * sy, inner_r - 4.0 * sx, y0 + 348.0 * sy, 10.0 * sx, 5.0 * sy,
				Color(0.24, 0.05, 0.18, a * 0.92), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.85), 2.0 * s)

		# 7) Dramatic Rotating Left-Apex Spiky Crimson-Gold Starburst Crest!
		var apex := Vector2(x0 + 12.0 * sx, y0 - 2.0 * sy)
		var pulse := 0.92 + 0.10 * sin(_elapsed * 7.0)
		_draw_star8_spiky(c, apex, 44.0 * s * pulse, 16.0 * s * pulse, Color(acc_a.r, acc_a.g, acc_a.b, a * 0.96), _elapsed * 0.85)
		_draw_star8_spiky(c, apex, 31.0 * s * pulse, 12.0 * s * pulse, Color(gold.r, gold.g, gold.b, a), -_elapsed * 0.65)
		_draw_diamond(c, apex, 12.0 * s * pulse, 12.0 * s * pulse, Color(1.0, 1.0, 1.0, a))
		_draw_star4(c, Vector2(x0 - 10.0 * sx, y1 - 4.0 * sy), 22.0 * s, Color(acc_b.r, acc_b.g, acc_b.b, a), _elapsed * 0.4)

	elif style == "atlus_p3r_liquid_glass":
		# =========================================================================
		# STYLE 2: Persona 3 Reload Liquid-Glass Cyan-Cobalt (`kill_poison`, x=57%..97%)
		# =========================================================================
		var gx0 := vp.x * 0.57 + slide_x * 0.86
		var gx1 := vp.x * 0.97 + slide_x * 0.86
		var gy0 := vp.y * 0.230
		var gy1 := gy0 + 498.0 * sy
		var ch := 32.0 * s

		# 1) 4 Flowing Sinusoidal Liquid-Glass Cyan-Cobalt Ribbons!
		_draw_wave_ribbon(c, gx0 - 38.0 * sx, vp.x + 12.0 * sx, gy0 - 24.0 * sy, 18.0 * sy, 22.0 * sy,
			_elapsed * 2.1, 6.2, Color(acc_b.r, acc_b.g, acc_b.b, a * 0.28), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.82), 2.4 * s)
		_draw_wave_ribbon(c, gx0 - 18.0 * sx, vp.x + 12.0 * sx, gy0 - 4.0 * sy, 13.0 * sy, 12.0 * sy,
			-_elapsed * 1.7 + 1.4, 7.6, Color(gold.r, gold.g, gold.b, a * 0.24), Color(gold.r, gold.g, gold.b, a * 0.84), 2.0 * s)
		_draw_wave_ribbon(c, gx0 - 26.0 * sx, vp.x + 12.0 * sx, gy1 + 22.0 * sy, 18.0 * sy, 20.0 * sy,
			_elapsed * 1.9 + 2.8, 5.8, Color(acc_a.r, acc_a.g, acc_a.b, a * 0.24), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.78), 2.2 * s)
		_draw_wave_ribbon(c, gx0 + 10.0 * sx, vp.x + 12.0 * sx, gy1 + 42.0 * sy, 12.0 * sy, 11.0 * sy,
			-_elapsed * 2.3 + 0.6, 8.2, Color(acc_b.r, acc_b.g, acc_b.b, a * 0.22), Color(acc_b.r, acc_b.g, acc_b.b, a * 0.68), 1.8 * s)

		# 2) Frosted Cobalt-Teal Glass Pane (chamfered polygon!)
		var glass_poly := PackedVector2Array([
			Vector2(gx0 + ch, gy0), Vector2(gx1, gy0), Vector2(gx1, gy1 - ch),
			Vector2(gx1 - ch, gy1), Vector2(gx0, gy1), Vector2(gx0, gy0 + ch),
		])
		c.draw_colored_polygon(glass_poly, Color(pbg.r, pbg.g, pbg.b, a * 0.87))

		# Specular glass diagonal sheen sweep
		var sheen_shift := sin(_elapsed * 1.15) * 36.0 * sx
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(gx0 + 95.0 * sx + sheen_shift, gy0 + 4.0 * sy),
			Vector2(gx0 + 205.0 * sx + sheen_shift, gy0 + 4.0 * sy),
			Vector2(gx0 + 110.0 * sx + sheen_shift, gy1 - 4.0 * sy),
			Vector2(gx0 + 14.0 * sx + sheen_shift, gy1 - 4.0 * sy),
		]), Color(0.72, 0.98, 1.0, a * 0.065))

		# Outer luminous refraction glow + crisp cyan/cobalt double rim
		var glass_loop := PackedVector2Array(glass_poly)
		glass_loop.append(glass_poly[0])
		c.draw_polyline(glass_loop, Color(acc_b.r, acc_b.g, acc_b.b, a * 0.36), 8.0 * s, true)
		c.draw_polyline(glass_loop, Color(acc_a.r, acc_a.g, acc_a.b, a * 0.96), 2.6 * s, true)
		var inset := 8.0 * s
		c.draw_polyline(PackedVector2Array([
			Vector2(gx0 + ch + inset * 0.4, gy0 + inset), Vector2(gx1 - inset, gy0 + inset),
			Vector2(gx1 - inset, gy1 - ch - inset * 0.4), Vector2(gx1 - ch - inset * 0.4, gy1 - inset),
			Vector2(gx0 + inset, gy1 - inset), Vector2(gx0 + inset, gy0 + ch + inset * 0.4),
			Vector2(gx0 + ch + inset * 0.4, gy0 + inset),
		]), Color(0.90, 1.0, 0.99, a * 0.32), 1.3 * s, true)

		# 3) Left P3R Coordinate Ruler Rail + Pulsing Diamond Nodes
		var rail_x := gx0 + 34.0 * sx
		c.draw_line(Vector2(rail_x, gy0 + 40.0 * sy), Vector2(rail_x, gy1 - 34.0 * sy), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.52), 1.8 * s, true)
		for i in range(9):
			var ty := lerpf(gy0 + 48.0 * sy, gy1 - 42.0 * sy, float(i) / 8.0)
			var tw := (12.0 if i % 4 == 0 else 6.0) * sx
			c.draw_line(Vector2(rail_x - tw * 0.5, ty), Vector2(rail_x + tw, ty), Color(gold.r, gold.g, gold.b, a * (0.90 if i % 4 == 0 else 0.45)), 1.8 * s, true)
			if i % 4 == 0:
				var dp := 0.84 + 0.16 * sin(_elapsed * 4.5 + float(i))
				_draw_diamond(c, Vector2(rail_x, ty), 6.0 * s * dp, 6.0 * s * dp, Color(acc_a.r, acc_a.g, acc_a.b, a))

		# Tier Rank Chamfered Pill (top-right)
		_draw_chamfer_chip(c, gx1 - 190.0 * sx, gy0 + 16.0 * sy, gx1 - 34.0 * sx, gy0 + 54.0 * sy, 10.0 * s,
			Color(acc_b.r * 0.45, acc_b.g * 0.65, acc_b.b * 0.85, a * 0.85), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.96), 2.0 * s)

		# Sleek refraction divider with diamond end-caps
		var div_y := gy0 + 144.0 * sy
		c.draw_line(Vector2(gx0 + 62.0 * sx, div_y), Vector2(gx1 - 36.0 * sx, div_y), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.78), 2.0 * s, true)
		_draw_diamond(c, Vector2(gx0 + 62.0 * sx, div_y), 6.0 * s, 6.0 * s, Color(gold.r, gold.g, gold.b, a))
		_draw_diamond(c, Vector2(gx1 - 36.0 * sx, div_y), 6.0 * s, 6.0 * s, Color(acc_a.r, acc_a.g, acc_a.b, a))

		# 4) 2 Spacious Frosted Liquid-Glass Telemetry Chips!
		var inner_l := gx0 + 60.0 * sx
		var inner_r := gx1 - 34.0 * sx
		_draw_chamfer_chip(c, inner_l, gy0 + 170.0 * sy, inner_r, gy0 + 264.0 * sy, 16.0 * s,
			Color(0.04, 0.16, 0.28, a * 0.84), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.88), 2.2 * s)
		var ov_fill := Color(0.24, 0.08, 0.18, a * 0.86) if _is_overkill else Color(0.04, 0.22, 0.22, a * 0.84)
		var ov_rim := Color(1.0, 0.42, 0.56, a * 0.94) if _is_overkill else Color(gold.r, gold.g, gold.b, a * 0.90)
		_draw_chamfer_chip(c, inner_l, gy0 + 286.0 * sy, inner_r, gy0 + 380.0 * sy, 16.0 * s, ov_fill, ov_rim, 2.2 * s)

		# Subtle orbital reticle bottom-right inside glass
		var ret := Vector2(gx1 - 62.0 * sx, gy1 - 44.0 * sy)
		c.draw_arc(ret, 24.0 * s, _elapsed * 0.9, _elapsed * 0.9 + PI * 1.45, 24, Color(acc_a.r, acc_a.g, acc_a.b, a * 0.68), 1.8 * s, true)
		_draw_diamond(c, ret, 7.0 * s, 7.0 * s, Color(gold.r, gold.g, gold.b, a * 0.86))

	else:
		# =========================================================================
		# STYLE 3: Metaphor: ReFantazio Golden Astrolabe Royal Plaque (`kill_grand_finale`, x=57%..97%)
		# =========================================================================
		var mx0 := vp.x * 0.57 + slide_x * 0.90
		var mx1 := vp.x * 0.97 + slide_x * 0.90
		var my0 := vp.y * 0.222
		var my1 := my0 + 516.0 * sy
		var my_mid := (my0 + my1) * 0.5

		# 1) Rotating Concentric Antique Golden Astrolabe Wheel + 24 Compass Ticks!
		var astro_c := Vector2(lerpf(mx0, mx1, 0.66), my_mid)
		var r_out := 272.0 * s
		var r_mid := 214.0 * s
		var r_in  := 150.0 * s
		c.draw_circle(astro_c, r_out * 1.06, Color(gold.r, gold.g, gold.b, a * 0.055))
		c.draw_arc(astro_c, r_out, 0.0, TAU, 72, Color(gold.r, gold.g, gold.b, a * 0.60), 2.4 * s, true)
		c.draw_arc(astro_c, r_out - 10.0 * s, _elapsed * 0.22, _elapsed * 0.22 + PI * 1.65, 56, Color(acc_a.r, acc_a.g, acc_a.b, a * 0.44), 1.6 * s, true)
		c.draw_arc(astro_c, r_mid, 0.0, TAU, 64, Color(0.83, 0.69, 0.33, a * 0.64), 2.0 * s, true)
		c.draw_arc(astro_c, r_in, -_elapsed * 0.30, -_elapsed * 0.30 + PI * 1.50, 48, Color(gold.r, gold.g, gold.b, a * 0.50), 1.8 * s, true)
		for i in range(24):
			var ang := _elapsed * 0.16 + float(i) * (TAU / 24.0)
			var dir := Vector2(cos(ang), sin(ang))
			var t_len := (20.0 if i % 3 == 0 else 10.0) * s
			var col_tk := Color(gold.r, gold.g, gold.b, a * (0.74 if i % 3 == 0 else 0.38))
			c.draw_line(astro_c + dir * (r_out - t_len), astro_c + dir * (r_out + 4.0 * s), col_tk, (2.2 if i % 3 == 0 else 1.3) * s, true)

		# 2) Royal Crimson-Velvet Under-Plaque + Velvet-Indigo Baroque Plaque!
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(mx0 - 20.0 * sx, my_mid),
			Vector2(mx0 + 44.0 * sx, my0 - 12.0 * sy),
			Vector2(mx1 + 12.0 * sx, my0 - 6.0 * sy),
			Vector2(mx1 - 6.0 * sx, my_mid),
			Vector2(mx1 + 12.0 * sx, my1 + 6.0 * sy),
			Vector2(mx0 + 44.0 * sx, my1 + 12.0 * sy),
		]), Color(acc_b.r * 0.58, acc_b.g * 0.30, acc_b.b * 0.40, a * 0.90))

		var plaque := PackedVector2Array([
			Vector2(mx0 - 6.0 * sx, my_mid),
			Vector2(mx0 + 48.0 * sx, my0),
			Vector2(mx1, my0),
			Vector2(mx1 - 14.0 * sx, my_mid),
			Vector2(mx1, my1),
			Vector2(mx0 + 48.0 * sx, my1),
		])
		c.draw_colored_polygon(plaque, Color(pbg.r, pbg.g, pbg.b, a * 0.94))

		# 3) Triple Antique Gold-Leaf Filigree Frames!
		var s_loop := PackedVector2Array(plaque)
		s_loop.append(plaque[0])
		c.draw_polyline(s_loop, Color(gold.r, gold.g, gold.b, a * 0.96), 3.4 * s, true)
		var f1 := 10.0 * s
		c.draw_polyline(PackedVector2Array([
			Vector2(mx0 + 8.0 * sx, my_mid), Vector2(mx0 + 54.0 * sx, my0 + f1),
			Vector2(mx1 - f1 * 1.4, my0 + f1), Vector2(mx1 - 14.0 * sx - f1 * 1.2, my_mid),
			Vector2(mx1 - f1 * 1.4, my1 - f1), Vector2(mx0 + 54.0 * sx, my1 - f1),
			Vector2(mx0 + 8.0 * sx, my_mid),
		]), Color(0.831, 0.686, 0.333, a * 0.88), 1.9 * s, true)
		var f2 := 20.0 * s
		c.draw_polyline(PackedVector2Array([
			Vector2(mx0 + 22.0 * sx, my_mid), Vector2(mx0 + 62.0 * sx, my0 + f2),
			Vector2(mx1 - f2 * 1.5, my0 + f2), Vector2(mx1 - 14.0 * sx - f2 * 1.3, my_mid),
			Vector2(mx1 - f2 * 1.5, my1 - f2), Vector2(mx0 + 62.0 * sx, my1 - f2),
			Vector2(mx0 + 22.0 * sx, my_mid),
		]), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.56), 1.3 * s, true)

		# Royal RANK SSS crest box (top-right)
		_draw_chamfer_chip(c, mx1 - 186.0 * sx, my0 + 26.0 * sy, mx1 - 40.0 * sx, my0 + 66.0 * sy, 10.0 * s,
			Color(acc_b.r * 0.52, acc_b.g * 0.16, acc_b.b * 0.28, a * 0.94), Color(gold.r, gold.g, gold.b, a), 2.2 * s)

		# Ornate filigree gold divider + crimson jewel diamond
		var div_y := my0 + 150.0 * sy
		var div_x0 := mx0 + 68.0 * sx
		var div_x1 := mx1 - 44.0 * sx
		var div_xm := (div_x0 + div_x1) * 0.5
		c.draw_line(Vector2(div_x0, div_y), Vector2(div_xm - 20.0 * sx, div_y), Color(gold.r, gold.g, gold.b, a * 0.88), 2.2 * s, true)
		c.draw_line(Vector2(div_xm + 20.0 * sx, div_y), Vector2(div_x1, div_y), Color(gold.r, gold.g, gold.b, a * 0.88), 2.2 * s, true)
		_draw_diamond(c, Vector2(div_xm, div_y), 13.0 * s, 8.0 * s, Color(acc_b.r, acc_b.g, acc_b.b, a * 0.96))
		_draw_diamond(c, Vector2(div_xm, div_y), 5.5 * s, 3.5 * s, Color(gold.r, gold.g, gold.b, a))

		# 4) 2 Baroque Gold-Trimmed Telemetry Plaques!
		var inner_l := mx0 + 66.0 * sx
		var inner_r := mx1 - 42.0 * sx
		_draw_chamfer_chip(c, inner_l, my0 + 178.0 * sy, inner_r, my0 + 272.0 * sy, 14.0 * s,
			Color(0.11, 0.08, 0.22, a * 0.90), Color(gold.r, gold.g, gold.b, a * 0.90), 2.2 * s)
		var ov_fill := Color(0.28, 0.07, 0.16, a * 0.92) if _is_overkill else Color(0.07, 0.18, 0.20, a * 0.90)
		var ov_rim := Color(acc_b.r, acc_b.g, acc_b.b, a * 0.96) if _is_overkill else Color(0.45, 0.96, 0.78, a * 0.90)
		_draw_chamfer_chip(c, inner_l, my0 + 294.0 * sy, inner_r, my0 + 388.0 * sy, 14.0 * s, ov_fill, ov_rim, 2.2 * s)

		# 5) Twin Luminous Four-Point Star Wax-Seal Emblems!
		var pulse := 0.94 + 0.08 * sin(_elapsed * 4.2)
		var seal_l := Vector2(mx0 - 2.0 * sx, my_mid)
		c.draw_circle(seal_l, 36.0 * s, Color(acc_b.r * 0.72, acc_b.g * 0.20, acc_b.b * 0.34, a * 0.96))
		c.draw_arc(seal_l, 36.0 * s, 0.0, TAU, 36, Color(gold.r, gold.g, gold.b, a), 3.0 * s, true)
		_draw_star4(c, seal_l, 26.0 * s * pulse, Color(gold.r, gold.g, gold.b, a))
		_draw_star4(c, seal_l, 12.0 * s * pulse, Color(1.0, 1.0, 1.0, a))

		var seal_r := Vector2(mx1 - 46.0 * sx, my1 - 42.0 * sy)
		c.draw_circle(seal_r, 22.0 * s, Color(acc_b.r * 0.70, acc_b.g * 0.20, acc_b.b * 0.34, a * 0.92))
		c.draw_arc(seal_r, 22.0 * s, 0.0, TAU, 28, Color(gold.r, gold.g, gold.b, a * 0.95), 2.2 * s, true)
		_draw_star4(c, seal_r, 15.0 * s * pulse, Color(gold.r, gold.g, gold.b, a))
		_draw_star4(c, seal_r, 7.0 * s * pulse, Color(1.0, 1.0, 1.0, a))

		var corner_pts: Array[Vector2] = [
			Vector2(mx0 + 54.0 * sx, my0 + f1), Vector2(mx1 - f1 * 1.4, my0 + f1),
			Vector2(mx0 + 54.0 * sx, my1 - f1), Vector2(mx1 - f1 * 1.4, my1 - f1),
		]
		for pt in corner_pts:
			_draw_diamond(c, pt, 8.0 * s, 8.0 * s, Color(acc_b.r, acc_b.g, acc_b.b, a * 0.94))
			_draw_diamond(c, pt, 3.8 * s, 3.8 * s, Color(gold.r, gold.g, gold.b, a))


func _draw_victory_ambient_vfx(c: Control) -> void:
	if not _active or not KILL_CONFIGS.has(_kill_id):
		return
	var cfg: Dictionary = KILL_CONFIGS[_kill_id]
	var vp := c.size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var s := minf(vp.x / 1920.0, vp.y / 1080.0)
	var acc_a: Color = cfg["accent_a"]
	var acc_b: Color = cfg["accent_b"]
	var gold: Color  = cfg["gold"]

	# 0A) 60fps Combat-Phase Silk Light-Ribbons & Sparkling Velocity Streaks (0.0s .. detonation_t, framing action cleanly!)
	var det_t := float(cfg["detonation_t"])
	if _elapsed > 0.05 and _elapsed < det_t + 0.15:
		var c_env := clampf(_elapsed / 0.25, 0.0, 1.0) * (1.0 - smoothstep(det_t - 0.12, det_t + 0.15, _elapsed))
		if c_env > 0.01:
			# 2 graceful peripheral sweeping prismatic silk ribbons (upper-edge & lower-edge framing, never blocking face!)
			for ri in range(2):
				var rpts := PackedVector2Array()
				var rcol := acc_b if ri == 0 else gold
				var y_base := (0.12 if ri == 0 else 0.89) * vp.y
				var dir := 1.0 if ri == 0 else -1.0
				for j in range(32):
					var u := float(j) / 31.0
					var rx := lerpf(-0.04, 1.04, u) * vp.x
					var ry := y_base + sin(u * TAU * 1.45 - _elapsed * (4.6 + float(ri) * 1.1) * dir + float(ri) * 1.9) * (36.0 * s)
					rpts.append(Vector2(rx, ry))
				c.draw_polyline(rpts, Color(rcol.r, rcol.g, rcol.b, 0.14 * c_env), 7.2 * s, true)
				c.draw_polyline(rpts, Color(rcol.r, rcol.g, rcol.b, 0.38 * c_env), 2.3 * s, true)
				c.draw_polyline(rpts, Color(1.0, 0.99, 1.0, 0.32 * c_env), 1.0 * s, true)

			# 14 rapid streaming speed-sparks racing horizontally along the action plane!
			for si in range(14):
				var cyc := fposmod(_elapsed * (1.45 + float(si % 4) * 0.35) + float(si) * 0.19, 1.0)
				var sx_p := lerpf(-0.05, 1.05, cyc) * vp.x
				var sy_p := (0.08 + fposmod(float(si) * 0.371, 0.84)) * vp.y
				# Keep clear of center face band
				if absf(sy_p / vp.y - 0.42) < 0.22 and absf(sx_p / vp.x - 0.46) < 0.24:
					continue
				var tail_len := (48.0 + float(si % 3) * 28.0) * s
				var scol := acc_b if (si % 3 == 0) else (gold if (si % 3 == 1) else acc_a)
				var al := sin(cyc * PI) * 0.46 * c_env
				c.draw_line(Vector2(sx_p - tail_len, sy_p), Vector2(sx_p, sy_p), Color(scol.r, scol.g, scol.b, al), 2.0 * s, true)
				_draw_star4(c, Vector2(sx_p, sy_p), (5.5 + float(si % 3) * 2.2) * s, Color(scol.r, scol.g, scol.b, al * 1.35), _elapsed * 3.0 + float(si))

	# 0B) 60fps Synced Thematic Kill-Explosion Shockwave Accent (strictly at detonation_t..+0.78s, never occludes center!)
	var det_dt := _elapsed - det_t
	if det_dt >= 0.0 and det_dt < 0.78:
		var dp := det_dt / 0.78
		var ease_d := 1.0 - pow(1.0 - dp, 3.0)
		var fade_d := pow(1.0 - dp, 1.40)
		var dc_frac: Vector2 = cfg["detonation_center"]
		var dc := Vector2(dc_frac.x * vp.x, dc_frac.y * vp.y)
		var max_r := maxf(vp.x, vp.y) * 0.82
		for ri in range(3):
			var r_rad := lerpf(64.0 * s, max_r * (0.95 + float(ri) * 0.16), ease_d)
			var r_col := gold if ri == 0 else (acc_b if ri == 1 else acc_a)
			var pts := PackedVector2Array()
			for j in range(57):
				var ang := float(j) / 56.0 * TAU
				pts.append(dc + Vector2(cos(ang), sin(ang)) * r_rad)
			c.draw_polyline(pts, Color(r_col.r, r_col.g, r_col.b, fade_d * (0.48 - float(ri) * 0.11)), (6.0 - float(ri) * 1.6) * s, true)
		for si in range(20):
			var ang := float(si) * (TAU / 20.0) + 0.17 * float(si % 3)
			var dist := lerpf(86.0 * s, max_r * (0.64 + float(si % 4) * 0.12), ease_d)
			var sp_pos := dc + Vector2(cos(ang), sin(ang)) * dist
			var sp_col := gold if (si % 3 == 0) else (acc_b if (si % 3 == 1) else acc_a)
			var sp_r := (13.0 + float(si % 3) * 5.2) * s * (1.0 - dp * 0.52)
			_draw_star4(c, sp_pos, sp_r, Color(sp_col.r, sp_col.g, sp_col.b, fade_d * 0.82), ang)
			_draw_star4(c, sp_pos, sp_r * 0.45, Color(1.0, 1.0, 1.0, fade_d * 0.88), ang)

	if _ambient_env <= 0.015:
		return

	# A) 2 Horizontal Underfoot Prism Ripples (P-006 Rule #6 locked horizontal aspect = 0.26, rotation = 0.0!)
	var anchor: Vector2 = cfg["foot_anchor"]
	var rx_frac := float(cfg["foot_rx_frac"])
	var foot_c := Vector2(anchor.x * vp.x, anchor.y * vp.y)
	var base_rx := rx_frac * vp.x
	for k in range(2):
		var phase := fposmod(_elapsed * 0.55 + float(k) * 0.50, 1.0)
		var rx := lerpf(0.60, 1.18, phase) * base_rx
		var ry := rx * 0.26
		var ring_a := sin(phase * PI) * 0.30 * _ambient_env
		var rcol := acc_b if k == 0 else gold
		var pts := PackedVector2Array()
		for j in range(49):
			var ang := float(j) / 48.0 * TAU
			pts.append(foot_c + Vector2(cos(ang) * rx, sin(ang) * ry))
		c.draw_polyline(pts, Color(rcol.r, rcol.g, rcol.b, ring_a), 1.6 * s, true)

	# B) 18 Drifting Left-Stage Fireflies (流萤) with hard face-occlusion exclusion ellipse!
	for i in range(18):
		var life := fposmod(_elapsed * (0.20 + float(i % 4) * 0.05) + float(i) * 0.173, 1.0)
		var x_frac := 0.06 + fposmod(float(i) * 0.381966 + 0.07, 0.48)
		var px := (x_frac * vp.x) + sin(_elapsed * (1.35 + float(i % 3) * 0.35) + float(i) * 1.9) * (24.0 * s)
		var py := lerpf(0.92 * vp.y, 0.10 * vp.y, life)
		# Hard face exclusion check centered on (0.345, 0.175) radii (0.095, 0.115)
		var d_face := Vector2((px / vp.x - 0.345) / 0.095, (py / vp.y - 0.175) / 0.115).length()
		var face_mask := clampf((d_face - 0.85) / 0.50, 0.0, 1.0)
		if face_mask <= 0.01:
			continue
		var tw := sin(life * PI) * (0.52 + 0.48 * absf(sin(_elapsed * 4.2 + float(i) * 1.3))) * _ambient_env * face_mask
		var fcol := gold if (i % 3 == 0) else (acc_b if (i % 3 == 1) else acc_a)
		var pos := Vector2(px, py)
		c.draw_circle(pos, (4.5 + float(i % 3) * 1.8) * s, Color(fcol.r, fcol.g, fcol.b, tw * 0.16))
		_draw_star4(c, pos, (2.2 + float(i % 3) * 0.9) * s, Color(fcol.r, fcol.g, fcol.b, tw * 0.52), _elapsed * 0.8 + float(i))


func _draw_settlement_sparkles(c: Control) -> void:
	if not _active or _card_spring < 0.08 or not KILL_CONFIGS.has(_kill_id):
		return
	var cfg: Dictionary = KILL_CONFIGS[_kill_id]
	var vp := c.size
	if vp.x <= 1.0:
		return
	var sx := vp.x / 1920.0
	var sy := vp.y / 1080.0
	var s := minf(sx, sy)
	var ma := clampf(_card_spring, 0.0, 1.0)
	var acc_a: Color = cfg["accent_a"]
	var acc_b: Color = cfg["accent_b"]
	var gold: Color  = cfg["gold"]

	# Subtle additive edge sparkles strictly framing the right-third Atlus card (`x >= 57%`)!
	for i in range(12):
		var life := fposmod(_elapsed * (0.30 + float(i % 3) * 0.08) + float(i) * 0.21, 1.0)
		var px := (1095.0 + float((i * 139) % 775) + sin(_elapsed * 2.1 + float(i)) * 18.0) * sx
		var py := lerpf(835.0 * sy, 195.0 * sy, life)
		var tw := sin(life * PI) * (0.50 + 0.50 * absf(sin(_elapsed * 4.8 + float(i)))) * ma
		var col := acc_a if i % 3 == 0 else (acc_b if i % 3 == 1 else gold)
		var r := (6.5 + float(i % 3) * 3.2) * s
		_draw_star4(c, Vector2(px, py), r, Color(col.r, col.g, col.b, tw * 0.62))


func get_debug_state() -> Dictionary:
	var chips: Array[String] = []
	for i in range(_chip_count):
		if i < _chip_keys.size() and i < _chip_vals.size():
			chips.append("%s=%s" % [_chip_keys[i].text, _chip_vals[i].text])
	return {
		"active": _active,
		"kill_show_id": _kill_id,
		"settlement_style": String(KILL_CONFIGS[_kill_id]["style"]) if KILL_CONFIGS.has(_kill_id) else "",
		"tier_rank": _tier_rank,
		"metric_value": _metric_value,
		"lethal_damage": _lethal_damage,
		"overkill_damage": _overkill_damage,
		"combo_damage": _combo_damage,
		"elapsed": snappedf(_elapsed, 0.0001),
		"has_video": _has_video,
		"loop_started": _loop_started,
		"fade_alpha": snappedf(_fade_alpha, 0.0001),
		"eye_spring": snappedf(_eye_spring, 0.0001),
		"hero_spring": snappedf(_hero_spring, 0.0001),
		"card_spring": snappedf(_card_spring, 0.0001),
		"card_overshoot": snappedf(_card_overshoot, 0.0001),
		"ambient_env": snappedf(_ambient_env, 0.0001),
		"action_dur": float(KILL_CONFIGS[_kill_id]["action_dur"]) if KILL_CONFIGS.has(_kill_id) else 0.0,
		"header_text": _lbl_header.text if is_instance_valid(_lbl_header) else "",
		"combo_sub_text": _lbl_combo_sub.text if is_instance_valid(_lbl_combo_sub) else "",
		"chip_texts": chips,
		"video_playing": (_video_player.is_playing() if (is_instance_valid(_video_player) and _video_player.visible) else (_loop_video_player.is_playing() if is_instance_valid(_loop_video_player) else false)),
		"sfx_loaded": (_sfx_player.stream != null) if is_instance_valid(_sfx_player) else false,
	}

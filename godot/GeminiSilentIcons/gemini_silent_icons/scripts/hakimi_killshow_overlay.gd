extends CanvasLayer
## Module C-2 (Wave 2 v3.0) — Gemini Omni 1080p Anime Sakuga + Three Distinct Atlus-Style Settlements (CanvasLayer 90)
## Choreography:
##   t = 0.00s .. 4.25s : 100% UNOBSTRUCTED 1920x1080 Gemini Omni Japanese anime sakuga (`action.ogv`) + synced native Stereo WAV!
##   t = 4.25s .. 5.00s : Live Vector Atlus Settlement slams cleanly onto RIGHT HALF (`x = 49%..100%`) while Hakimi poses on LEFT HALF:
##                        - kill_shiv         : Persona 5 Sharp Comic Speed-Cut (jagged cyan/magenta/gold shards + starburst crest)
##                        - kill_poison       : Persona 3 Reload Liquid Aurora Frosted Glass (sinusoidal liquid ribbons + frosted teal glass)
##                        - kill_grand_finale : Metaphor: ReFantazio Baroque Gold-Leaf Astrolabe (filigree frames + rotating astrolabe + star wax seals)
##   t = 5.00s .. 6.80s : Zero-flicker dual-player seamless handoff to pixel-locked ambient `loop.ogv`!
## Strict Invariants:
##   ZERO draw-box primitives | ZERO negative `z_index` | ZERO built-in GLSL `TIME` | 0.000% 30/60/144fps drift | Instant click/Esc/Space skip | 0 leaked nodes!

signal kill_show_finished(kill_show_id: String)

const BASE_RES_DIR := "res://gemini_silent_icons/kill_show"
const LIVING_PORTRAIT_SHADER := "res://gemini_silent_icons/shaders/hakimi_living_portrait.gdshader"
const AUTO_DISMISS_DEFAULT_SEC := 6.80
const CLICK_GUARD_SEC := 0.14
const SETTLEMENT_START_SEC := 4.25
const ACTION_DUR_SEC := 5.00
const LOOP_PRECUE_SEC := 4.90

const KILL_CONFIGS := {
	"kill_shiv": {
		"style": "atlus_p5_speedcut",
		"en_title": "STARLIT BLADE BARRAGE",
		"header_tpl": "%d 连星刃终结！",
		"header_fallback": "万刃星雨·极速处决",
		"subtitle_zh": "“家里有矿，管够哦♪”",
		"footer_tag": "✦  STARLIT FINISHER · SHIV BARRAGE  ✦",
		"accent_a": Color(0.208, 0.969, 1.000, 1.0),  # #35F7FF Electric Cyan
		"accent_b": Color(1.000, 0.220, 0.596, 1.0),  # #FF3898 Neon Magenta-Rose
		"gold":     Color(0.949, 0.812, 0.420, 1.0),  # #F2CF6B Star-Gold
		"panel_bg": Color(0.051, 0.067, 0.188, 0.94), # #0D1130 Deep Midnight
		"card_start": SETTLEMENT_START_SEC,
		"action_dur": ACTION_DUR_SEC,
	},
	"kill_poison": {
		"style": "atlus_p3r_liquid_glass",
		"en_title": "NEBULA VENOM RECKONING",
		"header_tpl": "%d 毒爆坏账清算！",
		"header_fallback": "星云毒爆·坏账清算",
		"subtitle_zh": "“翻倍利息，结清啦♪”",
		"footer_tag": "◆  CATALYST SETTLED · GEMINI SILENT  ◆",
		"accent_a": Color(0.220, 0.941, 0.706, 1.0),  # #38F0B4 Luminous Emerald-Aqua
		"accent_b": Color(0.361, 0.882, 1.000, 1.0),  # #5CE1FF Liquid Cyan Glass
		"gold":     Color(0.710, 0.643, 0.941, 1.0),  # #B5A4F0 Starlit Lavender
		"panel_bg": Color(0.024, 0.102, 0.149, 0.86), # #061A26 Frosted Midnight-Teal
		"card_start": SETTLEMENT_START_SEC,
		"action_dur": ACTION_DUR_SEC,
	},
	"kill_grand_finale": {
		"style": "atlus_metaphor_astrolabe",
		"en_title": "月下星幕 · 终章谢幕",
		"header_tpl": "THE GRAND FINALE",
		"header_fallback": "THE GRAND FINALE",
		"subtitle_zh": "“演出落幕，满分收官！”",
		"footer_tag": "✦  PERFECT CURTAIN CALL  ✦",
		"accent_a": Color(0.839, 0.816, 1.000, 1.0),  # #D6D0FF Moonlight Silver-Violet
		"accent_b": Color(0.910, 0.231, 0.392, 1.0),  # #E83B64 Crimson-Rose Velvet
		"gold":     Color(1.000, 0.910, 0.588, 1.0),  # #FFE896 Antique Gold-Leaf
		"panel_bg": Color(0.043, 0.039, 0.122, 0.92), # #0B0A1F Velvet-Indigo
		"card_start": SETTLEMENT_START_SEC,
		"action_dur": ACTION_DUR_SEC,
	},
}

var _manual_step_mode: bool = false
var _auto_dismiss_sec: float = AUTO_DISMISS_DEFAULT_SEC
var _active: bool = false
var _kill_id: String = ""
var _metric_value: int = 0
var _elapsed: float = 0.0
var _has_video: bool = false
var _loop_precued: bool = false
var _loop_started: bool = false
var _fade_alpha: float = 0.0
var _card_spring: float = 0.0
var _card_overshoot: float = 0.0
var _hero_spring: float = 0.0
var _eye_spring: float = 0.0

var _root_ctrl: Control = null
var _loop_video_player: VideoStreamPlayer = null
var _video_player: VideoStreamPlayer = null
var _loop_stream: VideoStream = null
var _hero_tex_rect: TextureRect = null
var _hero_shader_mat: ShaderMaterial = null
var _vector_canvas: Control = null
var _motes_canvas: Control = null
var _card_root: Control = null
var _lbl_en: Label = null
var _lbl_header: Label = null
var _lbl_sub: Label = null
var _lbl_metric_extra: Label = null
var _lbl_skip: Label = null
var _sfx_player: AudioStreamPlayer = null
var _voice_player: AudioStreamPlayer = null
var _font_bold: Font = null
var _font_reg: Font = null


class KillShowVectorCanvas extends Control:
	var owner_ov: CanvasLayer = null
	var pass_name: String = "vectors"
	func _draw() -> void:
		if is_instance_valid(owner_ov):
			if pass_name == "vectors":
				owner_ov.call("_draw_atlus_settlement", self)
			else:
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
	for ch in get_children():
		if is_instance_valid(ch):
			ch.queue_free()


func _build_ui() -> void:
	_root_ctrl = Control.new()
	_root_ctrl.name = "KillShowRoot"
	_root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root_ctrl)

	# 1A) Pre-cued seamless ambient loop player underneath (0-frame black gap on handoff!)
	_loop_video_player = VideoStreamPlayer.new()
	_loop_video_player.name = "OmniAmbientLoopBackdrop"
	_loop_video_player.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loop_video_player.expand = true
	_loop_video_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loop_video_player.visible = false
	_root_ctrl.add_child(_loop_video_player)

	# 1B) Primary 1920x1080 Gemini Omni 1.2 Flash anime sakuga player (100% unobstructed t=0..4.25s!)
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

	# 3) Live Vector Atlus Settlement Backdrop (P5 / P3R / Metaphor, strictly right half x>=49%, pure polygon vectors!)
	_vector_canvas = KillShowVectorCanvas.new()
	_vector_canvas.name = "AtlusSettlementVectorArt"
	_vector_canvas.owner_ov = self
	_vector_canvas.pass_name = "vectors"
	_vector_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vector_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(_vector_canvas)

	# 4) Settlement Card Typography Overlay
	_card_root = Control.new()
	_card_root.name = "SettlementCardTextRoot"
	_card_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_root.visible = false
	_root_ctrl.add_child(_card_root)

	_lbl_en = Label.new()
	_lbl_en.add_theme_font_override("font", _font_bold)
	_lbl_en.add_theme_font_size_override("font_size", 22)
	_lbl_en.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.09, 0.92))
	_lbl_en.add_theme_constant_override("outline_size", 4)
	_lbl_en.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_root.add_child(_lbl_en)

	_lbl_header = Label.new()
	_lbl_header.add_theme_font_override("font", _font_bold)
	_lbl_header.add_theme_font_size_override("font_size", 56)
	_lbl_header.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.10, 0.98))
	_lbl_header.add_theme_constant_override("outline_size", 9)
	_lbl_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_root.add_child(_lbl_header)

	_lbl_sub = Label.new()
	_lbl_sub.add_theme_font_override("font", _font_bold)
	_lbl_sub.add_theme_font_size_override("font_size", 30)
	_lbl_sub.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.10, 0.94))
	_lbl_sub.add_theme_constant_override("outline_size", 6)
	_lbl_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_root.add_child(_lbl_sub)

	_lbl_metric_extra = Label.new()
	_lbl_metric_extra.add_theme_font_override("font", _font_bold)
	_lbl_metric_extra.add_theme_font_size_override("font_size", 20)
	_lbl_metric_extra.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.09, 0.90))
	_lbl_metric_extra.add_theme_constant_override("outline_size", 4)
	_lbl_metric_extra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_root.add_child(_lbl_metric_extra)

	# 5) Subtle Additive Settlement Edge Sparkles (Strictly right half around the Atlus card!)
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

	_lbl_skip = Label.new()
	_lbl_skip.add_theme_font_override("font", _font_reg)
	_lbl_skip.add_theme_font_size_override("font_size", 18)
	_lbl_skip.add_theme_color_override("font_color", Color(0.86, 0.93, 1.0, 0.72))
	_lbl_skip.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.08, 0.85))
	_lbl_skip.add_theme_constant_override("outline_size", 4)
	_lbl_skip.text = "[点击 / Space / Esc 立即跳过]"
	_lbl_skip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(_lbl_skip)

	# 6) Native AudioStreamWAV SFX + Optional Voice Players
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "KillShowSfxPlayer"
	add_child(_sfx_player)

	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "KillShowVoicePlayer"
	add_child(_voice_player)


func set_manual_step_mode(enabled: bool) -> void:
	_manual_step_mode = enabled


func set_auto_dismiss_sec(sec: float) -> void:
	_auto_dismiss_sec = maxf(2.0, sec)


func is_active() -> bool:
	return _active


func _stop_media() -> void:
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


func play_kill_show(kill_show_id: String, metric_value: int = 0) -> bool:
	if not KILL_CONFIGS.has(kill_show_id):
		return false
	_stop_media()
	_kill_id = kill_show_id
	_metric_value = metric_value
	_elapsed = 0.0
	_fade_alpha = 0.0
	_card_spring = 0.0
	_card_overshoot = 0.0
	_hero_spring = 0.0
	_eye_spring = 0.0
	_active = true
	visible = true

	var cfg: Dictionary = KILL_CONFIGS[kill_show_id]
	var kdir := "%s/%s" % [BASE_RES_DIR, kill_show_id]

	# Load VideoStreamTheora action.ogv + loop.ogv (dual-player seamless handoff!)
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

	# Configure typography strictly matching Plan 1 Atlus style!
	_lbl_en.text = String(cfg["en_title"])
	_lbl_en.add_theme_color_override("font_color", cfg["accent_a"])
	if kill_show_id == "kill_grand_finale":
		_lbl_header.text = String(cfg["header_tpl"])
		_lbl_metric_extra.text = ("终结伤害 %d  ✦  PERFECT CURTAIN CALL" % metric_value) if metric_value > 0 else String(cfg["footer_tag"])
		_lbl_header.add_theme_color_override("font_color", cfg["gold"])
		_lbl_sub.add_theme_color_override("font_color", Color(1.0, 0.973, 0.902, 1.0))
		_lbl_metric_extra.add_theme_color_override("font_color", Color(1.0, 0.48, 0.62, 1.0))
	elif kill_show_id == "kill_poison":
		_lbl_header.text = (String(cfg["header_tpl"]) % metric_value) if metric_value > 0 else String(cfg["header_fallback"])
		_lbl_metric_extra.text = String(cfg["footer_tag"])
		_lbl_en.add_theme_color_override("font_color", cfg["accent_b"])
		_lbl_header.add_theme_color_override("font_color", cfg["accent_a"])
		_lbl_sub.add_theme_color_override("font_color", Color(0.94, 1.0, 0.99, 1.0))
		_lbl_metric_extra.add_theme_color_override("font_color", cfg["gold"])
	else:
		_lbl_header.text = (String(cfg["header_tpl"]) % metric_value) if metric_value > 0 else String(cfg["header_fallback"])
		_lbl_metric_extra.text = String(cfg["footer_tag"])
		_lbl_header.add_theme_color_override("font_color", cfg["gold"])
		_lbl_sub.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
		_lbl_metric_extra.add_theme_color_override("font_color", Color(1.0, 0.52, 0.78, 1.0))
	_lbl_sub.text = String(cfg["subtitle_zh"])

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
	if not _active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			dismiss_kill_show()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _elapsed >= CLICK_GUARD_SEC:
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

	# Pre-cue ambient loop player quietly underneath right before action.ogv finishes -> 0 black frames!
	if _has_video and not _loop_precued and _elapsed >= LOOP_PRECUE_SEC and _loop_stream != null and is_instance_valid(_loop_video_player):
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
		# Crisp Atlus spring slam micro-overshoot (strictly closed-form in tc -> 0.000% fps drift!)
		_card_overshoot = exp(-9.5 * tc) * sin(15.5 * tc)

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

	# Right-Half Atlus Settlement Typography Placement (`x = 50%..98%`, ZERO overlap with Left-Half Hakimi!)
	var card_vis := (_card_spring > 0.02)
	_card_root.visible = card_vis
	if card_vis:
		var slide_x := (1.0 - _card_spring) * (460.0 * sx) - _card_overshoot * (24.0 * sx)
		var style := String(KILL_CONFIGS[_kill_id]["style"])
		if style == "atlus_p5_speedcut":
			# Persona 5 Sharp Comic Speed-Cut staggered aggressive alignment!
			var bx := vp.x * 0.545 + slide_x
			var by := vp.y * 0.345
			_lbl_en.position = Vector2(bx + 38.0 * sx, by - 4.0 * sy)
			_lbl_en.rotation = deg_to_rad(-2.2)
			_lbl_en.add_theme_font_size_override("font_size", maxi(14, int(round(22.0 * s))))

			_lbl_header.position = Vector2(bx + 8.0 * sx, by + 34.0 * sy)
			_lbl_header.rotation = deg_to_rad(-2.2)
			_lbl_header.add_theme_font_size_override("font_size", maxi(26, int(round(58.0 * s))))

			_lbl_sub.position = Vector2(bx + 36.0 * sx, by + 150.0 * sy)
			_lbl_sub.rotation = deg_to_rad(-1.4)
			_lbl_sub.add_theme_font_size_override("font_size", maxi(18, int(round(30.0 * s))))

			_lbl_metric_extra.position = Vector2(bx + 28.0 * sx, by + 236.0 * sy)
			_lbl_metric_extra.rotation = deg_to_rad(-1.4)
			_lbl_metric_extra.add_theme_font_size_override("font_size", maxi(13, int(round(19.0 * s))))
		elif style == "atlus_p3r_liquid_glass":
			# Persona 3 Reload ultra-clean geometric liquid-glass alignment!
			var bx := vp.x * 0.552 + slide_x * 0.85
			var by := vp.y * 0.348
			_lbl_en.position = Vector2(bx + 4.0 * sx, by)
			_lbl_en.rotation = 0.0
			_lbl_en.add_theme_font_size_override("font_size", maxi(14, int(round(21.0 * s))))

			_lbl_header.position = Vector2(bx, by + 40.0 * sy)
			_lbl_header.rotation = 0.0
			_lbl_header.add_theme_font_size_override("font_size", maxi(26, int(round(54.0 * s))))

			_lbl_sub.position = Vector2(bx + 4.0 * sx, by + 164.0 * sy)
			_lbl_sub.rotation = 0.0
			_lbl_sub.add_theme_font_size_override("font_size", maxi(18, int(round(29.0 * s))))

			_lbl_metric_extra.position = Vector2(bx + 4.0 * sx, by + 244.0 * sy)
			_lbl_metric_extra.rotation = 0.0
			_lbl_metric_extra.add_theme_font_size_override("font_size", maxi(13, int(round(18.0 * s))))
		else:
			# Metaphor: ReFantazio baroque gold-leaf theatrical alignment!
			var bx := vp.x * 0.564 + slide_x * 0.90
			var by := vp.y * 0.336
			_lbl_en.position = Vector2(bx + 6.0 * sx, by + 4.0 * sy)
			_lbl_en.rotation = 0.0
			_lbl_en.add_theme_font_size_override("font_size", maxi(15, int(round(25.0 * s))))

			_lbl_header.position = Vector2(bx, by + 48.0 * sy)
			_lbl_header.rotation = 0.0
			_lbl_header.add_theme_font_size_override("font_size", maxi(26, int(round(54.0 * s))))

			_lbl_sub.position = Vector2(bx + 6.0 * sx, by + 178.0 * sy)
			_lbl_sub.rotation = 0.0
			_lbl_sub.add_theme_font_size_override("font_size", maxi(18, int(round(30.0 * s))))

			_lbl_metric_extra.position = Vector2(bx + 6.0 * sx, by + 260.0 * sy)
			_lbl_metric_extra.rotation = 0.0
			_lbl_metric_extra.add_theme_font_size_override("font_size", maxi(14, int(round(21.0 * s))))

		_card_root.modulate.a = clampf(_card_spring * 1.18, 0.0, 1.0)

	_lbl_skip.position = Vector2(vp.x - 295.0 * sx, vp.y - 44.0 * sy)
	_lbl_skip.add_theme_font_size_override("font_size", maxi(12, int(round(18.0 * s))))
	_vector_canvas.queue_redraw()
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
	var slide_x := (1.0 - _card_spring) * (460.0 * sx) - _card_overshoot * (24.0 * sx)
	var acc_a: Color = cfg["accent_a"]
	var acc_b: Color = cfg["accent_b"]
	var gold: Color  = cfg["gold"]
	var pbg: Color   = cfg["panel_bg"]

	if style == "atlus_p5_speedcut":
		# =========================================================================
		# STYLE 1: Persona 5 Sharp Comic Speed-Cut (kill_shiv) — pure polygon shards!
		# =========================================================================
		var x0 := vp.x * 0.515 + slide_x
		var y0 := vp.y * 0.325
		var x1 := vp.x + 50.0 * sx
		var y1 := y0 + 345.0 * sy

		# 1) Dramatic comic speed-cut corner wedges (strictly right side, 0 overlap on left Hakimi!)
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(vp.x * 0.62, 0.0), Vector2(vp.x, 0.0),
			Vector2(vp.x, 58.0 * sy), Vector2(vp.x * 0.66, 20.0 * sy),
		]), Color(pbg.r, pbg.g, pbg.b, a * 0.88))
		c.draw_line(Vector2(vp.x * 0.62, 0.0), Vector2(vp.x * 0.66, 20.0 * sy), Color(acc_b.r, acc_b.g, acc_b.b, a * 0.95), 4.0 * s, true)
		c.draw_line(Vector2(vp.x * 0.66, 20.0 * sy), Vector2(vp.x, 58.0 * sy), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.92), 3.5 * s, true)

		c.draw_colored_polygon(PackedVector2Array([
			Vector2(vp.x * 0.56, vp.y), Vector2(vp.x, vp.y),
			Vector2(vp.x, vp.y - 68.0 * sy), Vector2(vp.x * 0.61, vp.y - 22.0 * sy),
		]), Color(pbg.r, pbg.g, pbg.b, a * 0.88))
		c.draw_line(Vector2(vp.x * 0.61, vp.y - 22.0 * sy), Vector2(vp.x, vp.y - 68.0 * sy), Color(gold.r, gold.g, gold.b, a * 0.90), 3.5 * s, true)

		# 2) Back exploding neon magenta-rose (#FF3898) sharp comic shard!
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(x0 + 48.0 * sx, y0 - 30.0 * sy),
			Vector2(x1, y0 - 74.0 * sy),
			Vector2(x1, y1 - 24.0 * sy),
			Vector2(x0 - 24.0 * sx, y1 + 36.0 * sy),
			Vector2(x0 + 6.0 * sx, y0 + 178.0 * sy),
		]), Color(acc_b.r, acc_b.g, acc_b.b, a * 0.92))

		# 3) Mid electric cyan (#35F7FF) razor speed-cut shard!
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(x0 + 18.0 * sx, y0 - 12.0 * sy),
			Vector2(x1, y0 - 48.0 * sy),
			Vector2(x1, y1 - 52.0 * sy),
			Vector2(x0 - 38.0 * sx, y1 + 8.0 * sy),
		]), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.95))

		# 4) Main jagged deep midnight (#0D1130) slanted banner polygon with comic notch!
		var main_poly := PackedVector2Array([
			Vector2(x0 + 36.0 * sx, y0 + 4.0 * sy),
			Vector2(x1, y0 - 32.0 * sy),
			Vector2(x1, y1 - 68.0 * sy),
			Vector2(x0 + 310.0 * sx, y1 - 12.0 * sy),
			Vector2(x0 + 276.0 * sx, y1 - 26.0 * sy),
			Vector2(x0 - 16.0 * sx, y1 - 2.0 * sy),
		])
		c.draw_colored_polygon(main_poly, Color(pbg.r, pbg.g, pbg.b, a * 0.96))

		# 5) Crisp gold lightning trim along top & left razor edges!
		c.draw_polyline(PackedVector2Array([
			Vector2(x0 - 16.0 * sx, y1 - 2.0 * sy),
			Vector2(x0 + 36.0 * sx, y0 + 4.0 * sy),
			Vector2(x1, y0 - 32.0 * sy),
		]), Color(gold.r, gold.g, gold.b, a * 0.98), 4.2 * s, true)
		# Accent white flash edge inside cyan rim
		c.draw_line(Vector2(x0 + 22.0 * sx, y0 - 10.0 * sy), Vector2(x1, y0 - 46.0 * sy), Color(1.0, 1.0, 1.0, a * 0.85), 2.0 * s, true)

		# 6) Subtle diagonal comic speedlines across right half of card
		for i in range(6):
			var ly := y0 + (26.0 + float(i) * 44.0) * sy
			var lx0 := x0 + (540.0 + float((i * 73) % 190)) * sx
			c.draw_line(Vector2(lx0, ly), Vector2(x1, ly - 24.0 * sy), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.16), 2.4 * s, true)

		# 7) Counter-skewed Neon Magenta-Violet Subtitle Ribbon!
		var sy0 := y0 + 166.0 * sy
		var sy1 := y0 + 228.0 * sy
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(x0 + 44.0 * sx, sy0),
			Vector2(x1, sy0 - 24.0 * sy),
			Vector2(x1, sy1 - 24.0 * sy),
			Vector2(x0 + 16.0 * sx, sy1 + 4.0 * sy),
		]), Color(0.16, 0.05, 0.24, a * 0.94))
		c.draw_line(Vector2(x0 + 44.0 * sx, sy0), Vector2(x1, sy0 - 24.0 * sy), Color(acc_b.r, acc_b.g, acc_b.b, a * 0.98), 3.6 * s, true)
		c.draw_line(Vector2(x0 + 16.0 * sx, sy1 + 4.0 * sy), Vector2(x1, sy1 - 24.0 * sy), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.80), 2.2 * s, true)

		# 8) Dramatic Rotating Left-Apex Spiky Starburst Diamond Crest!
		var apex := Vector2(x0 + 14.0 * sx, y0 - 4.0 * sy)
		var pulse := 0.92 + 0.10 * sin(_elapsed * 7.0)
		_draw_star8_spiky(c, apex, 48.0 * s * pulse, 18.0 * s * pulse, Color(acc_b.r, acc_b.g, acc_b.b, a * 0.95), _elapsed * 0.85)
		_draw_star8_spiky(c, apex, 35.0 * s * pulse, 14.0 * s * pulse, Color(gold.r, gold.g, gold.b, a), -_elapsed * 0.65)
		_draw_diamond(c, apex, 14.0 * s * pulse, 14.0 * s * pulse, Color(1.0, 1.0, 1.0, a))
		# Small electric cyan secondary diamond at bottom-left blade tip
		_draw_star4(c, Vector2(x0 - 12.0 * sx, y1 - 4.0 * sy), 24.0 * s, Color(acc_a.r, acc_a.g, acc_a.b, a), _elapsed * 0.4)

	elif style == "atlus_p3r_liquid_glass":
		# =========================================================================
		# STYLE 2: Persona 3 Reload Liquid Aurora Frosted Glass (kill_poison)
		# =========================================================================
		var gx0 := vp.x * 0.506 + slide_x * 0.85
		var gx1 := vp.x * 0.978 + slide_x * 0.85
		var gy0 := vp.y * 0.305
		var gy1 := vp.y * 0.695
		var ch := 34.0 * s  # Sleek beveled glass chamfer!

		# 1) Flowing Sinusoidal Liquid-Glass Aurora Ribbons curling organically around the glass pane!
		_draw_wave_ribbon(c, gx0 - 55.0 * sx, vp.x + 20.0 * sx, gy0 - 28.0 * sy, 22.0 * sy, 26.0 * sy,
			_elapsed * 2.1, 6.2, Color(acc_b.r, acc_b.g, acc_b.b, a * 0.24), Color(acc_b.r, acc_b.g, acc_b.b, a * 0.78), 2.4 * s)
		_draw_wave_ribbon(c, gx0 - 30.0 * sx, vp.x + 20.0 * sx, gy0 - 8.0 * sy, 16.0 * sy, 15.0 * sy,
			-_elapsed * 1.7 + 1.4, 7.6, Color(acc_a.r, acc_a.g, acc_a.b, a * 0.26), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.86), 2.2 * s)
		_draw_wave_ribbon(c, gx0 - 40.0 * sx, vp.x + 20.0 * sx, gy1 + 26.0 * sy, 20.0 * sy, 24.0 * sy,
			_elapsed * 1.9 + 2.8, 5.8, Color(acc_a.r, acc_a.g, acc_a.b, a * 0.22), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.76), 2.4 * s)
		_draw_wave_ribbon(c, gx0 + 10.0 * sx, vp.x + 20.0 * sx, gy1 + 48.0 * sy, 14.0 * sy, 13.0 * sy,
			-_elapsed * 2.3 + 0.6, 8.2, Color(gold.r, gold.g, gold.b, a * 0.20), Color(gold.r, gold.g, gold.b, a * 0.65), 1.8 * s)

		# 2) Sleek P3R Translucent Frosted Midnight-Teal Glass Pane (chamfered polygon!)
		var glass_poly := PackedVector2Array([
			Vector2(gx0 + ch, gy0),
			Vector2(gx1, gy0),
			Vector2(gx1, gy1 - ch),
			Vector2(gx1 - ch, gy1),
			Vector2(gx0, gy1),
			Vector2(gx0, gy0 + ch),
		])
		c.draw_colored_polygon(glass_poly, Color(pbg.r, pbg.g, pbg.b, a * 0.86))

		# Subtle internal frosted glass diagonal specular reflection sheen!
		var sheen_shift := sin(_elapsed * 1.15) * 42.0 * sx
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(gx0 + 110.0 * sx + sheen_shift, gy0 + 4.0 * sy),
			Vector2(gx0 + 235.0 * sx + sheen_shift, gy0 + 4.0 * sy),
			Vector2(gx0 + 145.0 * sx + sheen_shift, gy1 - 4.0 * sy),
			Vector2(gx0 + 20.0 * sx + sheen_shift, gy1 - 4.0 * sy),
		]), Color(0.76, 1.0, 0.96, a * 0.065))
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(gx0 + 275.0 * sx + sheen_shift * 0.7, gy0 + 4.0 * sy),
			Vector2(gx0 + 315.0 * sx + sheen_shift * 0.7, gy0 + 4.0 * sy),
			Vector2(gx0 + 225.0 * sx + sheen_shift * 0.7, gy1 - 4.0 * sy),
			Vector2(gx0 + 185.0 * sx + sheen_shift * 0.7, gy1 - 4.0 * sy),
		]), Color(acc_b.r, acc_b.g, acc_b.b, a * 0.055))

		# Outer luminous glowing refraction border + inner hairline glass rim!
		var glass_loop := PackedVector2Array(glass_poly)
		glass_loop.append(glass_poly[0])
		c.draw_polyline(glass_loop, Color(acc_a.r, acc_a.g, acc_a.b, a * 0.32), 7.5 * s, true)
		c.draw_polyline(glass_loop, Color(acc_b.r, acc_b.g, acc_b.b, a * 0.94), 2.6 * s, true)
		var inset := 9.0 * s
		var inner_loop := PackedVector2Array([
			Vector2(gx0 + ch + inset * 0.4, gy0 + inset),
			Vector2(gx1 - inset, gy0 + inset),
			Vector2(gx1 - inset, gy1 - ch - inset * 0.4),
			Vector2(gx1 - ch - inset * 0.4, gy1 - inset),
			Vector2(gx0 + inset, gy1 - inset),
			Vector2(gx0 + inset, gy0 + ch + inset * 0.4),
			Vector2(gx0 + ch + inset * 0.4, gy0 + inset),
		])
		c.draw_polyline(inner_loop, Color(0.90, 1.0, 0.98, a * 0.34), 1.3 * s, true)

		# 3) Minimalist P3R Geometric Coordinate Ruler Ticks & Pulsing Diamond Nodes along left bevel!
		var rail_x := gx0 + 36.0 * sx
		c.draw_line(Vector2(rail_x, gy0 + 42.0 * sy), Vector2(rail_x, gy1 - 36.0 * sy), Color(acc_b.r, acc_b.g, acc_b.b, a * 0.50), 1.8 * s, true)
		for i in range(9):
			var ty := lerpf(gy0 + 50.0 * sy, gy1 - 44.0 * sy, float(i) / 8.0)
			var tw := (14.0 if i % 4 == 0 else 7.0) * sx
			c.draw_line(Vector2(rail_x - tw * 0.5, ty), Vector2(rail_x + tw, ty), Color(acc_a.r, acc_a.g, acc_a.b, a * (0.90 if i % 4 == 0 else 0.45)), 1.8 * s, true)
			if i % 4 == 0:
				var dp := 0.82 + 0.18 * sin(_elapsed * 4.5 + float(i))
				_draw_diamond(c, Vector2(rail_x, ty), 6.5 * s * dp, 6.5 * s * dp, Color(acc_a.r, acc_a.g, acc_a.b, a))

		# Horizontal sleek refraction divider with diamond end-caps between header & subtitle
		var div_y := gy0 + 188.0 * sy
		c.draw_line(Vector2(gx0 + 78.0 * sx, div_y), Vector2(gx1 - 48.0 * sx, div_y), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.78), 2.0 * s, true)
		_draw_diamond(c, Vector2(gx0 + 78.0 * sx, div_y), 6.5 * s, 6.5 * s, Color(acc_b.r, acc_b.g, acc_b.b, a))
		_draw_diamond(c, Vector2(gx1 - 48.0 * sx, div_y), 6.5 * s, 6.5 * s, Color(acc_a.r, acc_a.g, acc_a.b, a))

		# 4) Minimalist P3R Geometric Orbital Telemetry Emblem (top-right inside glass!)
		var ret := Vector2(gx1 - 76.0 * sx, gy0 + 76.0 * sy)
		c.draw_arc(ret, 42.0 * s, _elapsed * 0.9, _elapsed * 0.9 + PI * 1.45, 32, Color(acc_b.r, acc_b.g, acc_b.b, a * 0.72), 2.0 * s, true)
		c.draw_arc(ret, 29.0 * s, -_elapsed * 1.3, -_elapsed * 1.3 + PI * 1.25, 24, Color(acc_a.r, acc_a.g, acc_a.b, a * 0.82), 1.8 * s, true)
		_draw_diamond(c, ret, 12.0 * s, 12.0 * s, Color(0.92, 1.0, 0.98, a * 0.85))

		# Subtle top/bottom hairline cyan glass scan-bar on right half only
		c.draw_line(Vector2(vp.x * 0.50, 26.0 * sy), Vector2(vp.x - 36.0 * sx, 26.0 * sy), Color(acc_b.r, acc_b.g, acc_b.b, a * 0.45), 1.8 * s, true)
		c.draw_line(Vector2(vp.x * 0.50, vp.y - 26.0 * sy), Vector2(vp.x - 320.0 * sx, vp.y - 26.0 * sy), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.45), 1.8 * s, true)

	else:
		# =========================================================================
		# STYLE 3: Metaphor: ReFantazio Baroque Gold-Leaf Astrolabe (kill_grand_finale)
		# =========================================================================
		var mx0 := vp.x * 0.515 + slide_x * 0.90
		var mx1 := vp.x * 0.980 + slide_x * 0.90
		var my0 := vp.y * 0.295
		var my1 := vp.y * 0.695
		var my_mid := (my0 + my1) * 0.5

		# 1) Rotating Concentric Antique Golden Astrolabe Wheel + 24 Degree Compass Ticks behind right banner!
		var astro_c := Vector2(lerpf(mx0, mx1, 0.74), my_mid)
		var r_out := 275.0 * s
		var r_mid := 218.0 * s
		var r_in  := 155.0 * s
		# Subtle golden moonlight aura behind astrolabe
		c.draw_circle(astro_c, r_out * 1.08, Color(gold.r, gold.g, gold.b, a * 0.055))
		c.draw_arc(astro_c, r_out, 0.0, TAU, 72, Color(gold.r, gold.g, gold.b, a * 0.58), 2.4 * s, true)
		c.draw_arc(astro_c, r_out - 10.0 * s, _elapsed * 0.22, _elapsed * 0.22 + PI * 1.65, 56, Color(acc_a.r, acc_a.g, acc_a.b, a * 0.44), 1.6 * s, true)
		c.draw_arc(astro_c, r_mid, 0.0, TAU, 64, Color(0.83, 0.69, 0.33, a * 0.62), 2.0 * s, true)
		c.draw_arc(astro_c, r_in, -_elapsed * 0.30, -_elapsed * 0.30 + PI * 1.50, 48, Color(gold.r, gold.g, gold.b, a * 0.48), 1.8 * s, true)
		# 24 radial celestial compass ticks rotating slowly
		for i in range(24):
			var ang := _elapsed * 0.16 + float(i) * (TAU / 24.0)
			var dir := Vector2(cos(ang), sin(ang))
			var t_len := (22.0 if i % 3 == 0 else 11.0) * s
			var col_tk := Color(gold.r, gold.g, gold.b, a * (0.72 if i % 3 == 0 else 0.38))
			c.draw_line(astro_c + dir * (r_out - t_len), astro_c + dir * (r_out + 4.0 * s), col_tk, (2.2 if i % 3 == 0 else 1.3) * s, true)
		# Inscribed rotating baroque octagon star lines
		for k in range(2):
			var base_ang := _elapsed * (0.14 if k == 0 else -0.14) + float(k) * (PI * 0.25)
			var sq := PackedVector2Array()
			for j in range(5):
				var a4 := base_ang + float(j % 4) * (PI * 0.5)
				sq.append(astro_c + Vector2(cos(a4) * r_mid, sin(a4) * r_mid))
			c.draw_polyline(sq, Color(gold.r, gold.g, gold.b, a * 0.28), 1.5 * s, true)

		# 2) Dramatic Angular Brushstroke Crimson-Velvet Under-Banner!
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(mx0 - 30.0 * sx, my_mid),
			Vector2(mx0 + 48.0 * sx, my0 - 16.0 * sy),
			Vector2(mx1 + 14.0 * sx, my0 - 8.0 * sy),
			Vector2(mx1 - 8.0 * sx, my_mid),
			Vector2(mx1 + 14.0 * sx, my1 + 8.0 * sy),
			Vector2(mx0 + 48.0 * sx, my1 + 16.0 * sy),
		]), Color(acc_b.r * 0.55, acc_b.g * 0.32, acc_b.b * 0.42, a * 0.88))

		# 3) Main Ornate Velvet-Indigo (#0B0A1F) Angular Baroque Scroll Banner!
		var scroll_poly := PackedVector2Array([
			Vector2(mx0 - 14.0 * sx, my_mid),
			Vector2(mx0 + 52.0 * sx, my0),
			Vector2(mx1, my0),
			Vector2(mx1 - 18.0 * sx, my_mid),
			Vector2(mx1, my1),
			Vector2(mx0 + 52.0 * sx, my1),
		])
		c.draw_colored_polygon(scroll_poly, Color(pbg.r, pbg.g, pbg.b, a * 0.93))

		# 4) Triple Fine Antique Gold-Leaf Filigree Frames (`#FFE896` / `#D4AF55` / `#D6D0FF`)!
		var s_loop := PackedVector2Array(scroll_poly)
		s_loop.append(scroll_poly[0])
		c.draw_polyline(s_loop, Color(gold.r, gold.g, gold.b, a * 0.96), 3.4 * s, true)

		var f1 := 11.0 * s
		var frame1 := PackedVector2Array([
			Vector2(mx0 + 4.0 * sx, my_mid),
			Vector2(mx0 + 58.0 * sx, my0 + f1),
			Vector2(mx1 - f1 * 1.4, my0 + f1),
			Vector2(mx1 - 18.0 * sx - f1 * 1.2, my_mid),
			Vector2(mx1 - f1 * 1.4, my1 - f1),
			Vector2(mx0 + 58.0 * sx, my1 - f1),
			Vector2(mx0 + 4.0 * sx, my_mid),
		])
		c.draw_polyline(frame1, Color(0.831, 0.686, 0.333, a * 0.88), 1.9 * s, true)

		var f2 := 21.0 * s
		var frame2 := PackedVector2Array([
			Vector2(mx0 + 20.0 * sx, my_mid),
			Vector2(mx0 + 66.0 * sx, my0 + f2),
			Vector2(mx1 - f2 * 1.6, my0 + f2),
			Vector2(mx1 - 18.0 * sx - f2 * 1.4, my_mid),
			Vector2(mx1 - f2 * 1.6, my1 - f2),
			Vector2(mx0 + 66.0 * sx, my1 - f2),
			Vector2(mx0 + 20.0 * sx, my_mid),
		])
		c.draw_polyline(frame2, Color(acc_a.r, acc_a.g, acc_a.b, a * 0.56), 1.3 * s, true)

		# Ornate filigree gold divider + central crimson-rose diamond between title & subtitle!
		var div_y := my0 + 194.0 * sy
		var div_x0 := mx0 + 86.0 * sx
		var div_x1 := mx1 - 66.0 * sx
		var div_xm := (div_x0 + div_x1) * 0.5
		c.draw_line(Vector2(div_x0, div_y), Vector2(div_xm - 24.0 * sx, div_y), Color(gold.r, gold.g, gold.b, a * 0.86), 2.2 * s, true)
		c.draw_line(Vector2(div_xm + 24.0 * sx, div_y), Vector2(div_x1, div_y), Color(gold.r, gold.g, gold.b, a * 0.86), 2.2 * s, true)
		c.draw_line(Vector2(div_x0 + 26.0 * sx, div_y + 5.0 * sy), Vector2(div_xm - 34.0 * sx, div_y + 5.0 * sy), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.42), 1.2 * s, true)
		c.draw_line(Vector2(div_xm + 34.0 * sx, div_y + 5.0 * sy), Vector2(div_x1 - 26.0 * sx, div_y + 5.0 * sy), Color(acc_a.r, acc_a.g, acc_a.b, a * 0.42), 1.2 * s, true)
		_draw_diamond(c, Vector2(div_xm, div_y), 14.0 * s, 9.0 * s, Color(acc_b.r, acc_b.g, acc_b.b, a * 0.96))
		_draw_diamond(c, Vector2(div_xm, div_y), 6.0 * s, 4.0 * s, Color(gold.r, gold.g, gold.b, a))

		# Crimson-rose jewel diamonds inset at baroque top & bottom corners!
		for pt in [Vector2(mx0 + 58.0 * sx, my0 + f1), Vector2(mx1 - f1 * 1.4, my0 + f1),
				   Vector2(mx0 + 58.0 * sx, my1 - f1), Vector2(mx1 - f1 * 1.4, my1 - f1)]:
			_draw_diamond(c, pt, 8.5 * s, 8.5 * s, Color(acc_b.r, acc_b.g, acc_b.b, a * 0.94))
			_draw_diamond(c, pt, 4.0 * s, 4.0 * s, Color(gold.r, gold.g, gold.b, a))

		# 5) Twin Luminous Four-Point Star Wax-Seal Emblems!
		var pulse := 0.94 + 0.08 * sin(_elapsed * 4.2)
		var seal_l := Vector2(mx0 - 6.0 * sx, my_mid)
		c.draw_circle(seal_l, 40.0 * s, Color(acc_b.r * 0.72, acc_b.g * 0.20, acc_b.b * 0.34, a * 0.96))
		c.draw_arc(seal_l, 40.0 * s, 0.0, TAU, 36, Color(gold.r, gold.g, gold.b, a), 3.2 * s, true)
		c.draw_arc(seal_l, 31.0 * s, 0.0, TAU, 32, Color(acc_a.r, acc_a.g, acc_a.b, a * 0.78), 1.6 * s, true)
		_draw_star4(c, seal_l, 29.0 * s * pulse, Color(gold.r, gold.g, gold.b, a))
		_draw_star4(c, seal_l, 14.0 * s * pulse, Color(1.0, 1.0, 1.0, a))

		var seal_r := Vector2(mx1 - 54.0 * sx, my1 - 44.0 * sy)
		c.draw_circle(seal_r, 24.0 * s, Color(acc_b.r * 0.70, acc_b.g * 0.20, acc_b.b * 0.34, a * 0.92))
		c.draw_arc(seal_r, 24.0 * s, 0.0, TAU, 28, Color(gold.r, gold.g, gold.b, a * 0.95), 2.4 * s, true)
		_draw_star4(c, seal_r, 17.0 * s * pulse, Color(gold.r, gold.g, gold.b, a))
		_draw_star4(c, seal_r, 8.0 * s * pulse, Color(1.0, 1.0, 1.0, a))

		# Top/bottom antique gold theatrical framing hairlines on right half
		c.draw_line(Vector2(vp.x * 0.50, 24.0 * sy), Vector2(vp.x - 36.0 * sx, 24.0 * sy), Color(gold.r, gold.g, gold.b, a * 0.56), 2.0 * s, true)
		c.draw_line(Vector2(vp.x * 0.50, vp.y - 24.0 * sy), Vector2(vp.x - 320.0 * sx, vp.y - 24.0 * sy), Color(gold.r, gold.g, gold.b, a * 0.56), 2.0 * s, true)
		_draw_star4(c, Vector2(vp.x - 36.0 * sx, 24.0 * sy), 11.0 * s, Color(gold.r, gold.g, gold.b, a * 0.85))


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

	# Subtle additive edge sparkles strictly framing the right-half Atlus card (`x >= 50%`)!
	for i in range(12):
		var life := fposmod(_elapsed * (0.30 + float(i % 3) * 0.08) + float(i) * 0.21, 1.0)
		var px := (980.0 + float((i * 157) % 890) + sin(_elapsed * 2.1 + float(i)) * 22.0) * sx
		var py := lerpf(820.0 * sy, 230.0 * sy, life)
		var tw := sin(life * PI) * (0.50 + 0.50 * absf(sin(_elapsed * 4.8 + float(i)))) * ma
		var col := acc_a if i % 3 == 0 else (acc_b if i % 3 == 1 else gold)
		var r := (7.0 + float(i % 3) * 3.5) * s
		_draw_star4(c, Vector2(px, py), r, Color(col.r, col.g, col.b, tw * 0.62))


func get_debug_state() -> Dictionary:
	return {
		"active": _active,
		"kill_show_id": _kill_id,
		"settlement_style": String(KILL_CONFIGS[_kill_id]["style"]) if KILL_CONFIGS.has(_kill_id) else "",
		"metric_value": _metric_value,
		"elapsed": snappedf(_elapsed, 0.0001),
		"has_video": _has_video,
		"loop_started": _loop_started,
		"fade_alpha": snappedf(_fade_alpha, 0.0001),
		"eye_spring": snappedf(_eye_spring, 0.0001),
		"hero_spring": snappedf(_hero_spring, 0.0001),
		"card_spring": snappedf(_card_spring, 0.0001),
		"card_overshoot": snappedf(_card_overshoot, 0.0001),
		"header_text": _lbl_header.text if is_instance_valid(_lbl_header) else "",
		"video_playing": (_video_player.is_playing() if (is_instance_valid(_video_player) and _video_player.visible) else (_loop_video_player.is_playing() if is_instance_valid(_loop_video_player) else false)),
		"sfx_loaded": (_sfx_player.stream != null) if is_instance_valid(_sfx_player) else false,
	}

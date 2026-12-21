extends CanvasLayer
## Module C-2 (Wave 2 v1.1) — 14-Expression Starlit P5 Combat Cut-In Overlay (CanvasLayer 55)
## 100% non-blocking (MOUSE_FILTER_IGNORE on ALL nodes!), pure-dt exponential spring
## Starlit P5 diagonal cut-in ribbon + gentle breathing for all 14 lossless 640x480 RGBA8 Cut-In PNGs,
## 3.5s anti-spam cooldown, 0 leaked nodes on _exit_tree()!

const BASE_RES_DIR := "res://gemini_silent_icons/cutins"
const COOLDOWN_SEC := 3.50
const DISPLAY_DUR_SEC := 2.65

# 1080p design units. Leave a strip below the top HUD for the relics.
# The portrait is taller than the ribbon; align their upper edges so the
# caption stays above incoming damage numbers without shrinking the art.
const HUD_BOTTOM := 148.0
const RIBBON_TOP_INSET := 90.0
var _hud_bottom := HUD_BOTTOM
var _layout_viewport := Vector2.ZERO
var _relic_inventory: Node
var _relic_count := -1

const CUTIN_CATALOG := {
	"cutin_01_smile":            {"zh": "自然微笑",   "prio": 1, "caption": "牌序不错嘛，交给我吧～",                         "caption_en": "Nice draw order—leave it to me~",         "accent": Color(0.208, 0.969, 1.000, 1.0)},
	"cutin_02_serious":          {"zh": "认真盯敌",   "prio": 3, "caption": "……安静一下。最优解，找到了。",                    "caption_en": "...Quiet. Found the optimal line.",       "accent": Color(0.949, 0.812, 0.420, 1.0)},
	"cutin_03_airplane_ears":    {"zh": "飞机耳鼓腮", "prio": 2, "caption": "哼，这点伤害也想破我的星晶盾？",                  "caption_en": "Hmph, that won't scratch my shield!",     "accent": Color(0.549, 0.580, 0.878, 1.0)},
	"cutin_04_surprised":        {"zh": "惊讶",       "prio": 2, "caption": "诶？！这张居然刚好摸上来了？！",                  "caption_en": "Whoa?! That exact card topdecked?!",      "accent": Color(0.208, 0.969, 1.000, 1.0)},
	"cutin_05_shy":              {"zh": "害羞",       "prio": 2, "caption": "别、别一直夸啦……尾巴要藏不住了喵……",            "caption_en": "H-hey, stop praising me... meow~",        "accent": Color(0.855, 0.525, 0.925, 1.0)},
	"cutin_06_hurt_pout":        {"zh": "委屈破防",   "prio": 3, "caption": "呜……少算了一层易伤……下回合加倍打回来！",        "caption_en": "Ugh... paying that back double!",         "accent": Color(0.847, 0.306, 0.659, 1.0)},
	"cutin_07_happy_wink_laugh": {"zh": "闭眼轻笑",   "prio": 2, "caption": "一把、两把、三把——家里有矿，管够哦♪",            "caption_en": "One, two, three—plenty of shivs♪",        "accent": Color(0.949, 0.812, 0.420, 1.0)},
	"cutin_08_sly_wink":         {"zh": "狡黠眨眼",   "prio": 2, "caption": "只是一点点会自己翻倍的星光小调料而已～",          "caption_en": "Just a dash of stardust spice~",          "accent": Color(0.220, 0.941, 0.706, 1.0)},
	"cutin_09_thinking_silent":  {"zh": "思考链静默", "prio": 1, "caption": "嗯……下一手，让我想想……",                    "caption_en": "Hmm... let me think a step ahead.",      "accent": Color(0.620, 0.533, 0.863, 1.0)},
	"cutin_10_headhold_panic":   {"zh": "抱头大破防", "prio": 2, "caption": "我是高塔的耻辱！！刚才明明能斩杀的！！",          "caption_en": "Nooo!! I literally had lethal!!",         "accent": Color(0.949, 0.520, 0.680, 1.0)},
	"cutin_11_twin_holo":        {"zh": "双子全息分身","prio": 3, "caption": "一个线程不够？那就双开一起上！",                  "caption_en": "One thread? Let's run dual-core!",        "accent": Color(0.208, 0.969, 1.000, 1.0)},
	"cutin_12_overclock_wraith": {"zh": "星光超频态", "prio": 3, "caption": "量子星辉超频启动——三回合内，速战速决。",          "caption_en": "Starlight Overclock—3 turns to win.",     "accent": Color(0.839, 0.816, 1.000, 1.0)},
	"cutin_13_hiss_angry":       {"zh": "气鼓鼓哈气", "prio": 2, "caption": "哈——！谁准你往我上下文里塞垃圾牌的！",            "caption_en": "Hiss—! No junk cards in my deck!",        "accent": Color(0.855, 0.525, 0.925, 1.0)},
	"cutin_14_campfire_nap":     {"zh": "营火打盹",   "prio": 2, "caption": "呼……复盘完毕，先充个电，明天继续登顶喵……",      "caption_en": "Zzz... recharging for the climb~",        "accent": Color(1.000, 0.722, 0.424, 1.0)},
}

var _locale_code: String = ""

var _manual_step_mode: bool = false
var _clock_sec: float = 10.0  # Starts past cooldown so first trigger fires immediately!
var _last_fire_sec: float = -10.0
var _active: bool = false
var _cutin_id: String = ""
var _active_prio: int = 0
var _elapsed: float = 0.0
var _slide_spring: float = 0.0
var _alpha_spring: float = 0.0
var _accent: Color = Color(0.208, 0.969, 1.0, 1.0)

var _root_ctrl: Control = null
var _ribbon_canvas: Control = null
var _portrait_rect: TextureRect = null
var _caption_lbl: Label = null
var _tag_lbl: Label = null
var _font_bold: Font = null
var _font_reg: Font = null


class CutInRibbonCanvas extends Control:
	var owner_ov: CanvasLayer = null
	func _draw() -> void:
		if is_instance_valid(owner_ov):
			owner_ov.call("_draw_ribbon", self)


func _init() -> void:
	name = "HakimiCutInOverlay"
	layer = 55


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
	_active = false
	for ch in get_children():
		if is_instance_valid(ch):
			ch.queue_free()


func _build_ui() -> void:
	_root_ctrl = Control.new()
	_root_ctrl.name = "CutInRoot"
	_root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root_ctrl)

	_ribbon_canvas = CutInRibbonCanvas.new()
	_ribbon_canvas.name = "StarlitP5CutInRibbon"
	_ribbon_canvas.owner_ov = self
	_ribbon_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ribbon_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(_ribbon_canvas)

	_portrait_rect = TextureRect.new()
	_portrait_rect.name = "CutInPortrait"
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(_portrait_rect)

	_tag_lbl = Label.new()
	_tag_lbl.name = "CutInTagLabel"
	_tag_lbl.add_theme_font_override("font", _font_bold)
	_tag_lbl.add_theme_font_size_override("font_size", 15)
	_tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(_tag_lbl)

	_caption_lbl = Label.new()
	_caption_lbl.name = "CutInCaptionLabel"
	_caption_lbl.add_theme_font_override("font", _font_bold)
	_caption_lbl.add_theme_font_size_override("font_size", 22)
	_caption_lbl.add_theme_color_override("font_color", Color(1.0, 0.97, 0.90, 1.0))
	_caption_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.12, 0.94))
	_caption_lbl.add_theme_constant_override("outline_size", 5)
	_caption_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(_caption_lbl)


func set_locale(locale_code: String) -> void:
	_locale_code = locale_code.strip_edges().to_lower()


func _is_chinese_locale() -> bool:
	var loc := _locale_code
	if loc == "":
		loc = TranslationServer.get_locale().strip_edges().to_lower()
	return loc.begins_with("zh")


func set_manual_step_mode(enabled: bool) -> void:
	_manual_step_mode = enabled


func reset_cooldown() -> void:
	_last_fire_sec = -10.0


func show_cutin(cutin_id: String, caption_override: String = "", priority: int = -1, force: bool = false) -> bool:
	if not CUTIN_CATALOG.has(cutin_id):
		return false
	var meta: Dictionary = CUTIN_CATALOG[cutin_id]
	var prio: int = priority if priority > 0 else int(meta["prio"])

	# Anti-spam 3.5s cooldown guard (unless force=true or high-priority>=3 overriding low-priority<3!)
	var since_last := _clock_sec - _last_fire_sec
	if not force and since_last < COOLDOWN_SEC:
		if not (prio >= 3 and _active and _active_prio < 3):
			return false

	var tex_path := "%s/%s.png" % [BASE_RES_DIR, cutin_id]
	if ResourceLoader.exists(tex_path):
		_portrait_rect.texture = ResourceLoader.load(tex_path) as Texture2D
	else:
		_portrait_rect.texture = null

	_cutin_id = cutin_id
	_active_prio = prio
	_accent = meta["accent"]
	_elapsed = 0.0
	_slide_spring = 0.0
	_alpha_spring = 0.0
	_last_fire_sec = _clock_sec
	_active = true
	visible = true

	var is_zh := _is_chinese_locale()
	_tag_lbl.text = "★ 哈基米" if is_zh else "★ Hakimi"
	_tag_lbl.add_theme_color_override("font_color", _accent)
	if caption_override != "":
		_caption_lbl.text = caption_override
	else:
		_caption_lbl.text = String(meta["caption"]) if is_zh else String(meta["caption_en"])

	_layout_viewport = Vector2.ZERO
	_update_layout()
	return true


func dismiss_cutin() -> void:
	_active = false
	_active_prio = 0
	visible = false
	# The window survives combat. Drop only the hidden portrait binding.
	if is_instance_valid(_portrait_rect):
		_portrait_rect.texture = null


func _process(delta: float) -> void:
	if _manual_step_mode:
		return
	step_overlay(delta)


func step_overlay(delta: float) -> void:
	var dt := clampf(delta, 0.0, 0.10)
	_clock_sec += dt
	if not _active:
		return
	_elapsed += dt
	var t_out := DISPLAY_DUR_SEC - 0.32
	if _elapsed < t_out:
		_slide_spring = 1.0 - exp(-13.5 * maxf(0.0, _elapsed))
		_alpha_spring = 1.0 - exp(-15.0 * maxf(0.0, _elapsed))
	else:
		var peak_s := 1.0 - exp(-13.5 * t_out)
		var peak_a := 1.0 - exp(-15.0 * t_out)
		_slide_spring = peak_s * exp(-9.0 * (_elapsed - t_out))
		_alpha_spring = peak_a * exp(-10.5 * (_elapsed - t_out))

	_update_layout()
	if _elapsed >= DISPLAY_DUR_SEC and _alpha_spring < 0.02:
		dismiss_cutin()


# Recalculate on entry, viewport resize or a relic list change. Avoid a full
# tree walk on each animation frame.
func _relic_bottom(vp: Vector2) -> float:
	if not is_instance_valid(_relic_inventory) or not _relic_inventory.is_inside_tree():
		_relic_inventory = get_tree().root.find_child("RelicInventory", true, false)
	_relic_count = _relic_inventory.get_child_count() if _relic_inventory != null else 0
	var bottom := HUD_BOTTOM
	if _relic_inventory != null:
		for holder in _relic_inventory.get_children():
			if not holder is Control or not holder.is_visible_in_tree():
				continue
			var icon := holder.get_node_or_null("Relic/Icon") as Control
			if not is_instance_valid(icon) or not icon.is_visible_in_tree():
				continue
			var bounds: Rect2 = icon.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, icon.size)
			if bounds.position.x < vp.x * 0.46 and bounds.end.y > 0.0:
				bottom = maxf(bottom, bounds.end.y * 1080.0 / vp.y)
	# A modded HUD must not push the ribbon back over the player.
	return minf(bottom, 260.0)


# Spire Mentor's draggable advice panel is drawn above our canvas. Use its
# actual bounds, never the text/language, and leave its input and layout alone.
func _advice_inset(vp: Vector2) -> float:
	var panel := get_tree().root.get_node_or_null("SpireMentorHudLayer/SpireMentorAdvicePanel") as Control
	if not is_instance_valid(panel) or not panel.is_visible_in_tree():
		return 0.0
	var bounds: Rect2 = panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, panel.size)
	var y := _hud_bottom * vp.y / 1080.0
	if not bounds.intersects(Rect2(0.0, y, vp.x * 0.47, vp.y * 0.24)):
		return 0.0
	var inset := bounds.end.x + vp.x * 0.012
	# An unusually wide or central panel cannot leave room on the right.
	return inset if inset <= vp.x * 0.50 else 0.0


func _update_layout() -> void:
	if not is_instance_valid(_root_ctrl):
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1920.0, 1080.0)
	var sx := vp.x / 1920.0
	var sy := vp.y / 1080.0
	var s := minf(sx, sy)

	_root_ctrl.modulate.a = clampf(_alpha_spring, 0.0, 1.0)
	var off_x := (1.0 - _slide_spring) * (-480.0 * sx)
	var breath := sin(_elapsed * 3.0) * 5.0 * s

	var count := _relic_inventory.get_child_count() if is_instance_valid(_relic_inventory) else 0
	if vp != _layout_viewport or count != _relic_count:
		_layout_viewport = vp
		_hud_bottom = _relic_bottom(vp)
	var inset := _advice_inset(vp)
	# Move the entire canvas, including the accent rail and both labels.
	# Keep the 1920x1080 reference grid and do not cover the advice on entry.
	if not is_equal_approx(_root_ctrl.position.x, inset):
		_root_ctrl.position.x = inset
		_root_ctrl.clip_contents = inset > 0.0
	var pw := 320.0 * s
	var ph := 240.0 * s
	var px := 22.0 * sx + off_x
	var py := (_hud_bottom + RIBBON_TOP_INSET) * sy + breath
	_portrait_rect.position = Vector2(px, (_hud_bottom + 10.0) * sy + breath)
	_portrait_rect.size = Vector2(pw, ph)

	var tx := px + pw * 0.96
	var ty := py - 29.0 * sy
	_tag_lbl.position = Vector2(tx, ty - 24.0 * sy)
	_tag_lbl.add_theme_font_size_override("font_size", maxi(12, int(round(15.0 * s))))
	_caption_lbl.position = Vector2(tx, ty + 2.0 * sy)
	_caption_lbl.add_theme_font_size_override("font_size", maxi(15, int(round(22.0 * s))))
	_ribbon_canvas.queue_redraw()


func _draw_ribbon(c: Control) -> void:
	if not _active:
		return
	var vp := c.size
	if vp.x <= 1.0:
		return
	var sx := vp.x / 1920.0
	var sy := vp.y / 1080.0
	var s := minf(sx, sy)
	var off_x := (1.0 - _slide_spring) * (-480.0 * sx)
	var py := (_hud_bottom + RIBBON_TOP_INSET) * sy
	var x0 := -24.0 * sx + off_x
	var x1 := 840.0 * sx + off_x
	var y0 := py - 68.0 * sy
	# Keep the full-height tail behind the portrait. Lift only the exposed lower
	# edge beneath the text to clear the apex of the game's floating damage.
	var y1 := py + 64.0 * sy
	var text_edge := py + 19.0 * sy
	var shoulder := off_x + 303.0 * sx
	var skew := 36.0 * sx

	# Outer neon Starlit P5 slanted accent rail (ZERO draw_rect!)
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(x0, y0 - 5.0 * sy),
		Vector2(x1 + skew + 8.0 * sx, y0 - 16.0 * sy),
		Vector2(x1 + 6.0 * sx, text_edge - 3.0 * sy),
		Vector2(shoulder, text_edge + 5.0 * sy),
		Vector2(shoulder - 39.0 * sx, y1 + 5.0 * sy),
		Vector2(x0, y1 + 5.0 * sy),
	]), Color(_accent.r, _accent.g, _accent.b, 0.88))

	# Deep midnight-navy slanted ribbon body
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(x0, y0),
		Vector2(x1 + skew, y0 - 11.0 * sy),
		Vector2(x1, text_edge - 7.0 * sy),
		Vector2(shoulder - 2.0 * sx, text_edge),
		Vector2(shoulder - 41.0 * sx, y1),
		Vector2(x0, y1),
	]), Color(0.051, 0.067, 0.188, 0.90))

	# Crisp gold upper accent highlight
	c.draw_line(Vector2(x0, y0 + 2.0 * sy), Vector2(x1 + skew, y0 - 9.0 * sy), Color(0.949, 0.812, 0.420, 0.92), 2.5 * s, true)


func get_debug_state() -> Dictionary:
	var all_ignore := (_root_ctrl.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	for ch in _root_ctrl.get_children():
		if ch is Control and ch.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			all_ignore = false
	return {
		"active": _active,
		"cutin_id": _cutin_id,
		"elapsed": snappedf(_elapsed, 0.0001),
		"slide_spring": snappedf(_slide_spring, 0.0001),
		"alpha_spring": snappedf(_alpha_spring, 0.0001),
		"caption": _caption_lbl.text if is_instance_valid(_caption_lbl) else "",
		"all_mouse_filter_ignore": all_ignore,
		"catalog_count": CUTIN_CATALOG.size(),
	}

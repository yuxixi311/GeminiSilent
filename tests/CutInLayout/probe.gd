extends SceneTree

# PCK-only probe. The host contains no icons, cut-in scripts or portraits.
# A 1080p design grid is scaled by a parent Control to test transformed bounds.
const SCRIPT := "res://gemini_silent_icons/scripts/hakimi_cutin_overlay.gd"
const SIZES := [Vector2i(1920, 1080), Vector2i(1280, 800), Vector2i(2520, 1080)]
const IDS := [
	"cutin_01_smile", "cutin_02_serious", "cutin_03_airplane_ears", "cutin_04_surprised",
	"cutin_05_shy", "cutin_06_hurt_pout", "cutin_07_happy_wink_laugh", "cutin_08_sly_wink",
	"cutin_09_thinking_silent", "cutin_10_headhold_panic", "cutin_11_twin_holo",
	"cutin_12_overclock_wraith", "cutin_13_hiss_angry", "cutin_14_campfire_nap",
]
const DT := 1.0 / 60.0
const SAMPLE := 94 # Near the lowest breathing offset, t = pi/2.
var view: SubViewport
var overlay: CanvasLayer
var portrait: TextureRect
var ribbon: Control
var caption: Label
var tag: Label
var inventory: Control
var gpu := false
var previous_layout := false
var cases := 0
var frames := 0
var rasters := 0
var last_image: Image
var failures := 0
var label := ""


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		if failures < 20:
			print("FAIL ", label, " ", reason)


func _add_icon(x: float, y: float, shown := true) -> Control:
	var holder := Control.new()
	holder.position = Vector2(x, y)
	inventory.add_child(holder)
	var relic := Control.new()
	relic.name = "Relic"
	holder.add_child(relic)
	var icon := Control.new()
	icon.name = "Icon"
	icon.size = Vector2(56, 56)
	icon.visible = shown
	relic.add_child(icon)
	return icon


func _inventory(rows: int) -> void:
	if is_instance_valid(inventory):
		inventory.free()
	inventory = null
	if rows == 0:
		return
	inventory = Control.new()
	inventory.name = "RelicInventory"
	view.add_child(inventory)
	inventory.scale = Vector2(view.size) / Vector2(1920, 1080)
	for row in rows:
		for col in 14:
			_add_icon(16 + col * 64, 96 + row * 64)
	# Hidden and right-hand icons must not displace a left-aligned overlay.
	_add_icon(32, 330, false)
	_add_icon(1300, 340)


func _bounds() -> Rect2i:
	await process_frame
	await RenderingServer.frame_post_draw
	last_image = view.get_texture().get_image()
	rasters += 1
	return last_image.get_used_rect()


func _raster(hud: float, scale_xy: Vector2) -> void:
	# The mock icons are transparent Controls. Any alpha over their rows belongs
	# to the actual packaged overlay and counts as overlap.
	var whole := await _bounds()
	check(whole.has_area() and whole.position.y >= ceili(hud * scale_xy.y), "HUD alpha overlap")
	tag.visible = false
	caption.visible = false
	portrait.visible = false
	var rail := await _bounds()
	var expected := Rect2(Vector2(0, hud + 6) * scale_xy, Vector2(884, 153) * scale_xy)
	check(rail.has_area() and Vector2(rail.position).distance_to(expected.position) < 2.1 and
		Vector2(rail.end).distance_to(expected.end) < 2.1, "ribbon pixels %s expected %s" % [rail, expected])
	# Measure the visible bottom edge over the damage lane at design x=640.
	var column := last_image.get_region(Rect2i(roundi(640.0 * scale_xy.x), 0, 1, view.size.y)).get_used_rect()
	var bottom := float(column.end.y) / scale_xy.y - hud
	check(column.has_area(), "no ribbon under caption")
	var expected_edge := 149.0 if previous_layout else 109.0
	check(absf(bottom - expected_edge) <= 1.3, "unexpected caption edge " + str(bottom))
	ribbon.visible = false
	portrait.visible = true
	var face := await _bounds()
	check(face.has_area() and portrait.get_global_rect().grow(1.1).encloses(Rect2(face)), "portrait pixels outside texture rect")
	ribbon.visible = true
	tag.visible = true
	caption.visible = true
	if label.ends_with(IDS[0]):
		print("RASTER ", label, " portrait=", face, " ribbon=", rail, " full=", whole, " caption_edge=", bottom)


func _case(id: String, locale: String, rows: int) -> void:
	label = "%s rows=%d %s %s" % [view.size, rows, locale, id]
	var xy := Vector2(view.size) / Vector2(1920, 1080)
	var scale_fit := minf(xy.x, xy.y)
	var hud := [148.0, 152.0, 216.0][rows] as float
	var actual_bottom := hud * xy.y
	overlay.call("set_locale", locale)
	if not overlay.call("show_cutin", id, "", -1, true):
		check(false, "missing expression")
		return
	var state: Dictionary = overlay.call("get_debug_state")
	check(state.active and state.cutin_id == id and state.catalog_count == 14, "metadata")
	check(state.all_mouse_filter_ignore and overlay.layer == 55, "input or layer")
	check(portrait.texture != null and portrait.texture.get_size() == Vector2(640, 480) and
		portrait.texture.resource_path.get_file() == id + ".png", "portrait asset")
	check(not caption.text.is_empty() and tag.text == ("★ 哈基米" if locale == "zhs" else "★ Hakimi"), "localization")
	check(ribbon.size.is_equal_approx(Vector2(view.size)), "ribbon canvas does not fill viewport")
	check(absf(float(overlay.get("_hud_bottom")) - hud) < 0.001, "wrong HUD bottom")
	check(caption.get_theme_font_size("font_size") == maxi(15, roundi(22.0 * scale_fit)) and
		tag.get_theme_font_size("font_size") == maxi(12, roundi(15.0 * scale_fit)), "text size")
	var text_delta := 0.0 if previous_layout else -11.0
	var size := Vector2(320, 240) * scale_fit
	var min_gap := INF
	var close_frame := -1
	var path_ok := true
	for i in range(1, 181):
		overlay.call("step_overlay", DT)
		frames += 1
		if not overlay.visible:
			close_frame = i
			break
		var t := float(i) * DT
		var slide := 1.0 - exp(-13.5 * minf(t, 2.33))
		if t >= 2.33:
			slide *= exp(-9.0 * (t - 2.33))
		var x := (22.0 - 480.0 * (1.0 - slide)) * xy.x
		var y := (hud + 10.0) * xy.y + sin(t * 3.0) * 5.0 * scale_fit
		var expected := Vector2(x, y)
		path_ok = path_ok and portrait.position.distance_to(expected) < 0.002 and portrait.size.distance_to(size) < 0.002
		path_ok = path_ok and caption.position.distance_to(expected + Vector2(size.x * 0.96, (64.0 + text_delta) * xy.y)) < 0.002
		path_ok = path_ok and tag.position.distance_to(expected + Vector2(size.x * 0.96, (38.0 + text_delta) * xy.y)) < 0.002
		min_gap = minf(min_gap, minf(portrait.position.y, minf(caption.position.y, tag.position.y)) - actual_bottom)
		if i == SAMPLE:
			check(portrait.position.x >= 0 and portrait.get_global_rect().end.y <= view.size.y * 0.5, "not upper left")
			if gpu and locale == "zhs":
				await _raster(hud, xy)
	check(path_ok and min_gap >= 0.0, "animation path, dimensions or relic clearance")
	check(close_frame == 163 and not overlay.call("get_debug_state").active, "60 Hz close frame %d" % close_frame)
	if id == IDS[0] and locale == "zhs":
		print("LAYOUT ", view.size, " rows=", rows, " hud=", actual_bottom, " portrait_size=", size,
			" portrait_min_gap=", min_gap, " close=", close_frame)
	cases += 1


func _observations() -> void:
	# Stress fixtures, separate from the stable 0/1/2-row acceptance matrix.
	# These log what happens if a mod changes the HUD during a visible cut-in
	# or creates an exceptionally tall second row. Neither is a stock HUD claim.
	view.size = SIZES[0]
	await process_frame
	for dynamic in [true, false]:
		_inventory(1)
		var y := 160.0 if dynamic else 184.0
		if not dynamic: _add_icon(784, y)
		overlay.call("show_cutin", IDS[0], "", -1, true)
		if dynamic: _add_icon(784, y)
		for i in SAMPLE: overlay.call("step_overlay", DT)
		var watched := Rect2i(784, int(y), 56, 56)
		var overlap := Rect2i()
		if gpu:
			await process_frame
			await RenderingServer.frame_post_draw
			overlap = view.get_texture().get_image().get_region(watched).get_used_rect()
		check(float(overlay.get("_hud_bottom")) >= watched.end.y, "stale or clipped relic bounds")
		if gpu: check(not overlap.has_area(), "relic overlap " + str(overlap))
		print("SIMULATED_ONLY dynamic=", dynamic, " added_bottom=", watched.end.y,
			" cached_hud=", overlay.get("_hud_bottom"), " measured=", gpu, " overlap_box=", overlap.size)
		overlay.call("dismiss_cutin")


func _mentor_layout() -> void:
	label = "mentor"
	view.size = Vector2i(1920, 1080)
	_inventory(0)
	var layer := CanvasLayer.new()
	layer.name = "SpireMentorHudLayer"
	layer.layer = 99
	root.add_child(layer)
	var panel := Control.new()
	panel.name = "SpireMentorAdvicePanel"
	layer.add_child(panel)
	panel.position = Vector2(15, 162)
	panel.size = Vector2(470, 225)
	overlay.call("set_locale", "eng")
	overlay.call("show_cutin", "cutin_09_thinking_silent", "", 1, true)
	for i in 45: overlay.call("step_overlay", DT)
	var bar := overlay.get_node("CutInRoot") as Control
	check(bar.position.x > panel.position.x + panel.size.x and bar.clip_contents, "Mentor overlap")
	check(bar.position.x + 884.0 < view.size.x, "ribbon overflow")
	check("draw three" not in caption.text, "incorrect card advice")
	panel.position.x = 1430
	overlay.call("step_overlay", DT)
	check(bar.position.x == 0.0 and not bar.clip_contents, "right panel displaced ribbon")
	panel.position.x = 15
	panel.visible = false
	overlay.call("step_overlay", DT)
	check(bar.position.x == 0.0, "hidden panel displaced ribbon")
	layer.free()
	overlay.call("dismiss_cutin")
	print("MENTOR_LAYOUT left/right/hidden failures=", failures)


func _run() -> void:
	gpu = "--gpu" in OS.get_cmdline_user_args()
	previous_layout = "--previous-layout" in OS.get_cmdline_user_args()
	var pck := OS.get_environment("CUTIN_ICONS").replace("\\", "/")
	if FileAccess.file_exists(SCRIPT) or not ProjectSettings.load_resource_pack(pck):
		print("FAIL isolated PCK mount")
		quit(2)
		return
	var script := load(SCRIPT) as GDScript
	if not script or not script.can_instantiate():
		print("FAIL overlay load")
		quit(2)
		return
	var constants := script.get_script_constant_map()
	check(constants.DISPLAY_DUR_SEC == 2.65 and constants.COOLDOWN_SEC == 3.50, "duration/cooldown changed")
	print("SOURCE_SHA256 ", FileAccess.get_sha256(SCRIPT), " display=", constants.DISPLAY_DUR_SEC, " cooldown=", constants.COOLDOWN_SEC)
	view = SubViewport.new()
	view.size = SIZES[0]
	view.transparent_bg = true
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	overlay = script.new()
	view.add_child(overlay)
	overlay.call("set_manual_step_mode", true)
	portrait = overlay.get_node("CutInRoot/CutInPortrait")
	ribbon = overlay.get_node("CutInRoot/StarlitP5CutInRibbon")
	caption = overlay.get_node("CutInRoot/CutInCaptionLabel")
	tag = overlay.get_node("CutInRoot/CutInTagLabel")
	for size in SIZES:
		view.size = size
		await process_frame
		for rows in [0, 1, 2]:
			_inventory(rows)
			for locale in ["zhs", "eng"]:
				for id in IDS:
					await _case(id, locale, rows)
	await _observations()
	if not previous_layout: _mentor_layout()
	label = "cooldown"
	overlay.call("reset_cooldown")
	check(overlay.call("show_cutin", IDS[0]), "first trigger")
	for i in 209: overlay.call("step_overlay", DT)
	check(not overlay.call("show_cutin", IDS[0]), "retrigger before 3.5 s")
	for i in 2: overlay.call("step_overlay", DT)
	check(overlay.call("show_cutin", IDS[0]), "retrigger after 3.5 s")
	view.free()
	await process_frame
	check(cases == 252 and rasters == (378 if gpu else 0), "matrix incomplete")
	print("CUTIN_LAYOUT cases=", cases, " frames=", frames, " rasters=", rasters, " failed=", failures)
	quit(1 if failures else 0)

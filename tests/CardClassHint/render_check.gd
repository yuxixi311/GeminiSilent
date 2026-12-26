extends SceneTree
# Execute with Godot 4.5.1 GPU in a disposable project containing the two
# production shaders at their res:// paths. No scenes or textures written.
const SIZE := Vector2i(96, 72)
const ORIGIN := Vector2i(24, 13)
const FRAME := "res://gemini_silent/shaders/hakimi_card_b3_frame.gdshader"
const BORDER := "res://gemini_silent/shaders/hakimi_card_portrait_border_b3.gdshader"
var checked := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_go")

func check(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func edge_y(kind: int, x: int) -> int:
	var v := absf((float(x) - 47.5) / 46.0)
	if kind == 0:
		return roundi(65.0 - 11.0 * v)
	if kind == 2:
		return roundi(65.0 - 10.0 * v * v)
	return 60

func render_mask(vp: SubViewport, kind: int, shader: Shader, tier: int, factor: int = 1) -> Image:
	var source_size := SIZE * factor
	var image := Image.create(source_size.x + 64, source_size.y + 40, false, Image.FORMAT_RGBA8)
	# Guard atlas regions: foreign texels are fully opaque immediately outside
	# the region, so treating the entire atlas as the card breaks this test.
	image.fill(Color.WHITE)
	for sy in source_size.y:
		for sx in source_size.x:
			var x := floori(float(sx) / factor)
			var y := floori(float(sy) / factor)
			var e := edge_y(kind, x)
			var opaque := (y >= 8 and y < 11) or (y >= e - 7 and y <= e)
			if kind == 3:
				opaque = not (x >= 23 and x <= 70 and y >= 18 and y <= 47)
			image.set_pixel(ORIGIN.x + sx, ORIGIN.y + sy, Color.WHITE if opaque else Color.TRANSPARENT)
	var region := AtlasTexture.new()
	region.atlas = ImageTexture.create_from_image(image)
	region.region = Rect2(ORIGIN, source_size)
	var slot := TextureRect.new()
	slot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	slot.texture = region
	slot.size = Vector2(SIZE)
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("quality_tier", tier)
	m.set_shader_parameter("u_time", 0.375)
	m.set_shader_parameter("region_px", Vector4(ORIGIN.x, ORIGIN.y, source_size.x, source_size.y))
	m.set_shader_parameter("texels_per_unit", Vector2.ONE * factor)
	slot.material = m
	vp.add_child(slot)
	await process_frame
	await RenderingServer.frame_post_draw
	var out := vp.get_texture().get_image()
	slot.free()
	await process_frame
	return out

func _go() -> void:
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var border := load(BORDER) as Shader
	var frame := load(FRAME) as Shader
	check(border != null and frame != null, "load both production shaders")
	if border == null or frame == null:
		quit(1)
		return
	for tier in [0, 2]:
		for kind in 3:
			var out := await render_mask(vp, kind, border, tier, 2 if tier == 2 else 1)
			var mismatch := 0
			if out != null:
				for x in range(4, SIZE.x - 4):
					for y in range(SIZE.y):
						var e := edge_y(kind, x)
						var expected := y > e - 4 and y <= e
						if (out.get_pixel(x, y).a > 0.15) != expected:
							mismatch += 1
			check(out != null and mismatch == 0, "4px lower alpha contour kind=%d tier=%d mismatches=%d" % [kind, tier, mismatch])
		var outer := await render_mask(vp, 3, frame, tier, 2 if tier == 2 else 1)
		var wrong := 0
		if outer != null:
			for x in range(SIZE.x):
				for y in range(SIZE.y):
					var edge := x < 5 or x >= SIZE.x-5 or y < 5 or y >= SIZE.y-5
					if (outer.get_pixel(x,y).a > 0.15) != edge:
						wrong += 1
		check(outer != null and wrong == 0, "5px outer only; central hole unlit; tier=%d mismatches=%d" % [tier, wrong])
	vp.free()
	print("B3 GPU alpha contract ", checked - failures, "/", checked)
	quit(1 if failures else 0)

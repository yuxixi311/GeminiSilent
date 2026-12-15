extends SceneTree

# A marker renders in a transparent SubViewport for the optional GPU pass.
# The regular headless pass exercises the production director with manual time.
class VisualStub extends Node2D:
	var skeleton_data_res: Resource
	var normal_material: ShaderMaterial
	func _draw() -> void:
		draw_rect(Rect2(-4, -4, 8, 8), Color.WHITE)

class RimEvent extends RefCounted:
	func get_data():
		return self
	func get_event_name() -> String:
		return "rim_impact_flash"

var failures := 0
var checks := 0

func check(ok: bool, item: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", item)


func _initialize() -> void:
	call_deferred("_test")


func _raster(vp: SubViewport, expected: Vector2, label: String) -> void:
	await RenderingServer.frame_post_draw
	var pixels := vp.get_texture().get_image()
	var count := 0
	var center := Vector2.ZERO
	for y in pixels.get_height():
		for x in pixels.get_width():
			if pixels.get_pixel(x, y).a > 0.5:
				count += 1
				center += Vector2(x + 0.5, y + 0.5)
	center /= maxi(count, 1)
	print("PIXELS ", label, " center=", center, " expected=", expected, " area=", count)
	check(count == 64 and center.distance_to(expected) < 0.72, "raster " + label)


func _test() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var host := Node2D.new()
	vp.add_child(host)
	var actor := VisualStub.new()
	actor.name = "Visuals"
	actor.position = Vector2(120, 135)
	actor.rotation = 0.12
	actor.scale = Vector2(0.42, 0.42)
	host.add_child(actor)
	var script = load("res://gemini_silent/scripts/hakimi_director.gd")
	if script == null or not script.can_instantiate():
		print("FAIL script compile")
		quit(2)
		return
	var d: Node = script.new()
	host.add_child(d)
	d.call("set_manual_step_mode", true)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://rim.gdshader")
	d.set("_rim_mat", mat)
	d.call("setup_director", host, 2)
	var ground := host.get_node("HakimiAuraZoneALayer") as Node2D
	var front := host.get_node("HakimiVfxLayer/CombatTargetVfxLayer") as Node2D
	var canvas := front.get_node("DirectorImpactFxCanvas") as Node2D
	var ultimate := host.get_node("FullScreenUltimateLayer") as CanvasLayer
	var sparks := host.get_node("HakimiVfxLayer/ParticlesRoot/burst_shield_sparks") as CPUParticles2D
	var shards := host.get_node("HakimiVfxLayer/ParticlesRoot/burst_shatter_shards") as CPUParticles2D
	var base := actor.position
	var original := actor.transform
	check(ground.rotation == 0.0 and ground.position == base, "initial zone A anchor")
	for fps in [15, 24, 30, 60, 120, 144, 240]:
		for event in ["block", "hurt", "hurt_heavy", "hurt_critical"]:
			var expected := 0.0
			var shake_dur := 0.0
			var fx_dur := 0.0
			var flash := 0.0
			match event:
				"block":
					d.call("trigger_block_impact", 12)
					expected = 6.88
					shake_dur = 0.16
					fx_dur = 0.58
					flash = 0.44
				"hurt":
					d.call("trigger_hurt_impact", 8, false)
					expected = 9.86
					shake_dur = 0.20
					fx_dur = 0.28
					flash = 0.68
				"hurt_heavy", "hurt_critical":
					d.call("trigger_hurt_impact", 18, true, event == "hurt_critical")
					expected = 19.90
					shake_dur = 0.28
					fx_dur = 0.40
					flash = 0.95
			var peak := 0.0
			var drift := 0.0
			var leak := 0.0
			var tilt := 0.0
			var first := Vector2.ZERO
			var settle := -1.0
			var canvas_end := -1.0
			var max_error := 0.0
			for i in fps:
				d.call("step_director", 1.0 / fps)
				var offset := front.position - base
				if i == 0:
					first = offset
					check(canvas.visible and float(d.get("_impact_fx_t")) == 0.0, "first impact at zero")
					check(is_equal_approx(float(mat.get_shader_parameter("impact_flash")), flash), "first flash")
					if fps == 60:
						await process_frame
						await process_frame
				var t := float(i) / float(fps)
				var u := minf(1.0, t / shake_dur)
				var pose := Vector2(-1.0, 0.14 if event == "block" else 0.24).normalized()
				pose *= expected * exp(-4.2 * u) * cos(3.5 * PI * u)
				max_error = maxf(max_error, offset.distance_to(pose))
				peak = maxf(peak, offset.length())
				drift = maxf(drift, ground.global_position.distance_to(base))
				leak = maxf(leak, ultimate.offset.length())
				tilt = maxf(tilt, absf(ground.global_rotation))
				if offset == Vector2.ZERO and settle < 0.0 and t >= shake_dur - 0.00001:
					settle = t
				if not canvas.visible and canvas_end < 0.0:
					canvas_end = t
			var sn: Dictionary = d.call("get_fps_audit_snapshot")
			check(first.x < 0.0 and absf(peak - expected) < 0.001 and max_error < 0.001, "same recoil curve")
			check(sn.last_impact_kind == event and actor.transform == original and sn.impact_offset == [0.0, 0.0], "restored")
			check(drift < 0.001 and tilt < 0.00001 and leak == 0.0, "no floor or layer 60 motion")
			check(absf(settle - shake_dur) <= 1.0 / fps + 0.0001 and absf(canvas_end - fx_dur) <= 1.0 / fps + 0.0001, "durations")
			check(not canvas.visible and not sn.is_locked and sn.impact_flash <= 0.001, "clean expiry")
			print("FPS ", fps, " ", event, " peak=", snappedf(peak, 0.0001), " first_dx=", snappedf(first.x, 0.0001), " floor=", drift, " rot=", tilt, " layer60=", leak, " settle_s=", snappedf(settle, 0.0001), " hide_s=", snappedf(canvas_end, 0.0001), " err=", max_error)

	for tier in [0, 1, 2]:
		d.call("set_quality_tier", 0)
		d.call("set_quality_tier", tier)
		d.call("set_cinema_options", true, true, false)
		d.call("trigger_block_impact", 12)
		d.call("trigger_hurt_impact", 18, true)
		d.call("step_director", 0.1)
		check(not canvas.visible and not sparks.emitting and not shards.emitting, "disabled particles and canvas")
		check(front.position == base and float(mat.get_shader_parameter("impact_flash")) == 0.0, "disabled recoil and flash")
		d.call("set_cinema_options", true, true, true)
		var peaks: Array[float] = []
		for event in ["block", "hurt", "hurt_heavy"]:
			if event == "block":
				d.call("trigger_block_impact", 12)
				check(sparks.emitting == (tier > 0), "quality block particles")
			else:
				d.call("_trigger_rim_for_anim_name", "hurt")
				d.call("trigger_hurt_impact", 1, event == "hurt_heavy")
				d.call("_trigger_rim_for_anim_name", "hurt")
				d.call("_on_animation_event", null, null, null, RimEvent.new())
				check(shards.emitting == (tier > 0), "quality hurt particles")
			d.call("step_director", 1.0 / 30.0)
			var sn: Dictionary = d.call("get_fps_audit_snapshot")
			check(sn.last_impact_kind == event and canvas.visible, "quality event")
			peaks.append(float(mat.get_shader_parameter("impact_flash")))
			if event == "hurt_heavy":
				var tint: Color = mat.get_shader_parameter("flash_color")
				check(tint.is_equal_approx(Color(1.0, 0.46, 0.68)), "hurt callback preserves custom tint")
			for i in 12: d.call("step_director", 0.1)
		var expected_peaks := [0.16, 0.36, 0.55] if tier == 0 else [0.44, 0.68, 0.95]
		for i in peaks.size():
			check(is_equal_approx(peaks[i], expected_peaks[i]), "quality flash")
		print("QUALITY ", tier, " block/light/heavy=", peaks, " particles=", sparks.emitting, "/", shards.emitting)

	d.call("trigger_hurt_impact", 18, true)
	d.call("step_director", 0.1)
	d.call("set_cinema_options", true, true, false)
	check(not canvas.visible and front.position == base and float(mat.get_shader_parameter("impact_flash")) == 0.0, "mid-hit toggle")
	d.call("_trigger_rim_for_anim_name", "hurt")
	check(is_equal_approx(float(mat.get_shader_parameter("impact_flash")), 0.68), "original animation still works")
	d.call("set_cinema_options", true, true, true)
	for i in 1000:
		if i % 2 == 0: d.call("trigger_block_impact", 12)
		else: d.call("trigger_hurt_impact", 18, true)
		d.call("step_director", 1.0 / 60.0)
		check(ground.position == base and actor.transform == original and ultimate.offset == Vector2.ZERO, "repeated hits")
	for i in 60: d.call("step_director", 1.0 / 60.0)
	check(front.position == base, "no cumulative drift")
	for relative in [true, false]:
		d.call("trigger_hurt_impact", 18, true)
		d.call("step_director", 1.0 / 60.0)
		var move := Vector2(28, -35)
		base += move
		if relative: actor.position += move
		else: actor.position = base
		d.call("step_director", 1.0 / 60.0)
		check(ground.position == base and actor.position == base, "movement during recoil")
		for i in 60: d.call("step_director", 1.0 / 60.0)
		check(front.position == base and actor.position == base, "movement after recoil")
		print("ANCHOR relative=", relative, " floor_delta=", ground.position - base, " rest_delta=", actor.position - base)
	d.call("_apply_reversible_shake", Vector2(3, -2))
	check(actor.position == base and ultimate.offset == Vector2(3, -2), "independent ultimate shake")
	d.call("_cancel_fullscreen_ultimate")
	canvas.free()
	d.call("trigger_block_impact", 12)
	for i in 60: d.call("step_director", 1.0 / 60.0)
	check(front.position == base and d.get("_impact_fx_kind") == "", "freed canvas")
	if "--gpu" in OS.get_cmdline_user_args():
		# Isolate the actor and measure the actual pixels, independent of audit fields.
		host.get_node("HakimiVfxLayer").visible = false
		actor.transform = Transform2D(0.0, base)
		await _raster(vp, base, "baseline")
		for fps in [30, 60, 144]:
			d.call("trigger_hurt_impact", 18, true)
			d.call("step_director", 1.0 / fps)
			await _raster(vp, base + Vector2(-1.0, 0.24).normalized() * 19.9, "heavy-" + str(fps))
			d.call("set_cinema_options", true, true, false)
			await _raster(vp, base, "disabled-" + str(fps))
			d.call("set_cinema_options", true, true, true)
		d.call("trigger_block_impact", 12)
		d.call("step_director", 1.0 / 30.0)
		actor.position = Vector2(158, 108)
		base = actor.position
		d.call("step_director", 1.0 / 30.0)
		await _raster(vp, front.position, "teleport")
	d.call("trigger_hurt_impact", 18, true)
	d.call("step_director", 1.0 / 60.0)
	check(front.position != base and actor.position == base, "render only before exit")
	d.free()
	if "--gpu" in OS.get_cmdline_user_args():
		await _raster(vp, base, "restored on exit")
	check(actor.position == base, "host owns transform after exit")
	vp.free()
	print("ISOLATED GODOT checks=", checks, " failed=", failures)
	quit(1 if failures > 0 else 0)

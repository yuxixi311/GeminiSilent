extends SceneTree
# Isolated Spine test. No gameplay commands are simulated here.
var failures: Array[String] = []

func _initialize():
	call_deferred("run")

func expect(ok, label: String):
	if not ok:
		failures.append(label)

func run():
	var pack := OS.get_environment("HAKIMI_CORE_PACK")
	if not pack.is_empty() and not ProjectSettings.load_resource_pack(pack):
		quit(2)
		return
	var holder := Node2D.new()
	root.add_child(holder)
	var body = ClassDB.instantiate("SpineSprite")
	body.name = "Visuals"
	body.skeleton_data_res = load("res://gemini_silent/skeleton/hakimi_skel_data.tres")
	body.set_update_mode(2)
	holder.add_child(body)
	var director = load("res://gemini_silent/scripts/hakimi_director.gd").new()
	holder.add_child(director)
	director.setup_director(holder, 0)
	var state = body.get_animation_state()
	for key in ["hand_trick", "mirage", "untouchable", "dagger_throw", "flechettes", "pinpoint", "ricochet"]:
		state.set_animation("idle_loop", true, 0)
		body.update_skeleton(0.0)
		var clip = "card_" + key
		var family = director.resolve_card_animation(key)
		expect(director.trigger_card_action(key, [Vector2(640, 0)]), key + " start")
		body.update_skeleton(0.0)
		expect(director._entry_name(state.get_current(0)) == clip, key + " pose")
		expect(director._last_anim_name == family, key + " effects")
		if key not in ["flechettes", "ricochet"]:
			expect(not director.repeat_throw(key, 1), key + " unexpected repeat")
			continue
		var other = "ricochet" if key == "flechettes" else "flechettes"
		for beat in range(2 if key == "flechettes" else 4):
			expect(not director.repeat_throw(other, beat), key + " wrong card")
			expect(director.repeat_throw(key, beat), key + " repeat " + str(beat))
			body.update_skeleton(0.0)
			expect(state.get_current(0).get_track_time() < 0.001, key + " restart")
			for tick in 22:
				body.update_skeleton(1.0 / 60)
				director._process(1.0 / 60)
			expect(director._entry_name(state.get_current(0)) == clip, key + " retained")
		state.set_animation("hurt", false, 0)
		body.update_skeleton(0.0)
		expect(not director.repeat_throw(key, 4), key + " interrupted")
		expect(director._entry_name(state.get_current(0)) == "hurt", key + " lost hurt")
	holder.free()
	print("THROWS variants=7 beats=6 failures=", failures)
	quit(0 if failures.is_empty() else 1)

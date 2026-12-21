extends SceneTree

# Small repeated movements belong to the hand. Check the baked pose separately from
# in-game camera motion, track restarts and Spine's crossfade into idle.
func _initialize():
	call_deferred("run")

func run():
	var pack := OS.get_environment("HAKIMI_CORE_PACK")
	if not pack.is_empty() and not ProjectSettings.load_resource_pack(pack, true):
		quit(2)
		return
	var body = ClassDB.instantiate("SpineSprite")
	body.skeleton_data_res = load("res://gemini_silent/skeleton/hakimi_skel_data.tres")
	body.set_update_mode(2)
	root.add_child(body)
	var state = body.get_animation_state()
	var sk = body.get_skeleton()
	var hip = sk.find_bone("hip")
	var arm = sk.find_bone("hand_l")
	var failures := 0
	var torso := [sk.find_bone("hip"), sk.find_bone("chest"), sk.find_bone("neck"), sk.find_bone("head")]
	for clip in ["card_brew_bubble_bubble", "card_ricochet"]:
		state.clear_track(0)
		sk.set_to_setup_pose()
		var entry = state.set_animation(clip, false, 0)
		entry.set_mix_duration(0.)
		var duration: float = sk.get_data().find_animation(clip).get_duration()
		var steps := ceili(duration * 60.)
		var path := 0.
		var pitch := 0.
		var hand_path := 0.
		var previous_height := 0.
		var previous_pitch := 0.
		var previous_hand := Vector2.ZERO
		for i in range(steps + 1):
			body.update_skeleton(0. if i == 0 else duration / steps)
			var y: float = hip.get_world_y()
			var angle := 0.
			for bone in torso:
				angle += float(bone.get_rotation())
			var hand := Vector2(arm.get_world_x(), arm.get_world_y()) - Vector2(hip.get_world_x(), y)
			if i > 0:
				path += absf(y - previous_height)
				pitch += absf(wrapf(angle - previous_pitch, -180., 180.))
				hand_path += hand.distance_to(previous_hand)
			previous_height = y
			previous_pitch = angle
			previous_hand = hand
		print("CADENCE ", clip, " samples=", steps + 1, " hip=", path, " pitch=", pitch, " hand=", hand_path)
		# Total variation over one cast, in this rig's skeleton units and
		# degrees. Retain a moving wrist and weight transfer. A frozen
		# body would otherwise pass every upper bound.
		var brewing: bool = clip == "card_brew_bubble_bubble"
		var max_path := 160. if brewing else 95.
		var max_pitch := 105. if brewing else 52.
		if not is_finite(path + pitch + hand_path) or path < 30. or path > max_path \
				or pitch > max_pitch or hand_path < 380.:
			failures += 1
	body.free()
	print("CADENCE failures=", failures)
	quit(0 if failures == 0 else 1)

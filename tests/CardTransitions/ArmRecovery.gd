extends SceneTree

# Sample the right arm in character space, including fallback clips that
# aren't selected by this card catalogue. Capture tests cover actual casting.
# Regression limits for these clips in the current 2D rig only.
# These bounds do not generalize to combat poses with an intentional tuck.
const CLIPS := [
	"card_abrasive",
	"card_adrenaline",
	"card_assassinate",
	"card_blade_of_ink",
	"card_brew_bubble_bubble",
	"card_bullet_time",
	"card_burst",
	"card_cloak_and_dagger",
	"card_corrosive_wave",
	"card_dodge_and_roll",
	"card_envenom",
	"card_fan_of_knives",
	"card_flanking",
	"card_hidden_daggers",
	"card_infinite_blades",
	"card_knife_trap",
	"card_leading_strike",
	"card_leg_sweep",
	"card_malaise",
	"card_master_planner",
	"card_murder",
	"card_nightmare",
	"card_noxious_fumes",
	"card_outbreak",
	"card_serpent_form",
	"card_shadow_step",
	"card_shadowmeld",
	"card_sneaky",
	"card_storm_of_steel",
	"card_suppress",
	"card_the_hunt",
	"card_tools_of_the_trade",
	"card_tracking",
	"card_wear_accuracy",
	"card_wear_phantom_blades",
	"card_wear_well_laid_plans",
	"card_well_laid_plans",
	"card_wraith_form",
]

func _initialize():
	call_deferred("run")

func _point(bone) -> Vector2:
	return Vector2(bone.get_world_x(), bone.get_world_y())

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
	var shoulder = sk.find_bone("arm_r_upper")
	var elbow = sk.find_bone("arm_r_forearm")
	var wrist = sk.find_bone("hand_r")
	var failures := 0
	var samples := 0
	for clip in CLIPS:
		state.clear_track(0)
		sk.set_to_setup_pose()
		var entry = state.set_animation(clip, false, 0)
		entry.set_mix_duration(0.)
		var duration: float = sk.get_data().find_animation(clip).get_duration()
		var steps := ceili(duration * 60.)
		var min_open := 180.
		var max_open := 0.
		var max_flex := 0.
		var rest := 0.
		for i in range(steps + 1):
			body.update_skeleton(0. if i == 0 else duration / steps)
			var upper := _point(shoulder) - _point(elbow)
			var lower := _point(wrist) - _point(elbow)
			var opening := absf(rad_to_deg(upper.angle_to(lower)))
			if not is_finite(opening) or upper.length() < 1. or lower.length() < 1.:
				failures += 1
				break
			if i == 0:
				rest = opening
			if i == steps and absf(rest - opening) > 3.:
				failures += 1
			min_open = minf(min_open, opening)
			max_open = maxf(max_open, opening)
			max_flex = maxf(max_flex, absf(wrist.get_rotation()))
			samples += 1
		print("ARM %s %.2f %.2f %.2f" % [clip, min_open, max_open, max_flex])
		if min_open < 50. or max_open > 165. or max_flex > 16.:
			failures += 1
	print("ARMS clips=%d samples=%d failures=%d" % [CLIPS.size(), samples, failures])
	body.queue_free()
	await process_frame
	quit(1 if failures else 0)

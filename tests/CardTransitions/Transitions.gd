extends SceneTree

# Isolated, fixed-step director probe. Deliberately bypasses game input and
# card settlement. No timestamps in this test represent player input speed.
var step := 1.0 / 60.0
var window := 6
var old_wards := 0
var watch := false

func on_event(_sprite, _state, entry, event):
	if watch and entry.get_animation().get_name() == "card_backflip_star":
		old_wards += 1

const PAIRS = [
	["STRIKE_SILENT", "PREDATOR"], ["SLICE", "DAGGER_SPRAY"],
	["SHIV", "SHIV"], ["SHIV", "FINISHER"],
	["BACKFLIP", "POISONED_STAB"], ["BACKFLIP", "DEADLY_POISON"],
	["SNAKEBITE", "PHANTOM_BLADES"], ["FLECHETTES", "DEFEND_SILENT"]
]
# This probe runs with stage effects off. The live skeleton selects field
# poses for these routes. Pin independent expectations so a fallback to the
# catalogue poses, or a missed restart on the same clip, still fails.
const EXPECTED_POSES := {
	"SLICE": "card_light_strike", "DAGGER_SPRAY": "card_combo_drive",
	"FINISHER": "card_combo_skewer", "FLECHETTES": "card_flechettes",
	"SNAKEBITE": "card_brew_snakebite", "PHANTOM_BLADES": "card_wear_phantom_blades",
	"DEFEND_SILENT": "card_defend"
}
const JOINTS = ["head", "hip", "hand_l", "hand_r"]
var failures := 0

func _initialize():
	call_deferred("run")

func sample(body):
	var points := {}
	for name in JOINTS:
		var b = body.get_skeleton().find_bone(name)
		points[name] = Vector2(b.get_world_x(), b.get_world_y())
	return points

func run_pair(pair, gap, out, control = false):
	var holder := Node2D.new()
	root.add_child(holder)
	var body = ClassDB.instantiate("SpineSprite")
	body.skeleton_data_res = load("res://gemini_silent/skeleton/hakimi_skel_data.tres")
	body.name = "Visuals"
	body.set_update_mode(2)
	holder.add_child(body)
	var director = load("res://gemini_silent/scripts/hakimi_director.gd").new()
	holder.add_child(director)
	director.setup_director(holder, 0)
	body.animation_event.connect(on_event)
	var state = body.get_animation_state()
	state.set_animation("idle_loop", true, 0)
	body.update_skeleton(0.0)
	var targets = [Vector2(640.0, 0)]
	for card in pair:
		if director.resolve_card_animation(card) == "":
			failures += 1
			return
	if not director.trigger_card_action(pair[0], targets):
		failures += 1
		return
	body.update_skeleton(0.0)
	if pair[0] in EXPECTED_POSES and state.get_current(0).get_animation().get_name() != EXPECTED_POSES[pair[0]]:
		failures += 1
	for frame in gap:
		body.update_skeleton(step)
		director._process(step)
	var before = state.get_current(0)
	var first = before.get_animation().get_name()
	var t = before.get_track_time()
	var lock = director.is_card_action_locked()
	var points = sample(body)
	old_wards = 0
	watch = true
	if not control and not director.trigger_card_action(pair[1], targets):
		failures += 1
		return
	body.update_skeleton(0.0)
	var second = state.get_current(0)
	var name = second.get_animation().get_name()
	var mix = second.get_mix_duration()
	var after = sample(body)
	var expected = EXPECTED_POSES.get(pair[1], director.resolve_card_animation(pair[1]))
	var switched = name == expected and second.get_track_time() < 0.001
	if not switched and not control:
		failures += 1
	var row = ["hold" if control else "chain", pair[0], pair[1], gap, first, t, lock, name, mix, switched]
	# Largest one-frame movement over the chosen transition window.
	# The hold control plays the original clip through the same window.
	var peaks = {}
	for joint in JOINTS:
		peaks[joint] = points[joint].distance_to(after[joint])
	for tick in window:
		var prior = after
		body.update_skeleton(step)
		director._process(step)
		after = sample(body)
		for joint in JOINTS:
			peaks[joint] = maxf(peaks[joint], prior[joint].distance_to(after[joint]))
	for joint in JOINTS:
		row.append(snappedf(peaks[joint], 0.001))
	watch = false
	row.append(old_wards)
	out.store_csv_line(PackedStringArray(row))
	holder.free()

func run():
	var path = OS.get_environment("HAKIMI_CORE_PACK")
	if not path.is_empty() and not ProjectSettings.load_resource_pack(path):
		quit(2)
		return
	var args = OS.get_cmdline_user_args()
	if args.size() not in [1, 2] or FileAccess.file_exists(args[0]):
		printerr("Provide a new output CSV filename after --")
		quit(2)
		return
	var out = FileAccess.open(args[0], FileAccess.WRITE)
	if not out:
		quit(2)
		return
	var gaps := [10, 15, 24, 42, 60]
	var pairs := PAIRS.duplicate()
	var gap_column := "gap_60fps"
	if args.size() == 2:
		if args[1] not in ["wide60", "wide30"]:
			quit(2)
			return
		pairs = PAIRS.slice(4, 6)
		gaps = [10, 11, 15, 19, 20, 21, 24, 29, 30, 31, 32, 33, 34, 35, 36, 38, 39, 40, 41, 42]
		window = 12
		if args[1] == "wide30":
			step = 1.0 / 30.0
			gaps = [5, 6, 8, 9, 10, 12, 15, 16, 17, 18, 19, 20, 21]
			window = 6
			gap_column = "gap_30fps"
	out.store_csv_line(PackedStringArray(["case", "first", "second", gap_column, "prior_clip", "prior_time", "protected", "new_clip", "mix_s", "restarted", "head_peak", "hip_peak", "hand_l_peak", "hand_r_peak", "prior_flip_events"]))
	for pair in pairs:
		for gap in gaps:
			run_pair(pair, gap, out)
			run_pair(pair, gap, out, true)
	out.close()
	print("TRANSITIONS cases=", pairs.size() * gaps.size() * 2, " failed=", failures)
	quit(1 if failures else 0)

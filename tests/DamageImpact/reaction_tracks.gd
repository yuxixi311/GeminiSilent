extends SceneTree
# Run in a clean Spine-only host with HAKIMI_CORE_PACK pointing at the candidate.
var checks := 0
var errors := 0
var body: Node2D
var director: Node
var state
var ward: Sprite2D

func check(condition: bool, msg: String) -> void:
	checks += 1
	if not condition:
		errors += 1
		printerr("REACTION FAIL ", msg)


func current() -> String:
	return state.get_current(0).get_animation().get_name()


func advance(n: int) -> void:
	for i in n:
		body.call("update_skeleton", 1.0 / 60.0)
		director.call("step_director", 1.0 / 60.0)


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var path := "res://gemini_silent/scripts/hakimi_director.gd"
	if ResourceLoader.exists(path) or not ProjectSettings.load_resource_pack(OS.get_environment("HAKIMI_CORE_PACK"), true):
		printerr("Use a Spine-only host and a packaged core.")
		quit(2)
		return
	var rig := Node2D.new()
	root.add_child(rig)
	body = ClassDB.instantiate("SpineSprite")
	body.name = "Visuals"
	body.set("skeleton_data_res", load("res://gemini_silent/skeleton/hakimi_skel_data.tres"))
	body.call("set_update_mode", 2)
	rig.add_child(body)
	state = body.call("get_animation_state")
	director = Node.new()
	director.set_script(load(path))
	rig.add_child(director)
	director.call("set_manual_step_mode", true)
	director.call("setup_director", rig, 2)
	director.call("set_cinema_options", false, true, true)
	ward = rig.get_node("HakimiVfxLayer/CombatTargetVfxLayer/DirectorImpactFxCanvas/ParryPrism")
	for tier in [0, 1, 2]:
		director.call("set_quality_tier", tier)
		for rest in ["idle_loop", "low_health_loop"]:
			state.set_animation(rest, true, 0)
			director.call("trigger_block_impact", 12)
			advance(4)
			check(ward.is_visible_in_tree() and ward.texture != null and current() == "react_guard", "painted guard")
			advance(48)
			check(current() == rest and not ward.is_visible_in_tree(), "return from guard")
			for damage in [8, 18]:
				for low in [false, true]:
					state.set_animation("hurt", false, 0)
					state.add_animation(rest, 0.0, true, 0)
					director.call("trigger_hurt_impact", damage, damage >= 15 or low, low)
					var expected := "react_critical" if low else ("react_heavy" if damage >= 15 else "react_hit")
					advance(4)
					check(current() == expected and not ward.is_visible_in_tree(), expected)
					check(state.get_current(0).get_next().get_animation().get_name() == rest, "queued idle preserved")
					if low and rest == "low_health_loop":
						check(is_equal_approx(state.get_current(0).get_next().get_mix_duration(), 0.24), "low stance blend")
					advance(82)
					check(current() == rest, "returned from " + expected)
	for j in 3:
		director.call("trigger_hurt_impact", 5, false, false)
		advance(18)
		check(current() == "react_hit" and absf(state.get_current(0).get_track_time() - 0.30) < 0.001, "repeat hit")
	director.call("trigger_block_impact", 8)
	director.call("set_cinema_options", false, true, false)
	advance(2)
	check(not ward.is_visible_in_tree() and not current().begins_with("react_"), "cancel on disable")
	state.set_animation("hurt", false, 0)
	director.call("trigger_hurt_impact", 19, true, true)
	advance(2)
	check(current() == "hurt", "fallback to original animation")
	director.call("set_cinema_options", false, true, true)
	director.call("trigger_block_impact", 3)
	director.call("trigger_card_action", "strike_silent")
	advance(4)
	check(current().begins_with("card_") and not ward.is_visible_in_tree(), "let a new card interrupt")
	state.set_animation("die", false, 0)
	director.call("trigger_hurt_impact", 19, true, true)
	director.call("trigger_block_impact", 12)
	advance(3)
	check(current() == "die" and not ward.is_visible_in_tree(), "preserve death")
	print("REACTION TRACKS checks=", checks, " failed=", errors)
	rig.free()
	quit(1 if errors else 0)

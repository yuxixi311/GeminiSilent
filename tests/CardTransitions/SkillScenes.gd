extends SceneTree
var failures: Array[String]=[]
var checks:=0
func expect(ok, label: String):
	checks+=1
	if not ok:failures.append(label)
func _initialize():call_deferred("run")
func run():
	var pack:=OS.get_environment("HAKIMI_CORE_PACK")
	if not pack.is_empty() and not ProjectSettings.load_resource_pack(pack,true):
		quit(2)
		return
	var holder := Node2D.new()
	root.add_child(holder)
	var body = ClassDB.instantiate("SpineSprite")
	body.name = "Visuals"
	body.skeleton_data_res = load("res://gemini_silent/skeleton/hakimi_skel_data.tres")
	body.set_update_mode(2)
	holder.add_child(body)
	holder.scale=Vector2(.33,.33)
	holder.position=Vector2(394,435)
	var director = load("res://gemini_silent/scripts/hakimi_director.gd").new()
	holder.add_child(director)
	director.setup_director(holder,2)
	var stage=director._stage_vfx
	var poses = {"sidestep":"card_footwork", "anticipate":"card_wear_tracking",
		"escape_plan":"card_sneaky", "blade_dance":"card_blade_dance", "blade_symphony":"card_blade_dance"}
	var state = body.get_animation_state()
	var enemies=[Vector2(695,430),Vector2(810,340),Vector2(984,353)]
	# A queued play may replace an active skill well before its natural end.
	for tier in [2, 1]:
		director.set_quality_tier(tier)
		for key in ["sidestep","anticipate","escape_plan","blade_dance","blade_symphony","escape_plan","escape_plan"]:
			expect(director.trigger_card_action_ex(key,[],enemies), key+" accepted")
			expect(director._entry_name(state.get_current(0))==poses[key], key+" pose")
			expect(stage._active_card_key==key and stage._active_mode=="skill_scene",key+" routed")
			expect(stage._guarded_at < 0.,key+" no previous shield")
			stage.update_stage_vfx(.15)
			expect(stage._effect_enemy_hit_count==0 and stage._targets_local.is_empty(),key+" no hit")
			expect(stage._scene_reach>=760. and stage._scene_reach<=1870.,key+" lane")
			director.confirm_escape_guard()
			var first = stage._guarded_at
			expect((first>=0.)==(key=="escape_plan"),key+" only Escape Plan folds")
			stage.update_stage_vfx(.08)
			director.confirm_escape_guard()
			expect(stage._guarded_at==first,key+" no second flash")
			await process_frame
		stage.clear_active()
		director.confirm_escape_guard()
		expect(stage._guarded_at < 0. and stage._active_mode.is_empty(),"clear")
	# A seat change must not survive the next solo combat.
	director.set_party_layout(311.,0.)
	for key in ["blade_dance", "blade_symphony"]:
		expect(director.trigger_card_action_ex(key,[],enemies),key+" party")
		stage.update_stage_vfx(.42)
		expect(stage._rear_seat>0. and stage._targets_local.is_empty(), key+" no attack")
		await process_frame
	director.set_party_layout(0.,0.)
	expect(stage._rear_seat==0., "seat clear")
	expect(director.trigger_card_action_ex("backflip",[],enemies), "backflip")
	expect(director._entry_name(state.get_current(0))=="card_backflip_star", "original backflip unchanged")
	director.set_cinema_options(false,false,false)
	director.trigger_card_action_ex("escape_plan",[],enemies)
	expect(stage._active_mode.is_empty(),"extended off")
	holder.free()
	print("checks ",checks," failures ",failures)
	quit(0 if failures.is_empty() else 1)

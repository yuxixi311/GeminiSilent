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
	var state = body.get_animation_state()
	var foes = [Vector2(826,420), Vector2(922,485)]
	var skills = ["sidestep","anticipate","escape_plan","blade_dance","blade_symphony","untouchable","hand_trick"]
	for tier in [2,1]:
		director.set_quality_tier(tier)
		for seat in [0.,311.]:
			director.set_party_layout(seat,0.)
			for key in skills:
				expect(director.trigger_card_action_ex(key,[],foes),key+" starts")
				expect(stage._active_card_key==key and stage._active_mode=="skill_scene",key+" takes over")
				expect(stage.has_ward(key)==(key in ["hand_trick","untouchable"]),key+" unique guard")
				expect((stage._back_canvas.material==null)==(key=="blade_dance"),key+" far layer")
				expect(stage._front_canvas.material==null,key+" near layer")
				for dt in [.13,.18,.11]:
					stage.update_stage_vfx(dt)
					await process_frame
				expect(stage._effect_enemy_hit_count==0 and stage._targets_local.is_empty(),key+" pure skill")
				if key=="hand_trick":
					expect(director.trigger_card_action_ex("defend",[],foes),"defend starts")
					expect(not stage.has_ward(key) and stage._active_mode!="skill_scene","normal guard")
			expect(director.trigger_card_action_ex("blade_dance",[],foes),"interruptible")
			state.set_animation("hurt",false,0)
			body.update_skeleton(0.)
			expect(stage._active_mode.is_empty(),"hurt clears")
			expect(stage._back_canvas.material==stage._add_mat and stage._front_canvas.material==stage._add_mat,"restore materials")
	director.set_quality_tier(0)
	for key in skills:
		director.trigger_card_action_ex(key,[],foes)
		expect(not stage.has_ward(key),"low "+key)
	director.set_quality_tier(2)
	director.set_cinema_options(false,false,false)
	for key in skills:
		director.trigger_card_action_ex(key,[],foes)
		expect(not stage.has_ward(key) and stage._active_mode.is_empty(),"off "+key)
	holder.free()
	print("checks ",checks," failures ",failures)
	quit(0 if failures.is_empty() else 1)

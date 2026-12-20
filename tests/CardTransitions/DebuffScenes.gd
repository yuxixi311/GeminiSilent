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
	var foes = [Vector2(824,410), Vector2(1031,417), Vector2(1092,445), Vector2(1204,456)]
	var focus = [foes[1]]
	# Stage time and Spine time can differ. Check the physical slot on both
	# sides of its 980 ms timeline key before testing forced transitions.
	expect(director.trigger_card_action_ex("blade_dance",[],foes),"dance handoff")
	var blades = load("res://gemini_silent/scripts/hakimi_blade_scenes.gd")
	body.update_skeleton(.95)
	expect(not blades._hilt_in_hand(stage._front_canvas),"flying blade remains visible")
	body.update_skeleton(.045)
	expect(blades._hilt_in_hand(stage._front_canvas),"Spine blade restored")
	var keys = ["malaise", "leg_sweep", "expose", "piercing_wail", "shockwave"]
	for key in ["blade_dance","blade_symphony","leg_sweep"]:
		expect(director.trigger_card_action_ex(key,focus,foes),key+" arc")
		expect(stage.owns_motion_arc(key),key+" owns legacy echo")
		expect(not stage.owns_motion_arc("strike_silent"),key+" cannot mute a different card")
		var cursor=director._ghost_cursor
		for frame in 38:
			body.update_skeleton(1.0/60.0)
			stage.update_stage_vfx(1.0/60.0)
		expect(director._ghost_cursor==cursor,key+" no full-body double")
		stage.clear_active()
		expect(not stage.owns_motion_arc(key),key+" releases motion")
	var poses = {}
	for tier in [2,1]:
		director.set_quality_tier(tier)
		for gap in [0.,315.]:
			director.set_party_layout(gap,0.)
			for key in keys:
				var group = key in ["piercing_wail","shockwave"]
				var route = director.resolve_card_route("CARD."+key.to_upper())
				expect(not route.get("enemy_hit_allowed",true),key+" no contact")
				expect(route["target_mode"]==("all_enemies" if group else "single_enemy"),key+" semantic scope")
				expect(director.trigger_card_action_ex(key,[] if group else focus,foes),key+" started")
				poses[stage._active_anim]=true
				expect(stage._active_card_key==key and stage._active_mode=="skill_scene",key+" cast")
				expect(stage._cast_points.size()==(4 if group else 1),key+" point count")
				expect(stage._cast_points[0].is_equal_approx(stage._front_root.to_local(foes[0 if group else 1])),key+" correct target")
				for dt in [.045,.125,.07,.06]:
					stage.update_stage_vfx(dt)
					await process_frame
				expect(stage._targets_local.is_empty() and stage._effect_enemy_hit_count==0,key+" no attack")
				expect(not stage._active_enemy_hit_allowed and stage._noxious_fog_peak_alpha==0,key+" no poison")
				expect(stage._front_canvas.material==null,key+" normal blend")
				expect(director.trigger_card_action_ex("blade_dance",[],foes),"dance")
				expect(stage._cast_points.is_empty() and stage._back_canvas.material==null,"clean takeover")
				expect(director.trigger_card_action_ex(key,[],[]),"missing")
				expect(stage._cast_points.is_empty() and stage._targets_local.is_empty(),"no dummy foes")
				stage.update_stage_vfx(.2)
				await process_frame
			for x in [0,1,3,7]:
				expect(director.trigger_malaise_cast(focus,foes,x),"variable spend")
				expect(stage._cast_tension==x and stage._cast_points.size()==1,"captured X")
				stage.update_stage_vfx(.22)
				await process_frame
			expect(director.trigger_card_action_ex("expose",focus,foes),"next cast")
			expect(stage._cast_tension==1,"isolated X")
			state.set_animation("hurt",false,0)
			body.update_skeleton(0.)
			expect(stage._active_mode.is_empty() and stage._cast_points.is_empty(),"hurt releases points")
			expect(stage._back_canvas.material==stage._add_mat and stage._front_canvas.material==stage._add_mat,"materials restored")
	expect(poses.size()==5,"five distinct tracks")
	expect(director.trigger_card_action_ex("deadly_poison",focus,foes),"real poison")
	expect(stage._active_mode=="poison_single" and stage._targets_local.size()==1,"poison unchanged")
	director.set_quality_tier(0)
	for key in keys:
		director.trigger_card_action_ex(key,focus,foes)
		stage.update_stage_vfx(.36)
		expect(stage._effect_enemy_hit_count==0,"low "+key)
	director.set_quality_tier(2)
	director.set_cinema_options(false,false,false)
	for key in keys:
		director.trigger_card_action_ex(key,focus,foes)
		expect(stage._cast_points.is_empty() and stage._active_mode.is_empty(),"off "+key)
	holder.free()
	print("checks ",checks," failures ",failures)
	quit(0 if failures.is_empty() else 1)

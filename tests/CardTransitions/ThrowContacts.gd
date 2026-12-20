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
	var state = body.get_animation_state()
	var stage=director._stage_vfx
	var enemies=[Vector2(695,430),Vector2(810,340),Vector2(984,353)]
	# Force the previous real projectile flag to remain set. Do not arm
	# damage contacts yet. Single throws now own their cue instead of a generic flash.
	for successor in ["dagger_throw","pinpoint","flechettes","ricochet"]:
		body.set_meta("hakimi_shiv_flight",false)
		expect(director.trigger_card_action_ex("shiv",[enemies[1]],enemies),"start shiv")
		body.set_meta("hakimi_shiv_flight",true)
		stage.update_stage_vfx(.46)
		expect(stage._shiv_flight_active() and not stage._burst_pool[0].visible and stage._effect_enemy_hit_count==1,"native flight")
		expect(director.trigger_card_action_ex(successor,[enemies[1]],enemies),successor+" after shiv")
		stage.update_stage_vfx(.46)
		expect(not stage._shiv_flight_active(),successor+" releases the prior flight")
		if successor in ["pinpoint","dagger_throw"]:
			expect(stage.has_target_arc(successor) and stage._cast_points.size()==1,successor+" owns one target")
			expect(stage._cast_points[0].is_equal_approx(stage._front_root.to_local(enemies[1])),"sight follows the chosen enemy")
			expect(not stage._burst_pool[0].visible and stage._effect_enemy_hit_count==0,successor+" suppresses generic hit")
		else:
			expect(stage._burst_pool[0].visible and stage._effect_enemy_hit_count==1,successor+" restored")
	# The following calls model the observed damage results only. They
	# exercise the renderer and do not execute the native damage hook.
	for tier in [2,1]:
		director.set_quality_tier(tier)
		for key in ["flechettes","ricochet"]:
			var alt= "flechettes" if key=="ricochet" else "ricochet"
			var target=[] if key=="ricochet" else [enemies[1]]
			expect(director.trigger_card_action_ex(key,target,enemies),key+" start")
			var s=director.throw_contact(key,0,0,Vector2.ZERO)
			expect(s>0,key+" arm")
			expect(stage._targets_local.is_empty(),key+" initial")
			for i in range(2 if key=="flechettes" else 4):
				expect(director.repeat_throw(key,i),key+" motion")
				body.update_skeleton(0.)
				for j in 9:
					body.update_skeleton(1./60)
					director._process(1./60)
				var p=enemies[[2,1,2,0][i]] if key=="ricochet" else enemies[1]
				expect(director.throw_contact(alt,s,i+1,p)==0,key+" wrong")
				expect(director.throw_contact(key,s+1,i+1,p)==0,key+" other")
				expect(director.throw_contact(key,s,i+1,Vector2(NAN,0.))==0,key+" nan")
				expect(director.throw_contact(key,s,i+1,p)==s,key+" hit")
				expect(director.throw_contact(key,s,i+1,p)==0,key+" repeat")
				expect(stage._effect_enemy_hit_count==i+1,key+" count")
				expect(stage._targets_local.size()==1 and stage._front_root.to_global(stage._targets_local[0]).distance_to(p)<.001,key+" target")
				expect(not stage._shiv_flight_active(),key+" suppression")
				print("contact ",tier," ",key," beat ",i+1," at ",p," hits ",stage._effect_enemy_hit_count)
				for j in 13:
					body.update_skeleton(1./60)
					director._process(1./60)
				expect(stage._effect_enemy_hit_count==i+1,key+" no extra")
			expect(director.trigger_card_action_ex(key,target,enemies),key+" next")
			var s2=director.throw_contact(key,0,0,Vector2.ZERO)
			expect(s2>s and director.throw_contact(key,s,8,enemies[0])==0,key+" stale same")
			for j in 39:
				body.update_skeleton(1./60)
				director._process(1./60)
			expect(stage._effect_enemy_hit_count==0 and stage._targets_local.is_empty(),key+" no results")
			state.set_animation("hurt",false,0)
			body.update_skeleton(0.)
			expect(director.throw_contact(key,s2,1,enemies[0])==0 and director._entry_name(state.get_current(0))=="hurt",key+" interrupted")
	for key in ["dagger_throw","pinpoint","shiv"]:
		expect(director.trigger_card_action_ex(key,[enemies[1]],enemies),key+" start")
		expect(director.throw_contact(key,0,0,Vector2.ZERO)==0,key+" no new path")
		stage.update_stage_vfx(.46)
		if key in ["pinpoint","dagger_throw"]:
			expect(stage.has_target_arc(key) and not stage._burst_pool[0].visible and stage._effect_enemy_hit_count==0,key+" survives unrelated throw contact")
		else:
			expect(stage._effect_enemy_hit_count==1 and stage._burst_pool[0].visible==(key!="shiv"),key+" untouched")
	director.set_quality_tier(0)
	director.trigger_card_action_ex("flechettes",[enemies[1]],enemies)
	expect(director.throw_contact("flechettes",0,0,Vector2.ZERO)==0,"low")
	director.set_quality_tier(2)
	director.set_cinema_options(false,false,false)
	director.trigger_card_action_ex("ricochet",[],enemies)
	expect(director.throw_contact("ricochet",0,0,Vector2.ZERO)==0,"disabled")
	holder.free()
	print("checks ",checks," failures ",failures)
	quit(0 if failures.is_empty() else 1)

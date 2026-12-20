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
	var foes = [Vector2(824,410), Vector2(1031,417), Vector2(1092,445), Vector2(1204,456)]
	var focus = [foes[1]]
	# Direct route smoke tests. Native conditions, player choices and damage
	# callbacks are separate checks in the combat client.
	expect(director.get_card_route_count()==92,"catalogue size")
	var keys = director._card_routes.keys()
	keys.append_array(["neutral_voyage","shockwave"])
	for tier in [2,1,0]:
		director.set_quality_tier(tier)
		for key in keys:
			var route = director.resolve_card_route(key)
			var targets = [] if route.get("target_mode","") == "self" else focus
			expect(director.trigger_card_action_ex(key,targets,foes),str(tier)+" route "+key)
			if tier>0 and key in stage.LOCAL_POWER_KEYS:
				expect(stage._active_mode=="skill_scene" and not stage._active_enemy_hit_allowed,key+" equip only")
				director.notify_power_cast(key)
			if tier>0 and key in stage.APOTHECARY_KEYS:
				expect(stage.is_apothecary(key) and not stage._active_enemy_hit_allowed,key+" no raw impact")
				director.apothecary_dose("other",foes[1])
				director.apothecary_dose(key,Vector2.ZERO)
				expect(stage._dose_points.is_empty(),key+" waits for a real dose")
				for pos in [foes[0],foes[0],foes[2]]:
					director.apothecary_dose(key,pos)
				var actual = 2 if key in ["bubble_bubble","outbreak"] else 0
				expect(stage._dose_points.size()==actual and stage._dose_times.size()==actual,key+" first dose per target")
			for dt in [.13,.10,.12,.18]:
				stage.update_stage_vfx(dt)
				body.update_skeleton(dt)
				await process_frame
			if tier==2:print("POOL ",key," ",stage._active_mode," ",director._last_anim_name)
			stage.clear_active()
			expect(stage._dose_points.is_empty() and stage._dose_times.is_empty(),key+" cleared")
			expect(stage._sky_gifts.is_empty() and stage._release_points.is_empty(),key+" no carryover")
	# Verify the same cast materials and poses with the persistent costume
	# enabled and disabled. Pixel visibility still needs a rendered frame.
	director.set_quality_tier(2)
	var motifs := {"expertise":"card_wear_well_laid_plans", "speedster":"card_footwork",
		"blur":"card_wear_blur", "nightmare":"card_nightmare"}
	for dressed in [false, true]:
		director.set_cinema_options(true, dressed, true)
		for key in motifs:
			expect(director.trigger_card_action_ex(key,[],foes),key+" motif selected")
			expect(director._last_anim_name == motifs[key],key+" pose")
			expect(stage._active_mode == "skill_scene" and not stage._active_enemy_hit_allowed,key+" local only")
			expect(stage._paper_mat != null and stage._front_canvas.material == stage._paper_mat,key+" cutout")
			stage.update_stage_vfx(.2)
			body.update_skeleton(.2)
			await process_frame
			stage.clear_active()
			expect(stage._front_canvas.material != stage._paper_mat,key+" cutout released")
	expect(director.POWER_POSES.get("concoct") == "card_brew_accelerant","ally target survives power pose")
	# Synthetic ally anchors exercise both sides without asserting network delivery.
	director.set_quality_tier(2)
	for key in ["concoct","fade","flanking"]:
		for ally in [Vector2(161.,345.),Vector2(697.,351.),Vector2.ZERO]:
			var points = [] if ally.is_zero_approx() else [ally]
			expect(director.trigger_card_action_ex(key,points,foes),key+" selected")
			expect(stage._cast_points.size()==points.size(),key+" no invented target")
			if not stage._cast_points.is_empty():
				var sent = stage._front_root.to_global(stage._cast_points[0])
				expect(sent.is_equal_approx(ally),key+" follows selected anchor")
			for dt in [.06,.213,.24]:
				stage.update_stage_vfx(dt)
				body.update_skeleton(dt)
				await process_frame
			expect(stage._effect_enemy_hit_count==0,key+" never strikes")
			stage.clear_active()
	expect(director.resolve_card_route("unknown_third_party").is_empty(),"unknown route")
	# A rapid queue must not dim the persistent scene for the entire turn.
	var sky = stage._auras_ctrl._constellation
	expect(is_instance_valid(sky),"constellation attached")
	if is_instance_valid(sky):
		sky.advance(1.,0.,{},2,body)
		sky.reserve_cast_space(-1.)
		expect(is_zero_approx(sky._remaining),"no negative hold")
		sky.reserve_cast_space(.63)
		sky.reserve_cast_space(.42)
		expect(is_equal_approx(sky._remaining,.63),"shorter cast preserves the long one")
		for n in 24:sky.reserve_cast_space(10.)
		expect(is_equal_approx(sky._remaining,.67),"bounded, non-additive hold")
		sky.advance(.1,.1,{},2,body)
		expect(sky._clearance>0. and sky._clearance<=1.,"foreground eases out")
		for n in 60:sky.advance(1./60.,.1+n/60.,{},2,body)
		expect(is_zero_approx(sky._clearance) and is_zero_approx(sky._remaining),"scene returns")
		sky.reserve_cast_space(.4)
		sky.advance(.1,1.2,{},0,body)
		expect(is_zero_approx(sky._clearance),"low tier bypass")
	holder.free()
	print("checks ",checks," failures ",failures)
	quit(0 if failures.is_empty() else 1)

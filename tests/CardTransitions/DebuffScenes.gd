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
	var edge_poses = {}
	var edge_keys = ["neutralize","sucker_punch","backstab","precise_cut","strangle"]
	var ink_keys = ["memento_mori","murder","the_hunt","blade_of_ink","fan_of_knives",
		"cloak_and_dagger","up_my_sleeve","pinpoint","adrenaline","bullet_time",
		"deflect","dodge_and_roll","blur","shadowmeld","mirage",
		"acrobatics", "expertise", "prepared", "survivor", "nightmare", "calculated_gamble",
		"hidden_daggers", "storm_of_steel", "shadow_step", "knife_trap", "reflex", "tactician", "neutral_voyage"]
	var grants = {"calculated_gamble":3,"expertise":2,"blade_of_ink":2,"fan_of_knives":4,"cloak_and_dagger":1,"up_my_sleeve":3,"hidden_daggers":2,"storm_of_steel":5}
	var sky_keys = ["dagger_spray","flick_flack","leading_strike","echoing_slash","finisher"]
	var hunt_keys = ["slice","dash","pounce","suppress","assassinate","dagger_throw","predator"]
	for tier in [1,2]:
		director.set_quality_tier(tier)
		expect(director.trigger_card_action_ex("slice",focus,foes),"pre finisher")
		var resting = state.get_current(0)
		expect(director.trigger_card_action_ex("finisher",focus,foes),"empty finisher")
		expect(state.get_current(0).get_animation().get_name()==resting.get_animation().get_name(),"no invented thrust")
		stage.clear_active()
		for key in ink_keys:
			var aimed = key in ["murder","the_hunt","pinpoint","knife_trap"]
			expect(director.trigger_card_action_ex(key,focus,foes),key+" ready")
			var serial = director.ink_serial(key)
			expect(serial>0 and not stage._active_enemy_hit_allowed,key+" visual only")
			if key=="memento_mori":
				expect(director.is_power_pose_locked(),"queue does not interrupt an unresolved random hit")
			expect(stage._cast_points.size()==(1 if aimed else 0),key+" no guessed targets")
			stage.update_stage_vfx(.064)
			await process_frame
			if key=="memento_mori":
				director.ink_mark(serial,Vector2.ZERO)
				expect(stage._sky_beat==-1 and stage._cast_points.is_empty(),"ignore missing contact")
				director.ink_mark(serial,foes[3])
				stage.update_stage_vfx(.04)
				director.ink_mark(serial,foes[1])
				expect(stage._sky_beat==0 and stage._cast_points.size()==1 and stage._elapsed_sec>0,"single clock")
				expect(stage._cast_points[0].is_equal_approx(stage._front_root.to_local(foes[3])),"actual victim")
			elif key=="mirage":
				expect(stage._mirror_earned<0.,"dry pool on zero")
				director.mirror_gain(serial-1)
				expect(stage._mirror_earned<0.,"old block ignored")
				director.mirror_gain(serial)
				var earned_at = stage._mirror_earned
				stage.update_stage_vfx(.04)
				director.mirror_gain(serial)
				expect(earned_at>=0. and earned_at==stage._mirror_earned,"first valid mirror stays timed")
			elif key in grants:
				expect(stage._sky_gifts.is_empty(),key+" waits for real generation")
				if key in ["calculated_gamble","expertise"]:
					director.ink_gift(key,serial-1,1)
					director.ink_gift("expertise" if key=="calculated_gamble" else "calculated_gamble",serial,1)
					director.ink_gift(key,serial,0)
					expect(stage._sky_gifts.is_empty(),key+" reject stale, unrelated or empty draws")
				var count = grants[key]
				for n in range(1,count+1):
					director.ink_gift(key,serial,n)
					director.ink_gift(key,serial,n)
					stage.update_stage_vfx(.04)
					await process_frame
				if key in ["calculated_gamble","expertise"]:
					expect(stage._release_points.is_empty(),key+" draw does not launch knives")
				if key in ["cloak_and_dagger","up_my_sleeve"]:
					expect(stage._release_points.size()==count,key+" each blade has one launch position")
				expect(stage._sky_gifts.size()==count and stage._sky_count==count,key+" count accepted gifts once")
			else:
				director.ink_gift(key,serial,1)
				expect(stage._sky_gifts.is_empty(),key+" no unrelated blades")
			for dt in [.07,.108,.134,.19,.22]:
				stage.update_stage_vfx(dt)
				body.update_skeleton(dt)
				await process_frame
			expect(stage._effect_enemy_hit_count==0,key+" no synthetic hit")
			expect(director.trigger_card_action_ex(key,[],[]),key+" replay without target")
			director.ink_mark(serial,foes[3])
			director.ink_gift(key,serial,4)
			director.mirror_gain(serial)
			expect(stage._mirror_earned<0. and stage._release_points.is_empty(),key+" reset cast anchors")
			expect(stage._cast_points.is_empty() and stage._sky_beat==-1 and stage._sky_gifts.is_empty(),key+" ignore stale cast")
			stage.clear_active()
			if key=="memento_mori":
				expect(not director.is_power_pose_locked(),"no lock on a cleared random hit")
		for key in sky_keys:
			var group = key in ["dagger_spray","flick_flack","echoing_slash"]
			expect(director.trigger_card_action_ex(key,focus,foes),key+" ready")
			var serial = director.sky_serial(key)
			expect(serial>0 and stage._cast_points.size()==(4 if group else 1),key+" scoped anchors")
			expect(stage._front_canvas.z_index+stage._front_root.z_index==0,key+" below readouts")
			expect(stage._sky_beat==(0 if key in ["echoing_slash","flick_flack"] else -1),key+" awaits a real attack")
			stage.update_stage_vfx(.08)
			await process_frame
			expect(director.sky_attack(key,serial,0),key+" first attack")
			stage.update_stage_vfx(.115)
			body.update_skeleton(.115)
			await process_frame
			var elapsed = stage._elapsed_sec
			expect(director.sky_attack(key,serial,0) and stage._elapsed_sec==elapsed,key+" duplicate")
			if key=="echoing_slash":
				director.sky_echo(serial,1,[foes[0],foes[2]])
				expect(stage._sky_beat==1 and stage._cast_points.size()==2,key+" survivors")
			elif key=="leading_strike":
				director.sky_shiv(serial,1)
				stage.update_stage_vfx(.17)
				await process_frame
				director.sky_shiv(serial,2)
				expect(stage._sky_count==2,key+" hand")
			else:
				expect(director.sky_attack(key,serial,1),key+" second cue")
				expect(stage._sky_beat==(0 if key=="flick_flack" else 1),key+" real beats")
			for step in [.048,.122,.135,.165,.17]:
				stage.update_stage_vfx(step)
				await process_frame
			expect(stage._effect_enemy_hit_count==0,key+" decoration only")
			expect(director.trigger_card_action_ex(key,focus,foes),key+" same card new cast")
			expect(not director.sky_attack(key,serial,2),key+" rejects prior play")
			director.sky_echo(serial,2,[foes[3]])
			director.sky_shiv(serial,3)
			expect(stage._sky_count==0 and stage._sky_beat<1,key+" no late echo or blade")
			expect(director.trigger_card_action_ex(key,[],[]),key+" missing target")
			expect(director.sky_serial(key)==0 and stage._cast_points.is_empty(),key+" no fallback")
			stage.clear_active()
		for edge in edge_keys+hunt_keys:
			if edge == "precise_cut":
				expect(director.trigger_precise_cut(focus,foes,3),"hand snapshot")
			else:
				expect(director.trigger_card_action_ex(edge,focus,foes),edge+" starts")
			if edge in edge_keys: edge_poses[stage._active_anim]=true
			expect(stage._active_enemy_hit_allowed,edge+" permits real contact")
			expect(stage._cut_count==(3 if edge=="precise_cut" else -1),edge+" hand reset")
			expect(stage._cast_points.size()==1 and stage._cast_points[0].is_equal_approx(stage._front_root.to_local(focus[0])),edge+" one selected target")
			expect(stage._targets_local==stage._cast_points,edge+" actual contact location")
			expect(stage._front_canvas.z_index+stage._front_root.z_index==0,edge+" behind readouts")
			expect(stage.owns_motion_arc(edge),edge+" no ghost")
			expect(stage.has_target_arc(edge)==(edge in hunt_keys),edge+" targeted motion")
			expect(not stage.has_target_arc("backstab"),edge+" no unrelated override")
			stage.update_stage_vfx(.17)
			await process_frame
			expect(stage._effect_enemy_hit_count==0,edge+" no synthetic hit")
			expect(director.trigger_card_action_ex(edge,[],foes),edge+" missing target")
			expect(stage._cast_points.is_empty() and stage._targets_local.is_empty(),edge+" no retargeting")
			expect(not stage.has_target_arc(edge),edge+" native fallback")
			stage.clear_active()
			expect(stage._front_canvas.z_index==0,edge+" restores drawing plane")
		for key in hunt_keys:
			for x in [-1060.,270.,1320.]:
				var at = stage._front_root.to_global(Vector2(x,-185.))
				expect(director.trigger_card_action_ex(key,[at],foes),key+" angled cast")
				for step in [.04,.105,.118,.122,.215]:
					stage.update_stage_vfx(step)
					await process_frame
				expect(stage._effect_enemy_hit_count==0,key+" no extra hit")
				expect(director.trigger_card_action_ex("shockwave",[],foes),key+" yields to wave")
				expect(stage._cast_points.size()==4,key+" releases old anchor")
				stage.clear_active()
		for dist in [-342.,-240.,240.,342.,500.]:
			var near_target=stage._front_root.to_global(Vector2(dist,-115.))
			expect(director.trigger_card_action_ex("shockwave",[],[near_target]),"near wave")
			stage.update_stage_vfx(.21)
			await process_frame
	expect(edge_poses.size()==5,"five attack tracks")
	var enemy = Control.new()
	holder.add_child(enemy)
	var pt=enemy.get_global_transform()*Vector2(24.,32.)
	var mark=director.tie_strangle(enemy,pt)
	expect(mark!=null and mark.pulls==0,"attach to Control")
	enemy.position+=Vector2(42.,17.)
	mark._process(.02)
	expect(mark.global_position.is_equal_approx(enemy.get_global_transform()*Vector2(24.,32.)),"track enemy")
	mark.tighten()
	director.trigger_card_action_ex("shockwave",[],foes)
	mark.tighten()
	expect(mark.pulls==2,"mark survives other casts")
	director.set_cinema_options(false,false,false)
	mark._process(.02)
	expect(not mark.visible,"live toggle hides mark")
	director.set_cinema_options(true,true,true)
	mark._process(.02)
	expect(mark.visible,"live toggle shows active mark")
	enemy.free()
	mark._process(.02)
	expect(mark.is_queued_for_deletion(),"release stale enemy")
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
				var overlay:bool = key in ["shockwave","malaise"]
				expect(stage._front_canvas.z_index==(-stage._front_root.z_index if overlay else 0),key+" correct plane")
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
				expect(stage._front_canvas.z_index==0,"dance reclaims drawing plane")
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
	for key in keys+edge_keys+hunt_keys+sky_keys+ink_keys:
		director.trigger_card_action_ex(key,focus,foes)
		stage.update_stage_vfx(.36)
		expect(stage._effect_enemy_hit_count==0,"low "+key)
		expect(not stage.has_target_arc(key),key+" low fallback")
	director.set_quality_tier(2)
	director.set_cinema_options(false,false,false)
	for key in keys+edge_keys+hunt_keys+sky_keys+ink_keys:
		director.trigger_card_action_ex(key,focus,foes)
		expect(stage._cast_points.is_empty() and stage._active_mode.is_empty(),"off "+key)
	holder.free()
	print("checks ",checks," failures ",failures)
	quit(0 if failures.is_empty() else 1)

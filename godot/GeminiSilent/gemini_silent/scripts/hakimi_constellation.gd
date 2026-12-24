extends Node2D

## Costume facade: the director owns the clock and this node owns both canvas callbacks.
## Helpers are per costume. Their dependency graph ends at State.

const Opening := preload("res://gemini_silent/scripts/hakimi_constellation_opening.gd")
const Wardrobe := preload("res://gemini_silent/scripts/hakimi_constellation_wardrobe.gd")
const Gesture := preload("res://gemini_silent/scripts/hakimi_constellation_gesture.gd")
const Paint := preload("res://gemini_silent/scripts/hakimi_constellation_paint.gd")
const State := preload("res://gemini_silent/scripts/hakimi_constellation_state.gd")
var _frame: State
var _painter: Paint
var _wardrobe: Wardrobe
var _opening_fx: Opening
var _gesture_fx: Gesture
var _cast: String:
	get:
		return _frame._cast
	set(value):
		_frame._cast = value

var _rear: float:
	get:
		return _frame._rear
	set(value):
		_frame._rear = value

var _remaining: float:
	get:
		return _frame._remaining
	set(value):
		_frame._remaining = value

var _clearance: float:
	get:
		return _frame._clearance
	set(value):
		_frame._clearance = value

const PARTS := ["burst","tracking","well_laid_plans","blur","serpent_form","wraith_form","anticipate","abrasive","noxious_fumes","corrosive_wave","envenom","accelerant","infinite_blades","phantom_blades","fan_of_knives","accuracy","the_hunt","footwork","dodge_and_roll","sneaky","speedster","shadow_step","double_damage","tools_of_the_trade","master_planner","retain_hand","energy_next_turn","draw_cards_next_turn","free_skill","no_draw","nightmare","afterimage","shadowmeld","intangible","bullet_time"]
var _trim: Node2D
const CHARMS := ["automation","beacon_of_hope","calamity","entropy","plating","fasten","intercept","mayhem","nostalgia","panache","no_block","prep_time","vigor","strength","rolling_boulder","stratagem","the_bomb","the_gambit","helical_dart","extra_turn","amnesia","disintegration","mind_rot","sloth","waste_away","concoct","fade","covered","coordinate"]


func _init() -> void:
	_frame = State.new(PARTS, CHARMS, FAMILIES, OPENINGS)
	_painter = Paint.new(_frame)
	_wardrobe = Wardrobe.new(_frame, _painter)
	_opening_fx = Opening.new(_frame, _painter, _wardrobe)
	_gesture_fx = Gesture.new(_frame)
	scale = Vector2.ONE * 3.0
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false
	_painter._light = GradientTexture2D.new()
	_painter._light.width = 96
	_painter._light.height = 96
	_painter._light.fill = GradientTexture2D.FILL_RADIAL
	_painter._light.fill_from = Vector2(0.5, 0.5)
	_painter._light.fill_to = Vector2(1.0, 0.5)
	var falloff := Gradient.new()
	falloff.offsets = PackedFloat32Array([0, 0.14, 0.4, 0.72, 1])
	falloff.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0.74), Color(1,1,1,0.29), Color(1,1,1,0.05), Color(1,1,1,0)])
	_painter._light.gradient = falloff
	_painter._prepare_wash()
	_painter._prepare_disks()


func observe(amounts: Dictionary, enabled: bool) -> void:
	var winner := ""
	for id in PARTS + CHARMS + amounts.keys():
		if int(amounts.get(id,0))>int(_frame._counts.get(id,0)):
			winner = str(id)
			break
	_start_signals(amounts,enabled)
	_frame._notice(amounts,enabled)
	_frame._counts = amounts.duplicate()
	# Expired status effects cannot start or sustain a pose.
	if not _gesture_fx._acting.is_empty() and int(_frame._counts.get(_gesture_fx._acting,0))<=0:
		_gesture_fx._forget_gesture()
	elif not _gesture_fx._signals_now.is_empty():
		for key in _gesture_fx._signals_now.keys():
			if int(_frame._counts.get(key,0))<=0:
				_gesture_fx._signals_now.erase(key)
		_gesture_fx._ensemble=_gesture_fx._signals_now.size()>1
		if not _gesture_fx._pending.is_empty() and not _gesture_fx._signals_now.has(_gesture_fx._pending):
			_gesture_fx._pending=""
			for key in _gesture_fx._signals_now:
				if _gesture_fx._pending.is_empty() or Gesture.RANK.find(key)>Gesture.RANK.find(_gesture_fx._pending):
					_gesture_fx._pending=key
	if not enabled:
		_frame.cancel_emphasis()
	elif not winner.is_empty():
		_frame._lead = winner
		_frame._age = 0.0
	elif not _frame._counts.has(_frame._lead):
		_frame.cancel_emphasis()

const FAMILIES := [["tracking", "well_laid_plans", "burst", "the_hunt", "anticipate", "energy_next_turn", "free_skill", "master_planner", "nightmare", "tools_of_the_trade", "no_draw", "draw_cards_next_turn", "bullet_time"], ["blur", "afterimage", "footwork", "shadow_step", "sneaky", "speedster", "shadowmeld", "intangible", "wraith_form", "serpent_form", "dodge_and_roll", "abrasive", "double_damage", "retain_hand"], ["envenom", "accelerant", "concoct", "corrosive_wave", "noxious_fumes"], ["infinite_blades", "phantom_blades", "fan_of_knives", "accuracy", "helical_dart"], ["automation", "prep_time", "stratagem", "nostalgia", "entropy"], ["plating", "fasten", "intercept", "covered", "beacon_of_hope"], ["vigor", "panache", "calamity", "strength", "rolling_boulder"], ["coordinate", "mayhem", "the_bomb", "the_gambit", "no_block", "extra_turn"], ["amnesia", "disintegration", "mind_rot", "sloth", "waste_away", "fade"]]


func advance(dt: float, clock: float, auras: Dictionary, tier: int, sprite: Node, alpha_changed:=true) -> void:
	_frame._clock = clock
	_frame._high = tier >= 2
	_frame._remaining=maxf(0.,_frame._remaining-maxf(dt,0.))
	var focus := 0. if tier<=0 or _frame._remaining<=0. else .55+.45*smoothstep(2.,10.,_frame._density)
	_frame._clearance=move_toward(_frame._clearance,focus,maxf(dt,0.)*(10.5 if focus>_frame._clearance else 4.8))
	_frame._age = minf(State.BEAT,_frame._age+dt)
	_frame._advance_signals(dt)
	if _frame._counts.has("corrosive_wave"):
		for i in 4:
			if _frame._drips28[i]<1.:_frame._drips28[i]+=dt
	else:
		if _frame._drips28.min()<1.:_frame._drips28.fill(2.)
	_frame._tick_notes(dt)
	_frame._echo_lock=maxf(0.,_frame._echo_lock-dt)
	if not _frame._flashes.is_empty():
		for note in _frame._flashes.keys():
			_frame._flashes[note]+=dt
			if _frame._flashes[note]>.86 or not _frame._counts.has(note):_frame._flashes.erase(note)
	if not _frame._cast.is_empty():
		_frame._cast_age+=dt
		if tier<=0 or _frame._cast_age>=_frame._cast_len:
			_frame.reset_opening()
	if material!=null:_edge_center()
	var prior:=_frame._chapter
	var previous_time:=_frame._time
	_frame._read_action(sprite)
	_gesture_fx._listen(dt,prior,previous_time,tier)
	if _frame._chapter.begins_with("card_") and _frame._chapter!=prior:
		_frame._ripple=0.0
	_frame._ripple+=dt
	_frame._turn_fade = 0.0
	_frame._spot = 0.0
	if _frame._chapter=="card_backflip_star":
		_frame._star_capacity = int(sprite.get_meta("hakimi_star_capacity",2)) if is_instance_valid(sprite) else 2
		_frame._turn_fade = smoothstep(0.012,0.145,_frame._time)*(1.0-smoothstep(0.765,0.93,_frame._time))
		_frame._spot = smoothstep(0.00,0.16,_frame._time)*(1.0-smoothstep(0.65,0.88,_frame._time))
	elif _frame._chapter in ["card_wear_well_laid_plans","card_wear_burst"]:
		_frame._spot = smoothstep(0.0,0.14,_frame._time)*(1.0-smoothstep(1.02,1.43,_frame._time))
	if alpha_changed:
		_frame._refresh_costume(auras)
	visible = tier>0 and (_frame._density>0.005 or _frame._spot>0.003 or not _frame._signals.is_empty() or not _frame._cast.is_empty())
	# The low sweep belongs to the dodge pose, even without the costume.
	# Keep status art, glows and all idle drawing asleep in this path.
	_frame._decanting = (_frame._chapter == "card_brew_haze" and .50 < _frame._time and _frame._time < .97) or \
		(_frame._chapter == "card_brew_deadly_poison" and .125 < _frame._time and _frame._time < .58) or \
		(_frame._chapter == "card_brew_poisoned_stab" and .045 < _frame._time and _frame._time < .48)
	var native_cue := (_frame._chapter == "card_backflip_star" and _frame._spot > .003) or _frame._decanting
	_frame._cue_only = tier == 0 and native_cue
	if native_cue:
		visible = true
	_frame._posed = false
	# Sample moving steel only for the two motifs that ride actual daggers.
	var action_blades := tier>0 and not _frame._cue_only and (_frame._alpha.has("envenom") or _frame._alpha.has("double_damage"))
	if action_blades:
		_frame._holds_edge.fill(false)
	_frame._eyes=Vector2(23,-224)
	if is_instance_valid(sprite) and sprite.has_method("get_skeleton"):
		var face_rig=sprite.call("get_skeleton")
		if is_instance_valid(face_rig):
			_frame._eyes=_frame._bone(face_rig,"eye_r_lid",_frame._eyes)
	if is_instance_valid(_trim):
		# Front motifs share the rear canvas' formation bounds, even at small gaps.
		# Keep the original foreground material for costumes with no new motif.
		var trim_material: Material = material if _frame._motif_front else null
		if _trim.material != trim_material:
			_trim.material = trim_material
		_trim.visible = visible and (not _frame._cue_only or _frame._chapter=="card_backflip_star") and (_frame._motif_front or _frame._on_hand38() or _frame._chart>.004 or _frame._show(2)>.004 or _frame._show(3)>.004 or _frame._lake>.005 or _frame._spot >= .005 or (_frame._chapter=="idle_loop" and _frame._alpha.has(Gesture.DOUBLE)))
		if _trim.visible:
			_trim.queue_redraw()
	if not visible:
		_frame._silk_rest()
		_frame._billow=0.0
		return
	# Only the vial and blade carrier read a family peak.
	for j in range(2,4):
		_frame._major[j]=0
		for id in FAMILIES[j]:
			_frame._major[j]=maxf(_frame._major[j],_frame._weight(id))
	if is_instance_valid(sprite) and sprite.has_method("get_skeleton"):
		var sk = sprite.call("get_skeleton")
		if is_instance_valid(sk):
			_frame._chest = _frame._bone(sk,"chest",Vector2(8,-161))
			_frame._hand = _frame._bone(sk,"hand_l",Vector2(65,-143))
			_frame._other = _frame._bone(sk,"hand_r",Vector2(-16,-191))
			_frame._shoulder = _frame._bone(sk,"arm_r_upper",_frame._shoulder)
			_frame._elbow = _frame._bone(sk,"arm_l_forearm",_frame._elbow)
			_frame._belt = _frame._bone(sk,"hip",_frame._belt)
			_frame._pinbone=_frame._bone(sk,"coat_l_1",_frame._belt+Vector2(-15,-16))
			if _frame._cast in ["accuracy","phantom_blades"] or (_frame._read_blades and _frame._gear_rest()) or action_blades:
				_frame._read_silver(sk,"dagger_l",Vector2(27.,20.),Vector2(146.,110.),0)
				_frame._read_silver(sk,"dagger_r",Vector2(-43.,-17.),Vector2(-191.,-70.),2)
			if _frame._major[2]>.004 and not _frame._packed_party():
				_frame._seat_flask(sk)
			_frame._boot = _frame._bone(sk,"leg_r_foot",_frame._boot)
			_frame._instep = _frame._bone(sk,"leg_l_foot",_frame._instep)
			_frame._near = _frame._bone(sk,"star_orb_left",_frame._near)
			_frame._far = _frame._bone(sk,"star_orb_right",_frame._far)
			_frame._card1 = _frame._bone(sk,"vfx_card_01",_frame._card1)
			_frame._card2 = _frame._bone(sk,"vfx_card_02",_frame._card2)
			if _frame._chapter=="card_backflip_star" and _frame._time>.36 and _frame._time<.805:
				for j in _frame._star_capacity:
					var card = sk.call("find_bone","vfx_card_01" if j==0 else "vfx_card_02")
					_frame._edge_axes[j] = Vector2.ZERO
					if is_instance_valid(card):
						var edge:Vector2 = card.call("local_to_world",Vector2(50,0))
						_frame._edge_axes[j] = edge/3.-(_frame._card1 if j==0 else _frame._card2)
			if _frame._decanting:
				var stab:=_frame._chapter == "card_brew_poisoned_stab"
				var origin = sk.call("find_bone","dagger_l" if stab else "potion_flask_hand")
				if is_instance_valid(origin):
					var p:Vector2 = origin.call("local_to_world",Vector2(26,19) if stab else (Vector2(-4.4,25) if _frame._chapter=="card_brew_deadly_poison" else Vector2.ZERO))
					_frame._flask_lip = p/3.
					if stab:
						var q:Vector2 = origin.call("local_to_world",Vector2(146,110))
						_frame._flask_tip = q/3.
				else:
					_frame._decanting = false
			_frame._posed = true
	_wardrobe._update_chart(dt)
	_frame._follow_shoes(dt)
	queue_redraw()


func _start_signals(values:Dictionary, enabled:bool) -> void:
	if not enabled or values.is_empty():
		_frame._notes.clear()
		_frame._flashes.clear()
		_frame._drips28.fill(2.)
		_frame._tap28=0
		_frame._echo_lock=0.
		_gesture_fx._forget_gesture()
		return
	var queued:={}
	for key in values:
		if int(values[key])<=int(_frame._counts.get(key,0)):
			continue
		var j:=_frame._family(key)
		if j>=0 and not queued.has(j) and not _frame._corresponds(key):
			queued[j]=key
	for j in queued:
		_frame._notes[j]=[0.,false,queued[j],[queued[j]]]
		_frame._last_note=j


func on_benefit(key:String) -> void:
	var j:=_frame._family(key)
	if j<0 or int(_frame._counts.get(key,0))<=0:
		return
	_gesture_fx._hear(key)
	_frame._flashes[key]=0.
	if key=="corrosive_wave":
		_frame._drips28[_frame._tap28]=0.
		_frame._tap28=(_frame._tap28+1)%4
	if key=="serpent_form":
		_frame._fang=(_frame._fang+1)%3
		if _frame._chapter=="idle_loop" and not _gesture_fx._acting.is_empty():_gesture_fx._hunt28=0.
	if _frame._notes.has(j) and _frame._notes[j][1] and float(_frame._notes[j][0])<.18:
		if not key in _frame._notes[j][3]:
			_frame._notes[j][3].append(key)
		return
	_frame._notes[j]=[0.,true,key,[key]]
	_frame._last_note=j

# Keep one card signature. Gameplay confirms the start; snapshot and proc signals
# remain separate even for aliases (Prowess grants two existing attributes).
const OPENINGS := {
	"abrasive":"abrasive","accelerant":"accelerant","accuracy":"accuracy","afterimage":"afterimage",
	"envenom":"envenom","fan_of_knives":"fan_of_knives","footwork":"footwork",
	"infinite_blades":"infinite_blades","master_planner":"master_planner","noxious_fumes":"noxious_fumes",
	"phantom_blades":"phantom_blades","serpent_form":"serpent_form","sneaky":"sneaky",
	"speedster":"speedster","tools_of_the_trade":"tools_of_the_trade","tracking":"tracking",
	"well_laid_plans":"well_laid_plans","wraith_form":"wraith_form","automation":"automation",
	"beacon_of_hope":"beacon_of_hope","calamity":"calamity","entropy":"entropy",
	"eternal_armor":"plating","fasten":"fasten","mayhem":"mayhem","nostalgia":"nostalgia",
	"panache":"panache","prep_time":"prep_time","prowess":"strength",
	"rolling_boulder":"rolling_boulder","stratagem":"stratagem"
}

var _edge_mat:ShaderMaterial


func set_party_layout(rear:float,front:float) -> void:
	_frame._rear=rear
	_frame._ahead=front
	_frame._room=1. if rear<=0. else clampf((rear-104.)/430.,.38,1.)
	if rear<=0. and front<=0.:
		material=null
		return
	if not is_instance_valid(_edge_mat):
		_edge_mat=ShaderMaterial.new()
		_edge_mat.shader=preload("res://gemini_silent/shaders/hakimi_party_edge.gdshader")
	material=_edge_mat
	_edge_mat.set_shader_parameter("bounds",Vector2(-maxf(95.,rear-91.) if rear>0. else -2000.,maxf(95.,front-91.) if front>0. else 2000.))
	_edge_center()


func _edge_center() -> void:
	var tr:=global_transform
	_edge_mat.set_shader_parameter("center",Vector2(tr.origin.x,1./maxf(.001,tr.x.length())))


func _draw() -> void:
	_painter.begin_pass(self, _trim if is_instance_valid(_trim) else null)
	_render_back()
	_painter.end_pass()


func _render_back() -> void:
	# Caches are per costume. Rebuild the index table if many different combinations accumulate.
	if _painter._indices.size()>2048:
		_painter._indices.clear()
	_painter._brush_cursor=0
	if _frame._cue_only:
		if _frame._decanting:_opening_fx._decant()
		elif _frame._chapter == "card_backflip_star":_opening_fx._passage()
		return
	_painter._painting=true
	if _frame._chart>.004:
		if _frame._close_silk>.004 and not _frame._packed_party():_wardrobe._folded_horizon()
		if _frame._close_silk<.996 or _frame._packed_party():
			_wardrobe._textile()
			_wardrobe._depth()
			_wardrobe._moon()
	_wardrobe._shore()
	if _frame._packed_party():
		_wardrobe._party_charms()
	else:
		_wardrobe._sail()
		_wardrobe._border()
		_wardrobe._blades()
		_wardrobe._vial()
	_wardrobe._fleeting()
	_painter._flush_wash()
	_painter._painting=false
	_wardrobe._embroidery()
	if not _frame._packed_party():
		_wardrobe._prescription()
		_wardrobe._hang_flask()
		_wardrobe._guardians()
		if _frame._boat>.005 and _frame._chart>.48:_wardrobe._river()
		_wardrobe._library()
		_wardrobe._footfalls()
	_wardrobe._status_rework(false)
	_wardrobe._echo_notes()
	_opening_fx._opening()
	if _frame._decanting:_opening_fx._decant()
	if _frame._chapter=="card_backflip_star" and _frame._spot>0.0:
		_opening_fx._passage()
	if _frame._spot>0.001:
		_painter._glow(_frame._near,41,Color("edb481"),_frame._spot*.35*smoothstep(61.,89.,_frame._near.distance_to(_frame._eyes)))
		_painter._glow(_frame._far,43,Wardrobe.ICE,_frame._spot*.34*smoothstep(61.,89.,_frame._far.distance_to(_frame._eyes)))


func _dress() -> void:
	_painter.begin_pass(self, _trim if is_instance_valid(_trim) else null)
	_render_front()
	_painter.end_pass()


func _render_front() -> void:
	if not is_instance_valid(_trim):
		return
	if _frame._chapter=="card_backflip_star":
		_opening_fx._picked_stars()
	if _frame._cue_only:
		return
	_wardrobe._shoals_front()
	if _frame._chart>.004 and not _frame._packed_party():_wardrobe._mantle_fold(true)
	_wardrobe._wear_knives()
	_wardrobe._charge_glass()
	if _frame._motif_front:
		_wardrobe._status_rework(true)
	if _frame._on_hand38():_opening_fx._intro38(_trim)
	var watch:=0.0
	if _frame._chapter=="idle_loop":
		watch=clampf(_frame._weight(Gesture.DOUBLE)*1.55,0.0,1.0)*smoothstep(0.0,0.17,_frame._time)
	if watch>0.003:
		# The two existing stars stay armed. Never spawn a second set near the sight.
		for index in 2:
			var p:=_frame._near if index==0 else _frame._far
			var color:=Color("f9cc86") if index==0 else Color("97e6fa")
			var breath:=sin(_frame._clock*4.5+index*1.7)
			_trim.draw_texture_rect(_painter._light,Rect2(p-Vector2(28,28),Vector2(56,56)),false,Color(color,watch*0.24))
			_painter._ink(_trim,6+index,p,34.0+2.5*breath,0.1*breath,watch)
	if _frame._spot<0.005:
		return
	if _frame._chapter=="card_wear_burst" and _frame._posed:
		_opening_fx._charge_pair41()
	var flip:=_frame._chapter=="card_backflip_star"
	for j in 2:
		var loc:=_frame._near if j==0 else _frame._far
		var tint:=Color("ffe0a4") if j==0 else Color("aeeeff")
		var beat:=0.50 if j==0 else 0.79
		if _frame._chapter=="card_wear_well_laid_plans":
			beat=0.76 if j==0 else 0.26
		if flip:
			beat=.386 if j==0 else .497
		var peak:=exp(-pow((_frame._time-beat)/0.155,2.0))
		var val:=_frame._spot*smoothstep(58.,82.,loc.distance_to(_frame._eyes))
		var diam:=42.0+14.0*peak
		if _frame._chapter=="card_wear_well_laid_plans" and j==1:
			diam*=0.81
		if flip and j < _frame._star_capacity:
			val*=smoothstep(beat+.045,beat+.13,_frame._time)+(1.-smoothstep(beat-.165,beat-.062,_frame._time))
			diam*=.93-.34*smoothstep(beat-.012,beat+.023,_frame._time)
		_trim.draw_texture_rect(_painter._light,Rect2(loc-Vector2.ONE*diam,Vector2.ONE*2*diam),false,Color(tint,val*0.29))
		_painter._ink(_trim,6+j,loc,diam,0.14*sin(3.2*_frame._time+j),val)


func attach_rig(sprite: Node, front: Node2D = null) -> void:
	if is_instance_valid(front):
		_trim = Node2D.new()
		_trim.name = "HakimiWornTrim"
		_trim.scale = scale
		_trim.texture_filter = texture_filter
		_trim.visible = false
		_trim.draw.connect(_dress)
		front.add_child(_trim)
	if not is_instance_valid(sprite):
		return
	if sprite.has_signal("before_animation_state_apply") and sprite.has_signal("before_world_transforms_change"):
		sprite.connect("before_animation_state_apply", _restore_pose)
		sprite.connect("before_world_transforms_change", _respond)


func light_costume(material: ShaderMaterial) -> void:
	# These alphas already ease with the director's delta-driven costume clock.
	# Also clear the material on native-only poses at tier 0 or when hidden.
	var phase_live := visible and not _frame._cue_only
	material.set_shader_parameter("wraith_phase",float(_frame._alpha.get("wraith_form",0.0)) if phase_live else 0.0)
	material.set_shader_parameter("intangible_phase",float(_frame._alpha.get("intangible",0.0)) if phase_live else 0.0)
	material.set_shader_parameter("shadowmeld_phase",float(_frame._alpha.get("shadowmeld",0.0)) if phase_live else 0.0)
	material.set_shader_parameter("phase_clock",_frame._clock)
	var heat := _frame._heat() if visible else 0.0
	material.set_shader_parameter("cue_power",heat)
	material.set_shader_parameter("lake_light",_frame._lake if visible else 0.0)
	material.set_shader_parameter("cue_face",_frame._eyes*3.0)
	if heat <= 0.001:
		return
	var source := _frame._chest
	var dest := _frame._hand
	var tint := Wardrobe.GOLD
	match _frame._lead:
		State.PLAN:
			dest = _frame._other
			tint = Wardrobe.ROSE
		Gesture.DOUBLE:
			dest = _frame._chest + Vector2(0,-24)
			tint = Wardrobe.IRIS
		Gesture.ECHO:
			dest = _frame._chest + Vector2(-55,84)
			tint = Wardrobe.ICE
	var flight := smoothstep(0.0,0.42,_frame._age) * (1.0-smoothstep(0.56,1.02,_frame._age))
	material.set_shader_parameter("cue_center",source.lerp(dest,flight)*3.0)
	material.set_shader_parameter("cue_light",Vector3(tint.r,tint.g,tint.b))


func cancel_emphasis() -> void:
	_frame.cancel_emphasis()


func current_lead() -> String:
	return _frame.current_lead()


func reserve_cast_space(seconds:float) -> void:
	_frame.reserve_cast_space(seconds)


func cast_card(card_id:String,ink_fan:bool=false) -> void:
	_opening_fx.cast_card(card_id, ink_fan)


func reset_opening() -> void:
	_frame.reset_opening()


func scabbard_at() -> Vector2:
	return _wardrobe.scabbard_at()


func neutral_card_cast() -> bool:
	return _frame.neutral_card_cast()


func allow_ward_echo() -> bool:
	return _frame.allow_ward_echo()


func ward_at_rest() -> bool:
	return _frame.ward_at_rest()


func _forget_gesture() -> void:
	_gesture_fx._forget_gesture()


func _restore_pose(sprite: Node) -> void:
	_gesture_fx._restore_pose(sprite)


func _respond(sprite: Node) -> void:
	_gesture_fx._respond(sprite, visible)


func spring_wave() -> float:
	return _frame.spring_wave()

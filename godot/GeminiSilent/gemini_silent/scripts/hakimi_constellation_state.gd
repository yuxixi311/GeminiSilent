extends RefCounted

## Per-costume simulation, live rig coordinates, and layout queries.
## The facade lends its immutable catalog once; no scene or drawing dependency.

var parts: Array
var charms: Array
var families: Array
var openings: Dictionary


func _init(catalog_parts: Array, catalog_charms: Array, catalog_families: Array, catalog_openings: Dictionary) -> void:
	parts = catalog_parts
	charms = catalog_charms
	families = catalog_families
	openings = catalog_openings

## A modular costume with silk behind the rig and brooches on live bones.
## Units are nominal combat pixels for a 280 px character, relative to the feet.
const TRACK := "tracking"
const PLAN := "well_laid_plans"
const BEAT := 1.16
var _counts: Dictionary = {}
var _alpha: Dictionary = {}
var _lead := ""
var _age := BEAT
var _clock := 0.0
var _high := true
var _hand := Vector2.ZERO
var _other := Vector2.ZERO
var _wrist_pull := Vector2.ZERO
var _belt := Vector2(0,-134)
var _glass_socket:=Vector2(21.,-140.)
var _vial_scale:=1.
var _flask_clasp:=Vector2(19.,-146.)
var _flask_lean:=0.
var _boot := Vector2(-43,-20)
var _instep := Vector2(36,-28)
var _elbow := Vector2(37,-180)
var _shoulder := Vector2(-7,-199)
var _posed := false
var _density := 0.0

# Ease only the shared trim and spacing in busy combinations. Keep individual
# weights, cues and the low-density arrangement independent of draw order.
var _crowd := 0.0

# These motifs own their silhouette. Keep family and crowd accounting intact,
# but do not borrow the old landscape, its wave, or its pooled strip of water.
const PRIVATE_LANDSCAPE := ["wraith_form","abrasive","sneaky","speedster","master_planner"]
const PRIVATE_SHORE := ["intangible","shadowmeld","double_damage"]
const FRONT_MOTIFS := ["wraith_form","abrasive","burst","fan_of_knives","accuracy","envenom","anticipate","double_damage","accelerant","shadowmeld","master_planner"]
const BLADE_MOTIFS := ["envenom","accuracy","burst","fan_of_knives","double_damage","phantom_blades"]
var _motif_front := false
var _read_blades := false


func cancel_emphasis() -> void:
	_lead = ""
	_age = BEAT


func _bone(skeleton: Object, key: String, fallback: Vector2) -> Vector2:
	var bone = skeleton.call("find_bone", key)
	if is_instance_valid(bone) and bone.has_method("local_to_world"):
		var at: Vector2 = bone.call("local_to_world", Vector2.ZERO)
		return at / 3.0
	return fallback


func _heat() -> float:
	return smoothstep(0.0, 0.18, _age) * (1.0 - smoothstep(0.43, BEAT, _age))


func _flare(id: String) -> float:
	return _heat() if _lead == id else 0.0


func _weight(id: String) -> float:
	var a := float(_alpha.get(id,0.0))
	if a <= 0.005:
		return 0.0
	if _age >= BEAT:
		return a
	# Lift only the new stroke and ease the other strokes back a little.
	return lerpf(a, 1.0, _flare(id)) if _lead == id else a * (1.0 - 0.25 * _heat())


func current_lead() -> String:
	return _lead if _age<BEAT else ""

const INKS := [Color("efc894"),Color("ffd596"),Color("76dac8"),Color("adabff"),Color("96ceef"),Color("f0aec5")]
var _major := PackedFloat32Array([0,0,0,0,0,0,0,0,0])
var _cue_only := false
var _decanting := false
var _star_capacity := 2
var _edge_axes := [Vector2.ZERO, Vector2.ZERO]
var _flask_lip := Vector2.ZERO
var _flask_tip := Vector2.ZERO
var _chapter := ""
var _time := 0.0
var _near := Vector2(-108,-231)
var _far := Vector2(94,-262)
var _turn_fade := 0.0
var _spot := 0.0
var _card1 := Vector2.ZERO
var _card2 := Vector2.ZERO


func _read_action(sprite: Node) -> void:
	_chapter = ""
	_time = 0
	if not is_instance_valid(sprite) or not sprite.has_method("get_animation_state"):
		return
	var state = sprite.call("get_animation_state")
	if not is_instance_valid(state):
		return
	var entry = state.call("get_current",0)
	if not is_instance_valid(entry):
		return
	var clip = entry.call("get_animation")
	if is_instance_valid(clip):
		_chapter = str(clip.call("get_name"))
		_time = float(entry.call("get_track_time"))

# Keep the persistent silhouette and reacting signals. Only competing
# light and foreground fog recede for a short cast, even at a crowded table.
var _clearance := 0.
var _remaining := 0.


func reserve_cast_space(seconds:float) -> void:
	if seconds>0.:
		_remaining=maxf(_remaining,minf(.67,seconds))

var _ripple := 2.0
var _length := 235.0
var _highpoint := 130.0
var _root := Vector2.ZERO
var _chart := 0.0
var _billow := 0.0
var _dusk := 0.0
var _fade := 0.0
var _boat := 0.0
var _lake := 0.0
var _stray := 0.0
const BRIEF := ["helical_dart","corrosive_wave","amnesia","coordinate","fade","anticipate","no_draw","shadowmeld","burst","concoct","covered","intercept","draw_cards_next_turn","energy_next_turn","nightmare","dodge_and_roll","shadow_step","vigor","extra_turn","free_skill","no_block","plating","blur","double_damage","intangible","retain_hand","the_bomb","bullet_time"]
const VARIABLE := ["strength","footwork","the_hunt","the_gambit"]
var _signals: Dictionary = {}
var _cloth := PackedFloat32Array([0,0,0,0,0,0,0,0,0])
var _momentum := PackedFloat32Array([0,0,0,0,0,0,0,0,0])
var _bias := 0.0
var _ship_fill := 0.0
var _box_fill := 0.0
var _glass_fill := 0.0


# One timed cue per short-lived status. A cue is never a prediction of expiry.
func _notice(values: Dictionary, enabled: bool) -> void:
	if not enabled:
		_signals.clear()
		return
	for k in BRIEF:
		var before:=int(_counts.get(k,0))
		var after:=int(values.get(k,0))
		if after>before or (before>0 and after==0):
			_signals[k]=0.001 if after>0 else -0.001


func _advance_signals(dt: float) -> void:
	if _signals.is_empty():
		return
	for key in _signals.keys():
		var t:=float(_signals[key])
		t+=dt*signf(t)
		if t>0.81 or t< -0.56:
			_signals.erase(key)
		else:
			_signals[key]=t


func _silk_rest() -> void:
	_cloth.fill(0.0)
	_momentum.fill(0.0)
	_lake=0.0
	_bias=0.0
	_both=0.
	_ribbon=0.
	_angles.fill(0.)
	_omega.fill(0.)
	_pins.fill(Vector2.ZERO)
	_speeds.fill(Vector2.ZERO)
	_parallax=Vector2.ZERO


# The pin is on the belt. Eight damped masses transfer the motion to the free end.
func _wind(dt: float) -> void:
	_cloth[0]=_root.y+130.0
	var gust:=sin(_clock*1.8)*4.3+sin(_clock*.79)*2.9
	for i in range(1,9):
		var lift:=gust+1.7*sin(_clock*2.72-i*.6)
		var force:=(_cloth[i-1]+lift*.21-_cloth[i])*142.0-_momentum[i]*17.2
		_momentum[i]+=force*dt
		_cloth[i]=clampf(_cloth[i]+dt*_momentum[i],-24.0,24.0)

# Stable alpha totals do not depend on pose, time, spotlight or quality.
# Keep movement, fade, springs and the leading stroke live every frame.
var _goal_rest:=0.0
var _sky_rest:=0.0
var _wave_rest:=0.0
var _sail_rest:=0.0
var _lit_rest:Dictionary={}
var _chart_dirty:=true
var _close_silk:=0.
var _dawn:=0.


func _refresh_costume(auras:Dictionary) -> void:
	var active:=0
	for key in auras:
		var a:=float(auras[key]["alpha"])
		if a>0.005:
			active+=1
			if a!=float(_alpha.get(key,0.0)):
				_recount_costume(auras)
				return
	if active!=_alpha.size():
		_recount_costume(auras)


func _recount_costume(auras:Dictionary) -> void:
	_chart_dirty=true
	_alpha.clear()
	_motif_front = false
	_read_blades = false
	_density = 0.0
	for id in auras:
		var amount := float(auras[id]["alpha"])
		if amount>0.005:
			_density+=amount
			_alpha[id]=amount
			_motif_front = _motif_front or id in FRONT_MOTIFS
			_read_blades = _read_blades or id in BLADE_MOTIFS
	_crowd = smoothstep(4.0,17.0,_density)


func _recount_chart() -> void:
	_chart_dirty=false
	_lit_rest.clear()
	_folios=0.
	_stride=0.
	var strength:=0.0
	var sky:=0.0
	var weight:=0.0
	var landscape:=0.0
	var wave:=0.0
	var sail:=0.0
	_box_fill=0.0
	_glass_fill=0.0
	_ship_fill=0.0
	_stray=0.0
	for k in _alpha:
		var t:=float(_alpha[k])
		_lit_rest[k]=minf(t*1.36,1.0)*(.80 if k in BRIEF else 1.0)
		if k in ["nightmare","draw_cards_next_turn","retain_hand","tools_of_the_trade",PLAN,"free_skill","bullet_time"]:_folios+=t
		if k in ["afterimage","footwork","dodge_and_roll","blur","shadow_step","fade"]:_stride+=t
		if k in PRIVATE_LANDSCAPE:
			continue
		var presence:=t*(0.062 if k in BRIEF else (0.66 if k in VARIABLE else 1.0))
		strength+=presence
		if k in families[0] or k in families[1]:
			sky=maxf(sky,presence)
			weight+=presence
			if k!="footwork" and k!="afterimage" and k!="tools_of_the_trade" and k not in BRIEF:
				landscape=maxf(landscape,t)
			if k in families[1] and k not in PRIVATE_SHORE:
				wave=maxf(wave,t)
		elif k in families[2]:
			_glass_fill+=presence
		elif k in families[3]:
			_box_fill+=presence
		else:
			_ship_fill+=presence
			sail=maxf(sail,t)
			if not k in charms:
				_stray=maxf(_stray,t)
	# Two long-lived benefits already deserve a landscape. Brief ones do
	# not unfold the cloth by themselves. Total width never exceeds the old cap.
	var goal:=.43*smoothstep(.0,1.0,weight)+.22*smoothstep(1.0,2.1,weight)+.35*smoothstep(2.1,12.0,strength)
	if _box_fill>.25 and _glass_fill>.25 and _ship_fill>.25:
		var chorus:=smoothstep(.25,.86,minf(_ship_fill,minf(_box_fill,_glass_fill)))
		sky=maxf(sky,.45*chorus)
		goal=maxf(goal,.42*chorus)
	# Scale the width by the kind of blessing, not simply by the number of keys.
	var duo:=float(_alpha.get("afterimage",0.))+float(_alpha.get("footwork",0.))
	var rest:=landscape
	_close_silk=smoothstep(.04,.69,duo)*(1.-smoothstep(.22,.96,rest))
	_dawn=smoothstep(.75,1.84,duo)
	_goal_rest=goal
	_sky_rest=sky
	_wave_rest=wave
	_sail_rest=maxf(sail,float(_alpha.get("tools_of_the_trade",0.)) if not _packed_party() else 0.)


func _show(idx: int) -> float:
	return minf(_major[idx]*1.48,1.0)*_fade


func _lit(key: String) -> float:
	if not _chart_dirty and _age>=BEAT and _fade==1.0:
		return float(_lit_rest.get(key,0.0))
	var value:=minf(_weight(key)*1.36,1.0)*_fade
	if value == 0.0:
		return 0.0
	if key in BRIEF:
		return value*(.80+.20*_flare(key))
	return value

# A low lens of water beneath the moving cloth. The horizon, reflected folds and
# foreground foam have separate depth. Only the shoe contact passes in front.
var _heel_air := PackedFloat32Array([0.,0.])
var _landing := PackedFloat32Array([1.,1.])
var _support := PackedFloat32Array([1.,1.])


func _follow_shoes(dt:float) -> void:
	for j in 2:
		var leg:=_boot if j==0 else _instep
		var air:=maxf(_turn_fade,1.-smoothstep(-58.,-24.,leg.y))
		if _heel_air[j]>.46 and air<=.46 and _lake>.08:
			_landing[j]=0.
		_heel_air[j]=air
		_support[j]=(1.-air)*(1.-air)
		_landing[j]=minf(1.,_landing[j]+dt*1.76)

const RIBBON_UV := Rect2(3,726,1530,264)
var _pins := PackedVector2Array([Vector2.ZERO,Vector2.ZERO])
var _speeds := PackedVector2Array([Vector2.ZERO,Vector2.ZERO])
var _angles := PackedFloat32Array([0.0,0.0])
var _omega := PackedFloat32Array([0.0,0.0])
var _parallax := Vector2.ZERO
var _silk_end := Vector2.ZERO
var _silk_tip := Vector2.ZERO
var _silk_sag := 0.0
var _loop0 := 0.0
var _loop1 := 0.0
var _ribbon := 0.0
var _both := 0.0
var _case_fold := 0.
var _band_size := 35.
var _basil := 0.0
var _air := 0.0

# A change of count weaves outwards. An actual game event returns from
# the matching carrier. Keep at most one leading sweep per family.
var _notes: Dictionary = {}
var _last_note:=-1


func _family(k:String) -> int:
	for j in families.size():
		if k in families[j]:
			return j
	return -1


func _tick_notes(dt:float) -> void:
	if _notes.is_empty():
		return
	for j in _notes.keys():
		var e:Array=_notes[j]
		e[0]+=dt/(.77 if e[1] else 1.07)
		if float(e[0])>=1. or not _counts.has(e[2]):
			_notes.erase(j)


func _accent(j:int) -> float:
	if not _notes.has(j):
		return 0.
	var t:=float(_notes[j][0])
	return smoothstep(.00,.21,t)*(1.-smoothstep(.38,.87,t))

var _cast:=""
var _cast_age:=10.
var _cast_len:=.69
var _reprise:=false
var _rear:=0.
var _ahead:=0.
var _room:=1.


func _corresponds(key:String) -> bool:
	if _cast.is_empty():return false
	return openings[_cast]==key or (_cast=="prowess" and key=="footwork") or (_cast=="wraith_form" and key=="intangible")


func reset_opening() -> void:
	_cast=""
	_cast_age=10.


# The icon follows its carrier late in the cue. Keep the largest silhouettes
# left of the live eye line, then let the existing party edge mask trim the back.
func _opening_anchor(point:Vector2,z:float) -> Vector2:
	if _packed_party():return point
	var limit:=minf(-102.,_eyes.x-61.-83.*z)
	return Vector2(minf(point.x,limit),point.y)


func _on_hand38() -> bool:
	return _cast=="master_planner" or _cast=="infinite_blades" or _cast=="accuracy" or _cast=="phantom_blades" or _cast=="tools_of_the_trade"


# When the party closes up, carry the three pendants on the free end
# of the sash. Keep the mask and the draw order behind the live rig.
func _packed_party() -> bool:
	return _rear>0. and _rear<243.


func _side_span() -> float:
	return 1. if _ahead<=0. else smoothstep(189.,359.,_ahead)


# Keep a complete silhouette: the side mask cannot fit three pendants
# if the next ally is close. The overhead arrangement stays above the ears.
func _packed_above() -> bool:
	return _ahead>0. and _ahead<344.


func _pendant(j:int) -> Vector2:
	var above:=_packed_above()
	var swing:=Vector2(sin(_clock*2.3+.6*j)*2.7,cos(_clock*1.97-.4*j)*2.7)+((_root-Vector2(-8,-130))*.12).limit_length(4.)
	if j==2:
		var motion:=(Vector2(-5.,24.).rotated(_angles[1])-Vector2(-5.,24.))
		return (Vector2(41.,-347.) if above else Vector2(212.,-70.))+swing+motion*(.44 if above else .78)
	if j==3:
		return (Vector2(-37.,-322.) if above else Vector2(122.,-76.))+swing
	return (Vector2(2.,-397.) if above else Vector2(186.,-146.))+swing


# Both standing loops can carry equipment. Keep the low-health pose
# out of the separate idle reaction scheduler and its body offsets.
func _gear_rest() -> bool:
	return _chapter=="idle_loop" or _chapter=="low_health_loop"


# The native flask bone supplies the clasp. A hem-length bound is stable
# as the knee passes under it. The reacting bottle never steers the leg.
func _seat_flask(sk:Object) -> void:
	var peg:=_bone(sk,"potion_flask_hip",_belt+Vector2(19.,-12.))
	_flask_clasp=peg+Vector2(.8,3.2)
	if not _gear_rest():
		_glass_socket=peg+Vector2(-.31,8.46)
		return
	var knee:=_bone(sk,"leg_l_shin",_belt+Vector2(32.,53.))
	var sway:=clampf(.53*_angles[1],-.115,.115)
	var reach:=clampf(knee.x-_flask_clasp.x+18.,29.,40.)
	_flask_lean=-.43+.46*sway+.021*sin(2.13*_clock)
	_glass_socket=_flask_clasp+Vector2(reach-14.*sway,49.-.18*(reach-29.)+.88*_basil)


func _flask_opacity() -> float:
	if _packed_party() or not _gear_rest():return 0.
	return _case_fold*_show(2)*smoothstep(.0,.11,_time)

var _chest := Vector2.ZERO
var _eyes := Vector2.ZERO
var _trace_gesture:=OS.get_environment("GS_PRISM_TRACE")=="1"


func neutral_card_cast() -> bool:
	return _cast in ["automation","beacon_of_hope","calamity","entropy","eternal_armor","fasten","mayhem","nostalgia","panache","prep_time","prowess","rolling_boulder","stratagem"]

const SURGE:=preload("res://gemini_silent/vfx_hd/vfx_hd_04_poison_nebula_wave.png")
var _pinbone:=Vector2(-15.,-150.)
var _flashes:Dictionary={}
var _drips28:=[2.,2.,2.,2.]
var _tap28:=0
var _steel:=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var _holds_edge:=[false,false]


func _answer(key:String) -> float:
	if not _flashes.has(key):return 0.
	var u:=float(_flashes[key])
	return smoothstep(0.,.092,u)*(1.-smoothstep(.17,.68,u))


func _herald(key:String) -> float:
	return maxf(_flare(key),_answer(key))


func _read_silver(sk:Object,key:String,base:Vector2,tip:Vector2,i:int) -> void:
	var grip=sk.call("find_slot",key)
	_holds_edge[i>>1]=is_instance_valid(grip) and is_instance_valid(grip.call("get_attachment"))
	var bone=sk.call("find_bone",key)
	if is_instance_valid(bone):
		_steel[i]=bone.call("local_to_world",base)/3.
		_steel[i+1]=bone.call("local_to_world",tip)/3.
	else:
		_holds_edge[i>>1]=false


func _tincture(k:String) -> float:
	return clampf(_lit(k)*1.24,0.,1.)


func _g24_origin() -> Vector2:
	if _gear_rest() and _show(2)>.01:
		return _flask_clasp
	# The uncharged flask stays on its original belt, with no extra bottle.
	return _belt+Vector2(20.,-6.)

var _fang:=0
var _folios:=0.
var _stride:=0.
var _echo_lock:=0.


func spring_wave() -> float:
	return sin(_clock*1.3)


func allow_ward_echo() -> bool:
	if _echo_lock>.0 or _packed_party() or _turn_fade>.05 or _spot>.02 or not _counts.has("afterimage"):
		return false
	_echo_lock=.40
	return true


func ward_at_rest() -> bool:
	return _chapter=="idle_loop" and _cast.is_empty() and not _packed_party() and _counts.has("afterimage") and _alpha.has("afterimage")

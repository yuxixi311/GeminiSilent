extends Node2D

## A modular costume with silk behind the rig and brooches on live bones.
## Units are nominal combat pixels for a 280 px character, relative to the feet.
const TRACK := "tracking"
const PLAN := "well_laid_plans"
const DOUBLE := "burst"
const ECHO := "blur"
const PARTS := ["burst","tracking","well_laid_plans","blur","serpent_form","wraith_form","anticipate","abrasive","noxious_fumes","corrosive_wave","envenom","accelerant","infinite_blades","phantom_blades","fan_of_knives","accuracy","the_hunt","footwork","dodge_and_roll","sneaky","speedster","shadow_step","double_damage","tools_of_the_trade","master_planner","retain_hand","energy_next_turn","draw_cards_next_turn","free_skill","no_draw","nightmare","afterimage","shadowmeld","intangible","bullet_time"]
const GOLD := Color("ffbe69")
const PEARL := Color("fff0cb")
const ICE := Color("8ce9f7")
const IRIS := Color("a9a0fc")
const ROSE := Color("ecabe7")
const INK := Color("353158")
const BEAT := 1.16

var _counts: Dictionary = {}
var _alpha: Dictionary = {}
var _lead := ""
var _age := BEAT
var _clock := 0.0
var _high := true
var _light: GradientTexture2D
var _hand := Vector2.ZERO
var _other := Vector2.ZERO
var _wrist_pull := Vector2.ZERO


var _trim: Node2D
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
const CHARMS := ["automation","beacon_of_hope","calamity","entropy","plating","fasten","intercept","mayhem","nostalgia","panache","no_block","prep_time","vigor","strength","rolling_boulder","stratagem","the_bomb","the_gambit","helical_dart","extra_turn","amnesia","disintegration","mind_rot","sloth","waste_away","concoct","fade","covered","coordinate"]
func _init() -> void:
	scale = Vector2.ONE * 3.0
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false
	_light = GradientTexture2D.new()
	_light.width = 96
	_light.height = 96
	_light.fill = GradientTexture2D.FILL_RADIAL
	_light.fill_from = Vector2(0.5, 0.5)
	_light.fill_to = Vector2(1.0, 0.5)
	var falloff := Gradient.new()
	falloff.offsets = PackedFloat32Array([0, 0.14, 0.4, 0.72, 1])
	falloff.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0.74), Color(1,1,1,0.29), Color(1,1,1,0.05), Color(1,1,1,0)])
	_light.gradient = falloff
	_prepare_wash()
	_prepare_disks()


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


# Submit adjacent brushes and glows as a single triangle list in painter order.
# The top-left 96x96 texels reproduce _light. The last corner is opaque white for
# vertex-coloured geometry. The transparent gap isolates both under linear filtering.
var _wash:GradientTexture2D
var _painting:=false
var _wet_points:=PackedVector2Array()
var _wet_colors:=PackedColorArray()
var _wet_uv:=PackedVector2Array()
var _wet_tri:=PackedInt32Array()
var _solid_uv:Array[PackedVector2Array]=[]
var _brush_cursor:=0
const _GLOW_REGION:=96.0/145.0
const _GLOW_UV:=[Vector2.ZERO,Vector2(_GLOW_REGION,0),Vector2(0,_GLOW_REGION),Vector2.ONE*_GLOW_REGION]

func _prepare_wash() -> void:
	_wash=GradientTexture2D.new()
	_wash.width=145
	_wash.height=145
	_wash.fill=GradientTexture2D.FILL_RADIAL
	_wash.fill_from=Vector2(47.5,47.5)/144.
	_wash.fill_to=Vector2(142.5,47.5)/144.
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0,.07,.20,.36,.5,.73,.74,1])
	ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.74),Color(1,1,1,.29),Color(1,1,1,.05),Color(1,1,1,0),Color(1,1,1,0),Color.WHITE,Color.WHITE])
	_wash.gradient=ramp
	for n in 14:
		var solid:=PackedVector2Array()
		solid.resize((n+1)*4)
		solid.fill(Vector2(.96,.96))
		_solid_uv.append(solid)

func _flush_wash(canvas:RID=RID()) -> void:
	if _wet_points.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(canvas if canvas.is_valid() else get_canvas_item(),_wet_tri,_wet_points,_wet_colors,_wet_uv,PackedInt32Array(),PackedFloat32Array(),_wash.get_rid())
	_wet_points.clear()
	_wet_colors.clear()
	_wet_uv.clear()
	_wet_tri.clear()

# Small filled lights use the Godot 4.5.1 64-segment disk and 1.25-unit
# feather. Reuse the inner edge and unit directions across all of them.
# Preserve the source order in the existing indexed brush batch.
var _ring:=PackedVector2Array()
var _light_core:=PackedColorArray()
var _light_edge:=PackedColorArray()
var _light_uv:=PackedVector2Array()
var _disk_indices:Dictionary={}

func _prepare_disks() -> void:
	var step:=Vector2(TAU/64.,0).x
	for i in 65:
		var angle:=Vector2(step*i,0).x
		_ring.append(Vector2(cos(angle),sin(angle)))
	_light_core.resize(66)
	_light_edge.resize(65)
	_light_uv.resize(131)
	_light_uv.fill(Vector2(.96,.96))

func _disk_index(first:int) -> PackedInt32Array:
	if _disk_indices.has(first):
		return _disk_indices[first]
	var faces:=PackedInt32Array()
	faces.resize(576)
	for j in 64:
		var i:=first+1+j
		var k:=j*3
		faces[k]=first
		faces[k+1]=i
		faces[k+2]=i+1
		var v:=192+j*6
		faces[v]=i
		faces[v+1]=i+65
		faces[v+2]=i+1
		faces[v+3]=i+1
		faces[v+4]=i+65
		faces[v+5]=i+66
	if _disk_indices.size()>=512:
		_disk_indices.clear()
	_disk_indices[first]=faces
	return faces

func _disk(center:Vector2,radius:float,tint:Color) -> void:
	_wet_tri.append_array(_disk_index(_wet_points.size()))
	_wet_points.append(center)
	var r:=Vector2(radius,0).x
	var edge:=r+1.25*minf(r,1.) if r<.5 else r+1.25
	_wet_points.append_array(Transform2D(0.,Vector2(r,r),0.,center)*_ring)
	_wet_points.append_array(Transform2D(0.,Vector2(edge,edge),0.,center)*_ring)
	_light_core.fill(tint)
	_light_edge.fill(Color(tint,0.))
	_wet_colors.append_array(_light_core)
	_wet_colors.append_array(_light_edge)
	_wet_uv.append_array(_light_uv)

func _wash_light(p:Vector2,r:float,tint:Color) -> void:
	var first:=_wet_points.size()
	_wet_tri.append_array(_grid_index(1,1,first))
	_wet_points.append(p-Vector2(r,r))
	_wet_points.append(p+Vector2(r,-r))
	_wet_points.append(p+Vector2(-r,r))
	_wet_points.append(p+Vector2(r,r))
	for i in 4:
		_wet_colors.append(tint)
		_wet_uv.append(_GLOW_UV[i])

# Cache geometry in local space only when the exact relative control points,
# width and subdivision match. Colour is independently invalidated by each fade.
class _Brush:
	var _ctrl:=Vector2.ZERO
	var _end:=Vector2.ZERO
	var _width:=0.
	var _steps:=-1
	var _a:=Color.TRANSPARENT
	var _b:=Color.TRANSPARENT
	var _strength:=-1.
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()

	func update(ctrl:Vector2,tip:Vector2,width:float,c1:Color,c2:Color,opacity:float,count:int) -> void:
		var geometry:=_steps!=count or ctrl!=_ctrl or tip!=_end or width!=_width
		var shade:=_steps!=count or _a!=c1 or _b!=c2 or opacity!=_strength
		if not geometry and not shade:
			return
		if count!=_steps:
			points.resize((count+1)*4)
			colors.resize((count+1)*4)
			_steps=count
		_ctrl=ctrl
		_end=tip
		_width=width
		_a=c1
		_b=c2
		_strength=opacity
		for i in range(count+1):
			var u:=float(i)/count
			var a:=maxf(0.,sin(u*PI))
			var j:=4*i
			if geometry:
				var de:=ctrl*u
				var df:=ctrl.lerp(tip,u)
				var p:=de.lerp(df,u)
				var side:=(df-de).orthogonal().normalized()
				var w:=.2+width*a*(1.33-u*.66)
				var fringe:=side*(w+1.3)
				points[j]=p-fringe
				points[j+1]=p-side*w*.58
				points[j+2]=p+side*w*.38
				points[j+3]=p+fringe
			if shade:
				var col:=c1.lerp(c2,u)
				colors[j]=Color(col,0)
				colors[j+1]=Color(col,opacity*sqrt(a))
				colors[j+2]=Color(col,opacity*a)
				colors[j+3]=Color(col,0)

var _brushes:Array[_Brush]=[]
func _wash_stroke(start:Vector2,ctrl:Vector2,tip:Vector2,width:float,c1:Color,c2:Color,opacity:float,count:int) -> void:
	if _brush_cursor>=_brushes.size():
		_brushes.append(_Brush.new())
	var brush:=_brushes[_brush_cursor]
	_brush_cursor+=1
	brush.update(ctrl-start,tip-start,width,c1,c2,opacity,count)
	_wet_tri.append_array(_grid_index(count,3,_wet_points.size()))
	_wet_points.append_array(Transform2D(0.,start)*brush.points)
	_wet_uv.append_array(_solid_uv[count])
	_wet_colors.append_array(brush.colors)

func _glow(p: Vector2, radius: float, color: Color, opacity: float) -> void:
	if _painting and not _wet_points.is_empty():
		_wash_light(p,radius,Color(color,opacity))
		return
	draw_texture_rect(_light, Rect2(p - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, Color(color, opacity))


func _star(p: Vector2, r: float, tint: Color, power: float, tilt := 0.0) -> void:
	if r < 0.35 or power < 0.005:
		return
	var v := Vector2.UP.rotated(tilt) * r
	var u := v.orthogonal() * 0.8
	_glow(p, r * 2.5, tint, 0.53 * power)
	var pts := PackedVector2Array([p+v, p+(v+u)*0.21, p+u, p+(u-v)*0.21, p-v, p-(u+v)*0.21, p-u, p+(v-u)*0.21])
	if not _wet_points.is_empty(): _flush_wash()
	draw_colored_polygon(pts, Color(tint.lerp(PEARL, 0.32), power))
	if not _wet_points.is_empty(): _flush_wash()
	draw_line(p-v*0.55, p+v*0.55, Color(PEARL, power), maxf(0.8, r*0.17), true)


## A tapered quadratic brush with translucent shoulders. One triangle list per
## brush, no additive white outlines, no tessellation of self-crossing polygons.
var _indices:Dictionary={}
func _grid_index(cols:int,rows:int,first:int=0) -> PackedInt32Array:
	var hash_key:=first*65536+cols*256+rows
	if _indices.has(hash_key):
		return _indices[hash_key]
	var tri:=PackedInt32Array()
	tri.resize(6*cols*rows)
	var cursor:=0
	for i in cols:
		for j in rows:
			var k:=first+i*(rows+1)+j
			var h:=k+rows+1
			tri[cursor]=k
			tri[cursor+1]=k+1
			tri[cursor+2]=h
			tri[cursor+3]=h
			tri[cursor+4]=k+1
			tri[cursor+5]=h+1
			cursor+=6
	_indices[hash_key]=tri
	return tri

func _stroke(start: Vector2, ctrl: Vector2, end: Vector2, width: float, c1: Color, c2: Color, opacity: float) -> void:
	if opacity<=.002:
		return
	var count:=clampi(int((start.distance_to(ctrl)+ctrl.distance_to(end))*.082)+3,4,13 if _high else 7)
	if _painting:
		_wash_stroke(start,ctrl,end,width,c1,c2,opacity,count)
		return
	var pts:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=_grid_index(count,3)
	pts.resize((count+1)*4)
	colors.resize(pts.size())
	for i in range(count+1):
		var u:=float(i)/count
		var de:=start.lerp(ctrl,u)
		var df:=ctrl.lerp(end,u)
		var p:=de.lerp(df,u)
		var side:=(df-de).orthogonal().normalized()
		var a:=maxf(0.,sin(u*PI))
		var w:=.2+width*a*(1.33-u*.66)
		var col:=c1.lerp(c2,u)
		var j:=4*i
		var fringe:=side*(w+1.3)
		pts[j]=p-fringe
		pts[j+1]=p-side*w*.58
		pts[j+2]=p+side*w*.38
		pts[j+3]=p+fringe
		colors[j]=Color(col,0)
		colors[j+1]=Color(col,opacity*sqrt(a))
		colors[j+2]=Color(col,opacity*a)
		colors[j+3]=Color(col,0)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,pts,colors)


func current_lead() -> String:
	return _lead if _age<BEAT else ""


func observe(amounts: Dictionary, enabled: bool) -> void:
	var winner := ""
	for id in PARTS + CHARMS + amounts.keys():
		if int(amounts.get(id,0))>int(_counts.get(id,0)):
			winner = str(id)
			break
	_start_signals(amounts,enabled)
	_notice(amounts,enabled)
	_counts = amounts.duplicate()
	# Expired status effects cannot start or sustain a pose.
	if not _acting.is_empty() and int(_counts.get(_acting,0))<=0:
		_forget_gesture()
	elif not _signals_now.is_empty():
		for key in _signals_now.keys():
			if int(_counts.get(key,0))<=0:
				_signals_now.erase(key)
		_ensemble=_signals_now.size()>1
		if not _pending.is_empty() and not _signals_now.has(_pending):
			_pending=""
			for key in _signals_now:
				if _pending.is_empty() or RANK.find(key)>RANK.find(_pending):
					_pending=key
	if not enabled:
		cancel_emphasis()
	elif not winner.is_empty():
		_lead = winner
		_age = 0.0
	elif not _counts.has(_lead):
		cancel_emphasis()

const MANTLE := preload("res://gemini_silent/vfx_hd/vfx_hd_11_refractive_prism_cloak.png")
const FOG := preload("res://gemini_silent/vfx_hd/vfx_hd_10_toxic_fog_plume.png")
const GAZE := preload("res://gemini_silent/vfx_hd/vfx_hd_15c_sneaky_eyes.png")
const DROPLET := preload("res://gemini_silent/vfx_hd/vfx_hd_13b_accelerant_drop.png")
func _stamp(canvas: Node2D, tex: Texture2D, point: Vector2, size: Vector2, rot: float, strength: float, tint := Color.WHITE) -> void:
	if strength <= 0.004:
		return
	canvas.draw_set_transform(point,rot,Vector2(signf(size.x),signf(size.y)))
	size = size.abs()
	canvas.draw_texture_rect(tex,Rect2(-size/2.0,size),false,Color(tint,minf(1.0,strength)))
	canvas.draw_set_transform(Vector2.ZERO)



# One illuminated manuscript. A status is a mark on a carrier, not an extra object.
const FOLIO := preload("res://gemini_silent/vfx_hd/hakimi_star_folio.png")
const FAMILIES := [["tracking", "well_laid_plans", "burst", "the_hunt", "anticipate", "energy_next_turn", "free_skill", "master_planner", "nightmare", "tools_of_the_trade", "no_draw", "draw_cards_next_turn", "bullet_time"], ["blur", "afterimage", "footwork", "shadow_step", "sneaky", "speedster", "shadowmeld", "intangible", "wraith_form", "serpent_form", "dodge_and_roll", "abrasive", "double_damage", "retain_hand"], ["envenom", "accelerant", "concoct", "corrosive_wave", "noxious_fumes"], ["infinite_blades", "phantom_blades", "fan_of_knives", "accuracy", "helical_dart"], ["automation", "prep_time", "stratagem", "nostalgia", "entropy"], ["plating", "fasten", "intercept", "covered", "beacon_of_hope"], ["vigor", "panache", "calamity", "strength", "rolling_boulder"], ["coordinate", "mayhem", "the_bomb", "the_gambit", "no_block", "extra_turn"], ["amnesia", "disintegration", "mind_rot", "sloth", "waste_away", "fade"]]

const INKS := [Color("efc894"),Color("ffd596"),Color("76dac8"),Color("adabff"),Color("96ceef"),Color("f0aec5")]
const REGIONS := [Rect2(8,24,411,380),Rect2(439,31,395,355),Rect2(869,38,362,356),Rect2(8,451,399,319),Rect2(413,434,421,361),Rect2(858,435,374,361),Rect2(26,833,387,387),Rect2(444,833,367,387),Rect2(865,831,348,370)]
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


func advance(dt: float, clock: float, auras: Dictionary, tier: int, sprite: Node, alpha_changed:=true) -> void:
	_clock = clock
	_high = tier >= 2
	_remaining=maxf(0.,_remaining-maxf(dt,0.))
	var focus := 0. if tier<=0 or _remaining<=0. else .55+.45*smoothstep(2.,10.,_density)
	_clearance=move_toward(_clearance,focus,maxf(dt,0.)*(10.5 if focus>_clearance else 4.8))
	_age = minf(BEAT,_age+dt)
	_advance_signals(dt)
	if _counts.has("corrosive_wave"):
		for i in 4:
			if _drips28[i]<1.:_drips28[i]+=dt
	else:
		if _drips28.min()<1.:_drips28.fill(2.)
	_tick_notes(dt)
	_echo_lock=maxf(0.,_echo_lock-dt)
	if not _flashes.is_empty():
		for note in _flashes.keys():
			_flashes[note]+=dt
			if _flashes[note]>.86 or not _counts.has(note):_flashes.erase(note)
	if not _cast.is_empty():
		_cast_age+=dt
		if tier<=0 or _cast_age>=_cast_len:
			reset_opening()
	if material!=null:_edge_center()
	var prior:=_chapter
	var previous_time:=_time
	_read_action(sprite)
	_listen(dt,prior,previous_time,tier)
	if _chapter.begins_with("card_") and _chapter!=prior:
		_ripple=0.0
	_ripple+=dt
	_turn_fade = 0.0
	_spot = 0.0
	if _chapter=="card_backflip_star":
		_star_capacity = int(sprite.get_meta("hakimi_star_capacity",2)) if is_instance_valid(sprite) else 2
		_turn_fade = smoothstep(0.012,0.145,_time)*(1.0-smoothstep(0.765,0.93,_time))
		_spot = smoothstep(0.00,0.16,_time)*(1.0-smoothstep(0.65,0.88,_time))
	elif _chapter in ["card_wear_well_laid_plans","card_wear_burst"]:
		_spot = smoothstep(0.0,0.14,_time)*(1.0-smoothstep(1.02,1.43,_time))
	if alpha_changed:
		_refresh_costume(auras)
	visible = tier>0 and (_density>0.005 or _spot>0.003 or not _signals.is_empty() or not _cast.is_empty())
	# The low sweep belongs to the dodge pose, even without the costume.
	# Keep status art, glows and all idle drawing asleep in this path.
	_decanting = (_chapter == "card_brew_haze" and .50 < _time and _time < .97) or \
		(_chapter == "card_brew_deadly_poison" and .125 < _time and _time < .58) or \
		(_chapter == "card_brew_poisoned_stab" and .045 < _time and _time < .48)
	var native_cue := (_chapter == "card_backflip_star" and _spot > .003) or _decanting
	_cue_only = tier == 0 and native_cue
	if native_cue:
		visible = true
	_posed = false
	_eyes=Vector2(23,-224)
	if is_instance_valid(sprite) and sprite.has_method("get_skeleton"):
		var face_rig=sprite.call("get_skeleton")
		if is_instance_valid(face_rig):
			_eyes=_bone(face_rig,"eye_r_lid",_eyes)
	if is_instance_valid(_trim):
		_trim.visible = visible and (not _cue_only or _chapter=="card_backflip_star") and (_on_hand38() or _chart>.004 or _show(2)>.004 or _show(3)>.004 or _lake>.005 or _spot >= .005 or (_chapter=="idle_loop" and _alpha.has(DOUBLE)))
		if _trim.visible:
			_trim.queue_redraw()
	if not visible:
		_silk_rest()
		_billow=0.0
		return
	# Only the vial and blade carrier read a family peak.
	for j in range(2,4):
		_major[j]=0
		for id in FAMILIES[j]:
			_major[j]=maxf(_major[j],_weight(id))
	if is_instance_valid(sprite) and sprite.has_method("get_skeleton"):
		var sk = sprite.call("get_skeleton")
		if is_instance_valid(sk):
			_chest = _bone(sk,"chest",Vector2(8,-161))
			_hand = _bone(sk,"hand_l",Vector2(65,-143))
			_other = _bone(sk,"hand_r",Vector2(-16,-191))
			_shoulder = _bone(sk,"arm_r_upper",_shoulder)
			_elbow = _bone(sk,"arm_l_forearm",_elbow)
			_belt = _bone(sk,"hip",_belt)
			_pinbone=_bone(sk,"coat_l_1",_belt+Vector2(-15,-16))
			if _cast in ["accuracy","phantom_blades"] or ((_alpha.has("envenom") or _alpha.has("accuracy")) and _gear_rest()):
				_read_silver(sk,"dagger_l",Vector2(27.,20.),Vector2(146.,110.),0)
				_read_silver(sk,"dagger_r",Vector2(-43.,-17.),Vector2(-191.,-70.),2)
			if _major[2]>.004 and not _packed_party():
				_seat_flask(sk)
			_boot = _bone(sk,"leg_r_foot",_boot)
			_instep = _bone(sk,"leg_l_foot",_instep)
			_near = _bone(sk,"star_orb_left",_near)
			_far = _bone(sk,"star_orb_right",_far)
			_card1 = _bone(sk,"vfx_card_01",_card1)
			_card2 = _bone(sk,"vfx_card_02",_card2)
			if _chapter=="card_backflip_star" and _time>.36 and _time<.805:
				for j in _star_capacity:
					var card = sk.call("find_bone","vfx_card_01" if j==0 else "vfx_card_02")
					_edge_axes[j] = Vector2.ZERO
					if is_instance_valid(card):
						var edge:Vector2 = card.call("local_to_world",Vector2(50,0))
						_edge_axes[j] = edge/3.-(_card1 if j==0 else _card2)
			if _decanting:
				var stab:=_chapter == "card_brew_poisoned_stab"
				var origin = sk.call("find_bone","dagger_l" if stab else "potion_flask_hand")
				if is_instance_valid(origin):
					var p:Vector2 = origin.call("local_to_world",Vector2(26,19) if stab else (Vector2(-4.4,25) if _chapter=="card_brew_deadly_poison" else Vector2.ZERO))
					_flask_lip = p/3.
					if stab:
						var q:Vector2 = origin.call("local_to_world",Vector2(146,110))
						_flask_tip = q/3.
				else:
					_decanting = false
			_posed = true
	_update_chart(dt)
	_follow_shoes(dt)
	queue_redraw()

func _ink(node: Node2D,cell: int,center: Vector2,diam: float,tilt: float,opacity: float,tint:=Color.WHITE) -> void:
	if opacity<0.005:
		return
	var uv: Rect2=REGIONS[cell]
	var dims:=uv.size*(diam/maxf(uv.size.x,uv.size.y))
	node.draw_set_transform(center,tilt)
	node.draw_texture_rect_region(FOLIO,Rect2(-dims*0.5,dims),uv,Color(tint,minf(1.0,opacity)))
	node.draw_set_transform(Vector2.ZERO)

# Four physical surfaces share one wind field. The combat snapshot owns lifetime.
const NIGHT := preload("res://gemini_silent/vfx_hd/hakimi_mantle.png")
const HARBOR := preload("res://gemini_silent/vfx_hd/hakimi_harbor.png")
const EMERALD := Color("74e8d2")
const SAIL := Rect2(157,523,565,460)
const FLASK := Rect2(866,522,444,477)
const LAKE := Rect2(6,699,1520,273)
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

const VOYAGE := preload("res://gemini_silent/vfx_hd/hakimi_voyage.png")
const BRIEF := ["helical_dart","corrosive_wave","amnesia","coordinate","fade","anticipate","no_draw","shadowmeld","burst","concoct","covered","intercept","draw_cards_next_turn","energy_next_turn","nightmare","dodge_and_roll","shadow_step","vigor","extra_turn","free_skill","no_block","plating","blur","double_damage","intangible","retain_hand","the_bomb","bullet_time"]
const VARIABLE := ["strength","footwork","the_hunt","the_gambit"]
const LACE := Color("f4c997")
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
	_density = 0.0
	for id in auras:
		var amount := float(auras[id]["alpha"])
		if amount>0.005:
			_density+=amount
			_alpha[id]=amount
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
		if k in ["nightmare","draw_cards_next_turn","retain_hand","tools_of_the_trade",PLAN,"free_skill","master_planner","bullet_time"]:_folios+=t
		if k in ["afterimage","footwork","dodge_and_roll","blur","shadowmeld","shadow_step","double_damage","anticipate","fade","intangible"]:_stride+=t
		var presence:=t*(0.062 if k in BRIEF else (0.66 if k in VARIABLE else 1.0))
		strength+=presence
		if k in FAMILIES[0] or k in FAMILIES[1]:
			sky=maxf(sky,presence)
			weight+=presence
			if k!="footwork" and k!="afterimage" and k!="tools_of_the_trade" and k not in BRIEF:
				landscape=maxf(landscape,t)
			if k in FAMILIES[1]:
				wave=maxf(wave,t)
		elif k in FAMILIES[2]:
			_glass_fill+=presence
		elif k in FAMILIES[3]:
			_box_fill+=presence
		else:
			_ship_fill+=presence
			sail=maxf(sail,t)
			if not k in CHARMS:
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

func _update_chart(delta: float) -> void:
	_root = Vector2(-8,-130)+(_belt-Vector2(0,-134)).clamp(Vector2(-43,-50),Vector2(45,26))*.79
	var dt:=minf(delta,.045)
	_wind(dt)
	_fade = (1.0-0.30*_spot)*(1.0-.67*_turn_fade)
	if _chart_dirty:
		_recount_chart()
	var goal:=_goal_rest
	var sky:=_sky_rest
	var wave:=_wave_rest
	var sail:=_sail_rest
	_billow=lerpf(_billow,goal,1.0-exp(-dt*4.6))
	_dusk=_billow*(1.0 if _high else .86)
	_chart=smoothstep(.08,.58,sky)*_fade
	_boat=minf(1.0,sail*1.5)*_fade
	_length=minf(lerpf(234.+186.*_dusk,176.+45.*_dawn,_close_silk),426.*_room)
	_highpoint=lerpf(100.+211.*_dusk,68.+26.*_dawn,_close_silk)
	_lake=maxf(_chart*smoothstep(.45,1.,_dusk),wave*.78*_fade)*(1.-_close_silk*(.87-.2*_dawn))
	_bias=lerpf(_bias,_dusk,1.0-exp(-dt*3.1))
	_rig(dt)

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

func _land(u: float,v: float) -> Vector2:
	var d:=1.0-u
	var index:=clampi(int(d*8),0,7)
	var displacement:=lerpf(_cloth[index],_cloth[index+1],d*8-index)-_cloth[0]
	var free:=smoothstep(.06,.98,d)
	var rip:=free*(sin(2.14*_clock+u*8.5+v*2.4)*4.55+displacement*.83)
	var rise:=lerpf(-13.0,-27.0,_dusk)*d
	var wave:=exp(-pow((u-.51)/.183,2.0))
	rise-=wave*(21.0+_dusk*27.0)*(1.0-smoothstep(.36,.84,v))*(.57+_boat*.43)
	var crease:=sin(_clock*1.71+v*6.3+u*6.4)*free
	var lip:=smoothstep(.67,.99,v)
	var pinned:=smoothstep(.0,.55,d)
	var height:=(v-.50)*_highpoint*(.62+.38*pinned)
	var reach:=-d*_length+free*(crease*5.6+sin(_clock*1.18+v*7.1)*4.8)
	# The hem has its own drag. The shoreline is lower than the cloth pin.
	var y:=height+rise+rip+sin(4.05*d)*9.0+lip*_bias*5.0
	return _root+Vector2(reach,_cowl(d,v,y))

# A low, pleated train, opening only once it has cleared the hair and tail.
# Keep the scene marks attached to the very same deformed cloth as the sky.
func _cowl(d:float,v:float,y:float) -> float:
	var width:=clampf(_length,190.,430.)
	var travel:=d*width
	var blend:=smoothstep(58.,159.,travel)
	var fall:=smoothstep(0.,130.,travel)
	var seam:=-16.+fall*12.+4.*_air*fall
	return lerpf(seam+(v-.48)*(14.+98.*fall),y,blend)

func _tex(uv: Rect2, center: Vector2, size: Vector2, tilt: float, value: float, tone:=Color.WHITE) -> void:
	if value<0.005:
		return
	if not _wet_points.is_empty(): _flush_wash()
	draw_set_transform(center,tilt)
	draw_texture_rect_region(HARBOR if uv==LAKE else VOYAGE,Rect2(-0.5*size,size),uv,Color(tone,value))
	draw_set_transform(Vector2.ZERO)

# Same surface as _land. A column shares its drift, anchor and falloff.
# The UV grid depends only on the existing quality tier.
var _cloth_uv:=PackedVector2Array()
var _heights:=PackedFloat64Array()
var _lifts:=PackedFloat64Array()
var _shades:=PackedFloat64Array()
var _lips:=PackedFloat64Array()
var _shine:=PackedFloat64Array()

func _prepare_weave(cols:int,rows:int) -> void:
	_cloth_uv.clear()
	_heights.clear()
	_lifts.clear()
	_shades.clear()
	_lips.clear()
	_shine.clear()
	for j in range(rows+1):
		var v:=float(j)/rows
		_heights.append(v)
		_lifts.append(smoothstep(.58,1.0,v))
		_shades.append(.91+.06*smoothstep(.3,.62,v))
		_lips.append(smoothstep(.67,.99,v))
		_shine.append(1.0-smoothstep(.36,.84,v))
	for i in range(cols+1):
		for v in _heights:
			_cloth_uv.append(Vector2(float(i)/cols,v))

func _textile() -> void:
	var pts:=PackedVector2Array()
	var colors:=PackedColorArray()
	var count:=13 if _high else 9
	var rows:=4 if _high else 3
	var indices:=_grid_index(count,rows)
	var dim:=(count+1)*(rows+1)
	if _cloth_uv.size()!=dim:
		_prepare_weave(count,rows)
	pts.resize(dim)
	colors.resize(dim)
	for j in range(rows+1):_row_rip[j]=sin(_clock*1.18+_heights[j]*7.1)*4.8
	var alpha:=_chart*(1.-.07*_lit("shadowmeld"))*(1.-_close_silk if not _packed_party() else 1.)
	var cursor:=0
	for i in range(count+1):
		var u:=float(i)/count
		var phase:=7.0*u+_clock*1.71
		var d:=1.0-u
		var index:=clampi(int(d*8),0,7)
		var displacement:=lerpf(_cloth[index],_cloth[index+1],d*8-index)-_cloth[0]
		var free:=smoothstep(.06,.98,d)
		var base_y:=lerpf(-13.0,-27.0,_dusk)*d
		var wave:=exp(-pow((u-.51)/.183,2.0))*(21.0+_dusk*27.0)
		var lift_base:=.13*sin(phase-2.8)
		var loose:=smoothstep(.03,.96,d)
		var dimming:=.06*smoothstep(.49,.88,u)
		var pinned:=.62+.38*smoothstep(.0,.55,d)
		var fall:=sin(4.05*d)*9.0
		var tide:=2.14*_clock+u*8.5
		var travel:=d*clampf(_length,190.,430.)
		var ramp:=smoothstep(0.,130.,travel)
		var shoulder:=-16.+ramp*12.+4.*_air*ramp
		var connect:=smoothstep(58.,159.,travel)
		for j in range(rows+1):
			var v:=_heights[j]
			var crease:=sin(phase+v*5.9)*.081+sin(phase*1.52-v*6.6)*.043
			var light:=1.10+loose*crease-dimming
			var lift:=lift_base*_lifts[j]
			var shade:=_shades[j]
			colors[cursor]=Color((light+lift)*shade,light*.99*shade,1.01*light*shade,alpha)
			var rip:=free*(sin(tide+v*2.4)*4.55+displacement*.83)
			var rise:=base_y-wave*_shine[j]*(.57+_boat*.43)
			var curl:=sin(_clock*1.71+v*6.3+u*6.4)*free
			var height:=(v-.50)*_highpoint*pinned
			var reach:=-d*_length+free*(curl*5.6+_row_rip[j])
			var y:=height+rise+rip+fall+_lips[j]*_bias*5.0
			pts[cursor]=_root+Vector2(reach,lerpf(shoulder+(v-.48)*(14.+98.*ramp),y,connect))
			cursor+=1
	if not _wet_points.is_empty(): _flush_wash()
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,pts,colors,_cloth_uv,PackedInt32Array(),PackedFloat32Array(),NIGHT.get_rid())
	if not _packed_party():_mantle_fold(false)

func _crescent() -> Vector2:
	return _land(.133,.442)+Vector2(1.,11.)*_show(3)+Vector2(-19.,-3.)*_lit("serpent_form")

# A moving crescent is a uniformly scaled silhouette. Triangulate once.
var _moon_points:=PackedVector2Array()
var _moon_faces:=PackedInt32Array()
func _cut_moon() -> void:
	for i in 25:
		var a:=lerpf(-1.6,-5.62,float(i)/24.0)
		_moon_points.append(Vector2(cos(a),sin(a)))
	for i in 17:
		var t:=float(i+1)/19.0
		_moon_points.append(_moon_points[24].bezier_interpolate(Vector2(-.38,1.05),Vector2(-.97,-.35),_moon_points[0],t))
	_moon_faces=Geometry2D.triangulate_polygon(_moon_points)

# The sky is a folded route map. When the valley fills, keep the chart above its western ridge.
func _plot25(amount:float) -> void:
	var gold:=_herald(PLAN)
	var keep:=_answer(PLAN)
	var occupied:=smoothstep(.01,.69,_lit("serpent_form"))
	var rhythm:=sin(_clock*1.35)
	var centre:=_land(.364,.39)+Vector2(-3.,-6.)
	var summit:=_land(.145,.212)
	summit.y=minf(summit.y,-254.+_cloth[7]*.32)-14.*minf(1.,_room*1.19)
	summit.x=minf(summit.x,-305.)*minf(1.,_room*1.19)
	centre=centre.lerp(summit,occupied)
	var z:=(1.-.25*occupied-.06*_crowd+.09*gold)*clampf(_room*1.7,.68,1.)
	var swing:=-.087+.026*rhythm
	var size:=115.*z
	var point:=centre+Vector2(0.,11.*z)
	var hue:=Color("f7dfab")
	var pulse:=fposmod(_clock*.22,1.)
	_glow(centre,size*.74,Color("776bd7"),.39*amount)
	_ink(self,0,point,size*(.91+.19*keep),swing,amount*(.81+.16*gold),Color("ddd7ff"))
	var last:=Vector2.ZERO
	for j in 4:
		var d:=j/3.
		var xx:=lerpf(-60.,57.,d)*z
		var dur:=absf(d-.5)*2.
		var yy:=(-8.+(-14. if j%2 else 5.)+sin(_clock*1.63+float(j))*(2.+gold*2.))*z
		var loc:=centre+Vector2(xx*(1.-.23*keep),yy-10.*keep*dur).rotated(swing)
		if j>0:
			var travel:=fposmod(pulse*3.,1.)
			var shine:=floori(pulse*3.)==j-1
			var mid:=last.lerp(loc,.5)+Vector2(0.,3.*z)
			_stroke(last,mid,loc,1.74*z,PEARL,GOLD,amount*.95)
			if shine:
				var spark:=last.bezier_interpolate(last.lerp(mid,.67),loc.lerp(mid,.67),loc,travel)
				_glow(spark,10.*z,PEARL,.76*amount)
				_disk(spark,1.7*z,Color(PEARL,amount))
		if not _wet_points.is_empty():_flush_wash()
		var tip:=(1. if j in [0,3] else .65)+.34*gold
		_ink(self,6,loc,(19.+5.*rhythm)*z*tip,swing,amount,hue)
		last=loc
	if keep>.005:
		_ink(self,8,point-Vector2(-9.,keep*19.),43.*z,swing+keep*.11,keep*amount)

func _moon() -> void:
	var cen:=_crescent()
	if _packed_party():
		cen=_pendant(4)+(Vector2(-37.,-10.) if _packed_above() else Vector2(-29.,-42.)*lerpf(.42,1.,_side_span()))
	var r:=13.+_dusk*5.3+_flare(TRACK)*3.5
	var opacity:=_lit(TRACK)
	var quiet := _clearance*(1.-_herald(TRACK))
	opacity*=1.-.29*quiet
	if not _packed_party():
		# Keep the crescent on the upper hem, away from the planner's pages.
		var occupied := maxf(_lit(PLAN),_lit("master_planner"))
		cen+=Vector2(-7.,-17.)*occupied
		r*=1.-.16*occupied
	if opacity>0.005:
		_glow(cen,r*2.1,GOLD,opacity*.33*(1.-.41*quiet))
		if _moon_points.is_empty():
			_cut_moon()
		var disk:=Transform2D(0.,Vector2(r,r),0.,cen)*_moon_points
		if not _wet_points.is_empty(): _flush_wash()
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),_moon_faces,disk,PackedColorArray([Color(PEARL,opacity)]))
		_stroke(cen+Vector2(-r,0),cen+Vector2(-r*0.7,r),cen+Vector2(r*0.68,r*.65),1.9,GOLD,PEARL,opacity*.92)
	var p:=_lit(PLAN)*(.82+.18*_herald(PLAN))
	if p > 0.0 and not _packed_party():
		_plot25(minf(1.,p*1.25))
	elif p > 0.0:
		var points:=[_land(.221,.397),_land(.305,.364),_land(.376,.457),_land(.486,.435)]
		if _lit("serpent_form")>.03 and not _packed_party():
			points=[_land(.086,.37),_land(.147,.271),_land(.201,.298),_land(.255,.239)]
		if _packed_party():
			var base:=cen+Vector2(6.,-20.)
			var zoom:=lerpf(.72,1.,_side_span())
			points=[base,base+Vector2(29.,-22.)*zoom,base+Vector2(51.,-11.)*zoom,base+Vector2(76.,-42.)*zoom]
		if _packed_party() and _packed_above():
			# The line bends with the keepsake. Avoid the upper HUD, even at the apex.
			points=[cen+Vector2(6.,-18.),cen+Vector2(28.,-28.),cen+Vector2(47.,-20.),cen+Vector2(72.,-33.)]
		var last:Vector2=points[0]
		for i in points.size():
			var pos:Vector2=points[i]
			if i>0:
				if not _wet_points.is_empty(): _flush_wash()
				draw_line(last,pos,Color(PEARL,p*.95),2.19,true)
			var pulse:=pow(maxf(0,cos(_age*6.0-i*.8)),6)*_flare(PLAN)
			_glow(pos,10.0+5*pulse,GOLD,p*.46)
			_disk(pos,3.68+float(pulse)*2.5,Color(PEARL,p))
			last=pos
	# Each secondary power illuminates a distinct feature in the valley or sky.
	var sites:=[Vector2(.248,.606),Vector2(.366,.532),Vector2(.167,.32),Vector2(.22,.284),Vector2(.13,.552),Vector2(.307,.634),Vector2(.291,.245),Vector2(.41,.638),Vector2(.452,.547)]
	for j in sites.size():
		var key:String=FAMILIES[0][j+3]
		var power:=0.0 if key in ["energy_next_turn","tools_of_the_trade"] else _lit(key)*(1.-.65*_crowd)
		if power<.004:
			continue
		var v:Vector2=sites[j]
		var at:=_land(v.x,v.y)
		var col:= [GOLD,ROSE,ICE,PEARL][j%4] as Color
		_glow(at,16,col,power*.42)
		if j%3==0:
			_star(at,4.9,col,power,0.13*sin(_clock))
		elif j%3==1:
			_stroke(at+Vector2(-14,-4),at+Vector2(-5,2),at+Vector2(9,-1),1.75,col,PEARL,power)
		else:
			_disk(at,2.3,Color(col,power))
			_disk(at+Vector2(-7,3),1.3,Color(col,power*.86))
	var pen:=_lit("bullet_time")
	if pen>0:
		_stroke(_land(.21,.687),_land(.32,.66),_land(.363,.7),2.8,ROSE,PEARL,pen)
	if _dusk>0.01:
		var alpha:=_chart*_dusk
		# Distant moving stardust follows a band, never a halo around the head.
		for j in (6 if _high else 3):
			var u:=0.068+0.49*fposmod(j*0.38196+0.032*_clock,1)
			var v:=.28+.27*u+.095*sin(3.1*j+_clock*0.45)
			var a:=alpha*(.41+.38*cos(_clock*1.6+2.8*j))
			var pt:=_land(u,v)
			_disk(pt,1.42 if j%3==0 else .85,Color(PEARL,a))
			if j%5==1:
				_glow(pt,9.5,ROSE,0.45*a)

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

# R21. The 96 px radial ink tile has the same falloff as _light.
# Insets remain inline with the other wet marks, in original painter order.
func _reflected_light(at:Vector2,radius:Vector2,tint:Color) -> void:
	_wet_tri.append_array(_grid_index(1,1,_wet_points.size()))
	_wet_points.append(at-radius)
	_wet_points.append(at+Vector2(radius.x,-radius.y))
	_wet_points.append(at+Vector2(-radius.x,radius.y))
	_wet_points.append(at+radius)
	for i in 4:
		_wet_colors.append(tint)
		_wet_uv.append(_GLOW_UV[i])

# Row terms are invariant across the grid and change only at a tier switch.
var _lip_uv:=PackedVector2Array()
var _sea_warp_axis:=PackedFloat64Array()
var _sea_alpha:=PackedFloat64Array()
var _sea_v:=PackedFloat64Array()
var _sea_t:=PackedFloat64Array()
var _sea_sin:=PackedFloat64Array()
var _sea_soft:=PackedFloat64Array()
var _sea_band:=PackedColorArray()
var _sea_swell:=PackedFloat64Array()
var _sea_edge:=PackedFloat64Array()
var _sea_bulge:=PackedFloat64Array()
var _sea_silk:=PackedFloat64Array()

func _prepare_tide(cols:int,rows:int) -> void:
	_sea_edge.resize(cols+1)
	_sea_bulge.resize(cols+1)
	_sea_silk.resize(cols+1)
	for i in range(cols+1):
		var u:=float(i)/cols
		_sea_edge[i]=smoothstep(.015,.235,minf(u,1.-u))
		_sea_bulge[i]=sqrt(maxf(0.,1.-pow(2.*u-1.,2.)))
		_sea_silk[i]=exp(-pow((u-.24)/.23,2.))
	_sea_v.resize(rows+1)
	_sea_t.resize(rows+1)
	_sea_sin.resize(rows+1)
	_sea_soft.resize(rows+1)
	_sea_band.resize(rows+1)
	_sea_swell.resize(rows+1)
	_sea_alpha.resize(rows+1)
	_sea_warp_axis.resize((cols+1)*(rows+1))
	for j in range(rows+1):
		var v:=float(j)/rows
		_sea_v[j]=v
		_sea_t[j]=v*v*.46+v*.54
		_sea_sin[j]=sin(PI*v)
		_sea_soft[j]=smoothstep(.0,.22,v)*(1.-smoothstep(.69,1.,v))
		_sea_alpha[j]=_sea_soft[j]*(.81+.15*_sea_t[j])
		for i in range(cols+1):_sea_warp_axis[i*(rows+1)+j]=(float(i)/cols-.5)*(v-.58)*58.
		var c:=Color("433661").lerp(Color("e1c6e4"),smoothstep(.19,.74,v))
		_sea_band[j]=c.lerp(Color("6a527e"),smoothstep(.71,.99,v)*.61)

func _tide_surface(reach:float) -> void:
	var cols:=12 if _high else 9
	var rows:=5 if _high else 4
	var n:=(cols+1)*(rows+1)
	var xy:=PackedVector2Array()
	var tint:=PackedColorArray()
	var uv:=PackedVector2Array()
	xy.resize(n)
	tint.resize(n)
	uv.resize(n)
	var atlas:=Vector2(HARBOR.get_size())
	var base_uv:=LAKE.position/atlas
	var factor:=LAKE.size/atlas
	var hue:=Color("9b86b9")
	var glint:=_clock*1.41
	if _sea_v.size()!=rows+1:_prepare_tide(cols,rows)
	for j in range(rows+1):
		_sea_swell[j]=sin(_sea_v[j]*14.+glint)
	var free:=.6+.4*_dusk
	var extent:=reach+148.
	var idx:=0
	for i in range(cols+1):
		var u:=float(i)/cols
		var bulge:=_sea_bulge[i]
		var edge:=_sea_edge[i]*_lake
		var x:=-reach+u*extent
		var ridges:=sin(u*13.-glint)*3.+cos(u*20.+1.6*glint)*1.76
		var drift:=3.1*sin(u*12.+glint*1.11)
		var back:=-13.-(53.+26.*_dusk)*bulge+free*ridges
		var near:=-10.+bulge*20.+ridges*.52
		var silk:=_sea_silk[i]
		back-=silk*18.*free
		for j in range(rows+1):
			var v:=_sea_v[j]
			var t:=_sea_t[j]
			var wave:=sin(v*28.+8.*u+glint*1.27)
			var delta:=_sea_swell[j]+1.22*wave
			var xx:=x+_sea_warp_axis[idx]+delta*(2.6+v)
			var y:=lerpf(back,near,t)+_sea_sin[j]*(wave*3.+drift)
			xy[idx]=Vector2(xx,y)
			var refraction:=Vector2(clampf(u+delta*.009,.004,.995),clampf(v+sin(v*19.+glint+u*9.)*.024,.005,.991))
			uv[idx]=base_uv+refraction*factor
			var c:=_sea_band[j].lerp(hue,.24+.10*wave)
			tint[idx]=Color(c,edge*_sea_alpha[j])
			idx+=1
	if not _wet_points.is_empty():_flush_wash()
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),_grid_index(cols,rows),xy,tint,uv,PackedInt32Array(),PackedFloat32Array(),HARBOR.get_rid())

# Split the reflection into brush marks. The bright side travels up the crest;
# the dark side recedes into the fabric. No horizontal cut at either end.
func _sea_fold(a:Vector2,b:Vector2,c:Vector2,w:float,k:float,warm:bool) -> void:
	if k<.004:return
	var shade:=Color("433558")
	var mid:=Color("a66cb5") if warm else Color("8273c8")
	var edge:=Color("ffd2a3") if warm else Color("b6deff")
	var down:=Vector2(0.,w*.46)
	_stroke(a+down,b+down*1.46,c+down,w*1.13,Color("352449"),shade,.71*k)
	_stroke(a,b,c,w,Color("5c4f91"),mid,.79*k)
	_stroke(a,b-down*.76,c,w*.46,mid,Color("c1a8e4"),.71*k)
	_stroke(a,b-down*1.43,c,maxf(1.44,w*.135),edge,mid,.87*k)

func _shore() -> void:
	if _lake<=.18 or _close_silk>.9:return
	var reach:=lerpf(minf(159.,412.*_room),_length*.93,_chart)
	var sw:=_clock*1.5
	var lift:=3.*sin(sw)
	var dim:=_lake*(.63+.32*_dusk)
	if not _wet_points.is_empty():_flush_wash()
	draw_texture_rect(_light,Rect2(-reach-22.,-29.,reach+145.,48.),false,Color("1b142b",.73*_lake))
	_tide_surface(reach)
	# Water is the continuation of the lower hem. Keep the centre clear for the valley.
	if _chart>.08:
		var end:=_land(.13,.89)
		var seam:=Vector2(clampf(end.x,-reach+23.,-81.),clampf(end.y,-90.,-33.))
		_sea_fold(seam,Vector2(-reach-11.,-9.+lift),Vector2(-.50*reach,-14.),9.6,dim*.72,true)
		var path:=_crescent()
		var gleam:=dim*_lit(TRACK)
		if gleam>.05:
			for i in 4:
				var p:=Vector2(path.x+12.*i+sin(sw+i)*7.,-31.+8.*i)
				var r:=Vector2(3.+3.1*i,.5)
				_stroke(p-r,p+Vector2(-1,1.7),p+r,2.-.28*i,GOLD,ROSE,gleam*(.64-.09*i))
	for j in 2:
		var leg:=_boot if j==0 else _instep
		var at:=Vector2(clampf(leg.x,-115.,114.),-4.2 if j==0 else -9.3)
		var support:=_support[j]
		var power:=_lake*support
		var pulse:=sin(_landing[j]*PI)
		_reflected_light(at,Vector2(49.,12.),Color("1b142f",_lake*(.26+.59*support)))
		if power<.03:continue
		var length:=Vector2(26.+6.*sin(sw+j)+pulse*21.,0.)
		_stroke(at-length,at+Vector2(0.,8.+4.*pulse),at+length,2.2,ROSE,PEARL,power*.66)
		if pulse>.08:
			_stroke(at-length,at-Vector2(0.,14.+11.*pulse),at+length,2.8,ICE,IRIS,power*pulse)
	# Reflections are short horizontal brushstrokes, not a stack of rings.
	for j in 14:
		var a:=_lit(FAMILIES[1][j])
		if a<.005 or j==1 or j==2:continue
		var x:=-.67*reach+float(j)*(reach*.62+65.)/13.
		var y:=-6.-(j%4)*5.+sin(_clock*1.7+j)*1.45
		var p:=Vector2(x,y)
		var hue:=ICE if j%3==0 else (ROSE if j%3==1 else GOLD)
		_stroke(p-Vector2(11.,0.),p+Vector2(4,2.),p+Vector2(21.,-1.),1.87,hue,PEARL,.57*a*dim)

# Cut the paper back out of its atlas. Keep the two sails hinged to the keel.
# UVs and seams follow the actual hand-painted folds of the old illustration.
const _PAPER25:=[Vector2(27,347),Vector2(159,366),Vector2(310,350),Vector2(416,434),Vector2(130,443),Vector2(543,296),Vector2(210,299),Vector2(62,334),Vector2(305,29),Vector2(323,346),Vector2(315,97),Vector2(347,268),Vector2(415,289),Vector2(502,300),Vector2(182,343)]
const _PAPER_FACES := [Vector3i(0,1,4),Vector3i(1,2,4),Vector3i(2,3,4),Vector3i(2,5,3),
	Vector3i(0,14,1),Vector3i(14,6,1),Vector3i(1,6,2),Vector3i(6,7,8),Vector3i(6,8,2),Vector3i(9,11,12),
	Vector3i(10,11,12),Vector3i(10,12,13),Vector3i(9,12,13),Vector3i(9,13,5)]

var _voyage_uv25:=PackedVector2Array()
var _voyage_ix25:=PackedInt32Array()
func _paper25(pos:Vector2,span:float,roll:float,alpha:float,turn:float) -> void:
	if not _wet_points.is_empty():_flush_wash()
	var normalized:=PackedVector2Array(_PAPER25)
	# Left edge of sail and the two facets of the prow are cut separately.
	if _voyage_uv25.is_empty():
		for p in _PAPER25:_voyage_uv25.append((SAIL.position+p)/Vector2(VOYAGE.get_size()))
		for k in _PAPER_FACES:_voyage_ix25.append_array(PackedInt32Array([k.x,k.y,k.z]))
	# The hull rocks as a unit. The two page-shaped sails open in opposite directions.
	var scale0:=span/538.
	var wind:=sin(_clock*1.8)*.5
	var pigment:=PackedColorArray()
	for n in normalized.size():
		var at:=normalized[n]
		if n==8:at+=Vector2(-18.-41.*turn+13.*wind,-31.-21.*turn)
		if n==10:at+=Vector2(9.+25.*turn,-8.+12.*turn)
		if n==12:at+=Vector2(14.+12.*wind,3.)
		if n==7:at+=Vector2(-15.*turn,7.*wind)
		if n==3 or n==4:at.y+=9.
		normalized[n]=pos+((at-Vector2(288.,255.))*scale0).rotated(roll)
		var c:=Color("d0adcb") if n in [3,4] else Color("fff3e6")
		if n==8 or n==10:c=Color(1.18,1.13,1.13)
		pigment.append(Color(c,alpha))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),_voyage_ix25,normalized,pigment,_voyage_uv25,PackedInt32Array(),PackedFloat32Array(),VOYAGE.get_rid())
	var mast:=normalized[8].lerp(normalized[2],.55)-Vector2(46.*scale0,0.)
	draw_line(normalized[8],normalized[2],Color("fbd598",alpha*.91),1.13,true)
	draw_polyline(PackedVector2Array([normalized[0],normalized[1],normalized[2],normalized[5]]),Color("ffdc98",alpha*.97),1.38,true)
	_ink(self,6,mast,span*(.23+.12*turn),roll,alpha)
	var rim:=pos+Vector2(2.,span*.343)
	_glow(rim,span*.27,Color("eab588"),alpha*.34)
	for i in 3:
		var sway:=sin(_clock*1.6+i*.7)*4.
		var v:=rim+Vector2(sway,3.2*i)
		draw_line(v-Vector2(13.-3.*i,-.4),v+Vector2(12.-2.*i,.2),Color("ffdbb0",alpha*(.63-.165*i)),1.4,true)

func _distant_boat() -> Vector2:
	var tools:=_lit("tools_of_the_trade")
	var drift:=Vector2(sin(_clock*.74)*5.,2.2*sin(_clock*1.35))
	var water:=_land(.311,.749)+drift
	if _close_silk>.01:
		var bank:=_pinbone+Vector2(-162.-25.*_dawn,38.+5.*sin(_clock*1.62+3.73))+drift
		water=water.lerp(bank,_close_silk)
	return water-Vector2(tools*6.+18.*tools*_lit("serpent_form"),5.*_herald("tools_of_the_trade")-12.*tools*_lit("serpent_form"))

func _river() -> void:
	var pos:=_distant_boat()
	var tools:=_lit("tools_of_the_trade")
	var turn:=_herald("tools_of_the_trade")
	var tip:=_accent(4)
	for j in range(5,9):tip=maxf(tip,_accent(j))
	tip=maxf(tip,turn)
	var span:=(76.+24.*tools+16.*tip)*(1.-_crowd*.21-.19*_close_silk)
	var a:=_boat*(.95+.05*tip)
	var keel:=pos+Vector2(-2.,span*.30)
	var roll:=.031+sin(1.23*_clock)*.07
	_tex(LAKE,keel,Vector2(span*1.88,span*.43),-.04,a*.76,Color("c8bafa"))
	_stroke(keel-Vector2(span*.88,5.),keel+Vector2(0.,8.),keel+Vector2(span*.54,-4.),1.9,IRIS,PEARL,a*.8)
	_glow(pos+Vector2(-4.,-7.),span*.51,Color("f6b77a"),.31*tools*a)
	_paper25(pos,span,roll,a,turn)
	for i in range(4,9):
		var rest:=(i-4)*4.5
		for j in FAMILIES[i].size():
			var k:String=FAMILIES[i][j]
			var vel:=_lit(k)
			if vel<.003:continue
			var loc:=keel+Vector2(11.+j*8.-4.*i+rest*2.,rest*.66+sin(_clock*1.3+j)*2.1-1.)
			var c:=GOLD if i==6 else (IRIS if i==8 else ROSE)
			_stroke(loc-Vector2(3,1),loc,loc+Vector2(6.,-.7),1.8,c,PEARL,vel*(.23+.51*tip))





func _sail() -> void:
	var a:=_boat
	if _chart>.48 and not _packed_party():return
	if a<=0.005:
		return
	var drift:=Vector2(7.5*sin(.86*_clock),.59*_cloth[5]+1.8*sin(1.8*_clock+.51))
	var co:=Vector2(maxf(-172.-39.*_dusk,-315.*_room),-217.-42.*_dusk-21.*(1.-_room))+drift-_parallax*.42
	var keel:=co+Vector2(-4,20+5*_dusk)
	var span:=(83.0+11.0*_dusk)*(.74+.26*smoothstep(.14,.77,_ship_fill))
	var white:=Color("ffecf7")
	# A current of silver wash under the keel. Break before the tail.
	var crest:=keel+Vector2(-9,2+2*sin(_clock*1.87))
	var wake:=keel+Vector2(-54,7.5)
	var sea:=Vector2(127+_dusk*61,17+_dusk*9)
	_tex(LAKE,keel+Vector2(-12,4),sea,-.090+sin(_clock*.91)*.04,a*.60,Color("cfdefc"))
	_stroke(crest+Vector2(46,-8),crest+Vector2(5,16),wake,2.9,PEARL,IRIS,a*.93)
	_stroke(wake-Vector2(35,17),wake+Vector2(-6,3),crest,2.7,IRIS,ICE,a*.68)
	var spill:=_land(.59,.386) if _chart>.01 else co+Vector2(42,39)
	_stroke(crest+Vector2(6,1),keel+Vector2(41,-7),spill,4.3,Color("c2a5fa"),IRIS,a*.53)
	_stroke(crest+Vector2(5,5),keel+Vector2(34,-5),spill+Vector2(-22,4),1.46,PEARL,ROSE,a*.68)
	for n in 8:
		var z:=fposmod(.13*n+.19*_clock,1)
		var splash:=crest+Vector2(-110*z,-7*sin(PI*z)+3.0*sin(30.0*z))
		_disk(splash,.84+.61*sin(z*PI),Color(white,a*(1.0-z)))
	_glow(co,span*.80,Color("d8b5ff"),a*.26)
	_tex(SAIL,co,Vector2(span,span*.81),.04+sin(1.23*_clock)*.066,a,Color("f8e6ef"))
	# Five constellations in the lee of the sail.
	for j in 5:
		var cur:=co+Vector2(-span*.54-9*j,-5-3.9*j+3.2*sin(_clock+j))
		var p:=_lit(FAMILIES[4][j])
		if p>.004:
			_star(cur,5.9+j*.34,white,p,-.25)
			_stroke(cur,cur+Vector2(14,-3),co+Vector2(-18,-1),1.35,white,IRIS,p*.78)
		var plate:=_lit(FAMILIES[5][j])
		if plate>.004:
			var start:=keel+Vector2((j-2)*10,7-1.3*pow(j-1,2))
			_stroke(start-Vector2(6,2),start+Vector2(0,3),start+Vector2(6,-2),2.75,ICE,PEARL,plate)
			_glow(start,9.4,ICE,.44*plate)
		var lamp:=_lit(FAMILIES[6][j])
		if lamp>.004:
			var spark:=co+Vector2(2+10*j, -span*.33+3.9*j+1.8*sin(.9*_clock+2*j))
			_glow(spark,11.4,GOLD,.58*lamp)
			_disk(spark,3.45,Color(PEARL,lamp))
	for j in 6:
		var gust:=_lit(FAMILIES[7][j])
		if gust>.004:
			var end:=keel+Vector2(28+9*j,-7-j*4)
			if FAMILIES[7][j]=="no_block":
				_stroke(keel+Vector2(-26,11),keel+Vector2(-9,21),keel+Vector2(14,15),2.28,Color("63337e"),Color("cc77b1"),gust)
			else:
				_stroke(end+Vector2(-43,-36-2.3*j),end+Vector2(-27,-4+2*sin(_clock+j)),end,1.36,IRIS,Color("ffc9ab"),gust*.85)
		var ink:=_lit(FAMILIES[8][j])
		if ink>.004:
			var center:=keel+Vector2(-74+9*j,5+j*1.65+sin(_clock*1.35+j)*2.0)
			_stroke(center+Vector2(-8,0),center+Vector2(1,6),center+Vector2(11,1),2.14,Color("53296b"),Color("bc7bb4"),ink)
	if _stray>.004:
		_star(keel-Vector2(53,2),5.5,white,_stray*_fade)

# Coordinates in costume space. The brooches are points on the same curved
# silk strip that is drawn. The springs use the change in support velocity.
const RIDGE := preload("res://gemini_silent/vfx_hd/hakimi_viaduct.png")
const BRIDGE_UV := Rect2(3,24,1530,431)
const CLOUD_UV := Rect2(3,475,1530,214)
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

func _hem(u:float) -> Vector2:
	var edge:=_silk_end.lerp(_silk_tip,u)
	var slope:=sin(u*PI)
	edge.y+=slope*(11.0*sin(7.1*u+1.38+_clock*.91)-7.0*cos(4.1*u))
	edge.y+=slope*(_silk_sag+6.0*cos(6.0*u+_clock*1.7))+u*_cloth[6]*.65
	return edge

func _fastener(u:float) -> Vector2:
	# Follow the painted lower lip of the near fold (UV runs right to left).
	if _show(3)>.004:
		return _pleat(u)+Vector2(0,-6.+3.*_dusk)
	var thickness:=sin(u*PI)
	var v:=.32+.51*exp(-pow((u-.54)*5.7,2.0))+.06*thickness
	return _hem(u)+Vector2(0,(v-.5)*_band_size)

func _rig(dt:float) -> void:
	var deep:=minf(_dusk*1.6,1.0)
	var tension:=minf(dt*8.4,1.)
	_parallax=_parallax.lerp((_chest-Vector2(7,-178)).clamp(Vector2(-55,-44),Vector2(55,40))*.52+Vector2(9.7*sin(_clock*.91),4.3*cos(_clock*1.49)),tension)
	_air=sin(.81*_clock)
	_basil=cos(1.33*_clock)
	var box:=_show(3)
	var vial:=_show(2)
	_ribbon=maxf(box,vial)
	if _ribbon<=.004:
		_pins.fill(Vector2.ZERO)
		_speeds.fill(Vector2.ZERO)
		return
	_both=lerpf(_both,smoothstep(.018,.25,minf(_major[2],_major[3])),minf(dt*7.1,1.))
	# Only the complete night mantle has a train. Otherwise use the sewn hip pocket.
	_case_fold=1.
	if _packed_party():_case_fold=0.
	var span:=minf(260.+minf(1.,_both+deep*.50)*107.+deep*58.,416.*_room)
	_silk_end=_root+Vector2(-1,-26)+(_shoulder-Vector2(-8,-187)).clamp(Vector2(-36,-28),Vector2(30,23))*.49
	_silk_tip=Vector2(-span,-195.-deep*29.)+Vector2(_parallax.x*.69+_air*6.,_parallax.y*.63+7.*_basil)
	_silk_sag=-7.+10.0*_air+_parallax.y*.62
	_band_size=46.+15.*deep
	_loop0=clampf(173./span,.395,.76)
	_loop1=lerpf(_loop0,.852,_both)
	for i in 2:
		var at:=_fastener(_loop0 if i==0 else _loop1)
		var sp:=Vector2.ZERO
		var kick:=0.0
		if dt>.00005 and _pins[i]!=Vector2.ZERO:
			var speed:=(at-_pins[i])/dt
			sp=_speeds[i].lerp(speed.limit_length(310.),minf(1.,dt*17.))
			kick=(sp-_speeds[i]).dot(Vector2(cos(_angles[i]),sin(_angles[i])))
		var period:=26. if i==0 else 37.
		var velocity:=_omega[i]+clampf(kick/(80. if i==0 else 64.),-.72,.72)
		var force:=period*(.068*sin(_clock*1.87+i*1.35)+.052*cos(_clock*2.38-.8*i)-sin(_angles[i]))
		velocity=(velocity+dt*force)*exp(-dt*(3.68 if i==0 else 3.03))
		_omega[i]=clampf(velocity,-3.8,3.8)
		_angles[i]=clampf(_angles[i]+_omega[i]*dt,-.51,.51)
		_speeds[i]=sp
		_pins[i]=at

func _plane(uv:Rect2,at:Vector2,size:Vector2,tilt:float,alpha:float,tone:Color) -> void:
	if alpha<.004:
		return
	if not _wet_points.is_empty(): _flush_wash()
	draw_set_transform(at,tilt)
	draw_texture_rect_region(RIDGE,Rect2(-size*.5,size),uv,Color(tone,alpha))
	draw_set_transform(Vector2.ZERO)

func _depth() -> void:
	if _chart<.005:
		return
	# The valley stays distant. The bridge and lower cloud bank have
	# separate camera offsets, so the sky is visible through the arches.
	var far:=_land(.435,.689)
	var rise:=_parallax*Vector2(.79,.41)
	var length:=_length*.609
	var bridge:=far+Vector2(-.5,5.1)-rise*.90
	var mist:=_clock*.61
	var ledge:=_chart*smoothstep(.50,.94,_dusk)*.43
	if ledge<.03:return
	_plane(CLOUD_UV,far+Vector2(18.*sin(mist),-10.)-rise*.45,Vector2(length*.98,length*.141),-.06,.47*ledge,Color("cfbfef"))
	_plane(BRIDGE_UV,bridge,Vector2(length,length*.267),-.037+.022*_air,ledge*.99,Color("efd7ed"))
	_plane(CLOUD_UV,bridge+Vector2(-17.*cos(mist),length*.106+2.5*_basil)-rise*.65,Vector2(length*1.02,length*.11),-.03,ledge*.64,Color("a996d4"))
	for i in 3:
		var post:=bridge+Vector2(([-.198,.081,.287][i] as float)*length,-length*(.037 if i==1 else .017))
		var gold:=ledge*(.69+.22*sin(2.12*_clock+i))
		_glow(post,9.7,GOLD,gold*.75)
		if not _wet_points.is_empty(): _flush_wash()
		draw_circle(post,1.38,Color(PEARL,gold))

func _border() -> void:
	if _ribbon<.005 or _case_fold>.995:
		return
	var woven:=smoothstep(.002,.24,_show(3))
	if woven>.999:
		return
	var count:=17 if _high else 9
	var pts:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=_grid_index(count,1)
	for j in range(count+1):
		var u:=float(j)/count
		var p:=_hem(u)
		var shade:=.92+.079*sin(_clock*2.14+u*6.)
		var tone:=Color(shade,.97*shade,.98,_ribbon*(1.-woven)*(1.-_case_fold))
		pts.append(p-Vector2(0,_band_size*.5))
		pts.append(p+Vector2(0,_band_size*.5))
		uv.append(Vector2(1.-u,.709))
		uv.append(Vector2(1.-u,.967))
		colors.append(tone)
		colors.append(tone)
	if not _wet_points.is_empty(): _flush_wash()
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,pts,colors,uv,PackedInt32Array(),PackedFloat32Array(),RIDGE.get_rid())

func _rope(p:Vector2,q:Vector2,a:float) -> void:
	var cross:=(p-q).normalized().orthogonal()
	if not _wet_points.is_empty(): _flush_wash()
	draw_line(p,q,Color("352340",.88*a),3.28,true)
	if not _wet_points.is_empty(): _flush_wash()
	draw_line(p+cross*.52,q+cross*.52,Color("98577b",.96*a),2.43,true)
	if not _wet_points.is_empty(): _flush_wash()
	draw_line(p,q,Color("f4d9ae",.97*a),.81,true)
	if not _wet_points.is_empty(): _flush_wash()
	draw_circle(p.lerp(q,.41),2.03,Color("f3ca91",.93*a))
	if not _wet_points.is_empty(): _flush_wash()
	draw_circle(q,2.46,Color(LACE,a))

func _pin(p:Vector2,a:float) -> void:
	if not _wet_points.is_empty(): _flush_wash()
	draw_circle(p,6.12,Color("533357",.95*a))
	if not _wet_points.is_empty(): _flush_wash()
	draw_arc(p,4.6,0,TAU,16,Color(LACE,a),1.09,true)
	_star(p,6.22,LACE,a,.05)
	for i in 2:
		var flutter:=sin(2.5*_clock+i*2.28)
		var tip:=p+Vector2(-14.-8.*i+4.*flutter,13.+i*2.+4.*flutter)
		_stroke(p,p+Vector2(-9.,-1.+flutter*5.),tip,3.7,Color("ffd9a3"),Color("bc80b1"),.95*a)


# The blade pockets are part of the moving cloth. Atlas coordinates in the
# wrapped middle stay almost rigid while the two ends flex independently.
const WEFT := preload("res://gemini_silent/vfx_hd/hakimi_weft.png")
func _pleat(u:float) -> Vector2:
	var mid:=smoothstep(0.,.34,u)*(1.-smoothstep(.625,1.,u))
	var p:=_hem(u)
	var hinge:=_silk_end.lerp(_silk_tip,.5)
	var twist:=(u-.5)*(_angles[0]*80.-18.)
	var drop:=_silk_sag*.48+17.+_cloth[4]*.52
	var open:=_accent(3)
	p.y=lerpf(p.y,hinge.y+twist+drop-9.*open,mid)
	p.x+=sin(u*PI)*(_angles[0]*14.-6.*open)
	if _case_fold>.01 and _show(3)>.004:
		var inset:=_hip_socket()+Vector2((.5-u)*64.,0.).rotated(-.71)
		return p.lerp(inset,_case_fold)
	return p

func _hip_socket() -> Vector2:
	return _belt+Vector2(-30.,21.)

func scabbard_at() -> Vector2:
	return _pleat(.566)*3. if _ribbon>.01 else Vector2(-487,-401)

func _blades() -> void:
	var a:=_show(3)*(1.-_case_fold)
	if a<=.004:
		return
	var glow:=_accent(3)
	var height:=84.+18.*_both+9.*_dusk+13.*glow
	var count:=18 if _high else 12
	var points:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var colors:=PackedColorArray()
	for i in range(count+1):
		var u:=float(i)/count
		var f:=_pleat(u)
		var h:=height*(1.-.13*cos(TAU*u))
		var sheen:=.92+.08*sin(6.*u+_clock*1.5)
		var tone:=Color(sheen+.11*glow,.96*sheen+.12*glow,1.,a)
		points.append(f-Vector2(0,h*.604))
		points.append(f+Vector2(0,h*.396))
		uv.append(Vector2(1.-u,.005))
		uv.append(Vector2(1.-u,.428))
		colors.append(tone)
		colors.append(tone)
	if not _wet_points.is_empty(): _flush_wash()
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),_grid_index(count,1),points,colors,uv,PackedInt32Array(),PackedFloat32Array(),WEFT.get_rid())
	var tip:=_pleat(.613)
	var hilt:=_pleat(.366)
	var clasp:=_pleat(.438)
	var ghost:=_lit("phantom_blades")
	if ghost>.005:
		_stroke(tip-Vector2(33,4),tip+Vector2(7,43),hilt+Vector2(14,15),5.,IRIS,ICE,ghost*.86)
		_stroke(tip-Vector2(44,4),tip+Vector2(4,46),hilt+Vector2(25,12),2.,ICE,IRIS,ghost*.85)
	var fan:=_lit("fan_of_knives")
	if fan>.005 or glow>.005:
		for j in 3:
			var corner:=tip+Vector2(3.-4.*j,(float(j)-1.)*height*.132+3.)
			_stroke(corner-Vector2(27.+glow*12.,(1.-j)*9.),corner,hilt+Vector2(4.,11.*j-12.),2.6,ICE,PEARL,maxf(fan*.81,glow))
			_star(corner,4.+glow*3.,PEARL,maxf(fan*.78,glow),.18)
	var blade:=_lit("infinite_blades")
	if blade>.005:
		var n:=fposmod(_clock*.55,1.)
		var loc:=hilt.lerp(tip,n)+Vector2(-18.*n,4.-10.*n)
		if not _wet_points.is_empty(): _flush_wash()
		_swatch(1,loc,Vector2(58.,52.),-2.67,blade*sin(PI*n)*.85)
		_star(loc-Vector2(12,3),6.4,ICE,blade*sin(PI*n))
	_star(clasp,8.,GOLD,_lit("accuracy"),.17*sin(_clock))
	var dart:=_lit("helical_dart")
	if dart>.005:
		_stroke(tip+Vector2(0,17),clasp+Vector2(12.,25.),hilt+Vector2(9,-13),3.1,ROSE,PEARL,dart)

func _vial() -> void:
	var a:=_show(2)*(1.-_case_fold)
	if a<=.004:
		return
	var size:=.68+.32*smoothstep(.12,.81,_glass_fill)
	var tilt:=_angles[1]-.095
	var pin:=_pins[1]
	var c:=pin+Vector2(-5,62).rotated(tilt)*size
	var neck:=c+Vector2(5,-17).rotated(tilt)*size
	var cen:=c+Vector2(6,9).rotated(tilt)*size
	_rope(pin,neck-Vector2(0,3).rotated(tilt)*size,a)
	_pin(pin,a)

	var ebb:=Vector2(cen.x-4,-12)
	_tex(LAKE,ebb,Vector2(72,10)*size,-.03,.48*a,Color("9dc4dc"))
	_glow(cen,37*size,Color("82c9d9"),a*.18)
	var fog:=_lit("noxious_fumes")
	if fog>.004:
		if not _wet_points.is_empty(): _flush_wash()
		_stamp(self,FOG,neck+Vector2(15,-13),Vector2(95,53),-.32,fog*.67,Color("9ed7d9"))
		for j in 4:
			var t:=fposmod(.55*_clock+.25*j,1)
			var bubble:=neck+Vector2(23*t+5*sin(t*7.3),-47*t)
			_disk(bubble,1.9+1.2*t,Color(EMERALD,fog*(1.0-t)))
	var wave:=_lit("corrosive_wave")
	if wave>0:
		_stroke(c+Vector2(39,-32),cen+Vector2(44,18),cen+Vector2(-47,18),3.1,ICE,EMERALD,wave)
	_tex(FLASK,c,Vector2(71,78)*size,tilt,a,Color("e8e1fa"))
	_star(neck+Vector2(6,-4),6.2,PEARL,_lit("concoct"),.3)
	var droplet:=_lit("envenom")
	if droplet>0:
		var t:=fposmod(_clock*.71,1.0)
		var drop:=cen+Vector2(-.7,21*size+(ebb.y-cen.y-21*size)*t*t)
		_glow(drop,10,EMERALD,.54*droplet)
		if not _wet_points.is_empty(): _flush_wash()
		_stamp(self,DROPLET,drop,Vector2(10,15),-.06,droplet*(1-smoothstep(.76,.99,t)))
		var at:=1.0-smoothstep(.03,.45,t)
		_stroke(ebb-Vector2(16+22*t,1),ebb+Vector2(3,6),ebb+Vector2(14+22*t,0),1.8,EMERALD,ICE,at*droplet)
		_stroke(cen+Vector2(-19,-4),cen+Vector2(-5,4+3*sin(_clock*2.65)),cen+Vector2(16,-6),2.56,IRIS,EMERALD,droplet*.95)
	var active:=_lit("accelerant")
	if active>0:
		_stroke(cen+Vector2(-17,-7),cen+Vector2(10,6),cen+Vector2(16,-12),2.53,ICE,PEARL,active)
		_star(cen+Vector2(14,-6),5.9,EMERALD,active)

# A change of count weaves outwards. An actual game event returns from
# the matching carrier. Keep at most one leading sweep per family.
var _notes: Dictionary = {}
var _last_note:=-1
const STAMPS := [Rect2(2,463,516,522),Rect2(522,463,502,522),Rect2(1036,463,495,522)]

func _family(k:String) -> int:
	for j in FAMILIES.size():
		if k in FAMILIES[j]:
			return j
	return -1

func _start_signals(values:Dictionary, enabled:bool) -> void:
	if not enabled or values.is_empty():
		_notes.clear()
		_flashes.clear()
		_drips28.fill(2.)
		_tap28=0
		_echo_lock=0.
		_forget_gesture()
		return
	var queued:={}
	for key in values:
		if int(values[key])<=int(_counts.get(key,0)):
			continue
		var j:=_family(key)
		if j>=0 and not queued.has(j) and not _corresponds(key):
			queued[j]=key
	for j in queued:
		_notes[j]=[0.,false,queued[j],[queued[j]]]
		_last_note=j

func on_benefit(key:String) -> void:
	var j:=_family(key)
	if j<0 or int(_counts.get(key,0))<=0:
		return
	_hear(key)
	_flashes[key]=0.
	if key=="corrosive_wave":
		_drips28[_tap28]=0.
		_tap28=(_tap28+1)%4
	if key=="serpent_form":
		_fang=(_fang+1)%3
		if _chapter=="idle_loop" and not _acting.is_empty():_hunt28=0.
	if _notes.has(j) and _notes[j][1] and float(_notes[j][0])<.18:
		if not key in _notes[j][3]:
			_notes[j][3].append(key)
		return
	_notes[j]=[0.,true,key,[key]]
	_last_note=j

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

func _swatch(i:int,p:Vector2,size:Vector2,theta:float,a:float) -> void:
	if a<.006:
		return
	draw_set_transform(p,theta)
	draw_texture_rect_region(WEFT,Rect2(-size*.5,size),STAMPS[i],Color(1,1,1,a))
	draw_set_transform(Vector2.ZERO)

func _focus(j:int) -> Vector2:
	if j>=2 and _packed_party():return _pendant(j)
	if j==3 and _case_fold>.5:return _hip_socket()
	if j==2 and _case_fold>.5:return _glass_socket
	match j:
		0: return _crescent()
		1: return _land(.52,.737)
		2: return _pins[1]+Vector2(-5,62).rotated(_angles[1]-.095)*(.68+.32*smoothstep(.12,.81,_glass_fill))
		3: return _pleat(.48)
	if _chart>.48:return _distant_boat()
	return Vector2(maxf(-172.-39.*_dusk,-315.*_room),-217.-42.*_dusk-21.*(1.-_room))+Vector2(7.5*sin(.86*_clock),.59*_cloth[5]+1.8*sin(1.8*_clock+.51))-_parallax*.42

func _echo_notes() -> void:
	if _notes.is_empty():
		return
	for j in _notes:
		# Shared sail: combine adjacent knots for a simultaneous snapshot.
		if j>=4 and _last_note!=j and _notes.size()>2:
			var side:Array=_notes[j]
			if side[1]:
				var beat:=float(side[0])
				_inset(side[3],beat,sin(PI*beat)*.7*_fade,.83,_focus(j))
			continue
		var e:Array=_notes[j]
		var t:=float(e[0])
		var proc:=bool(e[1])
		if not proc and not _cast.is_empty():continue
		if not _packed_party() and (j==2 or str(e[2]) in ["serpent_form","abrasive","afterimage","footwork"]):continue
		var at:=_focus(j)
		if e[1] and str(e[2])=="wraith_form":
			var fall:=sin(PI*t)*_fade
			var low:=at+Vector2(-16.,18.+29.*t)
			_stroke(at-Vector2(35.,8.),low+Vector2(-11.,4.),low+Vector2(33.,-3.),4.5,IRIS,INK,fall)
			_swatch(1,low,Vector2(82.,73.),2.3,fall*.64)
			continue
		var accent:=1. if _last_note==j else (.78 if _notes.size()==2 else .37)
		var shade:=_fade*accent*(.73 if not proc or not _cast.is_empty() else .91)
		var celadon:bool=j==2
		var cold:bool=j==3 or j==1
		var hue:=EMERALD if celadon else (ICE if cold else GOLD)
		var origin:=_root+Vector2(-26.,14.)
		var start:=at if proc else origin
		var end:=origin if proc else at
		var arc:=(start+end)*.5+Vector2(-6.,(52. if j==2 or j==3 else -58.))
		var u:=smoothstep(.025,.79 if proc else .48,t)
		var pos:=start.lerp(arc,u).lerp(arc.lerp(end,u),u)
		var turn:=(arc.lerp(end,u)-start.lerp(arc,u)).angle()
		var travel:=sin(PI*u)*shade
		if travel>.004 and accent>.82:
			var prev:=maxf(0.,u-.41)
			var trail:=start.lerp(arc,prev).lerp(arc.lerp(end,prev),prev)
			_stroke(trail,start.lerp(arc,prev).lerp(arc.lerp(end,prev),u),pos,6.8,IRIS,hue,travel)
			_swatch(1,pos-Vector2(25.,0.).rotated(turn),Vector2(82.,76.),turn+.62,travel)
			_glow(pos,22,hue,travel*.86)
			_star(pos,9.5,PEARL,travel,turn)
		var reach:=smoothstep(.0 if proc else .17,.22 if proc else .50,t)
		var bloom:=reach*(1.-smoothstep(.46,.98,t))*shade
		if bloom<.004:
			continue
		var size:=(.47+.56*reach+.19*t)*(1. if _high else .84)*(.78 if not proc else .94)
		_glow(at,70.*size,hue,bloom*.46)
		if celadon:
			_swatch(2,at+Vector2(0,-8),Vector2(145,137)*size,.085*sin(TAU*t),bloom)
			_swatch(0,at+Vector2(10,-14),Vector2(57,54)*size,t*.8,bloom)
		elif cold:
			_swatch(1,at+Vector2(6.,-5.),Vector2(150,103)*size,-.44+t*.74,bloom)
			_swatch(0,at+Vector2(11,2),Vector2(76,80)*size,t*.74,bloom*.96)
		else:
			_swatch(0,at,Vector2(133,142)*size,.5*t-.25,bloom)
			_stroke(at+Vector2(-67,7)*size,at+Vector2(0.,-23.)*size,at+Vector2(65,10)*size,4.,GOLD,PEARL,bloom*.87)
		if proc:
			_inset(e[3],t,bloom,size,at)
		if proc and j==3:
			# Shared shiv, independent evidence. Accuracy lights the clasp.
			# Phantom leaves a second translucent cutting arc at the tip.
			if "accuracy" in e[3]:
				_swatch(0,_pleat(.354),Vector2(74.,82.)*size,-t*.56,bloom)
			if "phantom_blades" in e[3]:
				_swatch(1,_pleat(.607)+Vector2(-13,-19.*reach),Vector2(121.,92.)*size,-2.54-.35*t,bloom)
				_stroke(at+Vector2(30,12),at+Vector2(-49,44),at+Vector2(-81,-29.*reach),5.,ROSE,IRIS,bloom)
		if proc:
			_swatch(0,end,Vector2(76.,79.)*(.5+.5*u),t*.6,smoothstep(.5,.78,t)*(1.-smoothstep(.78,.99,t))*shade)

# Local details share a budget with the existing glow. Carrier marks describe
# the event even when a different cue has the character's attention.
func _inset(keys:Array,t:float,power:float,size:float,at:Vector2) -> void:
	if power<.004:
		return
	for id in keys:
		match id:
			"fan_of_knives":
				for i in 3:
					var p:=at+Vector2(-31.-31.*t,(i-1)*(13.+16.*t))
					_star(p,6.5,ICE,power,.16*i)
			"noxious_fumes","accelerant":
				var drop:=at+Vector2(12.+22.*sin(t*PI),-33.-20.*t)
				_stamp(self,DROPLET,drop,Vector2(19,29)*size,.36,power)
			"afterimage","speedster":
				var shadow:=_boot+Vector2(-24.-57.*t,-1.)
				_stroke(shadow,shadow+Vector2(25.,-19.),_boot,5.,IRIS,ICE,power)
				_swatch(1,shadow,Vector2(85.,45.)*size,.26,power*.85)
			"footwork","abrasive","sneaky":
				var heel:=_instep+Vector2(-4,-8.)
				_swatch(0,heel,Vector2(65.,70.)*size,t*.51,power)
			"well_laid_plans","master_planner","tools_of_the_trade":
				var p:=_land(.52,.35)
				_swatch(0,p,Vector2(79.,84.)*size,-t*.77,power)
				_stroke(p,p+Vector2(-26.,19.),at,4.,ROSE,GOLD,power)
			"serpent_form","intangible":
				var p:=at+Vector2(-15.,-49.*t)
				_swatch(2,p,Vector2(111.,104.)*size,t*.85,power)

			"automation","prep_time","stratagem","nostalgia","entropy":
				# Stars peel from their own place in the wake, fly upwind, and fade.
				var index:=FAMILIES[4].find(id)
				var sign:=-1. if index%2==1 else 1.
				var from:=at+Vector2(-40.-index*9.,-5.-3.9*index)
				var to:=from+Vector2(-28.*sign*t,-46.*sin(t*PI))
				_stroke(from,from+Vector2(-27.,-18.),to,4.,IRIS,PEARL,power)
				_star(to,10.*size,PEARL,power,.7*t)
			"plating","fasten","beacon_of_hope":
				# Unfold a second paper edge under the keel, starting at the active plate.
				var x:=(FAMILIES[5].find(id)-2)*10.
				var keel:=at+Vector2(x,23.+sin(t*PI)*11.)
				var w:=size*(18.+t*29.)
				_stroke(keel-Vector2(w,7.),keel+Vector2(1.,15.),keel+Vector2(w,-8.),5.8,ICE,PEARL,power)
				_swatch(0,keel,Vector2(59.,64.)*size,-t*.58,power)
			"strength","panache","calamity","rolling_boulder":
				var index:=FAMILIES[6].find(id)
				var lamp:=at+Vector2(2.+10.*index,-24.+4.*index)
				var high:=lamp+Vector2(13.*sin(t*PI),-32.*t)
				_stroke(lamp,lamp-Vector2(16.,13.),high,5.,ROSE,GOLD,power)
				_glow(high,25.*size,GOLD,power)
				_star(high,12.*size,PEARL,power,-t*.56)
			"mayhem":
				var gust:=at+Vector2(32.+24.*t,-6.)
				_stroke(at-Vector2(33.,45.),gust-Vector2(37.,-5.),gust,5.,IRIS,ROSE,power)
				_swatch(1,gust,Vector2(84.,58.)*size,t-.4,power)


func _fleeting() -> void:
	# The glow travels outward on arrival and returns on removal. The gameplay
	# signal drives it; no turn length or charge count is inferred from the clock.
	var energy:=_lit("energy_next_turn")
	var event:=float(_signals.get("energy_next_turn",0))
	var rest:=Vector2(-161,-92+.36*_cloth[5]+3*sin(2.13*_clock))
	if _chart>.24:
		rest=_land(.346,.557)+Vector2(0,1.8*sin(2.13*_clock))
	var anchor:=Vector2(-77,-117)+Vector2(0,_cloth[2])
	if energy>.003 or absf(event)>.0:
		var t:=smoothstep(.0,.54,absf(event))
		var between:=1.0 if event==0 else (t if event>0 else 1.0-t)
		var point:=anchor.lerp(rest,between)+Vector2(0,-47*sin(PI*between))
		var pulse:=sin(t*PI)
		var power:=maxf(energy,pulse)*_fade
		var scale_mark:=1.21-.24*_chart
		_glow(point,27+17*pulse,Color("f7b263"),power*.58)
		var sail:=Vector2(21*scale_mark,-7)
		_stroke(point-sail,point+Vector2(4,9.5),point+sail,1.74,Color("f7ac60"),PEARL,power*.91)
		_stroke(point-sail*1.63,point+Vector2(-15,-6),point-Vector2(8,1),1.6,ROSE,LACE,power*.80)
		_star(point,(12.3+7*pulse+1.1*sin(_clock*3.7))*scale_mark,Color("ffad4d"),power,.05+.13*sin(_clock*3.4))
		if absf(event)>.0:
			var prev:=clampf(between-.30*signf(event),0,1)
			var lag:=anchor.lerp(rest,prev)+Vector2(0,-47*sin(PI*prev))
			_stroke(lag,lag.lerp(point,.66)+Vector2(0,-16),point,3.1,ROSE,PEARL,pulse*power)
		for n in 4:
			var phase:=_clock*1.26+n*1.57
			_disk(point+Vector2(19*cos(phase),9*sin(phase)).rotated(-.38),1.56,Color(LACE,power*.86))
	if _signals.is_empty() and _chart >= .11:
		return
	# Brief signals share a quiet anchor at rest. Each group has one incoming or returning glint.
	for g in (1 if _signals.is_empty() else FAMILIES.size()):
		var site:=Vector2(-222,-193)
		match g:
			0: site=Vector2(-155,-119)
			1: site=Vector2(-108,-19)
			2: site=_focus(2)
			3: site=_pleat(.50)
		var fired:=false
		for id in FAMILIES[g]:
			if not id in BRIEF or id=="energy_next_turn" or id=="burst":
				continue
			var amount:=_lit(id)
			var age:=float(_signals.get(id,0))
			if amount<.004 and absf(age)<.001:
				continue
			var j:=int(FAMILIES[g].find(id))
			var origin:=site+Vector2(-10.5*(j%4),-7*(j/4))
			if g==0 and _chart<.11 and amount>.004 and not id in ["nightmare","draw_cards_next_turn","free_skill","bullet_time"]:
				_star(origin,6.4,IRIS,amount,-.14)
			if absf(age)<.001 or fired:
				continue
			fired=true
			var progress:=smoothstep(0,.55,absf(age))
			var glint:=origin+Vector2(12,-36)*(1-progress if age>0 else progress)
			var tint:=LACE if age>0 else Color("ccbde4")
			_star(glint,6.5,tint,sin(progress*PI)*_fade,.12)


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
const FLOURISH:=["wraith_form","serpent_form","phantom_blades","panache"]
const LEAF := preload("res://gemini_silent/vfx_hd/vfx2_star_card_blue_gold.png")
const WARD := preload("res://gemini_silent/vfx_hd/vfx_hd_03_star_prism_shield.png")
const PETAL := preload("res://gemini_silent/vfx_hd/vfx_hd_08b_rose_petal.png")
const SHARD := preload("res://gemini_silent/vfx_hd/vfx_hd_08c_crystal_shard.png")
const SERP_M := preload("res://gemini_silent/vfx_hd/vfx_hd_09c_serpent_layer_center_mid.png")
const SERP_L := preload("res://gemini_silent/vfx_hd/vfx_hd_09c_serpent_layer_left_near.png")
const SERP_R := preload("res://gemini_silent/vfx_hd/vfx_hd_09c_serpent_layer_right_far.png")
const SAND := preload("res://gemini_silent/vfx_hd/vfx_hd_13_accelerant_hourglass.png")
const BRIAR := preload("res://gemini_silent/vfx_hd/vfx_hd_14b_abrasive_vine_ribbon.png")
const THORN := preload("res://gemini_silent/vfx_hd/vfx_hd_14c_crystal_thorn_a.png")
const WIND := preload("res://gemini_silent/vfx_hd/vfx_hd_16b_footwork_wind_ribbon.png")
const GLINT := preload("res://gemini_silent/vfx_hd/vfx_hd_17b_accuracy_glint.png")
var _cast:=""
var _cast_age:=10.
var _cast_len:=.69
var _cast_serial:=0
var _reprise:=false
var _rear:=0.
var _ahead:=0.
var _room:=1.
var _edge_mat:ShaderMaterial

var _has_ink_fan := false

func cast_card(card_id:String,ink_fan:bool=false) -> void:
	var key:=card_id.strip_edges().to_lower()
	if not OPENINGS.has(key):return
	_cast=key
	_has_ink_fan=ink_fan and key=="fan_of_knives"
	_cast_age=0.
	_cast_len=.96 if key in FLOURISH else .69
	if key=="accelerant":_cast_len=1.03
	if key=="serpent_form" and not _packed_party():
		_cast_len=1.34
		_reprise=_lit(key)>.35
	_cast_serial+=1
	for j in _notes.keys():
		if not _notes[j][1] and _corresponds(_notes[j][2]):
			_notes.erase(j)
	if _trace_gesture:
		print("[Cadence] ms=",Time.get_ticks_msec()," cast=",_cast," serial=",_cast_serial," rear=",snappedf(_rear,.1)," front=",snappedf(_ahead,.1))

func _corresponds(key:String) -> bool:
	if _cast.is_empty():return false
	return OPENINGS[_cast]==key or (_cast=="prowess" and key=="footwork") or (_cast=="wraith_form" and key=="intangible")

func reset_opening() -> void:
	_cast=""
	_cast_age=10.

func set_party_layout(rear:float,front:float) -> void:
	_rear=rear
	_ahead=front
	_room=1. if rear<=0. else clampf((rear-104.)/430.,.38,1.)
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

# The icon follows its carrier late in the cue. Keep the largest silhouettes
# left of the live eye line, then let the existing party edge mask trim the back.
func _opening_anchor(point:Vector2,z:float) -> Vector2:
	if _packed_party():return point
	var limit:=minf(-102.,_eyes.x-61.-83.*z)
	return Vector2(minf(point.x,limit),point.y)

# Single view of a rolling silver prop. The armature, cloth and stage silhouettes
# remain independent. Pose 7 is the flat engraving; poses 0..14 span -42..42 deg.
const SILVER_PROP := preload("res://gemini_silent/vfx_hd/hakimi_moonsteel.png")
# R20 inlaid steel. Existing opening locations use the center of the silhouette.
func _silver_center(center:Vector2, span:float, rot:float, roll:float, alpha:float) -> void:
	_silver_at(center+Vector2(0.,.134*span).rotated(rot),span,rot,roll,alpha)

func _silver_at(hilt:Vector2, length_px:float, rot:float, roll:float, opacity:float) -> void:
	if opacity<.004:
		return
	var pose:=clampi(roundi(7.+7.*roll),0,14)
	var tile:=Rect2((pose%4)*256.,floorf(pose*.25)*640.,256.,640.)
	var size:=Vector2(.4,1.)*length_px
	draw_set_transform(hilt,rot)
	draw_texture_rect_region(SILVER_PROP,Rect2(-size*Vector2(.5,.634),size),tile,Color(1.,1.,1.,opacity))
	draw_set_transform(Vector2.ZERO)

# With the full combat layer active the stage picks up the same motif after this
# first flourish. Remain readable even if combat effects are turned off.
func _draw_silver_cast(which:String, origin:Vector2, zoom:float, weight:float) -> void:
	var phase:=clampf(_cast_age/.44,0.,1.)
	if phase>=1.:
		return
	var bloom:=smoothstep(.012,.3,phase)
	var settle:=smoothstep(.77,1.,phase)
	var turn:=bloom*(1.-settle)
	var reach:=sin(PI*phase)
	var opacity:=weight*(1.-smoothstep(.79,1.,phase))
	var pivot:=_pleat(.49) if _ribbon>.01 else origin
	pivot.x=minf(-107.,pivot.x)
	var show:=origin.lerp(pivot,.12)
	var is_mirror:=which=="phantom_blades"
	var is_cycle:=which=="infinite_blades"
	var count:=2 if is_cycle else 3
	for i in count:
		var k:=i-(count-1.)*.5
		var f:=phase*TAU+.35*k
		var delta:=.56 if is_mirror else .44
		var fan:=-1.28+k*delta*turn-.39*settle+.13*sin(f)
		var tip:=show+Vector2(-53.*reach,-k*35.*turn)
		var length_px:=119. if is_mirror else 96.
		if is_cycle:
			fan=-1.49+sin(f)*k*.97
			tip=show+Vector2(-31.*reach+24.*cos(f)*k,k*(46.+sin(f)*15.)*turn)
			length_px=104.
		var point:=pivot.lerp(tip,turn)
		if is_mirror:
			var end:=point+Vector2(0.,-length_px*.55*zoom*turn).rotated(fan)
			_stroke(point+Vector2(7.,4.),point.lerp(end,.54)+Vector2(0.,5.*k),end,4.,IRIS,ICE,.53*opacity)
		_silver_at(point,length_px*zoom*(.63+.37*turn),fan,sin(f-.74),opacity*(.82 if k!=0 else .97))
	if is_mirror:
		_swatch(1,pivot+Vector2(-27.*reach,7.),Vector2(86.,58.)*zoom,-2.61+.18*turn,opacity*.62)

# One-shot surface pass. The equipped knife case, proc counters and
# on-benefit reactions keep their own ownership and clocks.
const FirstSteel38 := preload("res://gemini_silent/scripts/hakimi_relics.gd")

func _on_hand38() -> bool:
	return _cast=="master_planner" or _cast=="infinite_blades" or _cast=="accuracy" or _cast=="phantom_blades" or _cast=="tools_of_the_trade"


# A paper pattern hinged over the palm. Only the upper corner turns over;
# the reverse is a crop of the illuminated leaf, not another card grant.
func _fold_plan40(layer:Node2D,t:float,a:float,size:float,room:float) -> void:
	var open:=smoothstep(.02,.29,t)
	var crease:=smoothstep(.235,.56,t)
	var release:=smoothstep(.69,.991,t)
	var spread:=open*(1.-release)
	var z:=size*(.76+.24*room)
	var wrist:=Vector2(clampf(_hand.x,18.,107.*room),clampf(_hand.y,-164.,-90.))
	var pin:=wrist+Vector2(12.+32.*room*spread,12.+14.*release)
	var center:=pin+Vector2(22.,-6.)*z
	center.y=maxf(center.y,_eyes.y+115.*z)
	var angle:=-.50+.71*open-.73*release
	var wide:=42.*z*(.18+.82*spread)
	var tall:=60.*z
	var fold:=38.*z
	var tip:=Vector2(wide,-tall)
	var top:=tip-Vector2(fold,0.)
	var right:=tip+Vector2(0.,fold)
	var shade:=Color(.90,.93,1.,a)
	var cut:=clampf(fold/(wide*2.),.0,.97)
	top.x=wide*(1.-2.*cut)
	var outline:=PackedVector2Array([Vector2(-wide,-tall),top,right,Vector2(wide,tall),Vector2(-wide,tall)])
	var tex:=PackedVector2Array([Vector2.ZERO,Vector2(1.-cut,0.),Vector2(1.,fold/(2.*tall)),Vector2.ONE,Vector2.DOWN])
	layer.draw_set_transform(center,angle)
	layer.draw_polygon(outline,PackedColorArray([shade]),tex,LEAF)
	var corner:=tip.lerp(Vector2(top.x,right.y),crease)
	if absf((right-top).cross(corner-top))>2.:
		var flap:=PackedVector2Array([top,corner,right])
		if crease<.5:
			layer.draw_polygon(flap,PackedColorArray([shade]),PackedVector2Array([tex[1],Vector2.RIGHT,tex[2]]),LEAF)
		else:
			var uv:=PackedVector2Array()
			for point:Vector2 in [Vector2(988.,865.),Vector2(951.,1002.),Vector2(1133.,903.)]:
				uv.append(point/FOLIO.get_size())
			layer.draw_polygon(flap,PackedColorArray([Color(1.,.96,.91,a)]),uv,FOLIO)
	layer.draw_set_transform(Vector2.ZERO)
	var along:=smoothstep(.376,.69,t)
	var press:=center+top.lerp(right,along).rotated(angle)
	var mark:=a*smoothstep(.23,.44,t)*(1.-release)
	_ink(layer,6,press,36.*z,angle+.41*along,mark)
	if along>.025:
		var line:=(right-top).rotated(angle)*along
		FirstSteel38.streak(layer,press-line*.5,line.length(),6.*z,line.angle(),mark*.87,1)


func _intro38(layer:Node2D) -> void:
	if not _posed or _cue_only or not _on_hand38():return
	var t := clampf(_cast_age/_cast_len,0.,1.)
	var a := smoothstep(.0,.091,t)*(1.-smoothstep(.707,.994,t))*_fade
	if a<.006:return
	# This is an opening only. The idle gear and actual turn-start benefits
	# still use their own hooks. Route the hand-off above the character.
	var left_room := 1. if _rear<=0. else clampf((_rear-95.)/185.,.36,1.)
	var right_room := 1. if _ahead<=0. else clampf((_ahead-95.)/185.,.36,1.)
	var size := .76 if _packed_party() else 1.
	if _cast=="master_planner":
		_fold_plan40(layer,t,a,size,right_room)
		return
	if _cast=="tools_of_the_trade":
		# A single card turns at the hands. Separate the dark intake from
		# the light reverse without showing an immediate draw or discard.
		var intake := smoothstep(.03,.495,t)
		var send := smoothstep(.475,.91,t)
		var flip := smoothstep(.4,.576,t)
		var seat := Vector2(27.,-89.).lerp(_hand,.28)
		seat.y = maxf(seat.y,_eyes.y+84.)
		var port := Vector2(-192.*left_room,-72.)
		var exit_at := Vector2(189.*right_room,-58.)
		var take := port.lerp(seat,intake)-Vector2(0.,29.*sin(PI*intake))
		var release := seat.lerp(exit_at,send)-Vector2(0.,23.*sin(PI*send))
		var here := take.lerp(release,flip)
		var width := .15+.85*absf(cos(PI*flip))
		var lean := -.85*(1.-intake)+.71*send
		_g24_flow(layer,port,port+Vector2(13.,-53.),seat-Vector2(48.,0.),take,9.,IRIS,ICE,a*(1.-flip)*.78,intake)
		_g24_flow(layer,seat,seat+Vector2(31.,-26.),exit_at-Vector2(44.,18.),release,8.,PEARL,ROSE,a*flip*(1.-send),send)
		_stamp(layer,LEAF,here,Vector2(75.*width,100.)*size,lean,a*(1.-flip))
		_ink(layer,8,here,(104.-39.*send)*size,lean,a*flip)
		_ink(layer,6,here,22.+27.*(1.-width),lean,a*.86)
		return
	if _cast=="infinite_blades":
		# A paired engraving winds out from one scabbard, rolls past the
		# far turn and feeds back in. Keep the mouth below the rig beam.
		var socket:=_hip_socket()+Vector2(0.,9.)
		var wake:=smoothstep(.01,.246,t)*(1.-smoothstep(.63,.95,t))
		for i in 2:
			var side:=-1. if i==0 else 1.
			var room:=left_room if i==0 else right_room
			var phase:=t-.062*i
			var draw_out:=smoothstep(.0,.364,phase)
			var seat:=smoothstep(.461,.869,phase)
			var bloom:=draw_out*(1.-seat)
			var sweep:=smoothstep(.076,.799,phase)
			var grip:=socket+Vector2(side*(16.+150.*bloom)*room,(-19.+90.*sweep)*bloom)*size
			grip.y=clampf(grip.y,_eyes.y+75.,-42.)
			var mouth:=socket+Vector2(side*8.,-4.)*size
			var root:=grip.lerp(mouth,.05)
			var metal:=mouth-root
			var ink:=a*smoothstep(.012,.173,phase)*(1.-smoothstep(.664,.878,phase))
			if metal.length()<7. or ink<.005:continue
			var ripple:=sin(PI*sweep)
			var return_at:=mouth+Vector2(side*97.*room,-79.+32.*sweep)*size
			return_at.y=maxf(return_at.y,_eyes.y+57.)
			_g24_flow(layer,mouth,return_at,grip+Vector2(0.,-45.*size),grip,5.6*size,IRIS,ICE if i==0 else GOLD,ink*.77,sweep)
			var blade_len:=metal.length()/.86
			var breadth:=(29.+37.*bloom)*(1.-.36*ripple)*size
			var rect:=Rect2(809. if i==0 else 1180.,1.,341.,1019.*(.24+.76*bloom))
			FirstSteel38.image(layer,FirstSteel38.FORGE,rect,root,Vector2(breadth,blade_len),metal.angle()-PI*.5,ink,Vector2(.5,.14))
			var point:=root.lerp(mouth,smoothstep(.31,.75,phase))
			_ink(layer,7-i,point,(28.+14.*ripple)*size,.13+side*sweep,ink*.93)
		var close:=smoothstep(.59,.878,t)
		FirstSteel38.streak(layer,socket,83.-41.*close,12.,-.23,a*close,1)
		_ink(layer,6,socket,22.+22.*close,.3,a*(1.-.63*wake))
		return
	if not _holds_edge[0]:return
	var hilt:Vector2 = _steel[0]
	var tip:Vector2 = _steel[1]
	var axis := tip-hilt
	var length_px := axis.length()
	if not hilt.is_finite() or not axis.is_finite() or length_px<5. or length_px>119.:return
	if Geometry2D.get_closest_point_to_segment(_eyes,hilt,tip).distance_to(_eyes)<39.:return
	var space := size*(.66+.34*right_room)
	if _cast=="accuracy":
		_focus39(layer,hilt,tip,t,a,space)
	elif _cast=="phantom_blades":
		# Stagger both the peel and its reversal. No separate handles,
		# projectiles or hit marks: the steel never leaves the hand.
		_peel39(layer,hilt,tip,t,a,space,1)
		_peel39(layer,hilt,tip,t,a,space,0)


# Two painted bevels bend inward as the wrist levels, then a single
# warm glint travels along the physical blade and holds at the point.
func _focus39(layer:Node2D,hilt:Vector2,tip:Vector2,t:float,a:float,space:float) -> void:
	var axis := tip-hilt
	var along := axis.normalized()
	var normal := along.orthogonal()
	var gather := smoothstep(.044,.574,t)
	var track := smoothstep(.21,.648,t)
	var flare := smoothstep(.47,.65,t)*(1.-smoothstep(.755,.932,t))
	var settle := smoothstep(.72,.976,t)
	var p := hilt.lerp(tip,track)
	var origin := hilt.lerp(tip,.16+.65*settle)
	var width := (1.-gather)*space
	if gather<.998:
		for j in 2:
			var sign_side := 1. if j==0 else -1.
			var tail := tip+along*(70.-13.*j)*width+normal*(79.+5.*j)*width*sign_side
			tail.y = minf(tail.y,-61.)
			if Geometry2D.get_closest_point_to_segment(_eyes,tail,p).distance_to(_eyes)<42.:continue
			var path := p-tail
			var reach := path.length()
			if reach<4.:continue
			var focus := a*(1.-gather*gather)
			FirstSteel38.streak(layer,(tail+p)*.5,reach*1.19,31.*space+4.,path.angle(),focus*.78,2)
			FirstSteel38.streak(layer,(tail+p)*.5,reach*1.14,18.*space+4.,path.angle(),focus,1-j,j==1)
			_ink(layer,6+j,tail,space*(36.+22.*gather),path.angle(),focus)
	# A narrow plum underpaint separates the real bevel from the purple cast light.
	var stroke := origin.lerp(tip,.5)
	var span := origin.distance_to(tip)
	FirstSteel38.streak(layer,stroke,span+16.,16.,axis.angle(),a*.83,2)
	FirstSteel38.streak(layer,stroke,span+8.,8.+7.*track,axis.angle(),a,1)
	var diameter := (40.+23.*track+51.*flare-25.*settle)*space
	var gleam := p+along*(3.*flare)
	_ink(layer,6,gleam,diameter,.14+axis.angle()-.33*track,a,Color(1.19,1.08,.9))
	if flare>.005:
		# Use the painted silver edge as a brief transverse reflection.
		var sweep := normal.rotated(.27)
		FirstSteel38.streak(layer,tip,diameter*1.11,8.5,sweep.angle(),flare*a*.94,0)


# The two reflections are strips of the existing engraved blade. The
# tip pulls away first, the middle bows and the heel follows. On return
# the exposed surface closes from the heel, travelling up the engraving.
func _peel39(layer:Node2D,hilt:Vector2,tip:Vector2,t:float,a:float,space:float,j:int) -> void:
	var phase := t-.101*j
	if phase<=.043 or phase>=.898:return
	var release := smoothstep(.052,.323,phase)
	var follow := smoothstep(.143,.424,phase)
	var retract := smoothstep(.536,.891,phase)
	var spread := release*(1.-retract)
	var weight := a*smoothstep(.048,.179,phase)*(1.-smoothstep(.685,.894,phase))
	if weight<.009:return
	# The heel stays against the grip. Open the two reflections like
	# shears around the actual edge, with the lower tip clear of the lake.
	var side_y := -1. if j==0 else 1.
	var heel := hilt+Vector2(17.,side_y*8.)*space*follow*(1.-retract)
	var far_end := hilt+Vector2(191.-15.*j, -103. if j==0 else 48.)*space
	far_end.y = clampf(far_end.y,_eyes.y+19.,-87.)
	var peak := tip.lerp(far_end,spread)
	var heel_glow := smoothstep(.14,.38,phase)*(1.-retract)
	var edge := peak-heel
	var span := edge.length()
	if span<8. or Geometry2D.get_closest_point_to_segment(_eyes,heel,peak).distance_to(_eyes)<43.:return
	var side := edge.orthogonal()/span
	var bow := (release-follow-1.12*retract*(1.-retract))*space*(18.+4.*j)
	var breadth := (11.+17.*spread)*space
	var cut := .83*retract*retract
	var n := 9 if _high else 6
	var verts := PackedVector2Array()
	var ink := PackedColorArray()
	var uv := PackedVector2Array()
	var sheet := FirstSteel38.FORGE.get_size()
	var tint := Color(.77,1.19,1.37) if j==0 else Color(1.19,.94,1.05)
	var shade := Color(.45,.44,.84) if j==0 else Color(.65,.42,.61)
	var crop_x := 979. if j==0 else 1350.
	# One bearing glints as each separated bevel reaches full length.
	if heel_glow>.03:
		FirstSteel38.streak(layer,heel.lerp(peak,.48),span*1.12,breadth*1.59,edge.angle(),weight*heel_glow*.85,2)
		_ink(layer,6+j,heel,space*(33.+15.*heel_glow),edge.angle(),weight*heel_glow)
	var glint := smoothstep(.192,.55,phase)
	verts.resize(3*(n+1))
	ink.resize(verts.size())
	uv.resize(verts.size())
	for i in n+1:
		var u := lerpf(cut,1.,float(i)/n)
		var center := heel+edge*u+side*(bow*4.*u*(1.-u))
		var z := clampf(1.-absf(glint-u)*3.7,0.,1.)
		var wash := weight*(.44+.56*smoothstep(cut,cut+.24,u))
		var ridge := tint.lerp(Color(1.55,1.52,1.4),z*z)
		var k := i*3
		verts[k] = center-side*breadth
		verts[k+1] = center
		verts[k+2] = center+side*breadth
		ink[k] = Color(shade,wash*.63)
		ink[k+1] = Color(ridge,wash)
		ink[k+2] = Color(tint,wash*.78)
		var v := lerpf(342.,1007.,u)
		uv[k] = Vector2(crop_x-97.,v)/sheet
		uv[k+1] = Vector2(crop_x,v)/sheet
		uv[k+2] = Vector2(crop_x+97.,v)/sheet
	RenderingServer.canvas_item_add_triangle_array(layer.get_canvas_item(),_grid_index(n,2),verts,ink,uv,PackedInt32Array(),PackedFloat32Array(),FirstSteel38.FORGE.get_rid())
	if spread>.17:
		var mark := heel+edge*glint+side*(bow*4.*glint*(1.-glint))
		_ink(layer,7,mark,(17.+14.*spread)*space,edge.angle(),weight*spread*.89)


func _opening() -> void:
	if _on_hand38():
		if not is_instance_valid(_trim) or not _trim.visible:_intro38(self)
		return
	if _cast.is_empty():return
	var t:=clampf(_cast_age/_cast_len,0.,1.)
	var a:=smoothstep(0.,.136,t)*(1.-smoothstep(.57,1.,t))*_fade
	if a<.003:return
	var sweep:=smoothstep(.055,.82,t)
	var fall:=smoothstep(.43,.978,t)
	var arc:=sin(PI*t)
	var z:=.59+.41*_room
	var key:String=OPENINGS[_cast]
	var family:=_family(key)
	var spot:=_focus(family)
	var p:=Vector2(-183.*z,-171.)+Vector2(0.,-13.*arc)
	if family==2 or family==3:
		if _major[family]>.02:p=p.lerp(spot,fall)
	elif family>=4:p=Vector2(-166.*z,-216.-15.*arc).lerp(spot,fall)
	elif family==0 and _chart>.08:p=p.lerp(spot,fall)
	var water:=Vector2(-114.*z,-35.)
	if _packed_party():
		z=lerpf(.32,.61,_side_span())
		p=Vector2(-44.,-93.-4.*arc).lerp(Vector2(154.,-140.-16.*arc),_side_span())
		if family>=2:
			if _packed_above():
				# Let the signal travel along the cloth and bypass the eye line.
				p=Vector2(-54.,-162.).bezier_interpolate(Vector2(-81.,-205.),Vector2(-83.,-307.),spot,fall)
			else:p=p.lerp(spot,fall*.72)
		water=Vector2(41.+72.*_side_span(),-33.)
	var silk:=Color("b6a6ee")
	var quiet:=Color("dce2ff")
	match _cast:
		"wraith_form":
			# The mantle slips off the shoulder and leaves a cold seam behind it.
			var c:=p+Vector2(37.-65.*sweep,46.-67.*arc)
			_stamp(self,MANTLE,c,Vector2(-267.,202.)*z*(.61+.39*arc),-.45+.71*sweep,.82*a,quiet)
			_stroke(c-Vector2(77.,-12.),c+Vector2(0.,-64.),_root,5.,IRIS,ICE,a*.9)
			_swatch(1,c+Vector2(-39.,5.-48.*sweep),Vector2(175.,118.)*z,-.89,a)
		"serpent_form":
			# Solo uses the real guardian mesh from first glimmer to idle.
			if not _packed_party():return
			for i in 3:
				var q:=clampf((t-.08*i)*1.29,0.,1.)
				var h:=sin(PI*q)
				var coils:=0.76+0.24*h
				var c:=Vector2((-176.+(i-1)*57.+14.*cos(TAU*q+i))*z,-71.-103.*h-18.*i)
				_stamp(self,[SERP_L,SERP_M,SERP_R][i],c,Vector2(141.,150.+107.*h)*z,.23*(i-1)-.18*sin(TAU*q),a*h*coils,Color(1.17,1.12,1.19))
			_stroke(water-Vector2(100.,0.),water-Vector2(38.,39.*arc),_boot,6.,IRIS,ICE,a)
		"panache":
			# Five petals open from the mast, one for each card in the counter.
			for i in 5:
				var r:=-2.89+.676*i+.28*sweep
				var petal:=smoothstep(.0,.4,t-.049*i)
				var tip:=p+Vector2(105.*arc*z*petal,0.).rotated(r)
				_stroke(p,p.lerp(tip,.66)+Vector2(0.,22.),tip,4.4,ROSE,GOLD,a)
				_stamp(self,PETAL,tip,Vector2(30.,30.)*z,r+.8,a*.69,Color("fcc6e7"))
				_star(tip,8.,PEARL,a,r)
			_swatch(0,p,Vector2(117.,127.)*z,t*.97,a)
		"tracking":
			# Pick up a trail at her heel; sight along it. No target has
			# been marked yet and no enemy-side debuff is drawn.
			var reach:=131.*z
			var nose:=_instep+Vector2(8.,-11.)
			for i in 3:
				var when:=smoothstep(.05+.13*i,.29+.13*i,t)
				var tip:=nose+Vector2((.29+.37*i)*reach,-11.-26.*(i%2))
				var tail:=tip-Vector2(56.*z,1.)
				_stroke(tail,tail+Vector2(22.,-11.),tip,5.8*z,ICE,GOLD,a*when)
				_stamp(self,THORN,tip,Vector2(20.,38.)*z,1.17,a*when)
			var eye:=nose+Vector2(reach*sweep,-23.-85.*sweep)
			var sharpen:=smoothstep(.27,.71,t)
			for d:float in [-1.,1.]:
				var offset:=Vector2(0.,d*(38.-31.*sharpen)*z)
				_stroke(eye-Vector2(51.,0.)*z,eye+2.*offset,eye+Vector2(51.,0.)*z,5.*z,ROSE,PEARL,a*sharpen)
			_star(eye,15.*z,GOLD,a,.44*fall)
		"well_laid_plans":
			var shelf:=_opening_anchor(p,z)
			var open:=smoothstep(.06,.33,t)*(1.-smoothstep(.53,.89,t))
			for i in 2:
				var k:=float(i)*2.-1.
				var tip:=shelf+Vector2(k*(4.+31.*open),k*7.-21.*open)*z
				_stamp(self,LEAF,tip,Vector2(54.,83.)*z,k*.55*open-.12,a,quiet if i==0 else PEARL)
				_stroke(tip+Vector2(k*9.,20.),tip+Vector2(-k*5.,44.),shelf+Vector2(k*13.,55.-8.*open),4.,ROSE,GOLD,a)
			_star(shelf+Vector2(0.,27.),12.,GOLD,a*fall,.76)
		"abrasive":
			_stamp(self,BRIAR,water-Vector2(0.,19.*arc),Vector2(119.,44.)*z,-.21*arc,a,quiet)
			for i in 3:
				_stamp(self,THORN,water+Vector2(31.*(i-1),-15.-19.*arc),Vector2(12.,27.)*z,.32*(i-1),a)
		"afterimage":
			for i in 3:
				var echo:=Vector2(-92.-(16.+21.*arc)*i,-94.+11.*i)
				_stamp(self,MANTLE,echo,Vector2(70.,58.),-.23,a*(.81-.19*i),Color("edb2fc"))
		"sneaky":
			# Tuck the mask into the hem towards the seated ally.
			var side := -1. if _rear>0. or _ahead<=0. else 1.
			var tuck := smoothstep(.06,.79,t)
			var pt := Vector2(side*(132.-59.*tuck)*z,-131.+76.*tuck)
			_stamp(self,MANTLE,pt,Vector2(-side*142.,85.)*z,side*(.13+.56*tuck),a*.79,quiet)
			_stamp(self,GAZE,pt+Vector2(0.,-27.+23.*tuck),Vector2(107.,63.-52.*tuck)*z,side*.26,a*(1.-tuck))
		"footwork":
			_stamp(self,WIND,water+Vector2(72.*sweep-26.,8.-14.*arc),Vector2(126.,27.),-.14,a,quiet)
			_stroke(water-Vector2(52.,-3.),water+Vector2(9.,14.),_instep,3.,ICE,IRIS,a)
		"speedster":
			for j in 3:
				var lead:=water+Vector2(79.*sweep-19.*j,4.-13.*j)
				_stroke(lead-Vector2(92.,-12.),lead-Vector2(36.,0.),lead,5.-.7*j,IRIS,PEARL,a)
				_star(lead,5.,ICE,a,.3)
		"envenom":
			var lip:=_opening_anchor(p,z)+Vector2(0.,13.)
			var sink:=smoothstep(.12,.5,t)
			var hit:=smoothstep(.47,.66,t)
			var drop:=lip+Vector2(-19.+19.*sink,-91.+91.*sink*sink)*z
			_stroke(drop-Vector2(5.,30.),drop-Vector2(2.,14.),drop,4.,ICE,EMERALD,a*(1.-hit))
			_stamp(self,DROPLET,drop,Vector2(41.+24.*hit,61.-45.*hit)*z,-.14+.14*sink,a*(1.-hit),Color("b6ffe3"))
			_swatch(2,lip,Vector2(121.,57.)*z*(.5+.5*hit),.04,a*hit)
			for k in [-1.,1.]:
				var crest:=lip+Vector2(k*51.*hit,-32.*sin(PI*hit*.83))*z
				_stroke(lip,lip+Vector2(k*24.,12.),crest,4.,EMERALD,PEARL,a*hit)
				_star(crest,7.,EMERALD,a*hit,.34)
		"accelerant":
			# The two reservoirs share a waist. Prime the lower one when
			# played; only a confirmed extra poison tick runs it backwards.
			var core:=_opening_anchor(p,z)
			var flip:=smoothstep(.12,.66,t)
			if not _packed_party():
				# The palm carries the glass. Keep the wider spinning silhouette outside the face.
				var palm:=_hand+Vector2(23.+16.*arc,-29.-21.*arc)
				palm.x=maxf(palm.x,_eyes.x+98.)
				var dock:=smoothstep(.664,.986,t)
				var low:=maxf(_eyes.y+105.,palm.y+22.)
				core=palm.bezier_interpolate(Vector2(palm.x,low),Vector2(spot.x,low),spot,dock)
			var tilt:=PI*flip-.17*(1.-flip)+.13*sin(TAU*flip)
			var lip:=core+Vector2(0.,31.)*z
			var fork:=core+Vector2(0.,-14.)*z
			var rise:=smoothstep(.024,.327,t)
			# Wind one bead round each side of the same hourglass and
			# catch both in the lower bowl. Reflux belongs to on_benefit.
			_g32_glass(self,core,Vector2(112.,123.)*z,tilt,a,0.)
			var bead:=lip.lerp(fork,rise)
			_stamp(self,DROPLET,bead,Vector2(47.,53.)*z,PI,a*(1.-smoothstep(.27,.361,t)),Color("ffd494"))
			for sign_x:float in [-1.,1.]:
				var delay:=.046 if sign_x>0. else .0
				var run:=smoothstep(.233,.789,t-delay)
				var wave:=sin(PI*run)
				var bright:=a*smoothstep(.205,.36,t-delay)*(1.-smoothstep(.65,.818,t-delay))
				if bright<.003:continue
				var neck:=fork+Vector2(sign_x*36.,-106.)*z
				var edge:=core+Vector2(sign_x*116.,15.)*z
				var end:=core+Vector2(0.,31.)*z
				if not _packed_party():
					neck.x=maxf(neck.x,_eyes.x+47.)
					edge.x=maxf(edge.x,_eyes.x+45.)
				var tip:=fork.bezier_interpolate(neck,edge,end,run)
				var tail:=maxf(.0,run-.34)
				var at:=fork.bezier_interpolate(neck,edge,end,tail)
				var c1:=fork.bezier_interpolate(neck,edge,end,lerpf(tail,run,.32))
				var c2:=fork.bezier_interpolate(neck,edge,end,lerpf(tail,run,.69))
				_g24_flow(self,at,c1,c2,tip,5.8*z,Color("896798"),Color("ecc07d"),bright*.85,run)
				var turn:=(tip-c2).angle()-PI*.5
				_stamp(self,DROPLET,tip,Vector2(45.+12.*wave,57.+13.*wave)*z,turn,bright,Color("ffda99"))
		"noxious_fumes":
			var neck:=_opening_anchor(p,z)+Vector2(0.,35.*z)
			for i in 3:
				var w:=clampf((t-.084*i)*1.42,0.,1.)
				var k:=-1. if i==1 else 1.
				var cloud:=neck+Vector2(23.*k*sin(PI*w),-83.*w-8.*i)*z
				var shade:=Color("8883c4") if i==0 else (Color("7fdfb5") if i==1 else Color("dcffbc"))
				_stamp(self,FOG,cloud,Vector2(118.+48.*w,67.+49.*w)*z,k*(.43-w*.8),a*sin(PI*w)*.89,shade)
		"fan_of_knives":
			if not _has_ink_fan:_draw_silver_cast(_cast,p,z,a)
		"automation":
			var hub:=_opening_anchor(p,z)
			for i in 5:
				var r:=TAU*(i*.2+sweep*.47)
				var tooth:=hub+Vector2((33.+25.*arc)*z,0.).rotated(r)
				_stroke(hub,hub.lerp(tooth,.62)+Vector2(0.,16.).rotated(r),tooth,3.,IRIS,ICE,a*.89)
				_star(tooth,8.,PEARL,a,r)
			_ink(self,2,hub,54.*z,-sweep*1.21,a)
		"beacon_of_hope":
			var mast:=_opening_anchor(p,z)+Vector2(0.,24.)
			var peak:=mast+Vector2(0.,-78.*arc)*z
			_stroke(mast,mast-Vector2(0.,22.),peak,6.,ICE,GOLD,a)
			for k in [-1.,1.]:
				var end:=peak+Vector2(k*(35.+42.*arc),-16.+33.*sweep)*z
				_stroke(peak,peak.lerp(end,.5)-Vector2(0.,12.),end,8.,GOLD,PEARL,a*.89)
			_star(peak,22.,PEARL,a,t*.65)
			_glow(peak,46.,GOLD,a*.63)
		"calamity":
			for i in 2:
				_stamp(self,LEAF,p+Vector2(-18.+29.*i,-11.*arc*i),Vector2(31.,44.)*z,.42*(i*2-1),a)
			_silver_center(p+Vector2(7.,-23.*arc),76.*z,.69,sin(TAU*t-.76),a)
		"entropy":
			var hub:=_opening_anchor(p,z)
			var flip:=smoothstep(.14,.69,t)
			var edge:=maxf(.022,absf(cos(PI*flip)))
			_stamp(self,LEAF,hub,Vector2(66.*edge,98.)*z,-.57+flip,a,ROSE if flip>.5 else ICE)
			for j in 4:
				var s:=Vector2(1.,0.).rotated(j*1.571+1.4*flip)
				_stamp(self,SHARD,hub+s*(29.+38.*sin(PI*flip))*z,Vector2(15.,30.)*z,flip*PI+j,a*.94)
		"eternal_armor":
			var chest:=_opening_anchor(p,z)
			for i in 2:
				var k:=float(i)*2.-1.
				var wing:=chest+Vector2(k*(59.-31.*sweep),26.-49.*arc)*z
				_stamp(self,WARD,wing,Vector2(48.,66.)*z,k*.53,a*.56,ICE)
			_stamp(self,WARD,chest+Vector2(0.,34.*(1.-arc)),Vector2(84.,103.)*z,-.12+.15*sweep,a)
		"fasten":
			var joint:=_opening_anchor(p,z)
			var latch:=smoothstep(.17,.43,t)
			for i in 2:
				var k:=float(i)*2.-1.
				var buckle:=joint+Vector2(k*(63.-54.*latch),0.)*z
				_stamp(self,THORN,buckle,Vector2(32.,51.)*z,k*.84,a)
				_stroke(buckle+Vector2(k*22.,-38.)*z,buckle-Vector2(k*19.,0.),buckle+Vector2(k*22.,38.)*z,6.,GOLD,IRIS,a)
			_star(joint,17.,PEARL,a*latch,.81)
		"mayhem":
			var hub:=_opening_anchor(p,z)
			for i in 3:
				var r:=i*2.094+sweep*3.5
				var loc:=hub+Vector2(48.*arc,0.).rotated(r)*z
				_stamp(self,LEAF,loc,Vector2(34.,51.)*z,r+.64,a)
				_star(loc+Vector2(0.,21.).rotated(r),5.,GOLD,a,.33)
		"nostalgia":
			var book:=_opening_anchor(p,z)
			var angle:=PI*1.78*sweep
			var prev:=book+Vector2(28.,15.)
			var card:=book+Vector2(41.*cos(angle),-53.*sin(angle))*z
			_stroke(prev,book+Vector2(75.,-117.)*z,book+Vector2(-42.,-14.)*z,3.5,IRIS,ROSE,a)
			_stroke(book+Vector2(-42.,-14.)*z,book+Vector2(-45.,67.)*z,prev,3.,ROSE,GOLD,a)
			_stamp(self,LEAF,card,Vector2(39.,57.)*z,-.8*arc,a,ROSE)
		"prep_time":
			var mast:=_opening_anchor(p,z)
			var rise:=mast+Vector2(0.,37.-72.*sweep)
			for i in 3:
				var tick:=mast+Vector2(0.,34.-22.*i)*z
				var span:=(36.+8.*i)*z
				_stroke(tick-Vector2(span,0.),tick+Vector2(0.,21.),tick+Vector2(span,0.),4.,IRIS,GOLD,a*smoothstep(.03,.33,t-.089*i))
			_stamp(self,SAND,rise,Vector2(43.,73.)*z,0.,a)
		"prowess":
			_stamp(self,WARD,p-Vector2(12.,-6.),Vector2(46.,52.),-.33,a)
			_silver_center(p+Vector2(19.,-8.*arc),79.,.59,sin(TAU*t-.49),a)
		"rolling_boulder":
			var rim:=_opening_anchor(p,z)
			var leap:=absf(sin(2.*PI*sweep))*(1.-.55*sweep)
			var c:=rim+Vector2(-58.+109.*sweep,19.-57.*leap)*z
			_stroke(rim-Vector2(68.,-11.)*z,rim+Vector2(0.,48.)*z,rim+Vector2(60.,15.)*z,5.,IRIS,ICE,a)
			_stamp(self,SHARD,c,Vector2(55.,71.)*z,2.2*PI*sweep,a,quiet)
			_star(c+Vector2(5.,27.),9.,PEARL,a*(1.-leap),.18)
		"stratagem":
			var hub:=_opening_anchor(p,z)
			var pick:=smoothstep(.26,.54,t)
			for k in [-1.,1.]:
				var tip:=hub+Vector2(k*(42.-15.*pick),15.+17.*pick)*z
				_stamp(self,LEAF,tip,Vector2(36.,54.)*z,k*.29,a*(.88-.35*pick),quiet)
			var kept:=hub+Vector2(0.,7.-50.*pick)*z
			_stamp(self,LEAF,kept,Vector2(44.,67.)*z,0.,a,GOLD)
			_star(kept+Vector2(0.,-32.)*z,10.,PEARL,a*pick,.62)

# Stitch long-lived details into existing surfaces. Only the worn group can
# spend its ink. Short effects keep their previous time envelope.
func _embroidery() -> void:
	var airy:=1.-.47*_crowd
	var wave:=sin(_clock*1.87)
	var quiet_card:=Color("c6dbf8")
	if _chart>.008:
		var shiver:=_lit("wraith_form")
		if shiver>.004:
			_stamp(self,MANTLE,_land(.288,.395),Vector2(-138.,119.)*airy,-.24+.12*wave,shiver*(.72-.54*_crowd),Color("afa8ec"))
		var eyes:=_lit("sneaky")
		if eyes>.004:
			_stamp(self,GAZE,_land(.404,.64),Vector2(121.,86.)*airy,.0,eyes*(.98-.70*_crowd))
	if _lake>.005:
		var swift:=_lit("speedster")
		if swift>.004:
			_swatch(1,Vector2(-88.*_room,-23.),Vector2(108.,42.)*airy,.02,swift*(.82+.18*wave))
	if _packed_party() and _show(3)>.004:
		var ghost:=_lit("phantom_blades")
		if ghost>.004 and _case_fold<.5:
			var draw:=.44+.56*sin(1.79*_clock)
			var hilt:=_pleat(.49)+Vector2(-6.*draw,17.+3.*wave)
			var tilt:=-1.72+.13*wave+.045*_angles[0]
			var under:=.13 if _cast in ["phantom_blades","fan_of_knives","infinite_blades"] else .73
			_silver_at(hilt,(79.+10.*draw)*airy,tilt,sin(_clock*2.05),ghost*under)
		var jewel:=_lit("accuracy")
		if jewel>.004 and _case_fold<.5:
			_stamp(self,GLINT,_pleat(.438),Vector2(41.,42.)*airy,.25*wave,jewel*.91)
	if _boat>.004 and (_chart<=.48 or _packed_party()):
		var mast:=_focus(4)
		var plate:=_lit("plating")
		if plate>.004:
			_stamp(self,WARD,mast+Vector2(-26.,18.),Vector2(27.,31.)*airy,.03,plate)
		var flame:=_lit("panache")
		if flame>.004:
			_star(mast+Vector2(14.,-26.+2.*wave),9.7,GOLD,flame,.5)
		var beacon:=_lit("beacon_of_hope")
		if beacon>.004:
			_swatch(0,mast+Vector2(0.,-29.),Vector2(58.,61.)*airy,-.15,beacon)
		var stone:=_lit("rolling_boulder")
		if stone>.004:
			_stamp(self,SHARD,mast+Vector2(27.,1.),Vector2(18.,24.)*airy,.34+_clock*.64,stone*.94,IRIS)
		var timer:=_lit("prep_time")
		if timer>.004:
			_stamp(self,SAND,mast+Vector2(-37.,-11.),Vector2(17.,27.),-.2,timer)
		var lamp:=_lit("calamity")
		if lamp>.004:
			_silver_center(mast+Vector2(37.,-13.),47.*airy,.49,.66*sin(_clock*1.46),lamp)
		var picked:=_lit("stratagem")
		if picked>.004:
			_stamp(self,LEAF,mast+Vector2(-47.,-17.),Vector2(17.,26.)*airy,-.3,picked)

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

func _party_charms() -> void:
	var box:=_show(3)
	var glass:=_show(2)
	var alpha:=maxf(_boat,maxf(box,glass))
	if alpha<.005:return
	var above:=_packed_above()
	var size:=.76 if above else 1.
	var crest:=_pendant(4)+Vector2(0.,13. if above else 0.)
	var fan:=_pendant(3)
	var flask:=_pendant(2)
	var pin:=crest+Vector2(-9.,23.)*size
	if above:
		# Fold the existing shoulder ribbon behind the ear, then braid it into the
		# hanging knife case. No straight plumb lines down the character's face.
		var hook:=Vector2(-54.,-215.)+((_root-Vector2(-8.,-130.))*.16).limit_length(7.)
		var knot:=fan+Vector2(-9.,4.)
		var bow:=Vector2(-80.+7.*sin(_clock*1.73),-272.)
		_stroke(hook,bow,knot,13.,IRIS,Color("9177bb"),.69*alpha)
		_stroke(hook+Vector2(2.,0.),bow+Vector2(6.,0.),knot,2.3,ROSE,PEARL,.83*alpha)
		_stroke(knot,knot.lerp(pin,.55)+Vector2(-10.,-8.),pin,5.,IRIS,ROSE,.6*alpha)
		_star(knot,5.2,PEARL,.69*alpha)
	else:
		var start:=_root+Vector2(13.,4.)
		var mid:=pin.lerp(start,.52)+Vector2(0,45.)
		_stroke(start,mid,pin,9.,IRIS,ICE,.62*alpha)
		_stroke(start,mid+Vector2(0.,8.),pin,2.,PEARL,ROSE,.94*alpha)
	_pin(pin,alpha)
	if _boat>.004:
		_glow(crest,43.*size,ROSE,_boat*.29)
		_tex(SAIL,crest,Vector2(82.,66.)*size,.071*sin(_clock*1.23),_boat,Color("fff3fa"))
		_star(crest+Vector2(15.,-14.)*size,6.*size,PEARL,_boat*.87)
	if box>.004:
		var tilt:=-.15+_angles[0]*.16
		var open:=_lit("fan_of_knives")
		_rope(pin,fan+Vector2(36.,-8.)*size,box)
		if not _wet_points.is_empty():_flush_wash()
		# The pocket and fan move as one. Use existing atlas frames in a single
		# contiguous pass, so the three readable silhouettes share a texture.
		if open>.004:
			var fold:=.53+.055*sin(_clock*1.83)+.14*_accent(3)
			var shimmer:=sin(_clock*2.23)
			for k in 3:
				var side:=float(k-1)
				var point:=fan+Vector2(8.5*side,-6.+2.*absf(side))*size
				_silver_at(point,(74.-6.*absf(side))*size,tilt*.39+side*fold,.27*shimmer+.24*side,open)
		var dims:=Vector2(111.,41.)*size
		draw_set_transform(fan+Vector2(0.,6.)*size,tilt)
		draw_texture_rect_region(WEFT,Rect2(-dims*.5,dims),Rect2(0.,5.,1536.,430.),Color(1.,1.,1.,box))
		draw_set_transform(Vector2.ZERO)
		_star(fan+Vector2(2.,4.)*size,6.5*size,GOLD,box*.86)
	if glass>.004:
		var tilt:=_angles[1]-.15
		_rope(pin,flask+Vector2(4.,-17.).rotated(tilt)*size,glass)
		_glow(flask,32.*size,ICE,glass*.16)
		_tex(FLASK,flask,Vector2(60.,66.)*size,tilt,glass,Color("e2eafa"))
		var fall:=fposmod(.74*_clock,1.)
		_stamp(self,DROPLET,flask+Vector2(0.,21.+17.*fall*fall)*size,Vector2(9.,14.)*size,0.,_lit("envenom")*(1.-smoothstep(.58,1.,fall)))

# Close states show a short piece of the same sky. The left tip curves back,
# with the lining on the underside. Sampling just the middle of the mountain
# texture keeps the tower and the upper curl reserved for a fully opened sky.
# The hem has two faces. A second, delayed fold carries the reflected star.
# Footwork pulls a cool slipstream along the underside of the very same seam.
func _folded_horizon() -> void:
	var echo:=_lit("afterimage")
	var step:=_lit("footwork")
	var glow:=_herald("afterimage")
	var wind:=_herald("footwork")
	var a:=_close_silk*_chart
	var breadth:=minf(222.+46.*echo+26.*_dawn+19.*glow+18.*wind,390.*_room)
	if breadth<56.:return
	var pin:=_pinbone+Vector2(-1.,4.)
	if not _wet_points.is_empty():_flush_wash()
	if echo>.015:
		_mirror_train(pin,breadth,echo,step,glow,wind,a*echo*.81,1)
	if step>.015:
		_mirror_train(pin,breadth,echo,step,glow,wind,a*step,2)
	_mirror_train(pin,breadth,echo,step,glow,wind,a,0)

var _pleats25:=PackedVector4Array()
var _ripples25:=PackedVector3Array()
var _seam_uv25:Array[PackedVector2Array]=[]

func _cut_silk25(n:int) -> void:
	for layer in 3:
		var uv:=PackedVector2Array()
		for i in range(n+1):
			var d:=float(i)/n
			var arc:=sin(d*PI)
			if layer==0:
				var free:=smoothstep(.0,.70,d)
				_pleats25.append(Vector4(d,arc,free,smoothstep(.61,1.,d)))
				_ripples25.append(Vector3(18.*sin(PI*d*1.66),17.*sin(d*5.)*free,smoothstep(.07,.47,d)*(.6+.4*arc)))
			for j in 4:
				var v:=j/3.
				if layer==1:uv.append(Vector2(.564-.409*d,.6-.32*v+.03*arc))
				elif layer==2:uv.append(Vector2(.59-.38*d,.397+.231*v))
				else:uv.append(Vector2(.614-.483*d,.282+.415*v-.034*arc))
		_seam_uv25.append(uv)

func _mirror_train(pin:Vector2,breadth:float,echo:float,step:float,glow:float,wind:float,a:float,layer:int) -> void:
	var back:=layer==1
	var stream:=layer==2
	var t:=_clock*1.61-(.68 if back else (.32 if stream else 0.))
	var verts:=PackedVector2Array()
	var cols:=PackedColorArray()
	var edge:=PackedVector2Array()
	var shades:=PackedColorArray()
	var seed:=Vector2.ZERO
	var size:=0.
	var n:=24
	if _pleats25.is_empty():_cut_silk25(n)
	var uv:PackedVector2Array=_seam_uv25[layer]
	verts.resize((n+1)*4)
	cols.resize((n+1)*4)
	edge.resize(n+1)
	shades.resize(n+1)
	var sway:=Vector4(sin(t),sin(t+5./3.),sin(t+10./3.),sin(t+5.))*1.94
	var corner:=19. if back else 18.+7.*sin(t)
	var tone:=Color("b5f3ff") if stream else (Color("ffb4cf") if back else Color("ffd699"))
	var width:=breadth*(1.053 if back else (1.083 if stream else 1.))
	for i in range(n+1):
		var params:=_pleats25[i]
		var d:=params.x
		var arc:=params.y
		var free:=params.z
		var curl:=params.w
		var drift:=(sin(5.4*d+t)*8.8+_cloth[7]*.51)*free
		var x:=pin.x-d*width+curl*corner
		var y:=lerpf(pin.y,_root.y-4.,free)+_ripples25[i].x+drift-6.*glow*arc
		y+=free*(8.-25.*step+16.*echo)+curl*(9.+34.*step-22.*echo)
		var h:=(21.+29.*arc+15.*echo+7.*_dawn+10.*glow)*(.69+.31*free)*(1.-.986*curl)
		if back:
			y+=curl*(24.+14.*cos(t))
			y-=free*(30.+12.*glow+11.*sin(t+2.1*d))+8.*arc
			h*=.78
		if stream:
			y+=free*(27.+11.*wind+12.*sin(t*.84+d*6.1))+7.*arc
			x+=_ripples25[i].y
			h=(16.+16.*arc+14.*wind)*(.60+.4*free)*(1.-.985*curl)
		for j in 4:
			var v:=float(j)/3.
			var pt:=Vector2(x+(.35-d)*h*(v-.5)*arc,y+(v-.47)*h+sway[j]*arc)
			verts[i*4+j]=pt
			var light:=.88+.15*v+.15*sin(8.7*d+1.8*v+t)+glow*.15
			var c:=Color(light,light*.97,1.04,a)
			if back:c=Color(1.20*light,.79*light,1.04,a*(.68+.30*v))
			if stream:c=Color(.69*light,1.11*light,1.14,a*.85)
			cols[i*4+j]=c
			if j==3:
				edge[i]=pt
				shades[i]=Color(tone,a*_ripples25[i].z)
				if i==17:seed=pt-Vector2(0.,.50*h)
				if i==17:size=h
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),_grid_index(n,3),verts,cols,uv,PackedInt32Array(),PackedFloat32Array(),NIGHT.get_rid())
	draw_polyline_colors(edge,shades,1.8 if not stream else 2.1,true)
	if stream:
		var path:=edge[18].lerp(edge[16],.5)-Vector2(0.,7.)
		_stamp(self,WIND,path+Vector2(41.,-5.),Vector2(126.+34.*wind,27.+18.*wind),.06+.09*sin(t),a*(.12+.77*wind),Color("a9ebff"))
		_ink(self,7,path,26.+12.*wind,-.21,a)
	elif echo>.02:
		var radius:=minf(size*.9,35.+13.*glow)
		_ink(self,6,seed,radius*(.74 if back else .84),-.05+.15*sin(t),a*echo,Color("ffd1ed") if back else PEARL)
	else:
		_ink(self,7,seed,24.+9.*wind,-.12,a)


func _draw() -> void:
	# Caches are per costume. Rebuild the index table if many different combinations accumulate.
	if _indices.size()>2048:
		_indices.clear()
	_brush_cursor=0
	if _cue_only:
		if _decanting:_decant()
		elif _chapter == "card_backflip_star":_passage()
		return
	_painting=true
	if _chart>.004:
		if _close_silk>.004 and not _packed_party():_folded_horizon()
		if _close_silk<.996 or _packed_party():
			_textile()
			_depth()
			_moon()
	_shore()
	if _packed_party():
		_party_charms()
	else:
		_sail()
		_border()
		_blades()
		_vial()
	_fleeting()
	_flush_wash()
	_painting=false
	_embroidery()
	if not _packed_party():
		_prescription()
		_hang_flask()
		_guardians()
		if _boat>.005 and _chart>.48:_river()
		_library()
		_footfalls()
	_echo_notes()
	_opening()
	# on_benefit is called for a confirmed Sneaky gain, not on cast.
	var guard := _answer("sneaky")*_lit("sneaky")
	if guard>.004:
		var side := -1. if _rear>0. or _ahead<=0. else 1.
		var room := _rear if side<0. else _ahead
		var size := clampf((room-79.)/145.,.55,1.) if room>0. else 1.
		var fold := smoothstep(.02,.216,float(_flashes["sneaky"]))
		var edge := Vector2(side*(112.+23.*fold)*size,-37.-86.*fold)
		_stamp(self,MANTLE,edge,Vector2(-side*124.,47.+106.*fold)*size,side*(.75-.48*fold),guard*.91,Color("adcded"))
		_stamp(self,GAZE,edge,Vector2(107.,67.*fold)*size,-side*.16,guard*fold)
	if _decanting:_decant()
	if _chapter=="card_backflip_star" and _spot>0.0:
		_passage()
	if _spot>0.001:
		_glow(_near,41,Color("edb481"),_spot*.35*smoothstep(61.,89.,_near.distance_to(_eyes)))
		_glow(_far,43,ICE,_spot*.34*smoothstep(61.,89.,_far.distance_to(_eyes)))


# Small, rig-bound cues are part of the casting gesture. They do not
# travel to an enemy or imply a successful application of poison.
# The bottle rises while the wrist opens. Once a crest breaks away it
# follows its own parabola instead of sticking to the withdrawing hand.
func _pour(t:float, lip:Vector2) -> void:
	var glass:=Color("42358e")
	var mint:=Color("56e6c3")
	var pearl:=Color("effed4")
	var wet:=smoothstep(.186,.252,t)*(1.-smoothstep(.316,.393,t))
	if wet>.003:
		_glow(lip,24.,mint,wet*.74)
		draw_circle(lip,4.5,Color(pearl,.83*wet),true,-1.,true)
	var u:=(t-.248)/.355
	if u<=0. or u>=1.:return
	var envelope:=smoothstep(0.,.21,u)*(1.-smoothstep(.60,.989,u))
	var reach:=.65 if _packed_party() else 1.
	var origin:=lip.lerp(Vector2(128,-208),smoothstep(.281,.352,t))
	var head:=origin+Vector2((10.+127.*u)*reach,-13.-117.*u+196.*u*u)
	var tail:=lip.lerp(head-Vector2(33.*reach,57.*u-27.),smoothstep(.317,.383,t))
	var bend:=tail.lerp(head,.56)+Vector2(0,-15.-5.*sin(PI*u))
	_stroke(tail,bend+Vector2(0,4),head,15.1,glass,Color("3c7c9f"),envelope*.91)
	_stroke(tail,bend,head,10.7,Color("c8c4ff"),mint,envelope)
	_stroke(tail,bend+Vector2(0,-5),head,3.4,mint,pearl,envelope)
	var r:=11.*(.60+.40*sin(PI*u))
	_glow(head,26.,mint,.44*envelope)
	draw_circle(head,r,Color(glass,envelope),true,-1.,true)
	draw_circle(head+Vector2(0,-1.3),r*.855,Color(mint,envelope),true,-1.,true)
	draw_circle(head+Vector2(-.4,-1.9),r*.67,Color("3a9fb9",envelope*.84),true,-1.,true)
	draw_arc(head+Vector2(0,-1.3),r*.62,.20,1.85,9,Color(mint,envelope),1.65,true)
	draw_circle(head+Vector2(2.3,-4.2),r*.34,Color(pearl,envelope),true,-1.,true)
	draw_circle(head+Vector2(-3,-1.5),r*.14,Color(pearl,envelope*.75),true,-1.,true)
	for i in (4 if _high else 2):
		var v:=u-i*.062
		if v<.01:continue
		var cross:=(-1. if i%2==0 else 1.)*(15.+4.*i)
		var fleck:=origin+Vector2((11.+(115.-5.*i)*v)*reach,-20.-87.*v+152.*v*v+cross*sin(v*PI))
		var shine:=envelope*smoothstep(.018,.24,v)
		draw_circle(fleck,5.3-.76*i,Color(mint,shine*.95),true,-1.,true)
		draw_circle(fleck+Vector2(1,-1),2.2-.31*i,Color(pearl,shine),true,-1.,true)


func _decant() -> void:
	var t:=_time
	var mist:=_chapter=="card_brew_haze"
	var stab:=_chapter=="card_brew_poisoned_stab"
	if not mist and not stab:
		_pour(t,_flask_lip)
		return
	var beat:=.64 if mist else .16
	var x:=t-beat
	var appear:=smoothstep(-.114,.012,x)*(1.-smoothstep(.066,.302,x))
	if appear<.005:
		return
	var teal:=Color("56d4c4")
	var opal:=Color("efffd8")
	var blue:=Color("8869b6")
	var spout:=_flask_lip
	if stab:
		# A single bead runs out to the tip as the wrist straightens.
		var start:=_flask_lip
		var end:=_flask_tip
		var shine:=start.lerp(end,smoothstep(-.09,.042,x))
		_stroke(start,start.lerp(end,.56)+Vector2(0,-1.4),end,7,blue,teal,appear*.85)
		_stroke(start,start.lerp(end,.52),end,2.8,teal,opal,appear)
		_glow(shine,11,teal,appear*.90)
		return
	_glow(spout,16,teal,appear*.58)
	# One broad fan follows the open wrist. The strands have different
	# radii but share a taper, leaving the hand and face uncovered.
	for j in 3:
		var u:=smoothstep(-.084+.026*j,.205+.021*j,x)
		var tip:=spout+Vector2(9+u*(101.-j*12),6.+(j-1)*u*48.-17.*sin(u*PI))
		var bend:=spout.lerp(tip,.45)+Vector2(11,-12.-j*3)
		_stroke(spout,bend,tip,12.-j,blue,teal,appear*.55)
		_stroke(spout,bend+Vector2(-1,1),tip,2.6,teal,opal,appear*.91)
		_glow(tip,9,teal,appear*.8)



# Stage units are rig units / 3. The sweep stays on the ground, away from
# the target layer. It is a pose cue and cannot report or resolve a hit.
# R22 sky. All shapes and vertex colours below are computed at script load.
# Two independent depths share neither texture, silhouette nor animation clock.
static func _sky_cloud(near:bool) -> ArrayMesh:
	var nx:=76 if near else 62
	var ny:=17 if near else 20
	var ink:=FastNoiseLite.new()
	ink.seed=1239 if near else 4093
	ink.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ink.frequency=.026 if near else .019
	ink.fractal_octaves=3
	ink.fractal_gain=.48
	var verts:=PackedVector2Array()
	var rgba:=PackedColorArray()
	var ids:=PackedInt32Array()
	var deep:=Color("433986")
	var violet:=Color("856ac7")
	var haze:=Color("b494ed")
	var ice:=Color("b3c9ff")
	var lilac:=Color("f4c9ff")
	for i in nx+1:
		var u:=2.*float(i)/nx-1.
		var x:=u*255.
		var crest:=80.*u*u+6.*sin(u*7.3)+7.*sin(2.6+u*12.)
		var ridge:=crest-12.+sin(u*5.5+1.)*17. if near else crest
		var span:=(45.+13.*sin(9.*u)) if near else 85.+17.*cos(10.*u-.5)
		var edge:=1.-smoothstep(.68,1.,absf(u))
		var tide:=ink.get_noise_2d(x*1.2,0.)
		# Let light break through in several valleys rather than painting
		# an uninterrupted arc. Stagger the breaks between the two depths.
		var gap:=smoothstep(.024,.19,absf(u-(.12 if near else -.12)))
		var fissure:=smoothstep(.028,.205,absf(u+(.62 if near else -.54)))
		var window:=(.14+.86*gap)*(.32+.68*fissure)
		for j in ny+1:
			var v:=2.*float(j)/ny-1.
			var y:=ridge+v*span
			var fog:=ink.get_noise_2d(x,y*1.4)
			var lane:=v+.48*tide+.29*fog
			var veil:=edge*(1.-smoothstep(.48,1.,absf(v)))
			var hue:Color
			var a:float
			if near:
				var core:=1.-smoothstep(.03,.6,absf(lane))
				var silk:=smoothstep(-.35,.36,fog)
				hue=haze.lerp(ice,.5+.5*sin(7.*u+fog)).lerp(lilac,core*silk*.83)
				a=veil*window*(.10+.64*core)*(.22+.78*silk)
			else:
				var body:=1.-smoothstep(.16,1.,absf(lane))
				var dust:=smoothstep(-.37,.37,fog)
				hue=deep.lerp(violet,dust*.87).lerp(haze,.25*body)
				a=veil*window*(.09+.60*body)*(.51+.49*dust)
			verts.append(Vector2(x,y))
			rgba.append(Color(hue,a))
			if i>0 and j>0:
				var n:=i*(ny+1)+j
				var k:=n-ny-1
				ids.append(k-1)
				ids.append(k)
				ids.append(n)
				ids.append(k-1)
				ids.append(n)
				ids.append(n-1)
	return _sky_mesh(verts,rgba,ids)

static func _sky_mesh(points:PackedVector2Array,inks:PackedColorArray,indices:PackedInt32Array) -> ArrayMesh:
	var channels:=[]
	channels.resize(Mesh.ARRAY_MAX)
	channels[Mesh.ARRAY_VERTEX]=points
	channels[Mesh.ARRAY_COLOR]=inks
	channels[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,channels)
	return mesh

# A quiet field of tiny violet and blue-white stars, from a local fixed seed.
# Centre plus eight faded tips gives each point a soft falloff without an image.
static func _sky_grains() -> ArrayMesh:
	var rng:=RandomNumberGenerator.new()
	rng.seed=90276
	var verts:=PackedVector2Array()
	var rgba:=PackedColorArray()
	var ids:=PackedInt32Array()
	for i in 148:
		var u:=rng.randf_range(-.952,.952)
		var spread:=(rng.randf()+rng.randf()+rng.randf()-1.5)
		var mid:=Vector2(255.*u,80.*u*u+10.*sin(u*7.3)-6.+spread*49.)
		var size:=rng.randf_range(.88,2.4)
		var gleam:=1. if i%14 else 2.7
		var hue:=Color("afcfff").lerp(Color("ffddf8"),rng.randf())
		var brightness:=rng.randf_range(.54,.98)*(1.-smoothstep(.68,.98,absf(u)))
		var first:=verts.size()
		verts.append(mid)
		rgba.append(Color(hue,brightness))
		for j in 8:
			var offset:=Vector2.from_angle(j*PI*.25)*size
			if j%2==0:offset*=gleam
			verts.append(mid+offset)
			rgba.append(Color(hue,0.))
			ids.append(first)
			ids.append(first+1+j)
			ids.append(first+1+((j+1)%8))
	return _sky_mesh(verts,rgba,ids)

static var _sky_depth:=_sky_cloud(false)
static var _sky_vapour:=_sky_cloud(true)
static var _sky_dust:=_sky_grains()

func _sky_peel(j:int,t:float) -> void:
	var beat:=.386 if j==0 else .497
	var weight:=smoothstep(beat-.225,beat-.112,t)*(1.-smoothstep(beat-.019,beat+.016,t))
	if weight<.004:return
	var pos:=_near if j==0 else _far
	var hue:=Color("ffdda3") if j==0 else Color("b9ecff")
	var tilt:=lerpf(-.68 if j==0 else -.31,1.49,smoothstep(beat-.136,beat-.012,t))
	var count:=9 if _high else 5
	for k in count:
		var u:=fposmod((t-beat)*4.86+.618*k,1.)
		var p:=pos+Vector2(sin(18.1*k+7.*t)*u*17.,-13.-u*52.).rotated(tilt-.42*u)
		var a:=weight*(1.-u)*smoothstep(43.,75.,p.distance_to(_eyes))
		if a>.01:
			draw_circle(p,.88+1.48*a,Color(hue,a),true,-1.,true)

func _sky_reach() -> void:
	var t:=_time
	var lift:=smoothstep(.018,.177,t)
	var fold:=smoothstep(.471,.779,t)
	var alpha:=lift*(1.-fold)
	if alpha<.003:return
	var left:=minf(255.,_rear*.58) if _rear>0. else 255.
	var right:=minf(255.,_ahead*.58) if _ahead>0. else 255.
	var sx:=(left+right)/510.*(.68+.32*lift-.12*fold)
	var sy:=.68+.32*lift-.25*fold
	var drift:=smoothstep(.08,.72,t)
	var origin:=Vector2(.5*(right-left),-302.-58.*lift+54.*fold)
	var haze:=alpha*(.69 if _cue_only else 1.)
	var back:=Transform2D(0.,Vector2(sx,sy),0.,origin)
	var near:=Transform2D(.044-.073*drift,Vector2(sx*.95,sy),0.,origin+Vector2((-17.+35.*drift)*sx,8.*sin(8.*t)))
	var dust:=Transform2D(0.,Vector2(sx,sy),0.,origin+Vector2((11.-17.*drift)*sx,-7.*drift))
	draw_mesh(_sky_depth,null,back,Color(Color.WHITE,haze))
	draw_mesh(_sky_vapour,null,near,Color(Color.WHITE,haze*(.74+.23*sin(6.3*t))))
	draw_mesh(_sky_dust,null,dust,Color(Color.WHITE,alpha*(.67 if _cue_only else 1.)))
	if _posed:
		for j in _star_capacity:
			_sky_peel(j,t)
# End R22 sky.

func _passage() -> void:
	_sky_reach()
	var t:=_time
	var weight:=smoothstep(.128,.195,t)*(1.-smoothstep(.406,.506,t))
	if weight>.003:
		var u:=clampf((t-.147)/.295,0.,1.)
		var cut:=Vector2(276.-531.*u,-39.+8.*sin(u*PI))
		var heel:=Vector2(minf(308.,cut.x+148.+u*128.),-49.+9.*u)
		var belly:=cut.lerp(heel,.49)+Vector2(0,31.-u*7.)
		var point:=cut+Vector2(-13,-3)
		var edge:=cut.lerp(belly,.69)+Vector2(0,2)
		var intensity:=weight*(1.-.5*smoothstep(.39,.49,t))
		# Magenta steel against bright floors, amber edge against deep shadow.
		_stroke(point,belly+Vector2(2,-4),heel,27.,INK,Color("c06685"),.74*intensity)
		_stroke(point,belly,heel,16.,Color("ef8c79"),Color("a15aa3"),.98*intensity)
		_stroke(point,belly+Vector2(0,6),heel,5.4,PEARL,Color("ff9d68"),intensity)
		_stroke(point+Vector2(2,0),cut+Vector2(15,-3),edge,7.8,Color("fffde4"),GOLD,intensity)
		_stroke(point,cut+Vector2(21,-16),edge+Vector2(-4,-12),3.3,PEARL,ROSE,.9*intensity)
		_glow(cut+Vector2(13,0),21,GOLD,.38*intensity)
		if _high:
			var echo:=cut+Vector2(44,-10)
			_stroke(echo,belly+Vector2(25,-19),heel+Vector2(19,-7),3.2,ROSE,IRIS,.68*intensity)
			_stroke(cut+Vector2(17,9),belly+Vector2(13,17),heel+Vector2(-20,3),1.55,PEARL,ROSE,.62*intensity)
			for k in 4:
				var skid:=fposmod(7.2*t+.27*k,1.)
				var mark:=Vector2(cut.x+40.+163.*skid,-9.-7.*sin(k+skid*PI))
				_stroke(mark,mark+Vector2(7,-1),mark+Vector2(13+9.*skid,1),2.3,PEARL,GOLD,.67*intensity*(1.-skid))
	# A short transfer at each hand. Skip the chord once the partner
	# peels away so that it never sweeps across the inverted face.
	for j in _star_capacity:
		var beat:=.386 if j==0 else .497
		var veil:=smoothstep(beat-.015,beat+.005,t)*(1.-smoothstep(beat+.028,beat+.076,t))
		if veil<.002:continue
		var star:=_near if j==0 else _far
		var card:=_card1 if j==0 else _card2
		var tint:=GOLD if j==0 else ICE
		_glow(card,26,tint,veil*.65)
		if star.distance_squared_to(card)>4.:
			_stroke(star,star.lerp(card,.55)+Vector2(7 if j==0 else -7,4),card,3.2,tint,PEARL,veil*.76)

# Same ten samples and two independent waves. Feather both shoulders
# in one indexed strip, sharing the hot centre vertices at each join.
var _foam_x:=PackedFloat64Array()
var _foam_y:=PackedFloat64Array()
var _foam_hue:=PackedColorArray()
var _foam_drift:=PackedVector2Array()
var _foam_path:=PackedVector2Array()

func _prepare_foam() -> void:
	_foam_path.resize(10)
	_foam_drift.resize(10)
	for i in 10:
		var u:=float(i)/9.
		_foam_x.append(cos(PI*u))
		_foam_y.append(maxf(0.,sin(PI*u)))
		_foam_hue.append(ICE.lerp(PEARL,u))

func _foam_band(k:float,echo:bool) -> void:
	var first:=_wet_points.size()
	_wet_tri.append_array(_grid_index(9,3,first))
	_wet_uv.append_array(_solid_uv[9])
	var half_width:=.595 if echo else .76
	var strength:=k*.81*(.51 if echo else 1.)
	var prev:=(_foam_path[1]-_foam_path[0]).normalized()
	for i in 10:
		var p:=_foam_path[i]
		var lead:=(_foam_path[i+1]-p).normalized() if i<9 else prev
		var normal:=(prev+lead).orthogonal()/maxf(.35,1.+prev.dot(lead))
		var core:=normal*half_width
		var edge:=normal*(half_width+1.25)
		_wet_points.append(p-edge)
		_wet_points.append(p-core)
		_wet_points.append(p+core)
		_wet_points.append(p+edge)
		var hue:=PEARL if echo else _foam_hue[i]
		var dye:=Color(hue,strength*_foam_y[i])
		var clear:=Color(hue,0.)
		_wet_colors.append(clear)
		_wet_colors.append(dye)
		_wet_colors.append(dye)
		_wet_colors.append(clear)
		prev=lead

func _shoals_front() -> void:
	if _lake<=.20 or _turn_fade>.25 or _close_silk>.9:return
	if _foam_x.is_empty():_prepare_foam()
	if _high:
		for i in 10:
			var q:=float(i)/9.
			_foam_drift[i]=Vector2(-10.+14.*q,3.1+1.6*sin(q*4.+_clock*2.))
	# _draw and _dress are separate synchronous CanvasItem draws. Both
	# finish their own batch, the heel glints remain above the actor.
	for j in 2:
		var leg:=_boot if j==0 else _instep
		var k:=_support[j]*_lake
		if k<.06:continue
		var c:=Vector2(clampf(leg.x,-115.,114.)+6.,-3. if j==0 else -8.)
		var phase:=sin(2.03*_clock+j)
		var peak:=sin(_landing[j]*PI)
		var w:=24.+phase*4.1+17.*peak
		var base:=Vector2(w*1.33,7.+peak*3.)
		_reflected_light(c,base,Color("916ec7",k*.46))
		for i in 10:
			var t:=float(i)/9.
			_foam_path[i]=c+Vector2(_foam_x[i]*w,_foam_y[i]*(5.6+peak*3.)-6.*t-3.)
		_foam_band(k,false)
		if _high:
			var swing:=Vector2(4.*phase,0.)
			for i in 10:
				_foam_path[i]+=_foam_drift[i]+swing
			_foam_band(k,true)
		if peak>.05:
			var p:=c+Vector2(24.+12.*_landing[j],-peak*14.)
			_disk(p,1.92,Color(ICE,k*peak))
	if not _wet_points.is_empty():_flush_wash(_trim.get_canvas_item())

# The pocket is cut from the painted middle of the existing train. Its
# feathered ends disappear into the diagonal edge of the costume.
# One long reflected blade emerges from the stitched case. The three real inlays keep their own rhythm.
# Silver face from the existing moonsteel atlas. Cache its folded UVs, then
# move only the transform and the little reflection across the blade.
var _moon_verts26:=PackedVector2Array()
var _moon_uv26:=PackedVector2Array()
var _moon_cols26:=PackedColorArray()
func _edge26() -> void:
	for row in 6:
		var along:float=[-.09,.0,.34,.67,.91,1.][row]
		var tex_y:float=[394.,352.,228.,112.,37.,8.][row]
		var alpha:float=[0.,.61,.90,.99,1.,.98][row]
		var widths:float=[.127,.132,.128,.131,.114,.060][row]
		var warmth:=smoothstep(.22,.96,along)
		for seam in 3:
			var col:=Color(1.12,1.16,1.15).lerp(Color(1.52,1.16,.70),warmth)
			if seam==0:col=Color(.48,.65,.98).lerp(Color(1.15,.71,.54),warmth)
			if seam==1:col=Color(1.35,1.38,1.39).lerp(Color(1.73,1.41,1.06),warmth)
			_moon_cols26.append(Color(col,alpha))
			_moon_verts26.append(Vector2((seam-1)*widths,-along))
			_moon_uv26.append(Vector2((640.+(seam-1)*75.)/1024.,(640.+tex_y)/2560.))

func _phantom25(at:Vector2,power:float,flare:float,forge:float) -> void:
	if power<.005:return
	if _moon_verts26.is_empty():_edge26()
	var breath:=sin(_clock*1.76)
	var lift:=sin(_clock*2.31)
	var angle:=lerpf(-2.566,-1.96,_lake)-.059*breath+.06*flare
	var length:=(96.+5.*lift+15.*flare)*(1.+.045*_lake)
	var root:=at+Vector2(-19.-6.*forge,6.+2.*breath)
	var axis:=Vector2.UP.rotated(angle)
	var tip:=root+axis*length
	var twin:=root+axis*length*.46+axis.orthogonal()*(15.+2.*breath+7.*flare)
	var p:=power*(1.+.19*_crowd)
	# The tail and the lamp on the water are different planes. Keep both
	# silhouettes by limiting the penumbra to the crossing under the steel.
	_stamp(_trim,_light,root.lerp(tip,.43)+Vector2(2.15,2.45),Vector2(35.,length*1.34),angle,.88*p,Color("1e1438"))
	if _lake>.005:
		_stamp(_trim,_light,root.lerp(tip,.74),Vector2(38.,length*1.23),angle,.83*p*_lake,Color("1b1032"))
	_stamp(_trim,ECHO_KNIFE,twin,Vector2(length*.59,length*1.09),angle-.152,p*(.79+.15*flare),Color("90d5ff"))
	_trim.draw_set_transform(root,angle,Vector2.ONE*length)
	var cols:=_moon_cols26
	if p<.999:
		cols=cols.duplicate()
		for i in cols.size():cols[i].a*=p
	RenderingServer.canvas_item_add_triangle_array(_trim.get_canvas_item(),_grid_index(5,2),_moon_verts26,cols,_moon_uv26,PackedInt32Array(),PackedFloat32Array(),SILVER_PROP.get_rid())
	_trim.draw_set_transform(Vector2.ZERO)
	var track:=fposmod(_clock*.48,1.)
	var light:=sin(track*PI)
	_stamp(_trim,_light,root.lerp(tip,track),Vector2(8.+4.*flare,27.),angle,light*p*.91,Color("fff4ca"))
	_ink(_trim,7,root.lerp(tip,.6+.32*track),12.+7.*flare,angle,p*light,Color(1.14,1.07,.74))

# Both standing loops can carry equipment. Keep the low-health pose
# out of the separate idle reaction scheduler and its body offsets.
func _gear_rest() -> bool:
	return _chapter=="idle_loop" or _chapter=="low_health_loop"

func _wear_knives() -> void:
	var a:=_show(3)*_case_fold
	if a<.005 or _packed_party():return
	if not _gear_rest():return
	a*=smoothstep(.0,.11,_time)
	var lift:=_accent(3)
	var at:=_hip_socket()
	var angle:=-.96+_angles[0]*.05+.07*lift
	var span:=Vector2(59.+4.*lift,29.)
	var pts:=PackedVector2Array()
	var colors:=PackedColorArray()
	var uv:=PackedVector2Array()
	for j in 9:
		var u:=float(j)*.125
		var shade:=smoothstep(0.,.155,u)*(1.-smoothstep(.815,1.,u))
		var c:=Color(1.,.98,1.,shade*a)
		for side in 2:
			var v:=float(side)
			pts.append(at+((Vector2(u,v)-Vector2(.5,.5))*span).rotated(angle))
			uv.append(Vector2(lerpf(.316,.738,u),lerpf(.142,.371,v)))
			colors.append(c)
	RenderingServer.canvas_item_add_triangle_array(_trim.get_canvas_item(),_grid_index(8,1),pts,colors,uv,PackedInt32Array(),PackedFloat32Array(),WEFT.get_rid())
	var split:=_lit("fan_of_knives")
	var ghost:=_lit("phantom_blades")
	var forge:=_lit("infinite_blades")
	var jewel:=_lit("accuracy")
	if forge>.004:
		# Three short, parallel steel insets. Each slides back into the same stitched pocket.
		for n in 3:
			var slide:=.5+.5*cos(2.78*_clock-n*1.48)
			var root:=at+Vector2(7.-4.*slide,(n-1)*7.).rotated(angle)
			var extent:=55.+15.*slide+lift*9.
			var orient:=angle-PI*.5
			var size:=Vector2(.4,1.)*extent
			_trim.draw_set_transform(root,orient)
			_trim.draw_texture_rect_region(SILVER_PROP,Rect2(-size*Vector2(.5,.634),size),Rect2(512.,640.,256.,640.),Color(.96,1.,1.09,a*forge))
			_trim.draw_set_transform(Vector2.ZERO)
		var gleam:=at+Vector2(-11.+9.*sin(_clock*2.1),-2.).rotated(angle)
		_ink(_trim,7,gleam,12.+8.*lift,angle,a*forge*.82)
	if ghost>.004:
		_phantom25(at,a*ghost*(.17 if _cast=="phantom_blades" else 1.),_herald("phantom_blades"),forge)
	if split>.004:
		for n in 3:
			var point:=at+Vector2(-14.-3.*split,5.*(n-1)).rotated(angle)
			_ink(_trim,7,point,8.+ghost*7.+3.*split,angle,clampf(split+ghost*(.6+.4*sin(3.*_clock+n)),0.,1.)*a)
	if jewel>.004:
		var focus:=_herald("accuracy")
		var mount:=at+Vector2(21.,1.).rotated(angle)
		_ink(_trim,6,mount,25.+focus*12.,angle+.55,jewel*a)
		var tip:Vector2=_steel[1]
		var grip:Vector2=_steel[0]
		if _holds_edge[0] and Geometry2D.get_closest_point_to_segment(_eyes,grip,tip).distance_to(_eyes)>47. and tip.distance_to(grip)>5.:
			var loc:=grip.lerp(tip,.82+.15*sin(_clock*1.92))
			_trim.draw_line(grip.lerp(tip,.23),tip,Color("ffe49a",a*jewel*.94),2.1,true)
			_ink(_trim,6,loc,23.+14.*focus,.13,jewel*a)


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

# The clasp and the poison on the steel stay in front. The textile and
# glass draw behind the sprite, so a moving thigh or hand covers them.
func _charge_glass() -> void:
	var a:=_flask_opacity()
	if a<.005:return
	_g24_cord(_flask_clasp,a,_tincture("envenom"))
	_cameo(_trim,0,_flask_clasp,Vector2(13.,13.),_flask_lean,a,Color("e2d7ff"))

var _flask_fold_uv:=PackedVector2Array([Vector2(.157,.091),Vector2(.391,.166),Vector2(.322,.192),Vector2(.168,.228)])

func _hang_flask() -> void:
	var a:=_flask_opacity()
	if a<.005:return
	var p:=_glass_socket
	var amber:=_tincture("accelerant")
	var distil:=_tincture("concoct")
	var s:=smoothstep(.10,.95,_vial_scale*.56)*.94
	var shoulder:=lerpf(17.,35.,amber)*s
	var cork:=p-Vector2(0.,shoulder).rotated(_flask_lean)
	var band:=cork-_flask_clasp
	var angle:=band.angle()
	# A flared gusset comes out from behind the skirt and tapers to
	# the neck. The broad side is tucked under the actual costume.
	var hem:=_flask_clasp+Vector2(-13.,-5.)
	var corners:=PackedVector2Array([hem,cork+Vector2(5.,-3.),cork+Vector2(-2.,13.),hem+Vector2(-4.,42.)])
	var dye:=Color(.87,.82,1.07,a)
	var shades:=PackedColorArray([dye,Color(.99,.96,1.13,a),dye,Color(.57,.59,.91,a*.55)])
	draw_polygon(corners,shades,_flask_fold_uv,EQUINOX)
	if distil>.004:
		var cast:=_herald("concoct")
		var braid:=Vector2(17.5+4.5*cast,band.length()+8.)
		_cameo(self,2,_flask_clasp.lerp(cork,.58),braid,angle-PI*.5,distil*a*(.90+.10*cast))
	var w:=(18.+6.*_accent(2))*s
	var hue:=Color("9885dc").lerp(Color("65cec9"),_lit("envenom")*.54)
	_glow(p,w*1.35,hue,a*.38)
	if amber<.996:
		_tex(FLASK,p+Vector2(-3.,-1.)*s,Vector2(38.,42.)*s,_flask_lean,a*(1.-amber),Color("dde4ff"))
		_ink(self,7,p+Vector2(-6.,-2.)*s,12.*s,.13,a*(1.-amber)*.84,Color("dcfff7"))
	_phial(p,a,amber,s)

# Read the animated basis so the foil stays on the physical card, including
# the wrist turn. Each back carries the colour of the star it came from.
func _picked_stars() -> void:
	for j in _star_capacity:
		var beat:=.386 if j==0 else .497
		var loc:=_near if j==0 else _far
		var hue:=Color("ffd391") if j==0 else Color("88edff")
		var u:=_time-beat
		var shine:=smoothstep(-.165,-.062,u)*(1.-smoothstep(.003,.046,u))
		shine*=smoothstep(47.,73.,loc.distance_to(_eyes))
		if shine>.005:
			_ink(_trim,6+j,loc,54.+18.*shine,.14*sin(_time*11.),shine)
		var a:=smoothstep(-.004,.025,u)*(1.-smoothstep(.713,.789,_time))
		if a<.004:continue
		var center:=_card1 if j==0 else _card2
		var axis:Vector2=_edge_axes[j]
		var r:=axis.length()
		if r<1.:continue
		var spark:=1.-smoothstep(.024,.12,u)
		_trim.draw_set_transform(center,axis.angle())
		var f:=Rect2(-r,-1.46*r,2.*r,2.92*r)
		_trim.draw_rect(f,Color(hue,a*(.19+.25*spark)))
		_trim.draw_rect(f,Color(hue,.97*a),false,minf(2.8,r*.22),true)
		_trim.draw_line(f.position,f.position+Vector2(r*.85,0),Color(PEARL,a),3.3,true)
		_trim.draw_line(f.end,f.end-Vector2(r*.85,0),Color(PEARL,a),3.3,true)
		_trim.draw_set_transform(Vector2.ZERO)
		_ink(_trim,6+j,center,r*(2.+spark*1.7),axis.angle(),a)

func _dress() -> void:
	if not is_instance_valid(_trim):
		return
	if _chapter=="card_backflip_star":
		_picked_stars()
	if _cue_only:
		return
	_shoals_front()
	if _chart>.004 and not _packed_party():_mantle_fold(true)
	_wear_knives()
	_charge_glass()
	if _on_hand38():_intro38(_trim)
	var watch:=0.0
	if _chapter=="idle_loop":
		watch=clampf(_weight(DOUBLE)*1.55,0.0,1.0)*smoothstep(0.0,0.17,_time)
	if watch>0.003:
		# The two existing stars stay armed. Never spawn a second set near the sight.
		for index in 2:
			var p:=_near if index==0 else _far
			var color:=Color("f9cc86") if index==0 else Color("97e6fa")
			var breath:=sin(_clock*4.5+index*1.7)
			_trim.draw_texture_rect(_light,Rect2(p-Vector2(28,28),Vector2(56,56)),false,Color(color,watch*0.24))
			_ink(_trim,6+index,p,34.0+2.5*breath,0.1*breath,watch)
	if _spot<0.005:
		return
	if _chapter=="card_wear_burst" and _posed:
		_charge_pair41()
	var flip:=_chapter=="card_backflip_star"
	for j in 2:
		var loc:=_near if j==0 else _far
		var tint:=Color("ffe0a4") if j==0 else Color("aeeeff")
		var beat:=0.50 if j==0 else 0.79
		if _chapter=="card_wear_well_laid_plans":
			beat=0.76 if j==0 else 0.26
		if flip:
			beat=.386 if j==0 else .497
		var peak:=exp(-pow((_time-beat)/0.155,2.0))
		var val:=_spot*smoothstep(58.,82.,loc.distance_to(_eyes))
		var diam:=42.0+14.0*peak
		if _chapter=="card_wear_well_laid_plans" and j==1:
			diam*=0.81
		if flip and j < _star_capacity:
			val*=smoothstep(beat+.045,beat+.13,_time)+(1.-smoothstep(beat-.165,beat-.062,_time))
			diam*=.93-.34*smoothstep(beat-.012,beat+.023,_time)
		_trim.draw_texture_rect(_light,Rect2(loc-Vector2.ONE*diam,Vector2.ONE*2*diam),false,Color(tint,val*0.29))
		_ink(_trim,6+j,loc,diam,0.14*sin(3.2*_time+j),val)

# Two charges gather at the hands in sequence. No second skill is
# depicted here. The repeated play is driven by the game's own callback.
func _charge_pair41() -> void:
	var size := .72 if _packed_party() else 1.
	for j in 2:
		var t := clampf((_time-.05-.17*j)/.76,0.,1.)
		var lit := _spot*smoothstep(.0,.21,t)*(1.-smoothstep(.66,.995,t))
		if lit<.004:continue
		var start := _near if j==0 else _far
		var end := _other if j==0 else _hand
		var side := -1. if j==0 else 1.
		end.y = maxf(end.y,_eyes.y+72.)
		var reach := smoothstep(.085,.78,t)
		var c1 := start+Vector2(side*87.,12.)*size
		var c2 := end+Vector2(side*81.,65.)*size
		var p := start.bezier_interpolate(c1,c2,end,reach)
		var tip := start.lerp(c1,reach)
		var turn := tip.lerp(c1.lerp(c2,reach),reach)
		var tint := GOLD if j==0 else ICE
		if start.distance_to(_eyes)>54.:
			_g24_flow(_trim,start,tip,turn,p,11.*size,tint,PEARL,lit*.87,reach)
			_ink(_trim,6+j,start,(99.-52.*reach)*size,side*t*.45,lit)
		if p.distance_to(_eyes)>51.:
			_ink(_trim,6+j,p,(43.+28.*reach)*size,-side*t*.54,lit)
			FirstSteel38.streak(_trim,p,77.*size,11.*size,.23*side,lit*.9,1-j)


# Add short responses after Spine evaluates its clip, then restore the original
# values before the next apply. Never add offsets on top of the previous sample.
var _rest: Dictionary = {}
var _chest := Vector2.ZERO
var _eyes := Vector2.ZERO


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


func _restore_pose(sprite: Node) -> void:
	_release_axes()
	if _rest.is_empty() or not is_instance_valid(sprite):
		return
	var sk = sprite.call("get_skeleton")
	if is_instance_valid(sk):
		for key in _rest:
			var bone = sk.call("find_bone", key)
			if is_instance_valid(bone):
				bone.call("set_rotation", _rest[key])
	_rest.clear()


func _turn(sk: Object, key: String, degrees: float) -> void:
	var bone = sk.call("find_bone",key)
	if is_instance_valid(bone):
		var original := float(bone.call("get_rotation"))
		if not _rest.has(key):
			_rest[key] = original
		bone.call("set_rotation",original+degrees)


# Only add stance to an actual idle track. The entry clock fades it back
# after a card. Spine's next apply restores the authored local rotations.
func _stance(current: Object, sk: Object) -> void:
	var gate := smoothstep(0.04,0.36,float(current.call("get_track_time")))
	if gate<0.001:
		return
	# The original jewel contracts into the waist clasp only while the
	# side flask is worn. The next Spine apply restores both axes.
	var bottle:=_show(2)*gate if not _packed_party() else 0.
	_vial_scale=1.+.78*bottle
	if bottle>.002:
		_axis(sk,"potion_flask_hip","scale_x",-.32*bottle)
		_axis(sk,"potion_flask_hip","scale_y",-.43*bottle)
	var mind := maxf(_weight(PLAN),_weight("master_planner"))
	var sight := maxf(_weight(TRACK),_weight("accuracy"))
	var swift := maxf(_weight(ECHO),_weight("speedster"))
	var shadow := maxf(_weight("wraith_form"),maxf(_weight("sneaky"),_weight("shadow_step")))
	var bloom := maxf(_weight("envenom"),maxf(_weight("noxious_fumes"),_weight("accelerant")))
	var blades_pose := maxf(_weight("fan_of_knives"),maxf(_weight("infinite_blades"),_weight("phantom_blades")))
	var surge := _weight(DOUBLE)
	var wall := maxf(_weight("intercept"),_weight("covered"))
	var mix := maxf(1.0,(mind+sight+swift+shadow+bloom+blades_pose+surge+wall)*0.38)
	var k := gate/mix
	var pulse := 0.74+0.26*sin(_clock*2.4)
	_turn(sk,"chest",clampf(k*(-2.5*sight+2.3*mind+3.9*surge+2.7*bloom-3.9*swift-2.3*shadow-1.5*blades_pose),-5.0,5.0))
	_turn(sk,"head",clampf(k*(3.7*sight-6.4*mind+2.8*surge+5.3*bloom-3.4*blades_pose+5.4*shadow),-7.5,7.5))
	_turn(sk,"arm_l_upper",clampf(k*(7.4*sight+5.5*mind+14.0*surge-8.0*bloom-6.3*swift+10.0*blades_pose+7.0*wall),-12.0,18.0))
	_turn(sk,"arm_l_forearm",clampf(k*(4.0*sight+7.0*mind+6.0*surge-5.0*swift+6.0*wall),-7.0,10.0))
	_turn(sk,"hand_l",k*(-4.0*sight-6.0*mind+3.0*surge+5.0*blades_pose-5.0*shadow)*pulse)
	_turn(sk,"arm_r_upper",clampf(k*(6.5*mind-9.0*bloom+5.7*sight-6.7*surge+8.2*shadow-9.0*swift-6.2*wall),-12.0,12.0))
	_turn(sk,"arm_r_forearm",clampf(k*(4.0*mind-6.2*bloom+4.7*blades_pose+3.6*shadow),-6.0,6.0))
	_turn(sk,"hand_r",k*(8.0*bloom-6.0*mind+3.0*surge+5.0*swift)*pulse)
	_turn(sk,"tail_2",k*(6.5*shadow+8.0*swift-6.0*bloom+3.8*wall)*pulse)
	_turn(sk,"ear_cat_l",k*(6.0*mind-8.0*sight+8.0*bloom-6.5*swift)*pulse)
	_turn(sk,"ear_cat_r",k*(-5.0*mind+8.0*shadow+7.0*blades_pose+5.6*surge)*pulse)


# One short-lived intention. Carriers respond at settlement, body only at an idle
# opening. Never write a Spine track, gameplay timer, mix length or animation event.
const MOTIF := {
	"automation":"catch", "prep_time":"resolve", "stratagem":"plan", "nostalgia":"muse", "entropy":"muse",
	"plating":"parry", "fasten":"resolve", "beacon_of_hope":"lantern",
	"panache":"sweep", "calamity":"draw", "strength":"point", "rolling_boulder":"rush", "mayhem":"bloom",
	"wraith_form":"cost", "intangible":"veil", "abrasive":"parry", "sneaky":"parry",
	"tracking":"lock", "accuracy":"point", "phantom_blades":"draw", "fan_of_knives":"sweep",
	"infinite_blades":"catch", "envenom":"smirk", "accelerant":"reverse", "noxious_fumes":"bloom", "corrosive_wave":"sweep",
	"footwork":"parry", "afterimage":"echo", "speedster":"rush", "serpent_form":"rush",
	"well_laid_plans":"plan", "master_planner":"plan", "tools_of_the_trade":"catch"
}
# Event salience is independent of callback order.
const RANK := ["corrosive_wave","strength","plating","fasten","stratagem","calamity","rolling_boulder","automation","mayhem","nostalgia","entropy","panache","prep_time","beacon_of_hope","afterimage","footwork","sneaky","master_planner","tools_of_the_trade",
	"accuracy","fan_of_knives","envenom","speedster","noxious_fumes","accelerant","serpent_form",
	"well_laid_plans","infinite_blades","abrasive","phantom_blades","tracking","intangible","wraith_form"]
var _pending:=""
var _acting:=""
var _acted:=0
var _wait_age:=0.
var _gesture_age:=0.
# One late power damage can arrive in the middle of a successful Shiv
# reaction. Transfer the existing pose rather than adding a second track.
var _hunt28:=10.
var _signals_now:={}
var _ensemble:=false
var _turns:Array=[]
var _trace_gesture:=OS.get_environment("GS_PRISM_TRACE")=="1"

func _forget_gesture() -> void:
	_hunt28=10.
	_acting=""
	_pending=""
	_signals_now.clear()
	_ensemble=false

func _hear(key:String) -> void:
	if not MOTIF.has(key):
		return
	if not _acting.is_empty():
		if _gesture_age<.20:
			_signals_now[key]=true
			_ensemble=_signals_now.size()>1
		# A second carrier can still respond. Don't extend the current beat.
		return
	if _pending.is_empty():
		_wait_age=0.
		_signals_now.clear()
	_signals_now[key]=true
	if _pending.is_empty() or RANK.find(key)>RANK.find(_pending):
		_pending=key

func _listen(dt:float,prior:String,prior_time:float,tier:int) -> void:
	if _pending.is_empty() and _acting.is_empty():
		return
	if tier<=0 or _chapter in ["","die","low_health_loop","relaxed_loop"]:
		_forget_gesture()
		return
	if not _acting.is_empty():
		_gesture_age+=dt
		_hunt28=minf(10.,_hunt28+dt)
		if _chapter!="idle_loop" or (_gesture_age>=.70 and _hunt28>=.57):
			_forget_gesture()
		return
	_wait_age+=dt
	if _wait_age>1.42:
		_forget_gesture()
		return
	# The director invalidates pending beats synchronously on a new action.
	# Also detect track changes made from outside the director.
	if _chapter!="idle_loop":
		if _wait_age>dt and (_chapter!=prior or _time+.03<prior_time):
			_forget_gesture()
		return
	if _time<.052 or _wait_age<.052:
		return
	_acting=_pending
	if _signals_now.has("serpent_form"):_hunt28=0.
	_pending=""
	_gesture_age=0.
	_ensemble=_signals_now.size()>1
	_acted+=1
	if _trace_gesture:
		print("[Living] ms=",Time.get_ticks_msec()," count=",_acted," pose=",_acting," combo=",_signals_now.keys()," track=",_chapter," wait=",snappedf(_wait_age,.001))

func _axis(sk:Object,key:String,axis:String,amount:float) -> void:
	if absf(amount)<.001:
		return
	var bone=sk.call("find_bone",key)
	if not is_instance_valid(bone):
		return
	var value:=float(bone.call("get_"+axis))
	var method:="set_"+axis
	_turns.append([bone,method,value])
	bone.call(method,value+amount)

func _grin(sk:Object) -> void:
	var mouth=sk.call("find_slot","mouth_rig")
	if not is_instance_valid(mouth):
		return
	var old=mouth.call("get_attachment")
	if not is_instance_valid(old):
		return
	var smile=sk.call("get_attachment_by_slot_name","mouth_rig","mouth_02_grin_fierce")
	if is_instance_valid(smile):
		_turns.append([mouth,"set_attachment",old])
		mouth.call("set_attachment",smile)

func _release_axes() -> void:
	for change in _turns:
		if is_instance_valid(change[0]):
			change[0].call(change[1],change[2])
	_turns.clear()

# R20 figures. See cues.py for the two-pose timing and channel order.
# plant/land: hip travel and compression. torso/turn: pelvis, spine, chin.
# near/far: upper arm, elbow, wrist. fold: elbow recovery. ears: ears and tail.
# face: gaze and brow. eyes: lid compression and grin. timing: peak and turn.
const REACTIONS20 := {
	"tracking":{ # 低身前探，视线先锁住目标，伸直手臂后急停
		"plant":Vector2(75.0,66.0),
		"land":Vector2(52.0,48.0),
		"torso":Vector3(-9.0,-17.0,10.0),
		"turn":Vector3(3.0,8.0,-11.0),
		"near":Vector3(47.0,30.0,-37.0),
		"far":Vector3(27.0,-9.0,16.0),
		"fold":Vector2(-26.0,20.0),
		"ears":Vector3(-23.0,-17.0,8.0),
		"face":Vector3(3.0,1.0,-12.0),
		"eyes":Vector3(0.67,0.08,-0.24),
		"timing":Vector2(0.143,0.351),
	},
	"well_laid_plans":{ # 伏低身子仔细读过，再提腕合页、低头拍板
		"plant":Vector2(-27.0,86.0),
		"land":Vector2(24.0,50.0),
		"torso":Vector3(4.0,4.0,-23.0),
		"turn":Vector3(-5.0,2.0,28.0),
		"near":Vector3(13.0,39.0,-44.0),
		"far":Vector3(29.0,19.0,-35.0),
		"fold":Vector2(-46.0,-22.0),
		"ears":Vector3(20.0,-13.0,-11.0),
		"face":Vector3(-3.0,-2.0,5.0),
		"eyes":Vector3(0.19,0.55,0.34),
		"timing":Vector2(0.164,0.325),
	},
	"envenom":{ # 侧身探出手腕，挑眉往后一抽，眨着右眼得意地笑
		"plant":Vector2(24.0,18.0),
		"land":Vector2(-76.0,56.0),
		"torso":Vector3(-5.0,-10.0,-7.0),
		"turn":Vector3(15.0,21.0,17.0),
		"near":Vector3(-29.0,-4.0,39.0),
		"far":Vector3(-16.0,31.0,-22.0),
		"fold":Vector2(56.0,-32.0),
		"ears":Vector3(27.0,-19.0,-24.0),
		"face":Vector3(3.0,-1.0,10.0),
		"eyes":Vector3(0.02,0.99,1.0),
		"timing":Vector2(0.154,0.329),
	},
	"infinite_blades":{ # 向前压身，目光往上追，一手急抬接住，再收腕确认
		"plant":Vector2(44.0,83.0),
		"land":Vector2(34.0,13.0),
		"torso":Vector3(-7.0,-10.0,22.0),
		"turn":Vector3(2.0,19.0,-19.0),
		"near":Vector3(20.0,1.0,-31.0),
		"far":Vector3(28.0,-11.0,-18.0),
		"fold":Vector2(61.0,15.0),
		"ears":Vector3(19.0,-19.0,-21.0),
		"face":Vector3(2.0,3.0,12.0),
		"eyes":Vector3(-0.12,-0.12,0.85),
		"timing":Vector2(0.112,0.235),
	},
	"accuracy":{ # 身体偏向前侧，眯眼沿手臂望过去，手腕微调
		"plant":Vector2(48.0,27.0),
		"land":Vector2(62.0,43.0),
		"torso":Vector3(-6.0,-10.0,13.0),
		"turn":Vector3(-3.0,-7.0,-4.0),
		"near":Vector3(53.0,14.0,-38.0),
		"far":Vector3(13.0,-13.0,-5.0),
		"fold":Vector2(-8.0,-15.0),
		"ears":Vector3(-21.0,10.0,-15.0),
		"face":Vector3(3.0,2.0,-10.0),
		"eyes":Vector3(0.93,0.08,-0.3),
		"timing":Vector2(0.136,0.335),
	},
	"phantom_blades":{ # 后撤蓄力，双肩反拧，重心和长袖一起甩回前侧
		"plant":Vector2(-55.0,55.0),
		"land":Vector2(50.0,46.0),
		"torso":Vector3(9.0,-9.0,-16.0),
		"turn":Vector3(-16.0,-6.0,31.0),
		"near":Vector3(-31.0,6.0,29.0),
		"far":Vector3(-30.0,29.0,-24.0),
		"fold":Vector2(48.0,-27.0),
		"ears":Vector3(16.0,-17.0,25.0),
		"face":Vector3(3.0,1.0,-10.0),
		"eyes":Vector3(0.23,0.29,1.0),
		"timing":Vector2(0.14,0.238),
	},
	"fan_of_knives":{ # 两臂向相反方向展开，再以大弧线收回
		"plant":Vector2(38.0,48.0),
		"land":Vector2(-18.0,26.0),
		"torso":Vector3(-9.0,8.0,-15.0),
		"turn":Vector3(12.0,-3.0,14.0),
		"near":Vector3(53.0,31.0,-33.0),
		"far":Vector3(-41.0,9.0,20.0),
		"fold":Vector2(-47.0,24.0),
		"ears":Vector3(23.0,24.0,-24.0),
		"face":Vector3(3.0,0.0,-6.0),
		"eyes":Vector3(0.28,0.07,0.52),
		"timing":Vector2(0.18,0.342),
	},
	"wraith_form":{ # 身体突然一沉，双臂松下来，迟一拍才勉强睁眼抬头
		"plant":Vector2(14.0,99.0),
		"land":Vector2(-18.0,84.0),
		"torso":Vector3(-4.0,-14.0,-11.0),
		"turn":Vector3(7.0,5.0,20.0),
		"near":Vector3(-22.0,-13.0,11.0),
		"far":Vector3(21.0,-9.0,16.0),
		"fold":Vector2(-3.0,-8.0),
		"ears":Vector3(-29.0,-30.0,16.0),
		"face":Vector3(0.0,-2.0,-10.0),
		"eyes":Vector3(0.99,0.99,-0.95),
		"timing":Vector2(0.14,0.358),
	},
	"intangible":{ # 缩肩躲进披风，头偏向后方，再从肩后探出
		"plant":Vector2(-42.0,54.0),
		"land":Vector2(-7.0,25.0),
		"torso":Vector3(6.0,4.0,-20.0),
		"turn":Vector3(-5.0,-8.0,20.0),
		"near":Vector3(-17.0,18.0,-19.0),
		"far":Vector3(23.0,18.0,21.0),
		"fold":Vector2(23.0,-18.0),
		"ears":Vector3(-21.0,-16.0,22.0),
		"face":Vector3(0.0,-1.0,-6.0),
		"eyes":Vector3(0.9,0.65,-0.28),
		"timing":Vector2(0.177,0.314),
	},
	"abrasive":{ # 双臂护住身体，压低后立刻往前顶回去
		"plant":Vector2(-22.0,56.0),
		"land":Vector2(59.0,35.0),
		"torso":Vector3(7.0,-8.0,11.0),
		"turn":Vector3(-13.0,-5.0,-6.0),
		"near":Vector3(22.0,-24.0,4.0),
		"far":Vector3(28.0,16.0,-16.0),
		"fold":Vector2(43.0,-28.0),
		"ears":Vector3(-19.0,12.0,20.0),
		"face":Vector3(2.0,1.0,-10.0),
		"eyes":Vector3(0.44,0.12,0.08),
		"timing":Vector2(0.124,0.235),
	},
	"sneaky":{ # 后撤藏起肩膀，从低处斜眼偷看队友
		"plant":Vector2(-62.0,79.0),
		"land":Vector2(-54.0,45.0),
		"torso":Vector3(10.0,-7.0,16.0),
		"turn":Vector3(-5.0,12.0,-6.0),
		"near":Vector3(-26.0,10.0,27.0),
		"far":Vector3(24.0,14.0,-21.0),
		"fold":Vector2(11.0,15.0),
		"ears":Vector3(-23.0,19.0,-24.0),
		"face":Vector3(-3.0,2.0,6.0),
		"eyes":Vector3(0.11,0.82,0.83),
		"timing":Vector2(0.16,0.292),
	},
	"footwork":{ # 轻快后闪后左右换重心，张开两臂，耳朵跟着弹两次
		"plant":Vector2(-72.0,39.0),
		"land":Vector2(78.0,45.0),
		"torso":Vector3(10.0,4.0,-6.0),
		"turn":Vector3(-21.0,-13.0,15.0),
		"near":Vector3(47.0,21.0,5.0),
		"far":Vector3(-33.0,18.0,-32.0),
		"fold":Vector2(-12.0,10.0),
		"ears":Vector3(21.0,-15.0,-22.0),
		"face":Vector3(3.0,1.0,6.0),
		"eyes":Vector3(0.13,0.35,0.82),
		"timing":Vector2(0.108,0.176),
	},
	"plating":{ # 双肘收紧，平稳下沉，挺胸稳住
		"plant":Vector2(6.0,86.0),
		"land":Vector2(6.0,52.0),
		"torso":Vector3(-3.0,-4.0,13.0),
		"turn":Vector3(2.0,9.0,-7.0),
		"near":Vector3(33.0,-30.0,-12.0),
		"far":Vector3(34.0,5.0,-13.0),
		"fold":Vector2(16.0,-16.0),
		"ears":Vector3(-13.0,-17.0,8.0),
		"face":Vector3(1.0,1.0,-5.0),
		"eyes":Vector3(0.38,0.38,-0.2),
		"timing":Vector2(0.201,0.354),
	},
	"accelerant":{ # 锁住第二跳，抬掌接回毒液，手腕翻过再收向胸前
		"plant":Vector2(38.0,44.0),
		"land":Vector2(-26.0,19.0),
		"torso":Vector3(-5.0,-9.0,-7.0),
		"turn":Vector3(8.0,15.0,14.0),
		"near":Vector3(32.0,27.0,-32.0),
		"far":Vector3(-24.0,7.0,14.0),
		"fold":Vector2(-46.0,23.0),
		"ears":Vector3(-16.0,11.0,19.0),
		"face":Vector3(4.1,-1.2,-9.0),
		"eyes":Vector3(0.46,0.16,0.75),
		"timing":Vector2(0.145,0.257),
	},
	"noxious_fumes":{ # 先屏息下沉，肩膀舒展抬起，下颌和耳尖最后跟随雾气
		"plant":Vector2(-19.0,79.0),
		"land":Vector2(-47.0,21.0),
		"torso":Vector3(3.0,-4.0,-10.0),
		"turn":Vector3(4.0,16.0,20.0),
		"near":Vector3(-16.0,22.0,-12.0),
		"far":Vector3(-35.0,11.0,-12.0),
		"fold":Vector2(22.0,-19.0),
		"ears":Vector3(11.0,15.0,21.0),
		"face":Vector3(-0.4,1.4,3.5),
		"eyes":Vector3(0.29,0.31,0.35),
		"timing":Vector2(0.176,0.234),
	},
	"corrosive_wave":{ # 随抽牌从后侧压身，沿低处向前拂开，短促回腕
		"plant":Vector2(-47.0,43.0),
		"land":Vector2(55.0,53.0),
		"torso":Vector3(7.0,4.0,-11.0),
		"turn":Vector3(-14.0,-17.0,16.0),
		"near":Vector3(-9.0,13.0,-9.0),
		"far":Vector3(21.0,12.0,-16.0),
		"fold":Vector2(53.0,-41.0),
		"ears":Vector3(-9.0,15.0,-16.0),
		"face":Vector3(3.0,-2.0,-5.0),
		"eyes":Vector3(0.29,0.14,0.28),
		"timing":Vector2(0.127,0.219),
	},
	"afterimage":{ # 往后侧身闪开，尾梢和头发稍迟回正
		"plant":Vector2(-74.0,49.0),
		"land":Vector2(23.0,42.0),
		"torso":Vector3(10.0,2.0,-18.0),
		"turn":Vector3(-14.0,2.0,9.0),
		"near":Vector3(-16.0,22.0,-6.0),
		"far":Vector3(-10.0,17.0,25.0),
		"fold":Vector2(38.0,-13.0),
		"ears":Vector3(18.0,-22.0,26.0),
		"face":Vector3(-2.0,2.0,5.0),
		"eyes":Vector3(0.12,0.94,0.9),
		"timing":Vector2(0.119,0.291),
	},
	"speedster":{ # 向前急冲，手肘向后带，耳朵贴下再弹起
		"plant":Vector2(80.0,62.0),
		"land":Vector2(14.0,23.0),
		"torso":Vector3(-11.0,-18.0,14.0),
		"turn":Vector3(7.0,12.0,-2.0),
		"near":Vector3(-20.0,4.0,-23.0),
		"far":Vector3(-28.0,9.0,-14.0),
		"fold":Vector2(29.0,8.0),
		"ears":Vector3(-26.0,-26.0,18.0),
		"face":Vector3(3.0,0.0,-7.0),
		"eyes":Vector3(0.1,0.18,0.84),
		"timing":Vector2(0.11,0.27),
	},
	"serpent_form":{ # 肩膀绕腰画出 S 形，尾巴反向摆动
		"plant":Vector2(-32.0,49.0),
		"land":Vector2(44.0,31.0),
		"torso":Vector3(11.0,11.0,-8.0),
		"turn":Vector3(-21.0,-26.0,17.0),
		"near":Vector3(31.0,17.0,8.0),
		"far":Vector3(-24.0,-7.0,11.0),
		"fold":Vector2(-40.0,29.0),
		"ears":Vector3(13.0,-9.0,-29.0),
		"face":Vector3(-2.0,0.0,-5.0),
		"eyes":Vector3(0.5,0.18,0.97),
		"timing":Vector2(0.151,0.239),
	},
	"master_planner":{ # 昂首提腕，眼神偏向上方，随后稳稳落笔
		"plant":Vector2(17.0,14.0),
		"land":Vector2(32.0,45.0),
		"torso":Vector3(-4.0,3.0,16.0),
		"turn":Vector3(-2.0,-12.0,-23.0),
		"near":Vector3(48.0,35.0,-50.0),
		"far":Vector3(8.0,13.0,-12.0),
		"fold":Vector2(-44.0,14.0),
		"ears":Vector3(23.0,-18.0,-12.0),
		"face":Vector3(2.0,3.0,10.0),
		"eyes":Vector3(0.05,0.18,0.58),
		"timing":Vector2(0.18,0.307),
	},
	"tools_of_the_trade":{ # 左右手一高一低交换位置，目光追随
		"plant":Vector2(33.0,31.0),
		"land":Vector2(-38.0,38.0),
		"torso":Vector3(-6.0,8.0,-5.0),
		"turn":Vector3(12.0,-13.0,8.0),
		"near":Vector3(26.0,37.0,-24.0),
		"far":Vector3(21.0,-5.0,-27.0),
		"fold":Vector2(-47.0,29.0),
		"ears":Vector3(-9.0,17.0,22.0),
		"face":Vector3(3.0,1.0,8.0),
		"eyes":Vector3(0.31,0.12,0.95),
		"timing":Vector2(0.154,0.29),
	},
	"automation":{ # 手肘分两段抬起，腕部短促反转，头保持平稳
		"plant":Vector2(4.0,36.0),
		"land":Vector2(-7.0,13.0),
		"torso":Vector3(-4.0,-4.0,3.0),
		"turn":Vector3(8.0,7.0,-5.0),
		"near":Vector3(8.0,17.0,-35.0),
		"far":Vector3(-22.0,9.0,28.0),
		"fold":Vector2(31.0,-24.0),
		"ears":Vector3(16.0,16.0,-12.0),
		"face":Vector3(0.0,2.0,8.0),
		"eyes":Vector3(0.07,0.07,0.41),
		"timing":Vector2(0.102,0.302),
	},
	"beacon_of_hope":{ # 朝同伴方向倾身，抬手张开，双耳竖起
		"plant":Vector2(-53.0,27.0),
		"land":Vector2(-23.0,11.0),
		"torso":Vector3(6.0,10.0,11.0),
		"turn":Vector3(-4.0,-2.0,-7.0),
		"near":Vector3(47.0,28.0,-17.0),
		"far":Vector3(-28.0,11.0,-7.0),
		"fold":Vector2(-16.0,-9.0),
		"ears":Vector3(26.0,24.0,-20.0),
		"face":Vector3(-3.0,2.0,12.0),
		"eyes":Vector3(0.49,0.49,1.0),
		"timing":Vector2(0.2,0.365),
	},
	"calamity":{ # 一侧肩膀先抬起，手臂从侧边猛然向外打开
		"plant":Vector2(31.0,61.0),
		"land":Vector2(-49.0,36.0),
		"torso":Vector3(-8.0,-12.0,-7.0),
		"turn":Vector3(16.0,15.0,19.0),
		"near":Vector3(-13.0,16.0,21.0),
		"far":Vector3(-33.0,35.0,-20.0),
		"fold":Vector2(54.0,-28.0),
		"ears":Vector3(-14.0,13.0,21.0),
		"face":Vector3(3.0,-1.0,-8.0),
		"eyes":Vector3(0.15,0.65,0.97),
		"timing":Vector2(0.132,0.256),
	},
	"entropy":{ # 歪头追着变化，手心向两边翻开
		"plant":Vector2(9.0,19.0),
		"land":Vector2(-30.0,43.0),
		"torso":Vector3(-4.0,-1.0,19.0),
		"turn":Vector3(9.0,8.0,-35.0),
		"near":Vector3(8.0,28.0,-15.0),
		"far":Vector3(-10.0,22.0,27.0),
		"fold":Vector2(-27.0,-33.0),
		"ears":Vector3(23.0,-24.0,7.0),
		"face":Vector3(-1.0,3.0,9.0),
		"eyes":Vector3(0.06,0.08,0.12),
		"timing":Vector2(0.141,0.264),
	},
	"fasten":{ # 双肘向腰间猛扣，低头确认后挑起一边耳朵
		"plant":Vector2(12.0,50.0),
		"land":Vector2(27.0,30.0),
		"torso":Vector3(-3.0,-8.0,-17.0),
		"turn":Vector3(-3.0,6.0,23.0),
		"near":Vector3(-5.0,-14.0,10.0),
		"far":Vector3(26.0,-11.0,-22.0),
		"fold":Vector2(27.0,19.0),
		"ears":Vector3(-12.0,21.0,-18.0),
		"face":Vector3(1.0,-2.0,-5.0),
		"eyes":Vector3(0.34,0.43,0.4),
		"timing":Vector2(0.129,0.336),
	},
	"mayhem":{ # 后仰张开双臂，眯起双眼笑两声，再歪向一边
		"plant":Vector2(-59.0,27.0),
		"land":Vector2(-76.0,68.0),
		"torso":Vector3(11.0,14.0,6.0),
		"turn":Vector3(-2.0,-16.0,-20.0),
		"near":Vector3(47.0,22.0,13.0),
		"far":Vector3(-39.0,6.0,22.0),
		"fold":Vector2(-12.0,12.0),
		"ears":Vector3(24.0,21.0,-26.0),
		"face":Vector3(-1.0,2.0,11.0),
		"eyes":Vector3(0.96,0.96,1.0),
		"timing":Vector2(0.191,0.336),
	},
	"nostalgia":{ # 后靠回望，缓慢低头，小幅收回手臂
		"plant":Vector2(-49.0,37.0),
		"land":Vector2(-52.0,50.0),
		"torso":Vector3(7.0,9.0,7.0),
		"turn":Vector3(0.0,-6.0,-20.0),
		"near":Vector3(6.0,9.0,16.0),
		"far":Vector3(13.0,11.0,-28.0),
		"fold":Vector2(-21.0,-14.0),
		"ears":Vector3(4.0,19.0,-17.0),
		"face":Vector3(-3.0,1.0,6.0),
		"eyes":Vector3(0.22,0.42,0.28),
		"timing":Vector2(0.209,0.384),
	},
	"panache":{ # 先压身后昂首，双臂向上舒展，尾巴扬起
		"plant":Vector2(32.0,72.0),
		"land":Vector2(-20.0,16.0),
		"torso":Vector3(-8.0,-5.0,-10.0),
		"turn":Vector3(13.0,19.0,19.0),
		"near":Vector3(26.0,-7.0,-12.0),
		"far":Vector3(8.0,14.0,25.0),
		"fold":Vector2(43.0,-25.0),
		"ears":Vector3(21.0,21.0,-23.0),
		"face":Vector3(2.0,1.0,6.0),
		"eyes":Vector3(0.4,0.43,0.94),
		"timing":Vector2(0.127,0.23),
	},
	"prep_time":{ # 蓄势下蹲，握紧手腕，向前探出半步
		"plant":Vector2(-27.0,78.0),
		"land":Vector2(46.0,52.0),
		"torso":Vector3(6.0,-10.0,10.0),
		"turn":Vector3(-14.0,-4.0,-4.0),
		"near":Vector3(-14.0,-6.0,28.0),
		"far":Vector3(13.0,19.0,-27.0),
		"fold":Vector2(39.0,-23.0),
		"ears":Vector3(-13.0,14.0,21.0),
		"face":Vector3(2.0,-1.0,-8.0),
		"eyes":Vector3(0.48,0.15,-0.1),
		"timing":Vector2(0.185,0.346),
	},
	"strength":{ # 挺胸向目标迈进，前臂扬起后稳住
		"plant":Vector2(55.0,30.0),
		"land":Vector2(29.0,56.0),
		"torso":Vector3(-8.0,7.0,8.0),
		"turn":Vector3(3.0,-12.0,-9.0),
		"near":Vector3(31.0,25.0,-17.0),
		"far":Vector3(-21.0,-4.0,10.0),
		"fold":Vector2(-28.0,24.0),
		"ears":Vector3(18.0,16.0,13.0),
		"face":Vector3(3.0,2.0,-9.0),
		"eyes":Vector3(0.27,0.08,0.78),
		"timing":Vector2(0.171,0.325),
	},
	"rolling_boulder":{ # 重心向前滚落，肩膀在下落后回弹
		"plant":Vector2(36.0,86.0),
		"land":Vector2(58.0,43.0),
		"torso":Vector3(-7.0,-13.0,1.0),
		"turn":Vector3(-2.0,15.0,8.0),
		"near":Vector3(14.0,-18.0,-21.0),
		"far":Vector3(26.0,4.0,12.0),
		"fold":Vector2(41.0,-14.0),
		"ears":Vector3(-23.0,-16.0,23.0),
		"face":Vector3(2.0,-1.0,-7.0),
		"eyes":Vector3(0.18,0.28,0.37),
		"timing":Vector2(0.16,0.248),
	},
	"stratagem":{ # 左右快速扫视，头一偏，前腕指向选中的牌
		"plant":Vector2(-12.0,39.0),
		"land":Vector2(41.0,24.0),
		"torso":Vector3(5.0,4.0,-14.0),
		"turn":Vector3(-12.0,-8.0,23.0),
		"near":Vector3(18.0,24.0,-17.0),
		"far":Vector3(-4.0,26.0,-13.0),
		"fold":Vector2(16.0,-31.0),
		"ears":Vector3(8.0,19.0,-15.0),
		"face":Vector3(-3.0,0.0,7.0),
		"eyes":Vector3(0.56,0.07,0.57),
		"timing":Vector2(0.13,0.248),
	},
}

# The Spine IK solver rotates the shin when the hips travel. Cancel that rotation
# at the boot with the analytic two-bone solution in root space, not a world-space pin.
func _calf(a:Vector2,b:Vector2,upper:float,lower:float) -> float:
	var d:=b-a
	var n:=maxf(.01,d.length())
	return d.angle()-acos(clampf((n*n+lower*lower-upper*upper)/(2.*n*lower),-1.,1.))

func _shift(sk:Object,dx:float,dy:float,roll:float) -> void:
	var shift:=Vector2(dx,dy)
	var core=sk.call("find_bone","body_root")
	var pelvis=sk.call("find_bone","hip")
	if not is_instance_valid(core) or not is_instance_valid(pelvis):return
	var center:=Vector2(core.call("get_x"),core.call("get_y"))
	var radians:=deg_to_rad(float(pelvis.call("get_rotation")))
	for j in 2:
		var point:Vector2=Vector2(8.868,-26.2) if j==0 else Vector2(-46.353,-20.154)
		var stem:=center+point.rotated(radians)
		var goal=sk.call("find_bone","ik_foot_l" if j==0 else "ik_foot_r")
		if not is_instance_valid(goal):continue
		var sole:=Vector2(goal.call("get_x"),goal.call("get_y"))
		var thigh:=165.334 if j==0 else 158.005
		var shin:=162.658 if j==0 else 208.844
		var angle:=_calf(stem,sole,thigh,shin)
		var now:=_calf(center+shift+point.rotated(radians+deg_to_rad(roll)),sole,thigh,shin)
		_turn(sk,"leg_l_foot" if j==0 else "leg_r_foot",rad_to_deg(angle-now))
	_axis(sk,"body_root","x",dx)
	_axis(sk,"body_root","y",dy)

# Use the character's real closed lid. The existing axis restore clears these
# temporary attachments before the next animation is evaluated, including a cut.
func _close_lid(sk:Object,eye:String) -> bool:
	var lid=sk.call("find_slot",eye+"_lid_closed")
	if not is_instance_valid(lid):
		return false
	if is_instance_valid(lid.call("get_attachment")):
		return true
	var lash=sk.call("get_attachment_by_slot_name",eye+"_lid_closed",eye+"_lid_closed")
	if not is_instance_valid(lash):
		return false
	for part in ["_white","_clip","_iris","_lash_open"]:
		var slot=sk.call("find_slot",eye+str(part))
		if is_instance_valid(slot):
			var att=slot.call("get_attachment")
			if is_instance_valid(att):
				_turns.append([slot,"set_attachment",att])
				slot.call("set_attachment",null)
	_turns.append([lid,"set_attachment",null])
	lid.call("set_attachment",lash)
	return true

# A native blink may already have reduced the eyelid height. Scale the remaining
# height instead of subtracting a fixed amount, which could invert the clip.
func _eyelid(sk:Object,eye:String,squeeze:float) -> void:
	var lid=sk.call("find_bone",eye+"_lid")
	if not is_instance_valid(lid):return
	var current:=float(lid.call("get_scale_y"))
	if current<.08:return
	if squeeze>.79 and _close_lid(sk,eye):return
	var change:=clampf(current*(1.-squeeze),.11,1.14)-current
	_axis(sk,eye+"_lid","scale_y",change)
	_axis(sk,eye+"_lid","y",-change*8.3)

# Only while a real extra poison tick owns this idle beat. The palm is a
# native alternative to all three knife/grip layers, never an extra hand.
func _reverse_palm31(sk:Object) -> void:
	var palm=sk.call("find_slot","hand_l_swap")
	if not is_instance_valid(palm) or is_instance_valid(palm.call("get_attachment")):return
	var opened=sk.call("get_attachment_by_slot_name","hand_l_swap","hand_l_open_palm")
	if not is_instance_valid(opened):return
	var grip_parts:Array=[]
	for key in ["hand_l_back","dagger_l","hand_l_fingers_front"]:
		var part=sk.call("find_slot",key)
		if not is_instance_valid(part):return
		var old=part.call("get_attachment")
		if not is_instance_valid(old):return
		grip_parts.append([part,"set_attachment",old])
	for change in grip_parts:
		_turns.append(change)
		change[0].call("set_attachment",null)
	_turns.append([palm,"set_attachment",null])
	palm.call("set_attachment",opened)
	_holds_edge[0]=false

# Restore each local change before the next evaluation. Spine retains the
# authored action, attachment and mix timelines, including native blinks.
func _gesture(sk:Object) -> void:
	var t:=_gesture_age
	var cue:Dictionary=REACTIONS20[_acting]
	var strike:Vector2=cue.timing
	var wind:=sin(PI*clampf(t/(strike.x*.79),0.,1.))
	var plant:=smoothstep(.02,strike.x,t)
	var transfer:=smoothstep(strike.y,strike.y+.127,t)
	var rest:=1.-smoothstep(.486,.668,t)
	var hold:=plant*rest
	var carry:=transfer*hold
	var lift:=hold-.19*wind
	var second:=smoothstep(strike.y+.025,strike.y+.129,t)*(1.-smoothstep(.469,.666,t))
	var drag:=smoothstep(.06,strike.x+.056,t)*(1.-smoothstep(.499,.689,t))
	var snap:=sin(PI*clampf((t-.422)/.255,0.,1.))
	var early:=smoothstep(.003,.089,t)*(1.-smoothstep(.397,.641,t))
	var accent:=sin(PI*clampf((t-strike.y+.042)/.205,0.,1.))
	var chorus:=accent if _ensemble else 0.
	var echo:=snap if _ensemble else 0.
	var start:Vector2=cue.plant
	var finish:Vector2=cue.land
	var body:Vector3=cue.torso
	var answer:Vector3=cue.turn
	var arm_a:Vector3=cue.near
	var arm_b:Vector3=cue.far
	var fold:Vector2=cue.fold
	var ears:Vector3=cue.ears
	var face:Vector3=cue.face
	var eyes:Vector3=cue.eyes
	var swing:=1. if start.x<0. else -1.
	var travel:=start.lerp(finish,transfer)*hold
	var dx:=travel.x+swing*(13.*wind+14.*chorus)
	var dy:=-travel.y-16.*wind-13.*chorus
	var roll:=body.x*lift+answer.x*carry+swing*3.*chorus
	var torso:=body.y*lift+answer.y*carry+3.*swing*chorus
	var chin:=body.z*(early-.28*wind)+answer.z*second
	var arm_lead:=lift+.087*accent
	var grip:=drag-.24*wind-.13*snap
	var wriggle:=sin(TAU*clampf((t-.124)/.413,0.,1.))*drag
	var gaze:=Vector2(face.x,face.y)*early
	var brows:=face.z*early
	var cant:=.49*(ears.x-ears.y)*.37*early
	var lid:=smoothstep(.055,.155,t)*(1.-smoothstep(.32,.459,t))
	var grin:=smoothstep(.059,.146,t)*(1.-smoothstep(.382,.541,t))
	var left:=eyes.x*lid
	var right:=eyes.y*lid
	var joy:=eyes.z
	var curl:=4.*joy*early
	var twitch:=6.*wriggle
	var tail:=ears.z*(hold-.57*second-.32*snap)
	var wrist_a:=arm_a.z*grip+7.*wriggle-9.*chorus
	var wrist_b:=arm_b.z*grip-6.*wriggle+8.*chorus
	match _acting:
		"tracking":
			# Fix the gaze before the shoulders move. A concurrent poison gets a wink.
			chin+=5.7*wind-3.2*accent
			gaze=Vector2(3.45,1.6)*early
			if _signals_now.has("envenom"):left=.97*lid
			cant=-4.5*hold
			wrist_a+=9.*accent
			twitch-=10.*accent
		"well_laid_plans":
			# The gaze leads the reading. Pull the hands in and nod once the page closes.
			var read_across:=smoothstep(.148,.282,t)*(1.-smoothstep(.381,.548,t))
			var nod:=sin(PI*clampf((t-.401)/.178,0.,1.))
			gaze+=Vector2(6.*read_across,2.6*second)
			chin+=5.*wind-14.*nod
			twitch+=11.*nod
			left+=.96*nod
			right+=.96*nod
			wrist_a+=36.*second
			wrist_b-=21.*second
			curl+=6.*second
		"envenom":
			# Look over the wrist before the backward flick. Delay the wink to the recoil.
			var flick:=smoothstep(.244,.352,t)*(1.-smoothstep(.469,.578,t))
			gaze-=Vector2(5.5*flick,-1.9*second)
			right=.99*flick
			twitch+=10.*flick-12.*snap
			curl=10.*flick
			wrist_a-=54.*second
			wrist_b+=21.*accent
			tail-=12.*accent
			grin=smoothstep(.209,.301,t)*(1.-smoothstep(.43,.565,t))
		"infinite_blades":
			# Look up during the dip, follow the hand down once the catch has landed.
			var caught:=sin(PI*clampf((t-.299)/.181,0.,1.))
			gaze+=Vector2(1.*second,-5.7*second)
			left+=1.02*caught
			chin-=9.*caught
			twitch-=15.*caught
			wrist_a+=16.*accent-18.*second
			wrist_b+=13.*accent
			grin=smoothstep(.312,.371,t)*(1.-smoothstep(.449,.574,t))
		"mayhem":
			# Two short laughs while the feet stay still and both hands stay open.
			var laugh:=sin(TAU*clampf((t-.133)/.194,0.,2.))*hold
			chin+=6.5*laugh
			twitch+=10.*laugh
			wrist_a+=15.*laugh
			wrist_b-=13.*laugh
			left=.97*smoothstep(.11,.168,t)*(1.-smoothstep(.385,.509,t))
			right=left
			grin=smoothstep(.106,.164,t)*(1.-smoothstep(.43,.584,t))
			curl+=4.*laugh
		"footwork":
			var bounce:=sin(PI*clampf((t-.283)/.141,0.,1.))
			var return_beat:=sin(PI*clampf((t-.41)/.203,0.,1.))
			chin-=9.*bounce-5.*return_beat
			tail+=11.*accent-12.*return_beat
			twitch-=14.*wind-12.*bounce+9.*return_beat
			gaze.x-=5.6*return_beat
			left+=.87*bounce
			wrist_a-=27.*bounce
			wrist_b+=31.*return_beat
		"wraith_form":
			# Keep the collapsed silhouette, then lift one ear with the first open eye.
			left=.99*smoothstep(.035,.115,t)*(1.-smoothstep(.38,.507,t))
			right=.98*smoothstep(.02,.079,t)*(1.-smoothstep(.294,.43,t))
			cant=-8.*snap
			twitch=-6.*lift+18.*snap
			curl=-10.*hold
			chin-=6.*accent
		"accuracy":
			wrist_a+=13.*accent-7.*snap
			gaze.x+=.4*early
			twitch-=7.*accent
		"phantom_blades":
			wrist_a-=36.*second
			wrist_b+=24.*second
			twitch-=14.*accent
			gaze.x-=4.*wind
			right+=.5*accent
		"fan_of_knives":
			wrist_a+=24.*second
			wrist_b-=23.*second
			tail-=11.*accent
			chin+=7.*wind
		"intangible":
			chin+=7.*wind-6.*snap
			twitch+=8.*second
		"accelerant":
			# The extra damage is the cue. Lead with the eyes, lift the wrist,
			# and turn the palm inward as the hips draw back. No extra track.
			var draw_back:=smoothstep(.175,.278,t)*(1.-smoothstep(.308,.459,t))
			var fold_in:=smoothstep(.289,.391,t)*(1.-smoothstep(.424,.577,t))
			var confirm:=sin(PI*clampf((t-.384)/.221,0.,1.))
			gaze=Vector2(4.1*early-4.7*fold_in,-1.2*early+3.4*draw_back-1.8*fold_in)
			chin+=6.5*draw_back-9.3*confirm
			brows+=9.*draw_back+4.*fold_in
			cant=-5.*early+8.*fold_in
			left+=.14*early-.25*draw_back
			right+=.12*fold_in
			grin=smoothstep(.286,.369,t)*(1.-smoothstep(.458,.568,t))
			curl=-5.*early+12.*fold_in
			arm_a.x+=17.*draw_back-5.*fold_in
			arm_a.y+=8.*draw_back-14.*fold_in
			wrist_a=-25.*drag+52.*draw_back-26.*fold_in+13.*confirm
			wrist_b+=18.*draw_back-31.*fold_in
			twitch+=19.*draw_back-12.*fold_in+8.*confirm
			tail-=15.*draw_back-12.*fold_in
			if t>=.085 and t<.574 and _hunt28>=.57:
				_reverse_palm31(sk)
		"noxious_fumes":
			# Breathe out with the widening mist. A quiet blink precedes the lift.
			var inhale:=sin(PI*clampf((t-.019)/.22,0.,1.))
			var air:=smoothstep(.169,.359,t)*(1.-smoothstep(.395,.646,t))
			var drift:=sin(PI*clampf((t-.325)/.336,0.,1.))
			gaze=Vector2(2.6*air,2.4*air-1.4*inhale)
			left=.99*inhale+.22*air
			right=.98*inhale+.15*air
			chin+=4.*air-6.*drift
			twitch=-9.*inhale+11.*drift
			arm_a.x+=10.*air
			arm_b.x-=9.*air
			wrist_a+=21.*inhale-27.*air
			wrist_b+=17.*air
			curl+=5.*drift
			tail+=9.*air-13.*drift
		"corrosive_wave":
			# Existing scheduler folds a run of draws into one idle follow-through.
			var sweep:=smoothstep(.127,.315,t)*(1.-smoothstep(.399,.577,t))
			var return_hand:=sin(PI*clampf((t-.369)/.267,0.,1.))
			gaze=Vector2(4.6*sweep-1.2*early,-2.4*early+3.8*sweep)
			arm_a.x+=21.*sweep-9.*return_hand
			wrist_a-=36.*sweep-28.*return_hand
			wrist_b+=31.*sweep
			chin+=6.*sweep-7.*return_hand
			cant=6.*sweep
			left+=.24*sweep
			twitch-=14.*sweep-12.*return_hand
			tail+=13.*sweep-7.*return_hand
		"tools_of_the_trade","stratagem","entropy","serpent_form":
			gaze.x-=2.*face.x*second
			wrist_a-=17.*wriggle
			wrist_b+=18.*wriggle
			twitch+=8.*accent
		"speedster","afterimage":
			tail-=12.*swing*accent
			twitch-=14.*wind-12.*snap
		"abrasive","fasten","rolling_boulder":
			twitch+=12.*accent
			chin+=6.*wind-5.*accent
		"beacon_of_hope","panache":
			left+=.36*accent
			right+=.36*accent
			twitch+=11.*snap
	if _ensemble and _acting not in ["wraith_form","intangible","accelerant","noxious_fumes","corrosive_wave"]:
		joy=1.
		chin+=6.3*chorus-5.5*echo
		twitch+=12.*chorus-9.*echo
		tail-=9.*swing*chorus
		brows+=5.*echo
	# Draw the shoulders back as the leading head coils, then let the
	# weight fall forward. The blade stays below the mouth throughout.
	if _hunt28<.57:
		var h:=_hunt28
		# Eyes catch the prey before the shoulders go forward. The smaller
		# second movement is a look back over the raised blade.
		var lead:=smoothstep(.0,.045,h)*(1.-smoothstep(.30,.51,h))
		var relish:=sin(PI*clampf((h-.248)/.298,0.,1.))
		var coil:=sin(PI*clampf(h/.141,0.,1.))
		var bite:=smoothstep(.072,.177,h)*(1.-smoothstep(.281,.541,h))
		var settle:=sin(PI*clampf((h-.253)/.31,0.,1.))
		var seize:=smoothstep(.0,.048,h)
		var intent:=smoothstep(.005,.069,h)*(1.-smoothstep(.315,.54,h))
		var bias:=float(_fang-1)
		dx=lerpf(dx,-21.*coil+(55.+4.*bias)*bite-10.*settle,seize)
		dy=lerpf(dy,8.*coil-(46.+bias*5.)*bite+6.*settle,seize)
		roll=lerpf(roll,3.*coil-4.*bite,seize)
		torso=lerpf(torso,9.*coil-16.*bite+5.*settle,seize)
		chin=lerpf(chin,-4.*coil+14.*bite+6.*relish-6.*settle,seize)
		arm_a=arm_a.lerp(Vector3(57.+5.*bias,6.,0.),seize)
		arm_b=arm_b.lerp(Vector3(-28.,-23.,0.),seize)
		arm_lead=lerpf(arm_lead,bite-.25*coil,seize)
		lift=lerpf(lift,bite-.36*coil,seize)
		grip=lerpf(grip,bite-.45*coil,seize)
		fold=fold.lerp(Vector2.ZERO,seize)
		wrist_a=lerpf(wrist_a,-61.*bite+14.*coil+16.*settle,seize)
		wrist_b=lerpf(wrist_b,19.*bite-14.*coil,seize)
		twitch=lerpf(twitch,12.*bite-9.*coil-7.*settle,seize)
		tail=lerpf(tail,-22.*coil+27.*bite-13.*settle,seize)
		ears=ears.lerp(Vector3(17.,-13.,-21.),seize)
		gaze=gaze.lerp(Vector2(5.9*lead-1.9*relish,(.4+1.32*bias)*intent+1.7*relish),seize)
		brows=lerpf(brows,-10.*lead+5.2*relish,seize)
		cant=lerpf(cant,(6.8+bias*1.1)*lead+7.6*relish,seize)
		left=lerpf(left,.59*bite+.29*coil+.19*relish,seize)
		right=lerpf(right,.095*bite+.08*coil+.34*relish,seize)
		joy=lerpf(joy,1.,seize)
		grin=lerpf(grin,smoothstep(.042,.133,h)*(1.-smoothstep(.371,.523,h)),seize)
		curl=lerpf(curl,-11.*bite-5.*relish,seize)
		early=lerpf(early,intent,seize)
		_axis(sk,"mouth_rig","x",1.85*bite+1.45*relish)
		_turn(sk,"hair_back_c2",4.*coil-10.*bite+4.*settle)
		_turn(sk,"hair_back_root",3.*coil-6.*bite)
		_turn(sk,"ribbon_r_3",9.*coil-17.*bite+6.*settle)
	_shift(sk,dx,dy,roll)
	_turn(sk,"hip",roll)
	_turn(sk,"spine_lower",torso*.4-roll*.70)
	_turn(sk,"chest",torso*.6)
	_turn(sk,"neck",chin*.29)
	_turn(sk,"head",chin*.71)
	_turn(sk,"arm_l_upper",arm_a.x*arm_lead+.31*fold.x*carry)
	_turn(sk,"arm_l_forearm",arm_a.y*grip+.69*fold.x*second)
	_turn(sk,"hand_l",wrist_a)
	_turn(sk,"arm_r_upper",arm_b.x*lift+.22*fold.y*carry)
	_turn(sk,"arm_r_forearm",arm_b.y*grip+.78*fold.y*second)
	_turn(sk,"hand_r",wrist_b)
	_turn(sk,"ear_cat_l",ears.x*(early-.24*snap)+twitch)
	_turn(sk,"ear_cat_r",ears.y*(early-.29*snap)-.72*twitch+5.*echo)
	_turn(sk,"tail_1",tail)
	_turn(sk,"tail_2",ears.z*(.65*drag-.61*accent))
	_turn(sk,"tail_3",-ears.z*(.55*drag-.86*snap))
	_turn(sk,"tail_4",.41*ears.z*(accent-snap))
	_turn(sk,"tail_5",-.67*ears.z*snap)
	_turn(sk,"coat_l_2",ears.z*.49*drag)
	_turn(sk,"coat_r_2",-ears.z*.53*(drag-.67*snap))
	_turn(sk,"skirt_apron",-roll*.62*drag)
	_turn(sk,"hair_back_c3",-body.y*.58*(drag-.82*snap))
	_turn(sk,"hair_back_u2",body.z*.42*(drag-.7*snap))
	_turn(sk,"ahoge",-.62*chin-.53*twitch)
	_turn(sk,"ribbon_l_2",ears.z*(.41*drag-.36*snap))
	_turn(sk,"ribbon_r_1",-body.y*drag+.48*tail)
	for side in ["l","r"]:
		var near_eye:bool=side=="r"
		var eye:="eye_"+str(side)
		_eyelid(sk,eye,right if near_eye else left)
		_axis(sk,eye+"_iris","x",gaze.x*(1. if near_eye else .78))
		_axis(sk,eye+"_iris","y",gaze.y)
		var raise:=brows+(cant if near_eye else -cant)
		_axis(sk,"brow_"+str(side),"y",clampf(raise*.36,-4.,4.4))
		_turn(sk,"brow_"+str(side),clampf(raise,-14.,14.)*(1. if near_eye else -1.))
	_turn(sk,"mouth_rig",curl)
	if joy>.62 and grin>.48:
		_grin(sk)
		# Apply a single scale change per axis so restoring a pose cannot
		# carry a previous grin to the next frame.
		var fang_smile:=smoothstep(.05,.17,_hunt28)*(1.-smoothstep(.28,.48,_hunt28))
		_axis(sk,"mouth_rig","scale_x",.09*grin+.06*chorus+.29*fang_smile)
		_axis(sk,"mouth_rig","scale_y",-.17+.18*grin+.09*accent+.34*fang_smile)
		_axis(sk,"mouth_rig","y",1.45*grin)
	else:
		_axis(sk,"mouth_rig","scale_x",joy*early*.26)
		_axis(sk,"mouth_rig","scale_y",joy*early*.31)


func _respond(sprite: Node) -> void:
	if not is_instance_valid(sprite) or not _rest.is_empty():
		return
	# A long first Spine step can reach the card attachments before advance()
	# wakes this canvas. Read this play's limit even when the canvas was hidden.
	var capacity:=int(sprite.get_meta("hakimi_star_capacity",2))
	if not visible and capacity >= 2:
		return
	var sk = sprite.call("get_skeleton")
	if not is_instance_valid(sk):
		return
	# Check the current track here as well as at advance(). A card can start
	# after the previous director tick and before this very Spine callback.
	var state=sprite.call("get_animation_state")
	if not is_instance_valid(state):
		return
	var entry=state.call("get_current",0)
	if not is_instance_valid(entry):
		return
	var current=entry.call("get_animation")
	if capacity < 2 and is_instance_valid(current) and str(current.call("get_name"))=="card_backflip_star":
		# Spine reapplies attachments every frame. Restore them before the
		# next apply, even if a queued action interrupts the somersault.
		for name in ["vfx_card_01","vfx_card_02","vfx_star_burst"]:
			if capacity == 1 and name == "vfx_card_01":
				continue
			var slot=sk.call("find_slot",name)
			if is_instance_valid(slot):
				var ink=slot.call("get_attachment")
				if is_instance_valid(ink):
					_turns.append([slot,"set_attachment",ink])
					slot.call("set_attachment",null)
	if not visible:
		return
	if is_instance_valid(current) and str(current.call("get_name"))=="cast" and neutral_card_cast():
		# A generic PowerUp sometimes borrows the poison clip. Hide only its
		# three poison pictures for a confirmed colorless power, keeping its track.
		for name in ["vfx_back_vortex_a","vfx_poison_stream","vfx_poison_vortex_front"]:
			var slot=sk.call("find_slot",name)
			if is_instance_valid(slot):
				var ink=slot.call("get_attachment")
				if is_instance_valid(ink):
					_turns.append([slot,"set_attachment",ink])
					slot.call("set_attachment",null)
	if not is_instance_valid(current) or str(current.call("get_name"))!="idle_loop":
		return
	_stance(entry,sk)
	if not _acting.is_empty():
		_gesture(sk)
		return
	if _heat()<=0.001:
		return
	var lift := _heat()
	var recoil := lift * sin(_age*8.5-0.2)
	match _lead:
		TRACK:
			_turn(sk,"ear_cat_l",-17.0*lift)
			_turn(sk,"ear_cat_r",-9.0*lift-6.0*recoil)
			_turn(sk,"ahoge",-13.0*recoil)
		PLAN:
			_turn(sk,"ear_cat_r",13.0*recoil)
			_turn(sk,"ribbon_r_1",-16.0*lift)
			_turn(sk,"ribbon_r_2",11.0*recoil)
			_turn(sk,"tail_2",-9.0*lift)
		DOUBLE:
			_turn(sk,"ear_cat_l",-12.0*recoil)
			_turn(sk,"ear_cat_r",12.0*recoil)
			_turn(sk,"ribbon_l_1",16.0*lift)
			_turn(sk,"ribbon_r_1",-16.0*lift)
		ECHO:
			_turn(sk,"coat_r_2",-9.0*lift)
			_turn(sk,"coat_l_2",8.0*recoil)
			_turn(sk,"tail_2",14.0*recoil)
			_turn(sk,"tail_3",-11.0*lift)


func light_costume(material: ShaderMaterial) -> void:
	var heat := _heat() if visible else 0.0
	material.set_shader_parameter("cue_power",heat)
	material.set_shader_parameter("lake_light",_lake if visible else 0.0)
	material.set_shader_parameter("cue_face",_eyes*3.0)
	if heat <= 0.001:
		return
	var source := _chest
	var dest := _hand
	var tint := GOLD
	match _lead:
		PLAN:
			dest = _other
			tint = ROSE
		DOUBLE:
			dest = _chest + Vector2(0,-24)
			tint = IRIS
		ECHO:
			dest = _chest + Vector2(-55,84)
			tint = ICE
	var flight := smoothstep(0.0,0.42,_age) * (1.0-smoothstep(0.56,1.02,_age))
	material.set_shader_parameter("cue_center",source.lerp(dest,flight)*3.0)
	material.set_shader_parameter("cue_light",Vector3(tint.r,tint.g,tint.b))

func neutral_card_cast() -> bool:
	return _cast in ["automation","beacon_of_hope","calamity","entropy","eternal_armor","fasten","mayhem","nostalgia","panache","prep_time","prowess","rolling_boulder","stratagem"]
# R22. The pin and the split front and rear sections all use coat_l_1.
const EQUINOX:=preload("res://gemini_silent/vfx_hd/hakimi_equinox.png")
const SURGE:=preload("res://gemini_silent/vfx_hd/vfx_hd_04_poison_nebula_wave.png")
const CUTS:=[Rect2(112,468,378,369),Rect2(635,477,590,351),Rect2(159,837,284,416),Rect2(553,842,697,404)]
var _pinbone:=Vector2(-15.,-150.)
var _flashes:Dictionary={}
var _drips28:=[2.,2.,2.,2.]
var _tap28:=0
var _steel:=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var _holds_edge:=[false,false]
func _cameo(layer:Node2D,index:int,pos:Vector2,dims:Vector2,r:float,a:float,tint:=Color.WHITE) -> void:
	if a<.004:return
	layer.draw_set_transform(pos,r)
	layer.draw_texture_rect_region(EQUINOX,Rect2(-dims*.5,dims),CUTS[index],Color(tint,clampf(a,0.,1.)))
	layer.draw_set_transform(Vector2.ZERO)

func _answer(key:String) -> float:
	if not _flashes.has(key):return 0.
	var u:=float(_flashes[key])
	return smoothstep(0.,.092,u)*(1.-smoothstep(.17,.68,u))

func _herald(key:String) -> float:
	return maxf(_flare(key),_answer(key))

# A continuous waist seam. Above it the two stars stay free. Below it, the sky opens
# only when the wearer has an enduring landscape, never just for one passing step.
var _fold_u := PackedVector2Array()
var _fold_arc := PackedFloat32Array()
var _fold_drop := PackedFloat32Array()
var _fold_width := PackedFloat32Array()
var _fold_front := PackedFloat32Array()
var _fold_back := PackedFloat32Array()
const FOLD_COLS := 12
const FOLD_LIP := 4
const FOLD_ROWS := 2

func _prepare_fold() -> void:
	for i in range(FOLD_COLS+1):
		var d:=float(i)/FOLD_COLS
		_fold_arc.append(sin(PI*d))
		_fold_drop.append(smoothstep(.04,1.,d))
		_fold_width.append((.57+.43*smoothstep(0.,.24,d)))
		_fold_front.append(1.-smoothstep(.09,.31,d))
		_fold_back.append(1.-smoothstep(.43,.99,d))
		for j in range(FOLD_ROWS+1):
			_fold_u.append(Vector2((4.+1225.*(1.-d))/1254.,(3.+462.*float(j)/FOLD_ROWS)/1254.))

func _mantle_fold(front:bool) -> void:
	var gate:=smoothstep(.015,.22,_time) if _gear_rest() else 0.
	var canvas:Node2D=_trim if front else self
	var pin:=_pinbone+Vector2(-2.,3.)
	var a:=_chart*(gate if front else (1.-_close_silk))
	var width:=minf(_length*.64,243.)
	if a<.004 or width<50.:return
	if _fold_u.is_empty():_prepare_fold()
	var last:=FOLD_LIP if front else FOLD_COLS
	var pts:=PackedVector2Array()
	var col:=PackedColorArray()
	var size0:=(last+1)*(FOLD_ROWS+1)
	pts.resize(size0)
	col.resize(size0)
	var waves:=Vector3(sin(_clock),sin(2.5+_clock),sin(5.+_clock))*2.2
	var curtain:=_root.y-54.-_dusk*37.
	var cursor:=0
	for i in range(last+1):
		var d:=float(i)/FOLD_COLS
		var arc:=_fold_arc[i]
		var x:=pin.x-d*width
		var wind:=(sin(2.86*d+1.69*_clock)*7.+_cloth[6]*.38)*d
		var y:=lerpf(pin.y,curtain,_fold_drop[i])+arc*14.+wind
		var height:=(55.+36.*d+18.*_dusk)*_fold_width[i]
		var alpha:=a*(_fold_front[i] if front else _fold_back[i])
		var lum:=1.12-.15*arc+.047*sin(8.3*d+_clock*.98)
		var tint:=Color(lum*.88,lum*.88,lum*1.08,alpha)
		for j in range(FOLD_ROWS+1):
			var v:=j*.5
			pts[cursor]=Vector2(x-9.*arc*v,y+(v-.18)*height+arc*waves[j])
			col[cursor]=tint
			cursor+=1
	if front and _lip_uv.is_empty():_lip_uv=_fold_u.slice(0,size0)
	var uv:=_lip_uv if front else _fold_u
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),_grid_index(last,FOLD_ROWS),pts,col,uv,PackedInt32Array(),PackedFloat32Array(),EQUINOX.get_rid())
	if not front:return
	var gleam:=maxf(_herald(TRACK),_herald(PLAN))
	_cameo(canvas,0,pin,Vector2.ONE*(24.+4.*gleam),-.18+.04*_air,a)
	if gleam>.03:_ink(canvas,6,pin,21.+6.*gleam,_clock,gleam*a)

func _read_silver(sk:Object,key:String,base:Vector2,tip:Vector2,i:int) -> void:
	var grip=sk.call("find_slot",key)
	_holds_edge[i>>1]=is_instance_valid(grip) and is_instance_valid(grip.call("get_attachment"))
	var bone=sk.call("find_bone",key)
	if is_instance_valid(bone):
		_steel[i]=bone.call("local_to_world",base)/3.
		_steel[i+1]=bone.call("local_to_world",tip)/3.

func _tincture(k:String) -> float:
	return clampf(_lit(k)*1.24,0.,1.)

# R24: one watercolour stroke for the trail in the air and for wet metal.
# The fine inner vein rides the same normals as the translucent outer wash.
func _g24_flow(layer:Node2D,p:Vector2,c1:Vector2,c2:Vector2,q:Vector2,r:float,ink:Color,end_ink:Color,power:float,phase:float) -> void:
	if power<=.004 or p.distance_squared_to(q)<9.:return
	var n:=14 if _high else 9
	var points:=PackedVector2Array()
	var paint:=PackedColorArray()
	points.resize((n+1)*6)
	paint.resize(points.size())
	for i in range(n+1):
		var t:=float(i)/n
		var mid:=p.bezier_interpolate(c1,c2,q,t)
		var direction:=(c1-p)*((1.-t)*(1.-t))+(c2-c1)*(2.*t*(1.-t))+(q-c2)*(t*t)
		var side:=direction.normalized().orthogonal()
		var ebb:=maxf(0.,sin(PI*t))
		var light:=.5+.5*cos(TAU*(t-phase))
		var peak:=light*light*light
		var thickness:=.32+r*(.22+.78*sqrt(ebb))*(.88+.18*light)
		var tint:=ink.lerp(end_ink,t)
		var a:=power*smoothstep(.0,.09,t)*(1.-smoothstep(.82,1.,t))
		var j:=i*6
		points[j]=mid-side*(thickness*1.36)
		points[j+1]=mid-side*(thickness*.52)
		points[j+2]=mid-side*(thickness*.23)
		points[j+3]=mid+side*(thickness*.035)
		points[j+4]=mid+side*(thickness*.54)
		points[j+5]=mid+side*(thickness*1.31)
		paint[j]=Color(tint,0.)
		paint[j+1]=Color(tint,a*.35)
		paint[j+2]=Color(tint.lerp(Color("e8ffec"),.43+.49*peak),a*(.74+.26*peak))
		paint[j+3]=Color(tint,a*.81)
		paint[j+4]=Color(tint.lerp(Color("9163cd"),.54),a*.36)
		paint[j+5]=Color(tint,0.)
	RenderingServer.canvas_item_add_triangle_array(layer.get_canvas_item(),_grid_index(n,5),points,paint)

func _g24_origin() -> Vector2:
	if _gear_rest() and _show(2)>.01:
		return _flask_clasp
	# The uncharged flask stays on its original belt, with no extra bottle.
	return _belt+Vector2(20.,-6.)

func _g24_cord(p:Vector2,alpha:float,hot:float) -> void:
	# The guardians keep their own seam behind the belt. Nothing runs
	# from the stopper across the costume to either hand.
	var spirit:=_lit("serpent_form")
	if spirit>.006:
		var surge:=_answer("serpent_form")
		var tuck:=_belt+Vector2(-30.,4.)
		var spout:=p
		_g24_flow(_trim,spout,spout+Vector2(-10.,-6.),_belt+Vector2(-4.,9.),tuck,3.7+1.7*surge,Color("58759d"),Color("9896df"),alpha*spirit*(.31+.49*surge),_clock*.49)
	if hot<.006:return
	var release:=float(_flashes.get("envenom",2.))
	var pulse:=smoothstep(.0,.087,release)*(1.-smoothstep(.24,.58,release))
	for i in range(0,4,2):
		if not _holds_edge[i>>1]:continue
		var base:Vector2=_steel[i]
		var tip:Vector2=_steel[i+1]
		var length:=tip.distance_to(base)
		if length<4. or length>110. or Geometry2D.get_closest_point_to_segment(_eyes,base,tip).distance_to(_eyes)<39.:continue
		var metal:=tip-base
		var normal:=metal.orthogonal().normalized()
		var heel:=base+metal*.12
		var edge:=heel.lerp(tip,.49)+normal*.91
		var strength:=alpha*hot*(1.-.12*_crowd)
		# One soft film confined to the visible steel. Its quiet highlight
		# stays put. A real application sends a pearl along that edge once.
		_g24_flow(_trim,heel,edge,tip-metal*.23,tip,5.7+1.6*pulse,Color("549481"),Color("b8f5a2"),strength*(.91+.09*pulse),.72)
		var dew:=tip+Vector2(.7,3.4+.71*sin(2.6*_clock+i))
		_stamp(_trim,DROPLET,dew,Vector2(12.,16.),.09,.86*strength,Color(.51,1.16,1.52))
		if pulse<.004:continue
		var t:=smoothstep(.0,.42,release)
		var bead:=heel.lerp(tip,t)+normal*(1.43*sin(PI*t))
		_ink(_trim,7,bead,11.+10.*pulse,.18,strength*pulse,Color("e4ffcd"))
		var fall:=smoothstep(.28,.575,release)
		if fall>.003:
			_stamp(_trim,DROPLET,dew+Vector2(1.2*fall,18.*fall*fall),Vector2(18.,21.),.07,strength*pulse,Color(.55,1.15,1.22))

# The old 86 x 78 silhouette and pivot remain intact. A cool reflection
# replaces the brass cast on the glass, with honey reserved for the pump.
func _g32_glass(layer:Node2D,p:Vector2,size:Vector2,tilt:float,a:float,kick:float) -> void:
	if a<.004:return
	var axis:=Vector2(0.,1.).rotated(tilt)
	var right:=Vector2(axis.y,-axis.x)
	var t:=size.y/78.
	var tone:=Color(.72,.80,1.39).lerp(Color(.94,.91,1.19),.54*kick)
	_stamp(layer,SAND,p,size,tilt,a*.93,tone)
	var moon:=p+axis*(14.5*t)
	_g24_flow(layer,moon-right*11.*t,moon+(-right*14.+axis*11.)*t,moon+(right*4.+axis*15.)*t,moon+(right*10.+axis*9.)*t,3.5*t,Color("a8cdff"),Color("d2a6f6"),a*.73,.49)
	var glint:=p+(right*8.-axis*13.)*t
	_ink(layer,6,glint,12.6*t,.11,a*(.67+.13*sin(2.15*_clock)),Color("e9efff"))

func _g31_reflux(layer:Node2D,p:Vector2,a:float,s:float,rest:=0.) -> void:
	if a<.004:return
	var age:=float(_flashes.get("accelerant",2.))
	var lift:=smoothstep(.03,.465,age)
	var kick:=smoothstep(.0,.072,age)*(1.-smoothstep(.44,.74,age))
	var swing:=rest+.047*sin(2.34*_clock)+.109*kick*sin(TAU*lift)
	var axis:=Vector2(0.,1.).rotated(swing)*s
	if _gear_rest():
		# Rock around the cork rather than pulling it off the belt.
		p+=(axis-Vector2(0.,s).rotated(rest))*35.
	var out:=Vector2(axis.y,-axis.x)
	var low:=p+axis*19.+out*6.
	var high:=p-axis*16.+out*5.
	var arm:=out*(31.+24.*kick)
	var a1:=low+arm+axis*(13.+6.*kick)
	var a2:=high+arm-axis*(5.+11.*kick)
	_g24_flow(layer,low,a1,a2,high,(4.1+3.1*kick)*s,Color("74578c"),Color("c59891").lerp(Color("ffba62"),kick),a*(.49+.44*kick),.23+.04*sin(2.*_clock)+lift)
	_g32_glass(layer,p-axis*1.8,Vector2(86.,78.)*s,swing,a,kick)
	var pool:=p+axis*(15.+1.55*sin(2.7*_clock))
	var returned:=smoothstep(.26,.49,age)*(1.-smoothstep(.51,.79,age))
	_stamp(layer,DROPLET,pool,Vector2(37.,32.)*s,swing,a*(.74-.51*kick),Color("ecc19f"))
	if kick<.004 and returned<.004:return
	# A single bead pulls the thinner column behind it, then the upper
	# chamber takes that light. No second silhouette or screen flash.
	var bead:=low.bezier_interpolate(a1,a2,high,lift)
	var tail:=low.bezier_interpolate(a1,a2,high,maxf(.0,lift-.28))
	var mid:=low.bezier_interpolate(a1,a2,high,maxf(.0,lift-.14))
	_g24_flow(layer,tail,mid,mid,bead,7.*s,Color("d06239"),Color("ffbe67"),kick*a,lift)
	_stamp(layer,DROPLET,bead,Vector2(62.,43.)*s,PI+1.1*cos(PI*lift),a*kick,Color("ffc38a"))
	_stamp(layer,DROPLET,p-axis*10.,Vector2(43.,28.)*s,PI+swing,a*returned,Color("ffa25e"))

func _phial(p:Vector2,alpha:float,amber:float,s:float) -> void:
	var wave:=_tincture("corrosive_wave")
	var side:=.72+.28*_side_span()
	var drift:=sin(_clock*2.43)
	if amber>.004:
		_g31_reflux(self,p,alpha*amber,s,_flask_lean)
	if wave>.004:
		# A suspended blue bead at the bottle's foot names the current
		# turn. No tube or permanent strand to the shore.
		var tap:=p+Vector2((19.+6.*amber)*side,17.+6.*amber+1.7*drift)
		_stamp(self,DROPLET,tap,Vector2(36.,29.),-.16,alpha*wave,Color(.39,1.11,2.24))
		_ink(self,7,tap+Vector2(-2.,2.),7.8,.26,alpha*wave*.64,Color("ecfff5"))

func _g25_mist(bank:Vector2,fog:float) -> void:
	if fog<=.005:return
	var pulse:=_herald("noxious_fumes")
	var t:=_clock*1.72
	var far:=.43+.57*_side_span()
	var quiet:=_clearance*(1.-maxf(pulse,_answer("noxious_fumes")))
	var a:=minf(1.,fog*1.25)*(.88+.12*pulse)*(1.-.49*quiet)
	var origin:=bank+Vector2(-25.-16.*quiet,10.+3.*quiet)
	var width:=(158.+23.*pulse)*far*(1.-.26*quiet)
	var rise:=(93.+28.*pulse)*(.81+.19*far)*(1.-.29*quiet)
	# The low tail picks up the reflections of the cloak. Its far edge
	# thins into the same water as the opposite end of the hem.
	var floor_light:=Vector2(origin.x+width*.28,-17.+1.35*sin(t*.53))
	_tex(LAKE,floor_light,Vector2(1.52*width,24.),-.027,a*.52,Color("8178ce"))
	_stamp(self,FOG,origin+Vector2(width*.28,-rise*.20),Vector2(width*1.31,rise*.57),.016,a*.59,Color("8989dc"))
	# The dark, slowly drifting body sits behind the bright folded edge.
	var bed:=origin+Vector2(width*.52,-rise*.40)
	_stamp(self,FOG,bed,Vector2(width*1.17,rise*.99),-.03+.051*sin(t*.7),a*.67,Color("8775c9"))
	var arm:=origin+Vector2(width*(.66+.06*sin(t*.87)),-rise*(.58+.08*cos(t)))
	_stamp(self,FOG,arm,Vector2(width*.83,rise*.88),-.21+.17*sin(t),a*.57,Color("91d9b6"))
	# Bloom once per true poison application. Idle swells never fire it.
	var age:=float(_flashes.get("noxious_fumes",2.))
	if age<.78:
		var bloom:=smoothstep(.02,.69,age)
		var breath:=a*sin(PI*clampf(age/.78,0.,1.))
		var crown:=bed+Vector2((9.+28.*bloom)*far,-12.-rise*bloom*.48)
		_stamp(self,FOG,crown,Vector2((103.+66.*bloom)*far,72.+45.*bloom),-.48+.73*bloom,breath*.90,Color("adffaf"))
	# Advection travels along the lower bank. The upper edge rises and
	# curls back while the underside stays dark against the paper shore.
	var n:=16 if _high else 10
	var rows:=5 if _high else 3
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	var uv:=PackedVector2Array()
	for i in range(n+1):
		var u:=float(i)/n
		var wave:=sin(t-TAU*1.35*u)
		var drift:=sin(t*.71-TAU*u)
		var crest:=.5+.5*cos(1.4*t-TAU*1.4*u)
		var swell:=smoothstep(.08,.75,u)
		for j in range(rows+1):
			var v:=float(j)/rows
			var top:=1.-v
			var reach:=top*(.44+.56*swell)
			var x:=u*width+far*reach*(9.*drift+7.*sin(t-3.*v)-8.)
			var y:=4.-top*rise*(.66+.44*swell)+reach*wave*12.-swell*(6.+pulse*6.)
			points.append(origin+Vector2(x,y))
			uv.append(Vector2(u,v))
			var color:=Color("574885").lerp(Color("56aeb5"),smoothstep(.09,.64,top))
			color=color.lerp(Color("c4f7ac"),smoothstep(.41,.87,top)*(.52+.48*crest))
			var density:=a*smoothstep(.0,.24,u)*(.68+.22*crest)
			colors.append(Color(color.r*1.25,color.g*1.33,color.b*1.15,density))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),_grid_index(n,rows),points,colors,uv,PackedInt32Array(),PackedFloat32Array(),FOG.get_rid())
	# Let the curled tips in the actual texture do the work. Only the
	# advancing crown picks up a few cool glints as it expands.
	if age<.68:
		var k:=smoothstep(.0,.66,age)
		var tip:=origin+Vector2(width*(.49+.25*k),-rise*(.49+.38*k))
		_ink(self,7,tip,13.+6.*k,k,a*sin(PI*k)*.74,Color("d5ffe3"))

func _prescription() -> void:
	if _show(2)<.004:return
	var fog:=_tincture("noxious_fumes")*(1.-.18*_crowd*(1.-_herald("noxious_fumes")))
	var tide:=_tincture("corrosive_wave")
	var amber:=_tincture("accelerant")
	var side:=.52+.48*_side_span()
	# The wake stays on the ground while the cat turns upside down.
	# Take off and rejoin the boot smoothly without dragging the fog across the eyes.
	var shore:=_instep.lerp(Vector2(36.,-28.),_turn_fade)
	var bank:=shore+Vector2(19.,-13.)
	bank.y=minf(-25.,bank.y)
	_g25_mist(bank,fog)
	# _hang_flask owns the rear only in idle. Preserve a genuine tick
	# through a main action, without placing a second glass on the belt.
	if not _gear_rest() and amber>.004 and _answer("accelerant")>.004:
		var p:=_glass_socket
		if p.distance_to(_eyes)>86. and p.y< -41.:
			_g31_reflux(self,p,amber,.74)
	if tide<.005:return
	# A low, broken reflection below the bottle. The main wave belongs to
	# the target. Each confirmed draw sends just one short spray out.
	var idle:=_glass_socket
	var source:=idle+Vector2((19.+6.*amber)*side,17.+6.*amber)
	if not _gear_rest():
		source=_g24_origin().lerp(bank+Vector2(-31.,-46.),_turn_fade)+Vector2(31.*side,11.)
	source.y=clampf(source.y,minf(-41.,_eyes.y+53.),-41.)
	var shoal:=bank+Vector2(29.*side,-3.+1.7*sin(_clock*2.1))
	var span:=(56.+7.*sin(_clock*1.9))*side
	_tex(LAKE,shoal,Vector2(1.62*span,14.),-.068,tide*.53,Color("87d8f3"))
	_g24_flow(self,shoal-Vector2(span*.54,1.),shoal-Vector2(span*.37,-5.),shoal+Vector2(span*.26,4.),shoal+Vector2(span*.52,-2.),2.6,Color("5279ba"),Color("92e1d5"),tide*.65,.45)
	for i in 4:
		var age:float=_drips28[i]-.017*i
		if age<.0 or age>.45:continue
		var t:=smoothstep(.0,.26,age)
		var a:=tide*smoothstep(.0,.04,age)*(1.-smoothstep(.17,.44,age))
		if a<.005:continue
		var dest:=source+Vector2((89.+7.*i)*side,-8.+12.*(i%2))
		var arc:=source+Vector2(22.*side,-19.-4.*i)
		var turn:=dest+Vector2(-35.*side,-16.)
		var bead:=source.bezier_interpolate(arc,turn,dest,t)
		var tail:=source.bezier_interpolate(arc,turn,dest,maxf(0.,t-.52))
		var mid:=source.bezier_interpolate(arc,turn,dest,maxf(0.,t-.26))
		_g24_flow(self,tail,mid,mid,bead,6.5,Color("465195"),Color("57ddd5"),a,.62)
		_stamp(self,DROPLET,bead,Vector2(51.,38.)*(1.-.42*t),-1.85+.78*t,a,Color(.33,1.12,2.17))
		_ink(self,7,bead,13.-3.*t,.38,a*.73,Color("fff4d9"))

const VIPERS:=[SERP_L,SERP_M,SERP_R]
const BOUNDS:=[Rect2(60.,135.,394.,682.),Rect2(355.,12.,366.,817.),Rect2(523.,174.,456.,556.)]
var _fang:=0
# Four inlaid crystals per painted serpent, in its original texture pixels.
# Read the same diagonal as _grid_index so the glint sticks to the moving head.
const VIPER_JEWELS:=[
	[Vector2(182,398),Vector2(164,361),Vector2(174,333),Vector2(188,361),
	 Vector2(177,324),Vector2(174,299),Vector2(188,280),Vector2(185,312),
	 Vector2(205,299),Vector2(211,273),Vector2(239,255),Vector2(230,283),
	 Vector2(237,257),Vector2(251,218),Vector2(303,191),Vector2(277,232)],
	[Vector2(513,311),Vector2(492,278),Vector2(494,251),Vector2(507,277),
	 Vector2(502,249),Vector2(487,230),Vector2(494,208),Vector2(513,228),
	 Vector2(512,196),Vector2(516,165),Vector2(540,153),Vector2(534,179),
	 Vector2(546,144),Vector2(559,104),Vector2(604,77),Vector2(582,122)],
	[Vector2(749,404),Vector2(729,393),Vector2(743,378),Vector2(751,384),
	 Vector2(756,371),Vector2(756,347),Vector2(776,319),Vector2(773,345),
	 Vector2(787,320),Vector2(802,294),Vector2(833,285),Vector2(819,309),
	 Vector2(833,282),Vector2(850,250),Vector2(898,226),Vector2(873,269)]
]
func _viper_point(pts:PackedVector2Array,rect:Rect2,p:Vector2,n:int) -> Vector2:
	var uv:=(p-rect.position)/rect.size
	var row:=(1.-uv.y)*n
	var j:=floori(row)
	var u:=uv.x
	var v:=row-float(j)
	var k:=j*2
	if u+v<=1.:
		return pts[k]*(1.-u-v)+pts[k+1]*u+pts[k+2]*v
	return pts[k+3]*(u+v-1.)+pts[k+2]*(1.-u)+pts[k+1]*(1.-v)

# Keep the three roots in their permanent order. Only the upper jaw of
# the striking snake can pass in front of its neighbours, with no second rim.
func _viper_glint(pts:PackedVector2Array,strength:float) -> void:
	if pts.is_empty():return
	var h:=float(_flashes.get("serpent_form",1.))
	var power:=strength*smoothstep(.0,.044,h)*(1.-smoothstep(.275,.483,h))
	if power<.005:return
	var n:=16 if _high else 10
	var rect:Rect2=BOUNDS[_fang]
	var target:=get_canvas_item()
	if _fang!=1:
		var tex:Texture2D=VIPERS[_fang]
		var uv:=PackedVector2Array()
		var pigment:=PackedColorArray()
		for j in range(n+1):
			var u:=float(j)/n
			var color:=Color(1.19,1.08,.99,power*smoothstep(.59,.79,u))
			for k in 2:
				uv.append((rect.position+rect.size*Vector2(float(k),1.-u))/1024.)
				pigment.append(color)
		RenderingServer.canvas_item_add_triangle_array(target,_grid_index(n,1),pts,pigment,uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
	var marks:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	var gems:Array=VIPER_JEWELS[_fang]
	for i in 4:
		var delay:=.034*i
		var a:=power*smoothstep(delay,delay+.046,h)
		if i<3:a*=1.-smoothstep(delay+.104,delay+.237,h)
		if a<.005:continue
		var j:=marks.size()
		for k in 4:
			marks.append(_viper_point(pts,rect,gems[i*4+k],n))
		indices.append_array(PackedInt32Array([j,j+1,j+2,j,j+2,j+3]))
		colors.append_array(PackedColorArray([Color(.94,.37,.09,.8*a),Color(1.,.73,.21,.95*a),
			Color(1.,1.,.79,a),Color(1.,.61,.09,.91*a)]))
	if not marks.is_empty():
		RenderingServer.canvas_item_add_triangle_array(target,indices,marks,colors)

func _snake(index:int,root:Vector2,height:float,width:float,lean:float,flash:float,amount:float,raised:PackedVector2Array) -> void:
	if amount<.004:return
	# Eyes open with the middle head, followed by the rear and lead palms.
	# A second cast leaves the whole neck visible, only repeating the lift.
	var inhale:=0.
	var grown:=1.
	if _cast=="serpent_form":
		var lag:=.144 if index==0 else (.286 if index==2 else 0.)
		var beat_age:=_cast_age-lag
		var rise:=smoothstep(.181,.653,beat_age)
		var show:=1. if _reprise else rise
		grown=show
		inhale=smoothstep(.31,.671,beat_age)*(1.-smoothstep(.684,1.038,beat_age))
		amount*=smoothstep(.012,.36,show)
		if amount<.004:return
		height*=.37+.63*show+.105*inhale
		width*=.68+.32*show
		lean=lean*(.65+.35*show)+inhale*(9. if index==2 else -5.)
	var rect:Rect2=BOUNDS[index]
	var pts:=PackedVector2Array()
	var rim:=PackedVector2Array()
	var dark:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var cols:=PackedColorArray()
	var highlights:=PackedColorArray()
	var shadows:=PackedColorArray()
	var beat:=_clock*(1.63+.17*index)+index*2.09
	# Real benefit only. An unopened serpent has no mass to throw forward yet.
	var thrust:=0.
	var gather:=0.
	var selected:=index==_fang and flash>.001
	if selected:
		var h:=float(_flashes.get("serpent_form",1.))
		gather=grown*sin(PI*clampf(h/.146,0.,1.))
		thrust=grown*smoothstep(.069,.18,h)*(1.-smoothstep(.256,.521,h))
	var pivot:=Vector2(lean*.85,-height*.85)
	var reach:=31. if index==2 else (61. if index==1 else 57.)
	var shift:=Vector2(reach*thrust-12.*gather,(15. if index==1 else 1.)*thrust-(20. if index==0 else 34.)*gather)
	var pitch:=.82*thrust-.18*gather
	var n:=16 if _high else 10
	var avoid:=_lit(TRACK) if index==0 else 0.
	# Keep the original painted silhouette. Its offset alpha supplies both the
	# rim and the shadow, even when the three summits move independently.
	var pearl:=Color("ffc6da") if index==0 else (Color("9cf6ee") if index==2 else Color("e9dcff"))
	var depth:=Color("6a529f") if index==0 else (Color("365f82") if index==2 else Color("4a4385"))
	var air:=.5+.5*sin(beat)
	for j in range(n+1):
		var u:=float(j)/n
		# The neck takes up the turn. Everything above it moves as one
		# rigid piece, including the tip, even on the coarser medium strip.
		var flex:=smoothstep(.09,.78,u)
		var ripple:=sin(beat-5.1*u)
		var bend:=sin(PI*u)*(.48*lean+ripple*7.4)
		if index==0:bend-=(16.-14.*avoid)*width/92.*sin(PI*u)
		var head:=Vector2(lean*u+bend+sin(beat-2.1)*u*7.5,-height*u+u*5.1*cos(beat))
		var crest:=smoothstep(.45,.86,u)
		var wave:=pow(.5+.5*cos(TAU*(1.53*u-_clock*.43)-index*1.68),4.)
		var light:=.95+.205*crest+.155*wave+.15*thrust*crest+.29*inhale*crest
		var silk:=depth.lerp(pearl,smoothstep(.11,.92,u))
		var fade:=smoothstep(.018,.33,u)*minf(1.,amount*1.19)
		var pigment:=Color(silk.r*light,silk.g*light,silk.b*light,fade)
		for k in 2:
			var x:=(float(k)-.5)*width*(.69+.31*smoothstep(0.,.32,u))
			var yaw:=lean/height*.49+(.073+.023*index)*ripple
			var q:=head+Vector2(x,yaw*x)
			if selected:
				q=pivot+(q-pivot).rotated(pitch*flex)+shift*flex
			q+=root
			pts.append(q)
			dark.append(q+Vector2(.081*x-1.6,3.8+1.7*crest))
			rim.append(q+Vector2(.038*x+.86,-1.56-.71*crest))
			uv.append((rect.position+rect.size*Vector2(float(k),1.-u))/1024.)
			cols.append(pigment)
			shadows.append(Color(.055,.033,.19,fade*.97))
			highlights.append(Color(pearl.r*1.64,pearl.g*1.63,pearl.b*1.71,fade*(.47+.29*crest+.11*air)))
	if selected and grown>=.36:raised.append_array(pts)
	var tex:Texture2D=VIPERS[index]
	var faces:=_grid_index(n,1)
	var target:=get_canvas_item()
	RenderingServer.canvas_item_add_triangle_array(target,faces,dark,shadows,uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
	RenderingServer.canvas_item_add_triangle_array(target,faces,rim,highlights,uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
	RenderingServer.canvas_item_add_triangle_array(target,faces,pts,cols,uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())

func _guardians() -> void:
	var snakes:=_lit("serpent_form")
	var thorn:=_lit("abrasive")
	var opening:=_cast=="serpent_form"
	if opening:snakes=maxf(snakes,smoothstep(.14,.49,_cast_age)*(1.-smoothstep(1.00,1.32,_cast_age))*_fade)
	if snakes>.005:
		var surge:=_answer("serpent_form")
		var a:=minf(1.,snakes*1.23)
		var z:=1.-.043*_crowd*(1.-.54*surge)-.019*_boat
		var spring:=sin(1.87*_clock)
		var from_belt:=_g24_origin()
		var well:=Vector2(-222.+10.*_crowd,-87.+3.*_crowd+2.1*spring)
		var curl:=Vector2(-112.,-52.+6.*spring)
		var vapor:=Color("74e4c3")
		var night:=Color("a38bea")
		var phase:=_clock*.32
		# Keep the boat's bow and the crescent clear. The pale trail turns
		# up at the ridge, where the dark scales pick up the sky.
		_g24_flow(self,from_belt,_belt+Vector2(-91.,-32.),curl,well+Vector2(-21.,-5.),12.+4.*surge,vapor,night,a*.78,phase)
		_g24_flow(self,from_belt,_belt+Vector2(-81.,16.+spring*16.),curl-Vector2(9.,46.),well+Vector2(4.,-31.),5.3,vapor,Color("989fee"),a*.82,phase+.44)
		_g24_flow(self,well+Vector2(97.,-11.),well+Vector2(14.,7.+spring*5.),well+Vector2(-67.,-8.),well+Vector2(-34.,-45.),7.6,Color("aaa2f5"),Color("73dece"),a*.78,phase-.28)
		_stamp(self,FOG,well+Vector2(4.,-17.),Vector2(186.,56.)*z,-.08+.11*spring,a*.44,Color("8ddccc"))
		# The left head settles below the planning stars on a crowded sky.
		var clear:=maxf(_lit(PLAN),_lit(TRACK))
		var lift:=maxf(_crowd,clear)
		var raised:=PackedVector2Array()
		_snake(2,well+Vector2(23.,8.),133.*z,105.*z,17.*z,surge,a*.87,raised)
		_snake(0,well+Vector2(-69.+11.*lift,-2.),(162.-27.*lift)*z,(96.-5.*lift)*z,(-30.+3.*lift)*z,surge,a*.94,raised)
		_snake(1,well+Vector2(-7.+7.*lift,6.),216.*z,106.*z,-10.*z,surge,a,raised)
		if not raised.is_empty():_viper_glint(raised,a)
	if thorn>.005:_thorn_seam(thorn)

func _thorn_seam(a:float) -> void:
	var pulse:=_herald("abrasive")
	var width:=minf(_length*.67,211.)
	var pin:=_pinbone+Vector2(-2.,3.)
	var pts:=PackedVector2Array()
	var tex:=PackedVector2Array()
	var col:=PackedColorArray()
	for i in 15:
		var u:=i/14.
		var d:=lerpf(.16,.88,u)
		var arc:=sin(d*PI)
		var y:=lerpf(pin.y,_root.y-48.-_dusk*37.,smoothstep(.04,1.,d))+arc*13.
		y+=sin(2.86*d+1.69*_clock)*9.*d+_cloth[6]*.45*d
		var at:=Vector2(pin.x-d*width-9.*arc,y+(.59+.12*arc)*(55.+41.*d+20.*_dusk))
		var fade:=smoothstep(.0,.16,u)*(1.-smoothstep(.77,1.,u))
		var wave:=maxf(0.,cos(4.1*_clock+9.2*u))
		for k in 2:
			var side:=float(k)
			var r:=(-.84+side)*(32.+27.*pulse+4.*wave)
			pts.append(at+Vector2(-.28+.69*d,1.)*r)
			col.append(Color(1.+pulse*.27,.88+.1*wave,1.,fade*a*(.76+.24*pulse)))
			tex.append(Vector2(1.-u,side))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),_grid_index(14,1),pts,col,tex,PackedInt32Array(),PackedFloat32Array(),BRIAR.get_rid())
	if pulse>.01:
		for i in [3,6,9]:
			var pt:=pts[2*i]
			_stamp(self,THORN,pt+Vector2(0.,8.),Vector2(18.,51.),-.22,pulse*a)
# The deck in the cloth: one spreading fan shares its binding at high density.
const VEIL_RIBBON := preload("res://gemini_silent/vfx_hd/vfx_hd_15b_dodge_guard_ribbon.png")
const ECHO_KNIFE := preload("res://gemini_silent/vfx_hd/vfx_hd_12b_blade_echo.png")
var _row_rip:=PackedFloat64Array([0.,0.,0.,0.,0.])
var _folios:=0.
var _stride:=0.
var _echo_lock:=0.

func _library() -> void:
	if _folios<.004:return
	var dream:=_lit("nightmare")
	var page:=_lit("draw_cards_next_turn")
	var keep:=_lit("retain_hand")
	var tools:=_lit("tools_of_the_trade") if _packed_party() else 0.
	var plan:=_lit(PLAN)
	var free:=_lit("free_skill")
	var thinker:=_lit("master_planner")
	var timewarp:=_lit("bullet_time")
	var book:=maxf(maxf(thinker,tools),maxf(dream,maxf(keep,maxf(page,free))))
	if plan>.004 and _chart>.004 and _packed_party():
		var quill:=_land(.255,.239) if _lit("serpent_form")>.03 and not _packed_party() else _land(.486,.435)
		_ink(self,6,quill,17.+13.*_answer(PLAN),.08,plan)
	if _packed_party() or (book<=.004 and timewarp<=.004):return
	var swing:=sin(_clock*1.52)
	var distance:=smoothstep(.05,.87,_chart)
	var base:=Vector2(-172.,-153.+5.*swing)
	if distance>.006:base=base.lerp(_land(.42,.49),distance)
	var focus:=maxf(_herald("nightmare"),maxf(_herald("tools_of_the_trade"),_herald("master_planner")))
	var busy:=_crowd
	if _lit("serpent_form")>.01:base=_land(.51,.508)
	var coexist := minf(_lit(TRACK),maxf(plan,thinker))
	base+=Vector2(7.,15.)*coexist
	if book>.004:
		var a:=minf(1.,book*1.32)*(.72+.28*focus)*(1.-.64*busy*(1.-focus))
		var scale0:=(.84-.34*busy)*(1.+.34*focus)*(1.-.12*coexist*(1.-focus))
		var spread:=maxf(dream,maxf(page,keep))
		var amount:=3 if spread>.01 else 2
		var shade:=Color("fff0fd")
		if dream>.004:
			_stamp(self,GAZE,base+Vector2(0,-39.*scale0),Vector2(121.,84.)*scale0,.06*swing,dream*.97)
			shade=Color(1.04,.64,1.09)
		elif tools>.01:shade=Color(.88,1.,1.1)
		for j in amount:
			var f:=j-.5*(amount-1)
			var tilt:=f*(.46+.16*focus)+.06*swing
			var pos:=base+Vector2(21.*f,-5.+absf(f)*4.+4.*sin(_clock*2.06+j*2.1))*scale0
			if j==0:pos.y-=tools*12.*focus
			if j==1:pos.y+=tools*15.*focus
			_stamp(self,LEAF,pos,Vector2(29.,43.)*scale0,tilt,a,shade)
		if thinker+free+keep>.006:
			_ink(self,0,base+Vector2(0.,15.*scale0),37.*scale0,.07*swing,maxf(thinker,maxf(free,keep)))
		if page>.006:
			var arc:=fposmod(_clock*.55,1.)
			_ink(self,6,base+Vector2(0.,16.-42.*arc),15.,.2,page*sin(PI*arc))
	if timewarp>.004:
		var hold:=base+Vector2(0.,37.+swing*2.)*float(book>.01)
		timewarp=minf(1.,timewarp*1.36)*(1.-.60*busy*(1.-_herald("bullet_time")))
		var t:=fposmod(_clock*.31,1.)
		_stamp(self,SAND,hold,Vector2(81.,86.)*(1.-.38*busy),-.34+PI*smoothstep(.65,.98,t),timewarp,Color("d0cdff"))
		for i in 2:
			var s:=-1. if i==0 else 1.
			_stamp(self,WIND,hold+Vector2(34.*s,12.*s),Vector2(62.,12.),.28,timewarp*.84,IRIS)
		_ink(self,7,hold,18.,.14*spring_wave(),timewarp)

func spring_wave() -> float:
	return sin(_clock*1.3)

# Leg states follow the two contact points. Never place a static sprite in the play lane.
func _footfalls() -> void:
	if _stride<.004 or _packed_party():return
	var breath:=spring_wave()
	var echo:=_lit("afterimage")
	var step:=_lit("footwork")
	var rest:=_lit("dodge_and_roll")
	var hold:=_lit("blur")
	var night:=_lit("shadowmeld")
	var move:=maxf(_lit("shadow_step"),_lit("double_damage"))
	var pre:=maxf(_lit("anticipate"),_lit("fade"))
	var inv:=_lit("intangible")
	var q:=1.-.51*_crowd
	var at:=_instep.lerp(_boot,.43)
	at.y=clampf(at.y,-54.,-12.)
	# Pair, don't stack. One silk glint runs under each contacting foot, the
	# other is caught higher in the returning fold. No permanent shield decal.
	if step+pre>.004:
		var b:=_herald("footwork")
		var amount:=maxf(step,pre)
		for k in 2:
			var foot:=_boot if k==0 else _instep
			if foot.y< -90.:continue
			var lead:=.5+.5*sin(_clock*2.35+k*PI)
			var off:=foot+Vector2(-18.-4.*breath,-5.-lead*6.)
			var f:=.38+lead*.38+b*.21
			var tone:=Color("a7f5ff") if step>.004 else LACE
			_stamp(self,WIND,off,Vector2(75.+40.*b,19.+11.*b)*q,.05-.28*k+.04*breath,amount*f,tone)
			if b>.06:_ink(self,7,off+Vector2(-29.+24.*b,-9.+k*6.),(12.+12.*b)*q,.05,amount*b)
	if echo>.004:
		var sig:=echo*(1.-_close_silk)
		if sig>.01:
			var path:=_land(.189,.502) if _lit(TRACK)<.04 else _land(.235,.511)
			var shift:=Vector2(-13.,10.+2.*sin(_clock*1.2))
			var echo_size:=(26.+14.*_herald("afterimage"))*(1.-.31*_crowd)
			_ink(self,6,path,echo_size,.11,sig)
			_ink(self,6,path+shift,echo_size*.7,.11,sig*.8,ROSE)
		var flare:=_answer("afterimage")
		var hook:=_pinbone+Vector2(-90.-19.*flare,10.+6.*breath)
		var height:=.89+.11*breath
		if flare>.01:_stamp(self,VEIL_RIBBON,hook,Vector2(124.+27.*flare,27.*height)*q,-.24,echo*flare*.78,Color("d5b4ec"))
		if flare>.015:
			var guard:=at+Vector2(-67.-23.*flare,-32.-30.*flare)
			_stamp(self,WARD,guard,Vector2(43.,45.)*q*(1.+.37*flare),-.19,echo*flare,ICE)
	if hold+night+inv>.004:
		var val:=maxf(hold,maxf(night,inv))
		var shift:=Vector2(-130.+6.*breath,-51.+2.*_air)
		var eye:=at+shift
		var tone:=Color("8fd9fe") if hold>.004 else Color("c995f7")
		if night>.004:_stamp(self,GAZE,eye+Vector2(-22.,-18.),Vector2(102.,68.)*q,.08,night)
		if inv>.004:_ink(self,6,eye+Vector2(8.,-25.),24.*q,.12,inv)
		for k in 2:
			var h:=Vector2(12.*k,-11.*k)
			_stamp(self,VEIL_RIBBON,eye+h,Vector2(105.,28.)*q,.32-.08*k,val*(.85-.45*k),tone)
		_stamp(self,WARD,eye,Vector2(54.,59.)*q,.16+.09*breath,minf(1.,val*1.36),tone)
	if rest>.004:
		var dot:=at+Vector2(64.,-46.+4.*breath)
		_stamp(self,WARD,dot,Vector2(42.,46.)*q,-.2,rest,Color("ffdbbc"))
		_ink(self,6,dot+Vector2(12.,-17.),15.*q,0.,rest)
	if move>.001:
		var target:=at+Vector2(-109.+3.*breath,-78.)
		for k in 2:
			var mult:=float(2*k-1)
			_stamp(self,ECHO_KNIFE,target+Vector2(11.*mult,4.*mult),Vector2(30.,77.)*q,mult*.64+.22,move,ROSE)
		_ink(self,6,target,19.*q,0.,move)

func allow_ward_echo() -> bool:
	if _echo_lock>.0 or _packed_party() or _turn_fade>.05 or _spot>.02 or not _counts.has("afterimage"):
		return false
	_echo_lock=.40
	return true

func ward_at_rest() -> bool:
	return _chapter=="idle_loop" and _cast.is_empty() and not _packed_party() and _counts.has("afterimage") and _alpha.has("afterimage")

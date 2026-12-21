@static_unload
extends RefCounted
## Enemy-side sky gestures. Every call is a pure sample of ONE attack.
## The caller owns the hit clock, the targets and the combat/HUD layering.
const Metal := preload("res://gemini_silent/scripts/hakimi_blade_scenes.gd")
const IRIS := Color("7265aa")
const ICE := Color("99edea")
const ROSE := Color("e59691")
const GOLD := Color("ffca7e")
const PEARL := Color("fff7df")

# The existing weft atlas contains a hand-painted comet. Follow its curved
# spine, keeping the dry edges and streaks of gouache inside a single stroke.
# Sample the same pigment every frame so the grain sticks to the brush.
const PAINT := preload("res://gemini_silent/vfx_hd/hakimi_weft.png")
const Relics := preload("res://gemini_silent/scripts/hakimi_relics.gd")
static var _long := Metal._grid(28,5)
static var _medium := Metal._grid(16,5)
static var _short := Metal._grid(6,5)
static var _uv_long := _comet_uv(28)
static var _uv_medium := _comet_uv(16)
static var _uv_short := _comet_uv(6)

static func _comet_uv(n:int) -> PackedVector2Array:
	var uv := PackedVector2Array()
	uv.resize((n+1)*5)
	var sheet := PAINT.get_size()
	for j in n+1:
		var u := float(j)/n
		var focus := Vector2(627.+275.*u,777.-353.*u+171.*u*u)
		var k := j*5
		uv[k] = (focus-Vector2(0.,44.))/sheet
		uv[k+1] = uv[k]
		uv[k+2] = focus/sheet
		uv[k+3] = (focus+Vector2(0.,47.))/sheet
		uv[k+4] = uv[k+3]
	return uv

static func paint(c:Node2D,key:String,t:float,dur:float,tier:int,targets:Array[Vector2],beat:int) -> void:
	if tier < 1 or beat < 0 or targets.is_empty() or not is_instance_valid(c): return
	if not is_finite(t) or not is_finite(dur) or t <= 0. or t >= dur: return
	var rain := key == "dagger_spray"
	if not rain and (key != "flick_flack" or beat != 0): return
	var life := minf(dur,.56 if rain else .61)
	if t >= life: return
	var a := smoothstep(0.,.049,t)*(1.-smoothstep(life*.64,life,t))
	if a < .005: return
	# One screen pixel at the current canvas zoom. No screen-sized blur.
	var zoom := c.get_global_transform_with_canvas().x.length()
	var aa := clampf(1./maxf(.001,zoom),1.,12.)
	# Separate opposite banks so the sky never spans the caster.
	for bank in 2:
		var side := 1. if bank == 0 else -1.
		var near_x := INF
		var far_x := -INF
		var top := 0.
		for p in targets:
			if not p.is_finite() or p.x*side <= 0.: continue
			near_x = minf(near_x,p.x*side)
			far_x = maxf(far_x,p.x*side)
			top = minf(top,p.y)
		if far_x < near_x: continue
		var base := clampf(top,-360.,-78.)
		if rain:
			_rain(c,targets,side,near_x,far_x,base,t,a,aa,tier>=2,beat%2==1)
		else:
			_vault(c,side,near_x,far_x,base,t,a,aa,tier>=2)

# Pressure builds toward the last third. The opposite edges follow unequal
# curves, and only the outside pixel feathers down to zero coverage.
static func _fold(c:Node2D,p:Vector2,q:Vector2,r:Vector2,s:Vector2,width:float,dye:Color,lit:Color,a:float,aa:float,n:int,phase:float) -> void:
	if a < .009 or width < 1. or p.distance_squared_to(s) < 4.: return
	var xy := PackedVector2Array()
	var colors := PackedColorArray()
	xy.resize((n+1)*5)
	colors.resize((n+1)*5)
	var d0 := q-p
	var d1 := r-q
	var d2 := s-r
	var load_color := lit.lerp(PEARL,.18)
	var base := dye.lerp(lit,.47)
	for j in n+1:
		var u := float(j)/n
		var pos := p.bezier_interpolate(q,r,s,u)
		var normal := d0.lerp(d1,u).lerp(d1.lerp(d2,u),u).normalized().orthogonal()
		var arch := maxf(0.,sin(PI*u))
		var flow := sin(8.1*u+phase*.36)
		var pressure := width*arch*(.53+.88*u)
		var up := pos-normal*pressure*(.98+.21*flow)
		var low := pos+normal*pressure*(.9-.13*flow+.1*sin(17.*u))
		var edge := normal*minf(aa,.75*pressure)
		var tone := base.lerp(load_color,smoothstep(.05,.74,u))
		var ink := a*minf(1.,7.*arch)
		var k := j*5
		xy[k] = up-edge
		xy[k+1] = up
		xy[k+2] = pos
		xy[k+3] = low
		xy[k+4] = low+edge
		colors[k] = Color(tone,0.)
		colors[k+1] = Color(tone,ink)
		colors[k+2] = Color(tone.lerp(PEARL,.16),ink)
		colors[k+3] = Color(tone,ink)
		colors[k+4] = Color(tone,0.)
	var indices := _long if n==28 else (_medium if n==16 else _short)
	var uv := _uv_long if n==28 else (_uv_medium if n==16 else _uv_short)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),indices,xy,colors,uv,PackedInt32Array(),PackedFloat32Array(),PAINT.get_rid())

# A few clear points of light leave the moving silhouettes legible.
const LIGHTS := [
	Vector3(.18,-54.,95.),Vector3(.62,48.,66.),Vector3(.79,-39.,119.),
	Vector3(.26,32.,44.),Vector3(.72,-113.,47.)]

static func _lights(c:Node2D,p:Vector2,q:Vector2,r:Vector2,s:Vector2,t:float,a:float,fine:bool,cold:bool) -> void:
	if a < .02: return
	for j in (LIGHTS.size() if fine else 3):
		var pin:Vector3 = LIGHTS[j]
		var spot := p.bezier_interpolate(q,r,s,pin.x+.056*t)
		spot.y += pin.y-69.*t
		var flicker := .84+.16*sin(t*16.+j*4.3)
		Metal._light(c,spot,pin.z*flicker,.34*sin(j*3.8)+t,a*flicker,cold if j!=1 else not cold)

static func _rain(c:Node2D,targets:Array[Vector2],side:float,lo:float,hi:float,base:float,t:float,a:float,aa:float,fine:bool,turn:bool) -> void:
	# One signed slope per genuine attack. The new cast inverts both the
	# brush direction and the lean of the steel, without a second clock.
	var wind := -side if turn else side
	var pad := clampf((1220.-hi+lo)*.5,209.,585.)
	var near_x := maxf(398.,lo-pad)
	var far_x := maxf(near_x+782.,hi+pad)
	var y := base-1124.-94.*smoothstep(.18,.53,t)
	var p := Vector2(side*(far_x if turn else near_x),y+121.)
	var s := Vector2(side*(near_x if turn else far_x),y-133.)
	var q := p.lerp(s,.25)+Vector2(0.,-401.)
	var r := p.lerp(s,.62)+Vector2(0.,261.)
	var sky := a*(1.-smoothstep(.17,.47,t))
	# A single dry cut across the night sky, with open space below.
	var sweep := s-p
	var span := sweep.length()
	if sky > .012:
		Relics.streak(c,(p+s)*.5,span,minf(319.,span*.143),sweep.angle(),sky*.88,1 if turn else 0,false)
	_lights(c,p,q,r,s,t,sky,fine,not turn)
	# A single foe gets two receding flank blades. On a long row, keep
	# foreground hilts clear of one another and of the incoming numbers.
	if hi-lo < 96.:
		for j in 2:
			var x := (lo+hi)*.5+(-316. if j==0 else 358.)
			if x > 450.:
				_drop(c,Vector2(x*side,base-75.),wind,.66,j*.72-.47,t,a*.83,aa,turn)
	elif fine:
		for v in targets:
			if not v.is_finite() or v.x*side <= 0.: continue
			var gap := INF
			for w in targets:
				if w.is_finite() and (w.x-v.x)*side > 1.:
					gap = minf(gap,(w.x-v.x)*side)
			if gap > 596. and gap < INF:
				_drop(c,Vector2(v.x+gap*side*.49,base-88.),wind,.61,sin(v.x*.023),t,a*.82,aa,turn)
	for v in targets:
		if not v.is_finite() or v.x*side <= 0.: continue
		var seed := sin(v.x*.011+side*1.6)
		var anchor := Vector2(v.x,clampf(v.y,-342.,-78.))
		_drop(c,anchor,wind,1.+seed*.066,seed,t,a,aa,turn)

static func _drop(c:Node2D,anchor:Vector2,lean:float,k:float,seed:float,t:float,a:float,aa:float,turn:bool) -> void:
	var fall := smoothstep(.009,.206+.015*seed,t)
	var melt := smoothstep(.238,.479,t)
	var fade := a*(1.-melt)
	if fade < .01: return
	var rise := (1.-fall)*(809.+87.*seed)
	var length_k := (713.+125.*fall)*k*(1.-.23*melt)
	var slant := lean*(.47+.073*seed+.08*(1.-fall))
	if absf(anchor.x) < 480.:
		slant = -signf(anchor.x)*.56
	elif anchor.x*slant > 0.:
		slant = signf(slant)*minf(absf(slant),maxf(0.,absf(anchor.x)-410.)/1740.)
	var axis := Vector2(slant,1.).normalized()
	var tip := anchor-Vector2(slant,1.)*(rise+13.+49.*melt)
	var pommel := tip-axis*length_k
	if k>.80:
		var tail := pommel-axis*(164.+316.*fall)
		var curl := Vector2(-lean*(73.+seed*23.),0.)
		_fold(c,tail,tail.lerp(pommel,.39)+curl,pommel+curl*.45,pommel+axis*98.,39.*k,ROSE if turn else IRIS,GOLD if turn else ICE,fade*.79,aa,6,t*8.+seed)
	var roll := lean*(.28-.54*fall)+.21*seed
	Relics.blade(c,tip-axis*length_k*.5,axis.angle(),length_k,roll,fall,fade,not turn)

# Trim a cubic to the visible interval. Both stars stay attached to its
# ends as the leading star vaults over the row and the rear one follows.
static func _vault(c:Node2D,side:float,lo:float,hi:float,base:float,t:float,a:float,aa:float,fine:bool) -> void:
	var span := hi-lo
	var rim := clampf((1480.-span)*.5,229.,693.)
	var start := maxf(421.,lo-rim)
	var finish := maxf(start+876.,hi+rim*.85)
	var height := clampf((finish-start)*.34+308.,612.,924.)
	var lead := .075+.925*smoothstep(.0,.209,t)
	var follow := .89*smoothstep(.287,.623,t)
	var settle := smoothstep(.203,.45,t)
	var h := height*(1.-.171*settle)
	var foot := minf(base,-188.)
	var p := Vector2(side*start,foot-38.)
	var s := Vector2(side*finish,foot-19.)
	var q := p.lerp(s,.16)-Vector2(0.,h*1.41)
	var r := p.lerp(s,.77)-Vector2(0.,h*1.23)
	var heel := p.bezier_interpolate(q,r,s,follow)
	var toe := p.bezier_interpolate(q,r,s,lead)
	var left := heel+(q-p).lerp(r-q,follow).lerp((r-q).lerp(s-r,follow),follow)*(lead-follow)
	var right := toe-(q-p).lerp(r-q,lead).lerp((r-q).lerp(s-r,lead),lead)*(lead-follow)
	var spread := smoothstep(.018,.144,t)*(1.-smoothstep(.36,.59,t))
	# A single surface strung between the orbiting stars. Both ends of
	# the painted trail recede with the actual section of the bridge.
	var n := 28 if fine else 16
	_fold(c,heel,left,right,toe,132.*spread,IRIS,ICE,a,aa,n,t*8.)
	_lights(c,heel,left,right,toe,t,a*spread,fine,true)
	var width := smoothstep(0.,.091,t)
	var turn := side*(.37+.44*lead-.79*follow)
	Metal._light(c,heel,(208.+151.*width)*(.92+.08*sin(t*18.)),turn-.48,a,true)
	Metal._light(c,toe,283.+124.*width,-turn+.54,a,false)


# Coordinates here are viewport pixels, not local character units.
# One fan traverses the actual enemy bank at the native 160 ms beat.
static func curtain(c:Node2D,targets:Array[Vector2],t:float,z:float) -> void:
	if targets.is_empty() or t<.012 or t>.398:return
	var first := targets[0]
	var last := first
	for at in targets:
		if at.x<first.x:first=at
		if at.x>last.x:last=at
	var u := smoothstep(.022,.169,t)
	var fade := smoothstep(.164,.398,t)
	var a := smoothstep(.012,.08,t)*(1.-fade)
	var lo := first+Vector2(-135.,-17.)*z
	var hi := last+Vector2(90.,-38.)*z
	var left := lo.lerp(hi,.87*fade)
	var right := lo.lerp(hi,u)
	var size := left.distance_to(right)
	if size<4.:return
	var ang := (hi-lo).angle()
	var edge := (left+right)*.5
	Relics.streak(c,edge,size,(97.-38.*fade)*z,ang,a*.79,1)
	Relics.streak(c,edge+Vector2(0.,7.*z),size*.96,51.*z,ang-.02,a*.70,0)
	for at in targets:
		var open := smoothstep(.073,.16,t)
		var tip := at+Vector2(-12.,17.)*z
		var arc := Vector2(56.,-126.)*z*open
		Relics.streak(c,tip+arc*.5,arc.length(),32.*z,arc.angle(),a*.68,0)

@static_unload
extends RefCounted
## Enemy-side sky gestures. Every call is a pure sample of ONE attack.
## The caller owns the hit clock, the targets and the combat/HUD layering.
const Metal := preload("res://gemini_silent/scripts/hakimi_blade_scenes.gd")
const DUSK := Color("373060")
const IRIS := Color("7265aa")
const TIDE := Color("508fc6")
const ICE := Color("99edea")
const PLUM := Color("935579")
const ROSE := Color("e59691")
const GOLD := Color("ffca7e")
const PEARL := Color("fff7df")

static var _long := Metal._grid(28,8)
static var _medium := Metal._grid(16,8)
static var _short := Metal._grid(6,8)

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

# A silk fold with a dark reverse, a wandering pearly reflection and a
# narrow coverage fringe. Width is a half-width in local stage units.
static func _fold(c:Node2D,p:Vector2,q:Vector2,r:Vector2,s:Vector2,width:float,dye:Color,lit:Color,a:float,aa:float,n:int,phase:float) -> void:
	if a < .009 or width < 1.: return
	var xy := PackedVector2Array()
	var colors := PackedColorArray()
	xy.resize((n+1)*8)
	colors.resize((n+1)*8)
	var deep := DUSK.lerp(dye,.31)
	var pearl := lit.lerp(PEARL,.64)
	var d0 := q-p
	var d1 := r-q
	var d2 := s-r
	for j in n+1:
		var u := float(j)/n
		var center := p.bezier_interpolate(q,r,s,u)
		var normal := d0.lerp(d1,u).lerp(d1.lerp(d2,u),u).normalized().orthogonal()
		var arch := maxf(0.,sin(PI*u))
		var twist := sin(6.4*u+phase)
		var h := width*sqrt(arch)*(.88+.12*twist)
		var w := normal*h
		var fringe := normal*minf(aa,h*.8)
		var alpha := a*minf(1.,arch*6.)
		var dye_mid := dye.lerp(lit,.37+.18*twist)
		var k := j*8
		xy[k] = center-w-fringe
		xy[k+1] = center-w
		xy[k+2] = center-w*.76
		xy[k+3] = center-w*(.31-.17*twist)
		xy[k+4] = center+w*(.23+.19*twist)
		xy[k+5] = center+w*(.54+.12*twist)
		xy[k+6] = center+w
		xy[k+7] = center+w+fringe
		colors[k] = Color(deep,0.)
		colors[k+1] = Color(deep,.86*alpha)
		colors[k+2] = Color(deep.lerp(dye,.64),alpha)
		colors[k+3] = Color(dye_mid,alpha)
		colors[k+4] = Color(lit,alpha)
		colors[k+5] = Color(pearl,alpha)
		colors[k+6] = Color(dye_mid,.95*alpha)
		colors[k+7] = Color(dye_mid,0.)
	var indices := _long if n==28 else (_medium if n==16 else _short)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),indices,xy,colors)

# Broken clusters rather than a repeated row. The glints drift with the
# far side of the silk, at a different speed from the falling steel.
const LIGHTS := [
	Vector3(.12,-41.,102.),Vector3(.38,35.,65.),Vector3(.69,-37.,133.),
	Vector3(.89,21.,81.),Vector3(.21,73.,51.),Vector3(.58,52.,60.),
	Vector3(.75,-79.,48.),Vector3(.16,-106.,41.),Vector3(.49,-94.,83.),
	Vector3(.83,74.,39.),Vector3(.32,113.,43.)]

static func _lights(c:Node2D,p:Vector2,q:Vector2,r:Vector2,s:Vector2,t:float,a:float,fine:bool,cold:bool) -> void:
	for j in (LIGHTS.size() if fine else 5):
		var pin:Vector3 = LIGHTS[j]
		var v := pin.x+.056*t
		var spot := p.bezier_interpolate(q,r,s,v)
		spot.y += pin.y-69.*t
		var flicker := .83+.17*sin(t*16.+j*4.3)
		Metal._light(c,spot,pin.z*flicker,.34*sin(j*3.8)+t,a*flicker,cold if j%3 != 0 else not cold)

static func _rain(c:Node2D,targets:Array[Vector2],side:float,lo:float,hi:float,base:float,t:float,a:float,aa:float,fine:bool,turn:bool) -> void:
	# Flip the sky, lean and travelling reflection only on a real new beat.
	var slope := -1. if turn else 1.
	var near_x := maxf(365.,lo-maxf(355.,(1080.-hi+lo)*.5))
	var far_x := maxf(near_x+730.,hi+maxf(279.,(1080.-hi+lo)*.5))
	var y := base-1105.-103.*smoothstep(.23,.56,t)
	var p := Vector2(side*(far_x if turn else near_x),y+166.)
	var s := Vector2(side*(near_x if turn else far_x),y-66.)
	var q := p.lerp(s,.26)+Vector2(0.,-395.)
	var r := p.lerp(s,.71)+Vector2(0.,193.)
	var n := 28 if fine else 16
	var color := ROSE if turn else TIDE
	var light := GOLD if turn else ICE
	var sky := a*(1.-smoothstep(.25,.54,t))
	_fold(c,p,q,r,s,173.,DUSK,IRIS,.84*sky,aa,n,t*8.)
	_fold(c,p,q+Vector2(0.,138.),r-Vector2(0.,187.),s,52.,color,light,.89*sky,aa,n,t*9.)
	_lights(c,p,q,r,s,t,sky,fine,not turn)
	# Shorter blades sit in the gaps. They belong to the same descent as
	# the hero blades. Never restart a trajectory or schedule another hit.
	if hi-lo < 96.:
		for j in 2:
			var x := (lo+hi)*.5+(-238. if j==0 else 251.)
			if x > 450.:
				_drop(c,Vector2(x*side,base),side*slope,.69,j*.72-.47,t,a*.84,aa,turn)
	elif fine:
		for v in targets:
			if not v.is_finite() or v.x*side <= 0.: continue
			var gap := INF
			for w in targets:
				if w.is_finite() and (w.x-v.x)*side > 1.:
					gap = minf(gap,(w.x-v.x)*side)
			if gap > 416. and gap < INF:
				_drop(c,Vector2(v.x+gap*side*.47,base),side*slope,.65,sin(v.x*.023),t,a*.81,aa,turn)
	for v in targets:
		if not v.is_finite() or v.x*side <= 0.: continue
		var seed := sin(v.x*.011+side*1.6)
		var anchor := Vector2(v.x,clampf(v.y,-342.,-78.))
		_drop(c,anchor,side*slope,1.+seed*.088,seed,t,a,aa,turn)

static func _drop(c:Node2D,anchor:Vector2,lean:float,k:float,seed:float,t:float,a:float,aa:float,turn:bool) -> void:
	var fall := smoothstep(.008,.221+.022*seed,t)
	var melt := smoothstep(.247,.493,t)
	var fade := a*(1.-melt)
	if fade < .01: return
	var rise := (1.-fall)*(895.+108.*seed)
	var blade := (704.+34.*fall)*k
	# Keep steel on the enemy's side, including the first knife at close range.
	var slant := lean*(.43+.094*seed)
	if absf(anchor.x) < 480.:
		slant = -signf(anchor.x)*.56
	elif anchor.x*slant > 0.:
		slant = signf(slant)*minf(absf(slant),maxf(0.,absf(anchor.x)-411.)/1170.)
	var axis := Vector2(slant,1.).normalized()
	var point := anchor-Vector2(slant,1.)*(rise+11.+73.*melt)
	var length_k := blade*(1.-.37*melt)
	var pommel := point-axis*length_k
	var trail := pommel-axis*(86.+318.*fall)
	var offset := Vector2(-lean*(39.+seed*17.),0.)
	var ink := ROSE if turn else TIDE
	var lit := GOLD if turn else ICE
	_fold(c,trail,trail.lerp(pommel,.3)+offset,pommel+offset,pommel+axis*length_k*.36,56.*k,ink,lit,fade*.74,aa,6,t*13.+seed)
	Metal._knife(c,point-axis*length_k*.5,axis.angle(),length_k,.34*seed+.19*lean,fall,fade,not turn)
	if k > .80:
		var flash := smoothstep(.134,.21,t)*(1.-smoothstep(.225,.375,t))
		Metal._light(c,point-axis*42.,(166.+46.*seed)*k,lean*.31,flash*fade,turn)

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
	var depth := Vector2(0.,spread*height)
	var n := 28 if fine else 16
	# The cool underside hangs below the crown, leaving open air between
	# the two folds. The narrow warm fold turns over it on the way down.
	_fold(c,heel,left+depth*.52,right+depth*.11,toe,78.*spread,IRIS,ICE,.87*a,aa,n,t*9.)
	_fold(c,heel,left,right,toe,134.*spread,TIDE,ICE,a,aa,n,t*10.+.8)
	_fold(c,heel,left-depth*.17,right+depth*.31,toe,49.*spread,PLUM,GOLD,a,aa,n,t*12.)
	if fine:
		_fold(c,heel,left+depth*.24,right-depth*.20,toe,23.*spread,ROSE,PEARL,a*.9,aa,16,t*14.)
	_lights(c,heel,left,right,toe,t,a*spread,fine,true)
	var width := smoothstep(0.,.091,t)
	var turn := side*(.37+.44*lead-.79*follow)
	Metal._light(c,heel,(208.+151.*width)*(.92+.08*sin(t*18.)),turn-.48,a,true)
	Metal._light(c,toe,283.+124.*width,-turn+.54,a,false)

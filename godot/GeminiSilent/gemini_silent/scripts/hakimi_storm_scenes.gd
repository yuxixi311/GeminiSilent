@static_unload
extends RefCounted
## Read-only samples. One real cast owns the entire row and returns the
## canvas on handoff. No precomputed hit count, target fallback or timers.
const Loom := preload("res://gemini_silent/scripts/hakimi_sky_scenes.gd")
const Relics := preload("res://gemini_silent/scripts/hakimi_relics.gd")
const Steel := preload("res://gemini_silent/scripts/hakimi_blade_scenes.gd")
const INDIGO := Color("585187")
const MULBERRY := Color("9b496f")
const HONEY := Color("ffc67c")
const MINT := Color("8bf2e8")
const WHITE := Color("fff8dd")

static func paint(c:Node2D,key:String,t:float,tier:int,points:Array[Vector2],beat:int,gifts:Array[float]) -> void:
	if tier < 1 or points.is_empty() or t < 0. or not is_finite(t): return
	var aa := clampf(1./maxf(.001,c.get_global_transform_with_canvas().x.length()),1.,12.)
	var fine := tier >= 2
	var target := points[0]
	if not target.is_finite(): return
	if beat < 0:
		if key == "finisher" and t < .38:
			var k := smoothstep(0.,.36,t)
			_gem(c,Vector2(350.-145.*k,-410.+44.*k),63.-36.*k,t*3.,HONEY,sin(PI*k))
		return
	match key:
		"echoing_slash":
			if t < .59:
				for side:float in [1.,-1.]:
					_echo(c,points,side,t,beat%2==1,aa,fine)
		"finisher":
			if t < .56: _end(c,target,t,beat,aa,fine)
		"leading_strike":
			if t < .52 or (not gifts.is_empty() and t-gifts[-1]<.46):
				_lead(c,target,t,gifts,aa,fine)


# Reuse the painted light instead of constructing flat star facets.
static func _gem(c:Node2D,p:Vector2,r:float,angle:float,dye:Color,a:float) -> void:
	if a < .018 or r < 3.: return
	Steel._light(c,p,r*2.16,angle,a,dye.b>dye.r)

static func _lead(c:Node2D,p:Vector2,t:float,gifts:Array[float],aa:float,fine:bool) -> void:
	var side := signf(p.x)
	var src := Vector2(490.*side,-410.)
	var n := 28 if fine else 16
	var k := smoothstep(.005,.19,t)
	var a := smoothstep(0.,.06,t)*(1.-smoothstep(.22,.49,t))
	var bend := Vector2(0.,-710.)
	var stop := p
	var q := src.lerp(stop,.36)+bend
	var r := src.lerp(stop,.77)+bend*.87
	var head := src.bezier_interpolate(q,r,stop,k)
	if a>.01:
		var b := src.lerp(q,k)
		var e := b.lerp(q.lerp(r,k),k)
		Loom._fold(c,src,b,e,head,66.,INDIGO,MINT,a,aa,n,t*8.)
		var axis := (head-e).normalized()
		var reach := 627.*(.68+.32*k)
		Relics.blade(c,head-axis*(reach*.5),axis.angle(),reach,.4*sin(t*18.),k,a,true)
		_gem(c,p,132.,t*4.,MINT,a*smoothstep(.10,.20,t))
	# Only blades that entered the hand travel back. Stagger their turns.
	for i in gifts.size():
		var time := t-gifts[i]
		var f := smoothstep(0.,.38,time)
		var alpha := smoothstep(0.,.058,time)*(1.-smoothstep(.34,.46,time))
		if alpha<.01: continue
		var end := src+Vector2(56.*i*side,96.-173.*i)
		var u := p.lerp(end,.29)+Vector2(0.,-152.-273.*i)
		var v := p.lerp(end,.72)+Vector2(0.,80.-290.*i)
		var here := p.bezier_interpolate(u,v,end,f)
		var tail := p.bezier_interpolate(u,v,end,maxf(0.,f-.40))
		Loom._fold(c,tail,tail.lerp(here,.3)+Vector2.UP*45.,here.lerp(tail,.28),here,38.,MULBERRY,HONEY,alpha,aa,16,f*7.)
		Relics.blade(c,here,PI*.59+side*(f*3.5+i*.66),502.,.51*sin(f*4.+i),f,alpha,i%2==0)


static func _echo(c:Node2D,points:Array[Vector2],side:float,t:float,back:bool,aa:float,fine:bool) -> void:
	var near := INF
	var far := 0.
	var y := 0.
	for p in points:
		if p.x*side<=0. or not p.is_finite(): continue
		near = minf(near,p.x*side)
		far = maxf(far,p.x*side)
		y = minf(y,p.y)
	if near > far: return
	var lo := Vector2(maxf(268.,near-940.)*side,clampf(y,-440.,-120.)-(820. if back else 796.))
	var hi := Vector2((far+210.)*side,clampf(y,-440.,-120.)-(130. if back else 754.))
	var bow := Vector2(0.,(789. if back else 694.))
	var src := hi if back else lo
	var dst := lo if back else hi
	var u := src.lerp(dst,.29)+bow*.82
	var v := src.lerp(dst,.73)+bow
	var f := smoothstep(0.,.132 if back else .198,t)
	var a := smoothstep(0.,.045,t)*(1.-smoothstep(.225,.55,t))
	var dye := MULBERRY if back else INDIGO
	var lit := HONEY if back else MINT
	var end := src.bezier_interpolate(u,v,dst,f)
	var p1 := src.lerp(u,f)
	var p2 := p1.lerp(u.lerp(v,f),f)
	var n := 28 if fine else 16
	Loom._fold(c,src,p1,p2,end,111. if back else 97.,dye,lit,a,aa,n,t*8.)
	_gem(c,end,110.,t*2.,lit,a)
	Loom._lights(c,src,p1,p2,end,t,a*.71,fine,not back)
	# One answering flick opens at the far end of the sounding arc.
	var amp := smoothstep(.08,.265,t)
	var x := hi+Vector2(-side*161.*amp,0.)
	var z := Vector2(side*208.,0.)
	var h := Vector2(0.,324.*amp)
	Loom._fold(c,x-z-h,x+z-h*.69,x+z+h*.69,x-z+h,47.,dye,lit,a*amp*.88,aa,16,t*7.)


# A loose constellation above the damage lane records confirmed strokes.
# Front/back cuts have different pitches. There is no speculative final hit.
const STARS := [
	Vector2(-.39,-.14), Vector2(.22,-.29), Vector2(-.76,.05), Vector2(.61,-.12),
	Vector2(-.12,-.42), Vector2(.85,.14), Vector2(-.95,.32), Vector2(.45,.13)]

static func _end(c:Node2D,p:Vector2,t:float,beat:int,aa:float,fine:bool) -> void:
	var side := signf(p.x)
	if side == 0.: return
	var cold := beat%2 == 0
	var hand := side if cold and absf(p.x)>=1120. else -side
	var low := beat%4 == 2
	var steep := beat%4 == 3
	var lit := MINT if cold else HONEY
	var f := smoothstep(.006,.164,t)
	var a := smoothstep(.0,.044,t)*(1.-smoothstep(.216,.467,t))
	var space := absf(p.x)
	var scale_k := clampf((space-235.)/1430.,.40,1.)
	var crown := p-Vector2(0.,1090.)
	var span := minf(769.,maxf(178.,space*.61))
	var retain := 1.-smoothstep(.386,.555,t)
	var newest := mini(beat,STARS.size()-1)
	for j in newest+1:
		var point:Vector2 = STARS[j]
		var at := crown+point*Vector2(side*span,526.)
		var hot := j==newest
		var pulse := smoothstep(.005,.074,t) if hot else 1.
		var size := 58.+(59.*(1.-smoothstep(.096,.31,t)) if hot else 0.)
		_gem(c,at,size,-.22+point.x*.29,MINT if j%2==0 else HONEY,retain*pulse)
	if a < .01: return
	# Move the blade as a rigid body. Rotate about the centre, then derive
	# the centre from the actual tip so the full pommel-to-tip span is used.
	var reach := (1060. if low else 915.) if cold else (337. if steep else 522.)
	var lift := (652. if low else 1114.) if cold else (1320. if steep else 1045.)
	var origin := p+Vector2(-hand*reach*scale_k,-lift)
	var drive := (1.42 if low else .93) if cold else (.48 if steep else .82)
	var angle := Vector2(hand*drive,1.).angle()+hand*(.32 if cold else -.25)*(1.-f)
	var axis := Vector2.from_angle(angle)
	var length_k := (973.+65.*f)*scale_k
	var start := origin+axis*length_k*.43
	var bend := Vector2(-hand*127.,-283. if not low else -144.)
	var q := start.lerp(p,.37)+bend
	var r := p-axis*minf(219.,start.distance_to(p)*.34)
	var head := start.bezier_interpolate(q,r,p,f)
	var hilt := head-axis*length_k
	var wake := origin-axis*length_k*.61
	var tip := hilt+axis*length_k*.21
	# Keep a single original brush mark tangent to the retreating hilt.
	var stroke := tip-wake
	var trail := stroke.length()
	if trail > 7.*aa and a*f > .012:
		Relics.streak(c,(wake+tip)*.5,trail,trail*.147,stroke.angle(),a*f*(.91 if fine else .78),0 if cold else 1,hand<0.)
	Relics.blade(c,head-axis*length_k*.5,angle,length_k,hand*(.45-.79*f),f,a,cold)
	# One short painted contact. Leave the lane above it to the native number.
	var spark := smoothstep(.118,.169,t)*(1.-smoothstep(.186,.346,t))
	if spark > .01:
		var size := (352.+105.*spark)*scale_k
		var ink := WHITE.lerp(lit,.54)
		c.draw_set_transform(p-axis*24.,hand*.19)
		c.draw_texture_rect_region(Loom.PAINT,Rect2(-size*.5,-size*.5,size,size),Rect2(16.,470.,500.,500.),Color(ink,spark))
		c.draw_set_transform(Vector2.ZERO)


# Called only after a real ricochet contact. No projectile is launched
# toward an unconfirmed target. The leading end is already at the hit.
static func rebound(c:Node2D,at:Vector2,previous:Vector2,beat:int,t:float) -> void:
	if beat<=0 or not at.is_finite() or t<0. or t>=.293:return
	var side := 1. if beat%2 else -1.
	var old := previous if beat>1 and previous.is_finite() else at+Vector2(-262.*signf(at.x),-273.)
	var close := old.distance_squared_to(at)<216.*216.
	var start := old+Vector2(0.,24.)
	var finish := at+Vector2(-34.*side,38.)
	var dist := start.distance_to(finish)
	var rise := minf(362.,dist*.31+46.)
	var q := start.lerp(finish,.27)+Vector2(0.,-rise)
	var r := start.lerp(finish,.78)+Vector2(0.,-rise*.89)
	if close:
		# The same creature was hit twice. Hook around its outside shoulder.
		q=start+Vector2(412.*side,77.)
		r=finish+Vector2(316.*side,-403.)
	var out := smoothstep(.011,.245,t)
	var a := 1.-smoothstep(.087,.284,t)
	var aa := clampf(1./maxf(.001,c.get_global_transform_with_canvas().x.length()),1.,12.)
	var b := q.lerp(r,out)
	var d := r.lerp(finish,out)
	var root := start.bezier_interpolate(q,r,finish,out)
	if out<.94:
		Loom._fold(c,root,b.lerp(d,out),d,finish,47.-14.*out,INDIGO,HONEY,.96*a,aa,16,.38)
	var turn := smoothstep(.0,.219,t)
	var tip := finish+Vector2(-88.*side*turn,-92.*sin(PI*turn))
	var axis := (finish-r).normalized().rotated(side*1.71*turn)
	var length := 297.-91.*turn
	Relics.blade(c,tip-axis*length*.5,axis.angle(),length,turn-.5,.3,a,false)

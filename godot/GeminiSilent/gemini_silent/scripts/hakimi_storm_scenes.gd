@static_unload
extends RefCounted
## Read-only samples. One real cast owns the entire row and returns the
## canvas on handoff. No precomputed hit count, target fallback or timers.
const Loom := preload("res://gemini_silent/scripts/hakimi_sky_scenes.gd")
const Steel := preload("res://gemini_silent/scripts/hakimi_blade_scenes.gd")
const INDIGO := Color("585187")
const LILAC := Color("c8adff")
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


# Four tapered facets surround an inset. A narrow bright facet gives the
# glint its silhouette even against the lit wall of a room.
static func _gem(c:Node2D,p:Vector2,r:float,angle:float,dye:Color,a:float) -> void:
	if a<.018 or r<3.: return
	var v := Vector2.from_angle(angle)*r
	var w := v.orthogonal()*.64
	var rim := PackedVector2Array([p+v,p+.25*(v+w),p+w,p+.25*(w-v),p-v,p-.25*(v+w),p-w,p+.25*(v-w)])
	var col := PackedColorArray()
	for i in 8:
		col.append(Color(WHITE.lerp(dye,.09 if i%2==0 else .88),a))
	c.draw_polygon(rim,col)
	c.draw_colored_polygon(PackedVector2Array([p+v*.46,p+w*.49,p-v*.46,p-w*.49]),Color(WHITE,a))


static func _lead(c:Node2D,p:Vector2,t:float,gifts:Array[float],aa:float,fine:bool) -> void:
	var side := signf(p.x)
	var src := Vector2(315.*side,-380.)
	var n := 28 if fine else 16
	var k := smoothstep(.005,.19,t)
	var a := smoothstep(0.,.06,t)*(1.-smoothstep(.22,.49,t))
	var bend := Vector2(0.,-710.)
	var stop := p+Vector2(100.*side,70.)
	var q := src.lerp(stop,.36)+bend
	var r := src.lerp(stop,.77)+bend*.87
	var head := src.bezier_interpolate(q,r,stop,k)
	if a>.01:
		var b := src.lerp(q,k)
		var e := b.lerp(q.lerp(r,k),k)
		Loom._fold(c,src,b,e,head,66.,INDIGO,MINT,a,aa,n,t*8.)
		Loom._fold(c,src,b+Vector2.UP*100.,e+Vector2.UP*164.,head,12.,MULBERRY,HONEY,a,aa,16,t*12.)
		Steel._knife(c,head,(head-e).angle(),566.,sin(t*18.),k,a,true)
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
		Steel._knife(c,here,PI*.59+side*(f*3.5+i*.66),480.,sin(f*4.+i),f,alpha,i%2==0)
		_gem(c,here,56.,time*3.,HONEY,alpha)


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
	Loom._fold(c,src,p1,p2,end,107. if back else 83.,dye,lit,a,aa,n,t*9.)
	for i in (3 if fine else 1):
		var lift := Vector2.UP*(140.+i*117.)*(1.-smoothstep(.22,.54,t)*.7)
		Loom._fold(c,src,p1+lift,p2+lift*1.5,end,19.-4.*i,INDIGO,LILAC,a*(.9-.15*i),aa,n,1.+t*11.)
	_gem(c,end,127.,t*4.,lit,a)
	Loom._lights(c,src,p1,p2,end,t,a,fine,not back)
	# Sounding crescents at the far end become gold on the return.
	for i in (3 if fine else 2):
		var amp := smoothstep(.067+i*.026,.25+i*.038,t)
		var x := hi+Vector2(-side*(116.+125.*i)*amp,0.)
		var z := Vector2(side*174.,0.)
		var h := Vector2(0.,(198.+i*72.)*amp)
		Loom._fold(c,x-z-h,x+z-h*.69,x+z+h*.69,x-z+h,31.-4.*i,dye,lit,a*amp,aa,16,t*11.)


# Different approaches share one moving centre. The retained facets above it
# tell how many strokes have actually begun, never how many might follow.
static func _end(c:Node2D,p:Vector2,t:float,beat:int,aa:float,fine:bool) -> void:
	var side := signf(p.x)
	var left := minf(absf(p.x)*.76,2320.)
	var offsets := [Vector2(-left,-1190.),Vector2(460.,-1220.),Vector2(-left,-465.),Vector2(-left*.47,-1430.)]
	var from:Vector2 = p+offsets[beat%4]*Vector2(side,1.)
	var warm := beat%2==1
	var dye := MULBERRY if warm else INDIGO
	var lit := HONEY if warm else MINT
	var f := smoothstep(.003,.174,t)
	var a := smoothstep(0.,.04,t)*(1.-smoothstep(.23,.53,t))
	var arc := Vector2(0.,-362.) if beat%2==0 else Vector2(-620.*side,-43.)
	var u := from.lerp(p,.34)+arc
	var v := from.lerp(p,.73)+arc*.63
	var head := from.bezier_interpolate(u,v,p,f)
	var b := from.lerp(u,f)
	var e := b.lerp(u.lerp(v,f),f)
	var n := 28 if fine else 16
	# Assemble a crown above the target from the confirmed strokes.
	# Its arms curve inward, clear of the centre damage lane.
	var crown := p+Vector2(0.,-1000.)
	var span := minf(780.,maxf(265.,absf(p.x)*.67))
	var tip := crown+Vector2(0.,-365.)
	var start := crown+Vector2(-side*span,115.)
	var end := crown+Vector2(side*span,115.)
	var reach := minf(1.,.34+.22*beat)
	var crest := start.bezier_interpolate(tip,tip,end,reach)
	var first := start.lerp(tip,reach)
	var second := first.lerp(tip,reach)
	Loom._fold(c,start,first,second,crest,44.,INDIGO,LILAC,.84*a,aa,n,t*5.)
	Loom._fold(c,start,first+Vector2.DOWN*144.,second+Vector2.DOWN*144.,crest,14.,MULBERRY,HONEY,a,aa,16,t*6.)
	for j in mini(beat+1,8):
		var u_star := .16+.105*j
		var pos := start.bezier_interpolate(tip,tip,end,u_star)
		_gem(c,pos,86. if j==beat else 48.,-.28,HONEY if j%2 else MINT,a)
	Loom._fold(c,from,b,e,head,76.,dye,lit,a,aa,n,t*12.)
	for j:float in [-1.,1.]:
		var shift := arc*(j*.43)
		Loom._fold(c,from,b+shift,e+shift,head,18.,INDIGO,LILAC,a,aa,n,2.+t*15.)
	_gem(c,from,132.,-.75+t,lit,a)
	Loom._lights(c,from,b,e,head,t,a,fine,not warm)
	var angle := (head-e).angle()
	Steel._knife(c,head-Vector2.from_angle(angle)*355.,angle,1036.,sin(t*14.),f,a,not warm)
	var flash := smoothstep(.086,.161,t)*(1.-smoothstep(.22,.45,t))
	if flash>.01:
		var spin := .31*beat+t*1.4
		for j in (9 if fine else 5):
			var d := Vector2.from_angle(spin+j*TAU/9.)
			var cross := d.orthogonal()
			var radius := 330.+93.*cos(j*8.)+256.*t
			if d.y>0.: radius *= .36
			Loom._fold(c,p+d*39.,p+d*128.+cross*33.,p+d*radius*.70,p+d*radius,26.,dye,lit,flash,aa,6,t*9.)
		_gem(c,p,212.*flash,spin,lit,flash)

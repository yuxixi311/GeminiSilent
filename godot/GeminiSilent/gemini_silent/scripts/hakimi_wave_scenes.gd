@static_unload
extends RefCounted
## Cast-only waves in CinemaFrontCanvas coordinates. No contact events,
## target selection, damage, status lifetimes or material changes.
const Brush := preload("res://gemini_silent/scripts/hakimi_step_scenes.gd")
const HONEY := Color("ffbd58")
const COPPER := Color("f67939")
const CREAM := Color("fff1b7")
const INDIGO := Color("524590")
const SKY := Color("62c5ff")
const ICE := Color("c7efff")
const ROSE := Color("ff507b")
const CORAL := Color("ffb1b9")
const SHADE := Color("401f4c")

static func paint(c:Node2D,key:String,t:float,dur:float,tier:int,targets:Array[Vector2],power:int=1) -> void:
	if tier <= 0 or targets.is_empty() or not is_instance_valid(c): return
	if not is_finite(t) or not is_finite(dur) or t <= 0. or dur <= t: return
	if key != "piercing_wail" and key != "shockwave": return
	var sound := key == "piercing_wail"
	var fine := tier >= 2
	# First phrase reaches even the far seat before a fast queue hands off.
	var u := t/minf(dur,.76)
	if u >= 1.: return
	var level := smoothstep(0.,.053,u)*(1.-smoothstep(.56,1.,u))
	var strength := 1.+.065*clampf(float(power)-1.,0.,2.)
	var west := Vector2.ZERO
	var east := Vector2.ZERO
	for p in targets:
		if not p.is_finite() or p == Vector2.ZERO: continue
		if p.x > east.x: east = p
		if p.x < west.x: west = p
	if east.x == 0. and west.x == 0.: return
	if not sound:
		_storm(c,targets,u,level,strength,fine,1.)
		if west.x < 0.:
			_storm(c,targets,u,level,strength,fine,-1.)
		return
	var sk:Object = null
	var host:Object = c.get("owner_vfx")
	if is_instance_valid(host):
		var sprite:Object = host.get("_spine_sprite")
		if is_instance_valid(sprite) and sprite.has_method("get_skeleton"):
			sk = sprite.call("get_skeleton")
	_resonate(c,sk,u,level)
	for edge in [east,west]:
		var far:Vector2 = edge
		if far.x == 0.: continue
		var side := signf(far.x)
		_song(c,_orb(sk,side > 0.),far,u,level,fine)
	for p in targets:
		if not p.is_finite() or p.x == 0.: continue
		var extent := east.x if p.x > 0. else -west.x
		var z := u-.019-.093*absf(p.x)/extent
		if z <= 0. or z >= .665: continue
		var a := level*smoothstep(0.,.056,z)*(1.-smoothstep(.465,.665,z))
		var center := Vector2(p.x,minf(p.y,-111.))
		_echo(c,center+Vector2(0.,21.),z,a,strength*.91,fine)

static func _orb(sk:Object,right:bool) -> Vector2:
	if is_instance_valid(sk) and sk.has_method("find_bone"):
		var joint:Object = sk.call("find_bone","star_orb_right" if right else "star_orb_left")
		if is_instance_valid(joint) and joint.has_method("local_to_world"):
			var p:Vector2 = joint.call("local_to_world",Vector2.ZERO)
			if p.is_finite() and absf(p.x) > 171.: return p
	return Vector2(310.,-762.) if right else Vector2(-325.,-690.)

static func _arc(c:Node2D,p:Vector2,side:float,h:float,bow:float,width:float,a:float,tint:Color) -> void:
	var d := Vector2(side*bow,0.)
	Brush._silk(c,p-Vector2(0.,h),p+d-Vector2(0.,h*.52),p+d+Vector2(0.,h*.52),p+Vector2(0.,h),width,a,INDIGO,tint,1.,12)

static func _resonate(c:Node2D,sk:Object,u:float,a:float) -> void:
	for j in 2:
		var p := _orb(sk,j==1)
		var k := u-.044*j
		if k < 0. or k >= .79: continue
		var pulse := .5-.5*cos(TAU*k/.275)
		var side := 1. if j==1 else -1.
		var fade := a*(1.-smoothstep(.39,.79,k))
		Brush._star(c,p,152.+90.*pulse,side*.42*pulse,fade,j==1)
		for i in 2:
			var f := (k-.089*i)/.29
			if f <= 0. or f >= 1.: continue
			_arc(c,p+Vector2(side*(24.+104.*f),0.),side,44.+109.*f,54.+42.*f,16.,fade*sin(PI*f),ICE if j==1 else CREAM)

static func _tri(c:Node2D,p:Vector2,q:Vector2,r:Vector2,col:Color,a:float) -> void:
	if absf((q-p).cross(r-p)) > .1:
		c.draw_colored_polygon(PackedVector2Array([p,q,r]),Color(col,a))

# Fluted conch: a broad amber belly and a narrow turned lip, open at both ends.
static func _shell(c:Node2D,p:Vector2,side:float,h:float,r:float,a:float,fine:bool) -> void:
	if a < .02: return
	var top := p+Vector2(-side*r*.62,-h)
	var low := p+Vector2(-side*r*.34,h)
	var bow := p+Vector2(side*r*.83,-h*.04)
	var knee := p+Vector2(side*r*.75,h*.82)
	Brush._silk(c,top,bow-Vector2(0.,h*.95),knee,low,58.,a*.90,COPPER,HONEY,1.,16)
	Brush._silk(c,top,bow-Vector2(0.,h*.78),knee,low,22.,a,HONEY,CREAM,1.,16)
	if fine:
		var inner := p-Vector2(side*r*.52,0.)
		Brush._silk(c,top,inner-Vector2(0.,h*.51),bow+Vector2(0.,h*.44),low,12.,a*.84,COPPER,CREAM,1.,12)

static func _song(c:Node2D,p:Vector2,end:Vector2,u:float,a:float,fine:bool) -> void:
	var side := signf(end.x)
	var dest := Vector2(end.x,minf(-143.,end.y))
	var width := absf(end.x-p.x)
	var spread := smoothstep(0.,.159,u)
	# Keep the first fan in the open space between the star and the floating card.
	for k in (5 if fine else 3):
		var f := float(k)/(4. if fine else 2.)
		var beat := .5+.5*cos(26.*u-4.8*f)
		var pos := p+Vector2(side*minf(width*.65,98.+f*622.+beat*71.),f*178.+42.)
		var height := (83.+226.*f+beat*51.)*spread
		if height > 4.:
			_shell(c,pos,side,height,78.+116.*f,a*(.58+.39*beat),fine)
	# Relay a repeating sequence across the enemy rank instead of one fading ray.
	var count := clampi(int(width/346.),3,16)
	if not fine: count = maxi(2,count/2)
	var bend := p+Vector2(side*width*.25,460.)
	var bend2 := dest-Vector2(side*width*.52,62.)
	for i in count:
		var x := (i+.62)/count
		var beat := .5+.5*cos(24.*u-15.*x)
		var f := x+.018*sin(u*16.-x*TAU)
		var here := p.bezier_interpolate(bend,bend2,dest,f)
		var alpha := a*smoothstep(x-.15,x,spread)*(.45+.54*beat)
		_shell(c,here,side,87.+74.*beat,74.+91.*beat,alpha,false)
		if fine:
			_arc(c,here-Vector2(side*83.,0.),side,84.+51.*beat,84.,21.,alpha*.85,CREAM)

# Oblique snapped gold shafts. Opposing facets, separated fletching and staggered fall.
static func _echo(c:Node2D,p:Vector2,z:float,a:float,s:float,fine:bool) -> void:
	var sink := smoothstep(0.,.32,z)
	for j in (2 if fine else 1):
		var k := 1. if j==0 else .66
		var d := Vector2(-.38 if j==0 else -.12,1.).normalized()*s*k
		var n := Vector2(d.y,-d.x)
		var tip := p+Vector2(-48.+j*131.,29.+56.*sink-j*43.)
		var neck := tip-d*112.
		var snap := tip-d*167.
		var broken := snap-d*(16.+26.*sink)+n*31.
		var tail := broken-d*61.+n*24.
		_tri(c,tip,neck-n*79.,neck+d*26.,COPPER,a)
		_tri(c,tip,neck+d*26.,neck+n*77.,HONEY,a)
		_tri(c,tip,neck+d*26.,neck+d*6.-n*15.,CREAM,a)
		c.draw_line(neck+d*33.,snap,Color(Color("8d3e35"),a),37.*k,true)
		c.draw_line(neck+d*33.,snap,Color(HONEY,a),23.*k,true)
		c.draw_line(neck+d*27.-n*7.,snap-n*7.,Color(CREAM,a),7.*k,true)
		_tri(c,snap-n*13.,snap+d*14.+n*11.,snap-d*31.+n*11.,CREAM,a)
		_tri(c,broken-n*14.,tail-n*41.,tail+n*8.,COPPER,a)
		_tri(c,broken-n*14.,tail+n*8.,tail+n*50.+d*19.,HONEY,a)
		c.draw_line(tail,broken,Color(CREAM,a),10.*k,true)
	_arc(c,p+Vector2(-126.-47.*sink,-22.),-1.,133.,84.,21.,a*.86,HONEY)

# A single travelling barrel. Five samples across each water section carry
# the translucent rim, refracted colour, shadow and disappearing underside.
const DEEP := Color("302954")
const BASIN := Color("4a5190")
const JADE := Color("64b6c1")
const GLASS := Color("aeebdf")
const SPUME := Color("fff4e0")
const DUSK := Color("9161a0")
const CLARET := Color("893960")
const PETAL := Color("ed8192")
const SHELL := Color("ffcebe")

static func _breakwater(c:Node2D,o:Vector2,k:Vector2,foes:Array[Vector2],age:float,a:float,n:int,lip:bool) -> void:
	var xy := PackedVector2Array()
	var col := PackedColorArray()
	xy.resize((n+1)*5)
	col.resize((n+1)*5)
	var roll := smoothstep(.12,.68,age)
	var drop := 165.*roll
	var peak := Vector2(-130.,-712.)
	var throat := Vector2(-135.,-340.)
	for j in n+1:
		var f := float(j)/n
		var top:Vector2
		var low:Vector2
		if lip:
			top = peak.bezier_interpolate(Vector2(190.,-794.),Vector2(480.,-578.),Vector2(252.,-330.+drop),f)
			low = throat.bezier_interpolate(Vector2(80.,-476.),Vector2(246.,-481.),Vector2(170.,-304.+drop),f)
		else:
			top = Vector2(-1660.,-21.).bezier_interpolate(Vector2(-650.,-55.),Vector2(-732.,-566.),peak,f)
			low = Vector2(-1660.,-8.).bezier_interpolate(Vector2(-782.,42.),Vector2(-83.,-8.),throat,f)
		var t := f if lip else f-1.
		var ripple := sin(t*15.-age*14.)+.5*sin(t*36.+age*23.)
		top.y += 10.*ripple
		var v := o+top*k
		var w := o+low*k
		# Leave transparent pockets along the intent columns. The water
		# around the feet remains continuous even as a crest passes a HUD.
		var air := 1.
		for p in foes:
			if p.is_finite() and p.x != 0.:
				air = minf(air,smoothstep(38.,176.,absf(v.x-p.x)))
		var mask := lerpf(1.,.16+.84*air,smoothstep(308.,538.,-v.y))
		var tint := JADE.lerp(GLASS,.52+.21*ripple)
		var body := BASIN.lerp(JADE,.54+.31*sin(4.8*t+age*8.))
		var ink := a*(1.-smoothstep(.69,1.,t))*smoothstep(-1.,-.48,t)
		var i := j*5
		xy[i] = v
		xy[i+1] = v.lerp(w,.13+.035*ripple)
		xy[i+2] = v.lerp(w,.36+.07*ripple)
		xy[i+3] = v.lerp(w,.76)
		xy[i+4] = w
		col[i] = Color(GLASS,.02*ink)
		col[i+1] = Color(tint,.90*ink*mask)
		col[i+2] = Color(body,.63*ink*lerpf(mask,1.,.24))
		col[i+3] = Color(DEEP.lerp(DUSK,.37+.18*ripple),.67*ink*lerpf(mask,1.,.50))
		col[i+4] = Color(DEEP,.0)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),Brush.rails(n),xy,col)

static func _roller(c:Node2D,o:Vector2,k:Vector2,foes:Array[Vector2],u:float,a:float,fine:bool) -> void:
	if a < .01 or k.x < .02 or k.y < .03: return
	_breakwater(c,o,k,foes,u,a,29 if fine else 17,false)
	_breakwater(c,o,k,foes,u,a,18 if fine else 11,true)
	var clear := 1.
	for p in foes:
		if p.is_finite() and p.x != 0.:
			clear = minf(clear,smoothstep(30.,188.,absf(o.x+85.*k.x-p.x)))
	var foam := a*(.34+.66*clear)
	var fall := smoothstep(.12,.68,u)
	c.draw_set_transform(o,0.,k)
	# Cool backwash folds into a dusk-coloured hollow under the lip.
	Brush._silk(c,Vector2(-1600.,-14.),Vector2(-980.,-232.),Vector2(-351.,191.),Vector2(-113.,-323.),139.,a*.67,DEEP,DUSK,1.,18)
	Brush._silk(c,Vector2(-1368.,-16.),Vector2(-601.,-12.),Vector2(-590.,-411.),Vector2(-148.,-530.),102.,a*.72,BASIN,JADE,1.,20)
	Brush._silk(c,Vector2(-732.,-124.),Vector2(-175.,-186.),Vector2(-82.,-604.),Vector2(154.,-454.),68.,a*.50,DUSK,SHELL,1.,14)
	# The broken lip spills ahead of the hollow and turns back on itself.
	var end := Vector2(198.-97.*fall,-338.+173.*fall)
	Brush._silk(c,Vector2(-567.,-426.),Vector2(-135.,-752.),Vector2(126.,-805.),Vector2(292.,-508.),70.,foam,JADE,SPUME,1.,19)
	Brush._silk(c,Vector2(-128.,-675.),Vector2(210.,-799.),Vector2(437.,-498.),end,101.,foam,GLASS,SPUME,1.,19)
	Brush._silk(c,Vector2(201.,-628.),Vector2(398.,-430.),end+Vector2(-71.,132.),end-Vector2(92.,48.),71.,foam*.85,JADE,GLASS,1.,15)
	Brush._silk(c,Vector2(-630.,-27.),Vector2(-309.,-97.),Vector2(15.,-36.),Vector2(359.,-145.),80.,a*.70,DUSK,GLASS,1.,16)
	# Airborne spray, each tuft born on the lip and drawn out by the wind.
	for j in (15 if fine else 7):
		var h := sin(j*9.341)
		var t := fposmod(u*2.75+j*.618,1.)
		var size := 9.+17.*(.5+.5*h)
		var pos := Vector2(35.+133.*h-645.*t,-665.+69.*h-333.*t+438.*t*t)
		var drift := Vector2(-98.-73.*h,-38.+93.*t)
		Brush._silk(c,pos-drift,pos-drift*.54-Vector2(0.,size),pos-drift*.19,pos,size,foam*sin(t*PI)*.87,JADE,SPUME,1.,5)
	c.draw_set_transform(Vector2.ZERO)

# A split carmine sail and a bent moon feather follow the passing water.
static func _relics(c:Node2D,p:Vector2,t:float,a:float,s:float,fine:bool) -> void:
	if t <= 0. or t >= .50 or s < .08: return
	var phase := sin(p.x*.018)
	var r := smoothstep(0.,.116,t)*(1.-smoothstep(.24,.48,t))
	var blue := smoothstep(.058,.194,t)*(1.-smoothstep(.30,.50,t))
	if r > .025:
		var b := p+Vector2(5.,-21.-t*99.)*s
		var tip := b+Vector2(171.+74.*phase+186.*t,-368.-63.*phase)*s*r
		var left := b+Vector2(-36.,-186.)*s*r
		var split := b.lerp(tip,.49)+Vector2(42.,22.)*s*r
		var wing := b+Vector2(211.,-112.)*s*r
		var v := PackedVector2Array([b,left,split,tip,wing,b.lerp(wing,.58)])
		var ink := a*r
		var palette := PackedColorArray([Color(CLARET,0.),Color(CLARET,.74*ink),Color(SHELL,.95*ink),Color(PETAL,.86*ink),Color(DUSK,.48*ink),Color(CLARET,.28*ink)])
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_sail,v,palette)
		Brush._silk(c,b,left,split,tip,51.*s*r,ink*.97,CLARET,PETAL,1.,10)
		Brush._silk(c,b.lerp(wing,.53),split,wing,tip+Vector2(62.,68.)*s*r,44.*s*r,ink,PETAL,SHELL,1.,9)
	if blue > .025:
		var m := p+Vector2(-8.,-36.-137.*t)*s
		var d := s*blue
		var high := m+Vector2(-162.+57.*phase,-373.+49.*phase)*d
		var bend := m+Vector2(-348.,-169.)*d
		Brush._silk(c,high,bend,m+Vector2(-122.,57.)*d,m+Vector2(86.,-65.)*d,105.*d,a*blue,BASIN,GLASS,1.,16)
		Brush._silk(c,high,bend+Vector2(0.,77.)*d,m-Vector2(125.,-6.)*d,m,53.*d,a*blue,JADE,ICE,1.,14)
		for j in (3 if fine else 1):
			var barb := m+Vector2(-309.+13.*j,-292.+69.*j)*d
			Brush._silk(c,barb,barb+Vector2(53.,122.)*d,m-Vector2(131.,55.)*d,m,32.*d,a*blue*.8,BASIN,GLASS,1.,8)

static var _sail := PackedInt32Array([0,1,2,1,3,2,2,3,4,0,2,5,5,2,4])

static func _storm(c:Node2D,foes:Array[Vector2],u:float,a:float,strength:float,fine:bool,side:float) -> void:
	var left := INF
	var right := -INF
	for p in foes:
		if not p.is_finite() or p.x*side <= 0.: continue
		left = minf(left,p.x)
		right = maxf(right,p.x)
	if left > right: return
	var span := right-left
	var start := left-274.
	var finish := right+240.
	var progress := clampf((u-.026)/.62,0.,1.)
	var x := lerpf(start,finish,progress)
	var grow := smoothstep(0.,.149,u)*(1.-smoothstep(.57,.87,u))
	var width := minf(1.,(.71+span/4300.))
	var room := x-324. if side>0. else -x-324.
	var sx := minf(width,room/(1660. if side>0. else 502.))
	var height := grow*minf(1.,maxf(.0,sx*2.2))*(.95+.05*sin(u*18.))
	var base_y := -22.
	# Open a broad seam and leave a thinning wash at the waterline.
	var begin := maxf(start,354.) if side>0. else start
	var reach := minf(x+156.,-354.) if side<0. else x+156.
	if reach > begin:
		var origin := Vector2(begin,base_y)
		var end := Vector2(reach,base_y-24.)
		Brush._silk(c,origin,origin.lerp(end,.28)-Vector2(0.,41.),origin.lerp(end,.69)+Vector2(0.,28.),end,83.*grow,a*.89,CLARET,PETAL,1.,19)
	_roller(c,Vector2(x,base_y),Vector2(sx,height),foes,u,a*grow,fine)
	for p in foes:
		if not p.is_finite() or p.x*side <= 0.: continue
		var arrival := .026+.62*(p.x-start)/(finish-start)
		var age := u-arrival+.034
		var gap := 845.
		for other in foes:
			if other.is_finite() and absf(other.x-p.x)>1.:
				gap = minf(gap,absf(other.x-p.x))
		var k := minf(strength,clampf(gap/663.,.47,1.07))
		k = minf(k,maxf(0.,(absf(p.x)-158.)/395.))
		var foot := Vector2(p.x,clampf(p.y+132.,-97.,-13.))
		_relics(c,foot,age,a,k,fine)

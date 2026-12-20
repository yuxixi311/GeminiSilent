@static_unload
extends RefCounted
## Cast-only waves in CinemaFrontCanvas coordinates. No contact events,
## target selection, damage, status lifetimes or material changes.
const Brush := preload("res://gemini_silent/scripts/hakimi_step_scenes.gd")
const Cloth := preload("res://gemini_silent/scripts/hakimi_bind_scenes.gd")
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
		if east.x > 0.:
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
	Cloth._band(c,p-Vector2(0.,h),p+d-Vector2(0.,h*.52),p+d+Vector2(0.,h*.52),p+Vector2(0.,h),width*.76,INDIGO,tint,a,12)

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
	Cloth._band(c,top,bow-Vector2(0.,h*.95),knee,low,43.,COPPER,HONEY,a*.90,16)
	Cloth._band(c,top,bow-Vector2(0.,h*.78),knee,low,14.,HONEY,CREAM,a,16)
	if fine:
		var inner := p-Vector2(side*r*.52,0.)
		Cloth._band(c,top,inner-Vector2(0.,h*.51),bow+Vector2(0.,h*.44),low,9.,COPPER,CREAM,a*.78,12)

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

# Five pigment samples in the body of the wave. Two transparent samples
# outside them give the crest and underside a single pixel of coverage.
const DEEP := Color("302954")
const BASIN := Color("475e9c")
const JADE := Color("60bcc9")
const GLASS := Color("b5efe9")
const SPUME := Color("fff4e0")
const DUSK := Color("a66fa0")
const CLARET := Color("943f65")
const PETAL := Color("ed8b9a")
const SHELL := Color("ffcebe")

# The water profile is fixed. Bake its two boundaries once per quality
# level. The falling lip only moves the last Bezier control point.
static func _profile(back:int,lip:int) -> PackedVector4Array:
	var curve := PackedVector4Array()
	curve.resize(back+lip+1)
	var peak := Vector2(-130.,-712.)
	var throat := Vector2(-135.,-340.)
	for j in back+lip+1:
		var top:Vector2
		var low:Vector2
		if j <= back:
			var b := float(j)/back
			top = Vector2(-1660.,-21.).bezier_interpolate(Vector2(-650.,-55.),Vector2(-732.,-566.),peak,b)
			low = Vector2(-1660.,-8.).bezier_interpolate(Vector2(-782.,42.),Vector2(-83.,-8.),throat,b)
		else:
			var f := float(j-back)/lip
			top = peak.bezier_interpolate(Vector2(190.,-794.),Vector2(480.,-578.),Vector2(252.,-330.),f)
			low = throat.bezier_interpolate(Vector2(80.,-476.),Vector2(246.,-481.),Vector2(170.,-304.),f)
		curve[j] = Vector4(top.x,top.y,low.x,low.y)
	return curve

static var _long_wave := _profile(24,16)
static var _short_wave := _profile(15,10)

static func _breakwater(c:Node2D,o:Vector2,k:Vector2,foes:Array[Vector2],u:float,a:float,fall:float,fine:bool) -> void:
	var curve := _long_wave if fine else _short_wave
	var n := curve.size()-1
	var back := 24 if fine else 15
	var xy := PackedVector2Array()
	var col := PackedColorArray()
	var pixel := Cloth._pixel(c)
	xy.resize((n+1)*7)
	col.resize((n+1)*7)
	for j in n+1:
		var pt := curve[j]
		var t := float(j-back)/(back if j <= back else n-back)
		var drop := 165.*fall*t*t*t if t>0. else 0.
		var ripple := sin(t*15.-u*14.)+.5*sin(t*36.+u*23.)
		var v := o+Vector2(pt.x,pt.y+drop+10.*ripple*smoothstep(-1.,-.60,t))*k
		var w := o+Vector2(pt.z,pt.w+drop)*k
		# Leave space only where the crest passes an intent. Keep the
		# higher spray and the low returning wash visible at normal zoom.
		var mask := 1.
		if v.y < -302.:
			var gap := 184.
			for p in foes:
				if p.is_finite() and p.x != 0.:
					gap = minf(gap,absf(v.x-p.x))
			mask -= .82*(1.-smoothstep(40.,184.,gap))*smoothstep(302.,495.,-v.y)*(1.-smoothstep(706.,865.,-v.y))
		var light := .48+.19*ripple
		var body := BASIN.lerp(JADE,.51+.23*sin(4.8*t+u*8.))
		var ink := a*(1.-smoothstep(.68,1.,t))*smoothstep(-1.,-.56,t)
		var i := j*7
		var section := w-v
		var aa := section*minf(.074,pixel*.5/maxf(.001,section.length()))
		var crest := GLASS.lerp(SPUME,light)
		var hollow := DEEP.lerp(DUSK,.37+.14*ripple)
		xy[i] = v-aa
		xy[i+1] = v+aa
		xy[i+2] = v.lerp(w,.19+.031*ripple)
		xy[i+3] = v.lerp(w,.43+.048*ripple)
		xy[i+4] = v.lerp(w,.75+.028*ripple)
		xy[i+5] = w-aa
		xy[i+6] = w+aa
		col[i] = Color(crest,0.)
		col[i+1] = Color(crest,ink*mask)
		col[i+2] = Color(GLASS.lerp(body,.43),ink*.98*mask)
		col[i+3] = Color(body,ink*.95*lerpf(mask,1.,.20))
		col[i+4] = Color(body.lerp(hollow,.64),ink*.94*lerpf(mask,1.,.43))
		col[i+5] = Color(hollow,ink*.93*lerpf(mask,1.,.62))
		col[i+6] = Color(hollow,0.)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),Cloth._strip(n),xy,col)

# Wind rolls the spray off the crest in loose groups. The two ends of
# every tuft are transparent, so their connecting triangles add no ink.
static func _spray(c:Node2D,u:float,a:float,fine:bool) -> void:
	if a < .04: return
	var n := 12 if fine else 6
	var pixel := Cloth._pixel(c)
	var xy := PackedVector2Array()
	var col := PackedColorArray()
	xy.resize(n*20)
	col.resize(n*20)
	for j in n:
		var h := sin(j*9.341)
		var t := fposmod(u*2.75+j*.618,1.)
		var size := 31.+15.*h
		var tip := Vector2(41.+152.*h-692.*t,-664.+61.*h-355.*t+454.*t*t)
		var drift := Vector2(-127.-57.*h,-60.+129.*t)
		var width := drift.normalized().orthogonal()*size
		var ink := a*4.*t*(1.-t)
		for row in 4:
			var i := j*20+row*5
			var inner := row==1 or row==2
			var along := 1.-float(row)/3.
			var center := tip-drift*along
			if inner: center.y -= size*.38
			var r := width*(.54 if row==2 else 1.) if inner else Vector2.ZERO
			var fade := ink*(1. if row==1 else .66) if inner else 0.
			var aa := r*minf(.39,pixel*.5/maxf(.001,r.length()))
			xy[i] = center-r*.76-aa
			xy[i+1] = center-r*.76+aa
			xy[i+2] = center
			xy[i+3] = center+r*.76-aa
			xy[i+4] = center+r*.76+aa
			col[i] = Color(GLASS,0.)
			col[i+1] = Color(GLASS,.92*fade)
			col[i+2] = Color(SPUME,fade)
			col[i+3] = Color(GLASS,.94*fade)
			col[i+4] = Color(GLASS,0.)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),Brush.rails(n*4-1),xy,col)

static func _roller(c:Node2D,o:Vector2,k:Vector2,foes:Array[Vector2],u:float,a:float,fine:bool) -> void:
	if a < .01 or k.x < .02 or k.y < .03: return
	var fall := smoothstep(.12,.68,u)
	_breakwater(c,o,k,foes,u,a,fall,fine)
	var gap := 188.
	for p in foes:
		if p.is_finite() and p.x != 0.:
			gap = minf(gap,absf(o.x+85.*k.x-p.x))
	var foam := a*(.50+.50*smoothstep(30.,188.,gap))
	c.draw_set_transform(o,0.,k)
	# The broad blue flank and a warmer reflected fold separate the
	# rolling hollow from the waterline even when the wave is small.
	Cloth._band(c,Vector2(-1600.,-14.),Vector2(-980.,-232.),Vector2(-351.,191.),Vector2(-113.,-323.),77.,DEEP,DUSK,a*.53,14)
	Cloth._band(c,Vector2(-1368.,-16.),Vector2(-601.,-12.),Vector2(-590.,-411.),Vector2(-148.,-530.),54.,BASIN,GLASS,a*.29,14)
	Cloth._band(c,Vector2(-732.,-124.),Vector2(-175.,-186.),Vector2(-82.,-604.),Vector2(154.,-454.),39.,DUSK,SHELL,a*.33,12)
	var end := Vector2(198.-97.*fall,-338.+173.*fall)
	Cloth._band(c,Vector2(-567.,-426.),Vector2(-135.,-752.),Vector2(126.,-805.),Vector2(292.,-508.),39.,JADE,SPUME,a*.64,14)
	Cloth._band(c,Vector2(-128.,-675.),Vector2(210.,-799.),Vector2(437.,-498.),end,58.,GLASS,SPUME,foam*.85,14)
	Cloth._band(c,Vector2(201.,-628.),Vector2(398.,-430.),end+Vector2(-71.,132.),end-Vector2(92.,48.),44.,JADE,GLASS,foam*.79,12)
	Cloth._band(c,Vector2(-630.,-27.),Vector2(-309.,-97.),Vector2(15.,-36.),Vector2(359.,-145.),48.,DUSK,GLASS,a*.47,12)
	_spray(c,u,a,fine)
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
		Cloth._band(c,b,left,split,tip,47.*s*r,CLARET,PETAL,ink*.94,8)
		Cloth._band(c,b.lerp(wing,.53),split,wing,tip+Vector2(62.,68.)*s*r,36.*s*r,PETAL,SHELL,ink,8)
	if blue > .025:
		var m := p+Vector2(-8.,-36.-137.*t)*s
		var d := s*blue
		var high := m+Vector2(-162.+57.*phase,-373.+49.*phase)*d
		var bend := m+Vector2(-348.,-169.)*d
		Cloth._band(c,high,bend,m+Vector2(-122.,57.)*d,m+Vector2(86.,-65.)*d,84.*d,BASIN,GLASS,a*blue,14)
		Cloth._band(c,high,bend+Vector2(0.,77.)*d,m-Vector2(125.,-6.)*d,m,43.*d,JADE,ICE,a*blue,12)
		for j in (3 if fine else 1):
			var barb := m+Vector2(-309.+13.*j,-292.+69.*j)*d
			Cloth._band(c,barb,barb+Vector2(53.,122.)*d,m-Vector2(131.,55.)*d,m,26.*d,BASIN,GLASS,a*blue*.88,6)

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
	var width := minf(1.12,.79+span/4300.)
	var room := x-324. if side>0. else -x-324.
	var sx := minf(width,room/(1660. if side>0. else 502.))
	var height := grow*minf(1.,maxf(.0,sx*2.2))*(1.028+.052*sin(u*18.))
	var base_y := -22.
	# Open a broad seam and leave a thinning wash at the waterline.
	var begin := maxf(start,354.) if side>0. else start
	var reach := minf(x+156.,-354.) if side<0. else x+156.
	if reach > begin:
		var origin := Vector2(begin,base_y)
		var end := Vector2(reach,base_y-24.)
		Cloth._band(c,origin,origin.lerp(end,.28)-Vector2(0.,41.),origin.lerp(end,.69)+Vector2(0.,28.),end,51.*grow,CLARET,PETAL,a*.77,14)
	_roller(c,Vector2(x,base_y),Vector2(sx,height),foes,u,a*grow,fine)
	for p in foes:
		if not p.is_finite() or p.x*side <= 0.: continue
		var arrival := .026+.62*(p.x-start)/(finish-start)
		var age := u-arrival+.034
		if age <= 0. or age >= .50: continue
		var gap := 845.
		for other in foes:
			if other.is_finite() and absf(other.x-p.x)>1.:
				gap = minf(gap,absf(other.x-p.x))
		var k := minf(strength,clampf(gap/663.,.47,1.07))
		k = minf(k,maxf(0.,(absf(p.x)-158.)/395.))
		var foot := Vector2(p.x,clampf(p.y+132.,-97.,-13.))
		_relics(c,foot,age,a,k,fine)

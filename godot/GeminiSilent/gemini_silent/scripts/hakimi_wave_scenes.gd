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
	var sk:Object = null
	if sound:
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
		var start := Vector2(side*342.,-111.)
		if sound:
			start = _orb(sk,side > 0.)
			_song(c,start,far,u,level,fine)
		else:
			_fault(c,start,far,u,level,fine)
	for p in targets:
		if not p.is_finite() or p.x == 0.: continue
		var extent := east.x if p.x > 0. else -west.x
		var z := u-.019-.093*absf(p.x)/extent
		if z <= 0. or z >= .665: continue
		var a := level*smoothstep(0.,.056,z)*(1.-smoothstep(.465,.665,z))
		var center := Vector2(p.x,minf(p.y,-111.))
		if sound:
			_echo(c,center+Vector2(0.,21.),z,a,strength*.91,fine)
		else:
			_fissure(c,center,z,a,strength,fine)
			_plume(c,center,z,a,strength,fine)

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

static func _shard(c:Node2D,base:Vector2,d:Vector2,r:float,a:float) -> void:
	var l := base-Vector2(r,0.)
	var h := base+Vector2(r,0.)
	var top := base+d
	var mid := base+d*.39+Vector2(r*.19,0.)
	_tri(c,l,top,mid,ROSE,a)
	_tri(c,mid,top,h,Color("9d274f"),a)
	_tri(c,l,mid,h,SHADE,a)
	c.draw_line(top,mid,Color(CORAL,a),8.,true)

static func _fault(c:Node2D,p:Vector2,end:Vector2,u:float,a:float,fine:bool) -> void:
	var side := signf(end.x)
	var span := absf(end.x-p.x)
	var count := clampi(int(span/(127. if fine else 185.)),4,41)
	var dx := span/count
	for j in count:
		var f := (j+.5)/count
		var age := u-f*.145
		if age < .0: continue
		var rise := smoothstep(.0,.043,age)
		var phase := 2.4*j+sin(5.7*j)
		var pulse := .5+.5*cos(18.*age-phase)
		var floor_y := -26.-14.*cos(phase)
		var base := Vector2(p.x+side*f*span,floor_y)
		var h := rise*(46.+83.*pulse+60.*absf(sin(phase)))
		var tilt := side*(17.+63.*sin(phase))
		if h < 1.: continue
		_shard(c,base,Vector2(tilt,-h),dx*.74,a*(.57+.39*pulse))
		if fine:
			_shard(c,base+Vector2(dx*.42,5.),Vector2(-tilt*.71,-h*.54),dx*.35,a*.91)
			if j%3==1:
				var crest := base+Vector2(tilt,-h-23.)
				_tri(c,crest,crest+Vector2(-27.,-28.),crest+Vector2(18.,-46.),CORAL,a*.71)

static func _fissure(c:Node2D,p:Vector2,z:float,a:float,s:float,fine:bool) -> void:
	var b := p+Vector2(33.,81.)
	var rise := (.76+.24*smoothstep(0.,.12,z))*s
	_shard(c,b,Vector2(74.,-228.)*rise,85.*s,a)
	_shard(c,b+Vector2(59.,-7.),Vector2(114.,-149.)*rise,54.*s,a)
	if fine: _shard(c,b-Vector2(44.,2.),Vector2(-71.,-156.)*rise,63.*s,a)
	var fault := PackedVector2Array([b+Vector2(41.,-191.)*rise,b+Vector2(9.,-123.)*rise,b+Vector2(55.,-99.)*rise,b+Vector2(-6.,-20.)*rise])
	c.draw_polyline(fault,Color(SHADE,a),26.,true)
	c.draw_polyline(fault,Color(ROSE,a),15.,true)
	c.draw_polyline(fault,Color(CORAL,a),8.,true)

static func _plume(c:Node2D,p:Vector2,z:float,a:float,s:float,fine:bool) -> void:
	var u := smoothstep(0.,.47,z)
	var k := s*(.9+.1*sin(PI*u))
	var root := p+Vector2(-69.+42.*u,-34.+47.*u)
	var top := root+Vector2(83.-62.*u,-161.)*k
	var tip := root+Vector2(102.,72.-9.*u)*k
	var low := root+Vector2(-122.,108.)*k
	var high := root+Vector2(-165.,-58.)*k
	Brush._silk(c,top,high,low,tip,77.*k,a,Color("2672cf"),SKY,1.,20)
	Brush._silk(c,top,high+Vector2(21.,3.),low-Vector2(0.,25.),tip,27.*k,a,SKY,ICE,1.,17)
	for i in (4 if fine else 2):
		var f := .32+.107*i
		var at := top.bezier_interpolate(high,low,tip,f)
		var off := Vector2(-122.+18.*i,-72.+16.*i)*k
		Brush._silk(c,at,at+off*.36+Vector2(0.,23.),at+off*.81,at+off,21.*k,a,SKY,ICE,1.,8)
	if fine:
		_shard(c,tip+Vector2(16.,8.),Vector2(40.,-63.),39.,a*.94)

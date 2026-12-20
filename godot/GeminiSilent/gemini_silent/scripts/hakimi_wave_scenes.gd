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
		var start := Vector2(side*minf(342.,absf(far.x)*.45),-111.)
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
			var room := 610.
			for other in targets:
				if other.is_finite() and absf(other.x-p.x)>1.:
					room = minf(room,absf(other.x-p.x))
			var size := minf(strength,clampf(room/492.,.62,1.13))
			_fissure(c,center,z,a,size,fine)
			_plume(c,center,z,a,size,fine)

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

# One travelling crest carries the split in the ground. Keep the floor visible
# between clusters, with the tallest shards centred on the actual enemies.
static var _faces := PackedInt32Array([0,1,2, 2,1,3, 0,2,4, 2,3,4])
static func _shard(c:Node2D,b:Vector2,d:Vector2,r:float,a:float) -> void:
	if d.length_squared()<2. or r<1. or a<.01: return
	var tip:=b+d
	var n:=d.orthogonal().normalized()*r
	var ridge:=b+d*.44-n*.17
	var left:=b+d*.19+n
	var right:=b+d*.26-n*.82
	var low:=b-d*.04
	var g:=Color("fff6ef")
	var night:=Color("482554")
	var berry:=Color("b23968")
	var face:=PackedVector2Array([low,left,ridge,tip,right])
	var ink:=PackedColorArray([Color(night,.01),Color(berry,.73*a),Color(CORAL,.94*a),Color(g,a),Color(ROSE,.87*a)])
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_faces,face,ink)
	if r < 42.: return
	Brush._silk(c,left,left.lerp(tip,.25),left.lerp(tip,.72),tip,9.,a,ROSE,g,1.,6)
	Brush._silk(c,low,ridge,ridge,tip,12.,a,CORAL,g,1.,7)

static func _fault(c:Node2D,p:Vector2,end:Vector2,u:float,a:float,fine:bool) -> void:
	var side:=signf(end.x)
	var span:=absf(end.x-p.x)
	if span<110.: return
	var count:=clampi(ceili(span/690.),1,9)
	var dx:=span/count
	var head:=smoothstep(0.,.215,u)
	var tail:=smoothstep(.24,.77,u)
	for j in count:
		var age:=u-.142*(j+.5)/count
		if age<=0. or age>.68: continue
		var f:=float(j)/count
		var k:=smoothstep(.0,.086,age)*(1.-smoothstep(.22,.62,age))
		var phase:=sin(j*4.31)
		var lift:=k*(153.+phase*54.)
		var origin:=Vector2(p.x+side*dx*j,-43.-11.*phase)
		var run:=Vector2(dx*side,0.)
		var high:=origin+run*.61+Vector2(0.,-lift)
		var next:=origin+run
		var line:=clampf(head*count-j,0.,1.)
		if line < .01: continue
		var dusk:=a*k*(1.-smoothstep(f,f+.29,tail))
		var q:=origin+run*.31+Vector2(0.,lift*.32)
		Brush._silk(c,origin,q,high,next,92.,dusk*.69,INDIGO,ROSE,line,14)
		Brush._silk(c,origin,q,high,next,34.,dusk,ROSE,CORAL,line,14)
		if fine:
			var foam:=Vector2(0.,-lift*.39)
			Brush._silk(c,origin,q+foam,high+foam,next,14.,dusk,SKY,ICE,line,14)
			dusk *= smoothstep(.36,.60,line)
			var crest:=origin+run*.56+Vector2(0.,-lift*.4)
			_shard(c,crest,Vector2(side*82.,-lift*.92),41.*k,dusk*.88)
			_shard(c,crest+run*.09,Vector2(side*26.,-lift*.65),30.*k,dusk*.67)
			Brush._star(c,crest+Vector2(side*127.*age,-lift*(1.1+age)),33.+24.*k,j*.4,dusk,true)

static func _fissure(c:Node2D,p:Vector2,z:float,a:float,s:float,fine:bool) -> void:
	var b:=p+Vector2(37.,96.)
	var spread:=smoothstep(.08,.47,z)
	var rise:=(.35+.65*smoothstep(.0,.133,z))*(1.-.39*spread)*s
	var lead:=Vector2(67.+94.*spread,-248.)*rise
	_shard(c,b,lead,83.*rise,a)
	_shard(c,b+Vector2(39.,2.),Vector2(162.,-143.)*rise,52.*rise,a*.90)
	if fine:
		_shard(c,b-Vector2(69.,9.),Vector2(-85.,-144.)*rise,47.*rise,a*.91)
		Brush._star(c,b+lead,78.*rise,z*2.,a)
	var line:=PackedVector2Array([b+lead*.92,b+Vector2(10.,-121.)*rise,b+Vector2(54.,-107.)*rise,b-Vector2(2.,19.)*rise])
	c.draw_polyline(line,Color(SHADE,a*.8),19.,true)
	c.draw_polyline(line,Color(CREAM,a*.9),6.,true)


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

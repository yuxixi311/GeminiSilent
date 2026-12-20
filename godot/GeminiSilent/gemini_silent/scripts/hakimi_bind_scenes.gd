extends RefCounted
## Front canvas, normal blend. Positions are already in stage space.
## A single cast gesture. This layer never asserts that a power was applied.

const NAVY := Color("373263")
const BLUE := Color("389be0")
const ICE := Color("89edff")
const PEARL := Color("edfbff")
const COPPER := Color("dc7038")
const AMBER := Color("ffb84e")
const LIGHT := Color("fff1b9")
const RUBY := Color("c62d60")
const PINK := Color("ff6284")
const QUARTZ := Color("ffd3d9")
const IRIS := Color("9d94e6")

static func paint(c:Node2D, key:String, t:float, dur:float, tier:int, targets:Array[Vector2], power:int=1) -> void:
	if tier <= 0 or not is_instance_valid(c) or not is_finite(t) or not is_finite(dur):
		return
	if t <= 0. or dur <= 0. or t >= dur: return
	var u := t / minf(1.05,dur)
	if u >= 1.: return
	var n := 20 if tier > 1 else 12
	if key == "malaise" and power <= 0:
		_unwind(c,u,n)
		return
	if targets.is_empty(): return
	var at := targets[0]
	if not at.is_finite() or at.is_zero_approx(): return
	match key:
		"malaise": _bind(c,at,u,n,power)
		"leg_sweep": _sweep(c,at,u,n)
		"expose": _reveal(c,at,u,n)

static func _gate(u:float, a:float, b:float, d:float, e:float) -> float:
	return smoothstep(a,b,u)*(1.-smoothstep(d,e,u))

# One screen pixel in the stage's local units. The stage is uniformly
# scaled. Reflected casts have the same column length as forward casts.
static func _pixel(c:Node2D) -> float:
	return 1./maxf(.001,c.get_screen_transform().x.length())

# Two outer samples cover only the antialias ramp. The remaining five
# describe pigment and the rolled face, independent of the strip width.
static var _strip_cache:Dictionary = {}
static func _strip(n:int) -> PackedInt32Array:
	if _strip_cache.has(n): return _strip_cache[n]
	var ix := PackedInt32Array()
	ix.resize(n*36)
	for i in n:
		for j in 6:
			var m := 7*i+j
			var b := 36*i+j*6
			ix[b] = m
			ix[b+1] = m+1
			ix[b+2] = m+7
			ix[b+3] = m+1
			ix[b+4] = m+8
			ix[b+5] = m+7
	if n <= 64: _strip_cache[n] = ix
	return ix

# Curved woven stroke. Its leading and trailing ends move independently.
static func _band(c:Node2D, p:Vector2, q:Vector2, r:Vector2, s:Vector2, w:float, dye:Color, edge:Color, a:float, n:int, lo:float=0., hi:float=1.) -> void:
	if a < .005 or hi-lo < .008: return
	var xy := PackedVector2Array()
	var cc := PackedColorArray()
	var pixel := _pixel(c)
	var shade := dye.darkened(.19)
	var turn := dye.lerp(edge,.32)
	xy.resize((n+1)*7)
	cc.resize((n+1)*7)
	for i in n+1:
		var f := float(i)/n
		var v := lerpf(lo,hi,f)
		var h := sqrt(maxf(0.,sin(PI*f)))
		var center := p.bezier_interpolate(q,r,s,v)
		var axis := (q-p).lerp(r-q,v).lerp((r-q).lerp(s-r,v),v).normalized().orthogonal()
		var half_width := w*(.015+.78*h)
		var aa := minf(.5*pixel,.55*half_width)
		var span := axis*(half_width-aa)
		var outer := axis*(half_width+aa)
		var k := 7*i
		xy[k] = center-outer
		xy[k+1] = center-span
		xy[k+2] = center-span*.43
		xy[k+3] = center+span*.11
		xy[k+4] = center+span*.49
		xy[k+5] = center+span
		xy[k+6] = center+outer
		var alpha := a*minf(1.,h*2.6)
		cc[k] = Color(shade,0.)
		cc[k+1] = Color(shade,alpha*.95)
		cc[k+2] = Color(dye,alpha)
		cc[k+3] = Color(turn,alpha)
		cc[k+4] = Color(edge,alpha)
		cc[k+5] = Color(turn,alpha*.96)
		cc[k+6] = Color(turn,0.)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_strip(n),xy,cc)

static func _facet(c:Node2D, p:Vector2, q:Vector2, r:Vector2, base:Color, mid:Color, light:Color, a:float) -> void:
	if a < .005 or absf((q-p).cross(r-p)) < .01: return
	c.draw_polygon(PackedVector2Array([p,q,r]),PackedColorArray([Color(base,.78*a),Color(mid,.59*a),Color(light,.98*a)]))

# A concave vane falls around its bent silver shaft. The two barbs trail behind.
static func _feather(c:Node2D, pos:Vector2, scale_k:float, angle:float, a:float) -> void:
	if a < .005: return
	var x := Vector2.from_angle(angle)*scale_k
	var y := Vector2(-x.y,x.x)
	var root := pos-x*43.-y*79.
	var tip := pos-x*65.+y*78.
	_band(c,root,pos+x*138.-y*36.,pos+x*55.+y*68.,tip,29.*scale_k,BLUE,ICE,a,14)
	_band(c,root,pos+x*93.-y*21.,pos+x*32.+y*55.,tip,6.*scale_k,ICE,PEARL,a,12)
	for j:int in 2:
		var point := pos+x*(26.-18.*j)+y*(7.+23.*j)
		_band(c,point,point+x*24.,point+x*50.-y*5.,point+x*67.-y*30.,9.*scale_k,BLUE,ICE,a,7)

# The amber shafts are offset across the break and fan downwards.
static func _broken(c:Node2D, pos:Vector2, pinch:float, a:float) -> void:
	if a < .005: return
	for i:int in range(-1,2):
		var y := Vector2(.31*i,1.).normalized()*(1.27-.21*absf(i))
		var x := Vector2(y.y,-y.x)
		var p := pos+Vector2(72.*i, -31.*absf(i))
		var gap := 10.+15.*pinch
		var apex := p+y*(71.+gap)-x*7.
		_facet(c,p-x*10.-y*84.,p+x*13.-y*91.,p+x*6.-y*6.,COPPER,LIGHT,AMBER,a)
		_facet(c,p-x*17.+y*(gap+9.),p+x*6.+y*gap,apex,AMBER,LIGHT,COPPER,a)
		var ends := PackedVector2Array([apex-x*35.-y*43.,apex,apex+x*35.-y*43.])
		c.draw_polyline(ends,Color(COPPER,.82*a),21.,true)
		c.draw_polyline(ends,Color(LIGHT,a),8.3,true)

static func _unwind(c:Node2D,u:float,n:int) -> void:
	var a := _gate(u,.0,.08,.114,.41)
	var lift := smoothstep(0.,.42,u)
	for i:float in [-1.,1.]:
		var p := Vector2(222.,-414.+i*23.)
		_band(c,p,p+Vector2(49.,i*69.),p+Vector2(115.,-38.*i),p+Vector2(163.,91.*lift),15.,BLUE if i<0. else AMBER,PEARL,a*.78,n,lift*.78,.28+.72*lift)

# All plumes, glints and loose ends share one transient, normal-blend mesh.
class _NightLoom:
	var xy := PackedVector2Array()
	var cc := PackedColorArray()
	var ix := PackedInt32Array()

	var pixel := 1.

	# The feather's silver rib lies inside the edge so the silhouette
	# stays crisp while its reflected light varies along the quill.
	func vane(p:Vector2,q:Vector2,r:Vector2,s:Vector2,width:float,dye:Color,rim:Color,a:float,n:int,lo:float=0.,hi:float=1.) -> void:
		if a < .006 or hi-lo < .012: return
		var start := xy.size()
		var index := ix.size()
		var shade := dye.lerp(Color("342a62"),.34)
		var face := dye.lerp(rim,.43)
		xy.resize(start+(n+1)*7)
		cc.resize(xy.size())
		ix.resize(index+n*36)
		for j:int in n+1:
			var f := float(j)/n
			var t := lerpf(lo,hi,f)
			var center := p.bezier_interpolate(q,r,s,t)
			var axis := (q-p).lerp(r-q,t).lerp((r-q).lerp(s-r,t),t).normalized().orthogonal()
			var h := maxf(0.,sin(PI*f))
			var radius := width*h*(1.32-.72*f)*.76
			var aa := minf(.5*pixel,radius*.57)
			var v := axis*(radius-aa)
			var outer := axis*(radius+aa)
			var k := start+7*j
			xy[k] = center-outer
			xy[k+1] = center-v
			xy[k+2] = center-v*.48
			xy[k+3] = center+v*.03
			xy[k+4] = center+v*(.38+.14*h)
			xy[k+5] = center+v
			xy[k+6] = center+outer
			cc[k] = Color(shade,0.)
			cc[k+1] = Color(shade,.95*a)
			cc[k+2] = Color(dye,.97*a)
			cc[k+3] = Color(face,a)
			cc[k+4] = Color(rim,a)
			cc[k+5] = Color(face,.96*a)
			cc[k+6] = Color(face,0.)
			if j == n: break
			for b:int in 6:
				var m := k+b
				ix[index] = m
				ix[index+1] = m+1
				ix[index+2] = m+7
				ix[index+3] = m+1
				ix[index+4] = m+8
				ix[index+5] = m+7
				index += 6

# A single pool under the selected creature. Stagger the brush marks across
# the floor so the reflected sky is broken by moving water, never an outline.
static func _pool(m:_NightLoom,o:Vector2,u:float,breadth:float,a:float,n:int) -> void:
	var w := 712.*breadth
	var x := Vector2(w,0.)
	var depth := Vector2(0.,101.*breadth)
	m.vane(o-x,o-x*.59-depth*.16,o+x*.62-depth*.46,o+x,147.*breadth,Color("161633"),Color("372c50"),a,18)
	m.vane(o-x*.96,o-x*.32-depth*.82,o+x*.61-depth*.44,o+x*.89,110.*breadth,Color("1c254a"),Color("18172c"),a,16)
	var count := 9 if n>12 else 5
	for side:float in [-1.,1.]:
		var tint := Color("689abe") if side<0. else Color("cb8c57")
		var sheen := Color("b4e3ea") if side<0. else Color("ffe0a2")
		var r := x*side
		m.vane(o+r,o+r*.55+depth*.4,o+r*.32+depth*.33,o-r*.2,56.*breadth,tint,sheen,.53*a,13)
		for j:int in count:
			var t := (j+.3)/count
			var wave := sin(4.8*j+u*9.+side)
			var p := o+r*(.47+.18*wave)+depth*(1.42*t-.78)
			var d := r*(.36-.17*t+.12*cos(2.7*j+u*7.))
			m.vane(p-d,p-d*.31+depth*.08,p+d*.56-depth*.09,p+d,(11.+13.*(1.-t))*breadth,tint,sheen,a*(.42+.20*wave),6)

# The two faces of the eclipse curl away from the exposed centre. Vary the
# roots and trailing tips independently to let the primaries fold like silk.
static func _wing(m:_NightLoom,o:Vector2,side:float,u:float,spread:float,height:float,fold:float,a:float,n:int) -> void:
	var cold := side<0.
	var ink := Color("13172f") if cold else Color("321f37")
	var body := Color("35588b") if cold else Color("905044")
	var silk := Color("86c8d8") if cold else Color("e7b571")
	var rim := Color("def6f5") if cold else Color("ffeaba")
	var x := Vector2(spread*side,0.)
	var y := Vector2(0.,height*(1.04 if cold else .96))
	var root := o+x*(121.+57.*fold)-y*(568.+26.*side)
	var end := o+x*28.
	var q := o+x*678.-y*807.
	var r := o+x*783.-y*138.
	var steps := 17 if n>12 else 11
	# Leave a deep, quiet hollow for the falling feather and broken shaft.
	m.vane(root,q-x*116.,r-x*195.,end,264.*spread,ink,ink,.90*a,steps)
	m.vane(root,q,r,end,177.*spread,ink,body,.93*a,steps)
	var count := 5 if n>12 else 4
	for j:int in count:
		var f := float(j)/(count-1.)
		var flutter := sin(8.*u+j*1.7+side)
		var billow := sin(PI*f)
		var start := root+x*(124.*f)-y*(36.*billow)
		var tip := o+x*(682.-471.*f+81.*billow-104.*fold)-y*((1.-f)*(310.-186.*fold)+34.*flutter)
		var bend := o+x*(415.+75.*f)-y*(839.-187.*f+26.*flutter)
		var curl := o+x*(672.-155.*f+21.*flutter)-y*(575.-487.*f)
		var tone := body.lerp(silk,.43+.43*billow)
		var width := (128.+28.*billow-29.*f)*spread
		# Dark rolled underside, broad reflected light and an uneven satin face.
		m.vane(start,bend,curl-x*36.,tip,width,ink,tone,.98*a,steps)
		m.vane(start+x*19.,bend-y*16.,curl+x*26.,tip,width*.69,body,silk,.96*a,steps)
		if n>12:
			m.vane(start,bend+x*18.,curl+x*37.,tip,width*.34,silk,rim,a*(.61+.17*flutter),12,.07+.07*f,.91-.15*f)
	m.vane(root+x*27.,q-x*203.+y*73.,r-x*134.,end,102.*spread,ink,body,.78*a,steps)
	m.vane(root,q-x*196.+y*45.,r-x*86.,end-x*26.,61.*spread,body,silk,.88*a,steps)

# Each fallen feather has a curved fan. Across the hollow the interrupted
# amber shafts split down their grain and flow towards the same waterline.
static func _sinking(m:_NightLoom,o:Vector2,u:float,spread:float,height:float,fold:float,a:float,n:int) -> void:
	var y := Vector2(0.,height)
	var x := Vector2(spread,0.)
	var dusk := Color("172341")
	var deep := Color("35799d")
	var frost := Color("a6dfe7")
	var pearl := Color("effbf4")
	var amber := Color("bd723f")
	var honey := Color("ffd28a")
	var cream := Color("fff2cc")
	var steps := 14 if n>12 else 10
	# Paint the smaller, more distant plume first. Keep the centre open.
	for j:int in [1,0]:
		var fall := smoothstep(.237+.067*j,.62+.05*j,u)
		var tilt := sin(7.6*u+2.1*j)
		var size := .72 if j==1 else 1.
		var light := a*(.79 if j==1 else 1.)
		var p := o-x*(308.+142.*j-3.*fall)-y*(538.-98.*j-124.*fall)
		var tip := p-x*(82.-80.*fall+20.*tilt)*size+y*(333.*size)
		var q := p+x*(214.*size)+y*(95.*size)
		var r := tip+x*(186.*size)-y*(46.*size)
		var w := spread*size
		m.vane(p,q,r,tip,137.*w,dusk,dusk,.92*light,steps)
		m.vane(p,q-x*22.,r-x*17.,tip,101.*w,deep,frost,light,steps)
		for k:int in 3:
			var t := .28+.189*k
			var b := p.bezier_interpolate(q,r,tip,t)
			var edge := b-x*(160.-21.*k)*size-y*(113.-18.*k+16.*tilt)*size
			m.vane(edge,edge+y*75.*size,b-x*65.*size,b+y*61.*size,(61.-6.*k)*w,deep,frost,light,9)
		m.vane(p,q+x*18.,r+x*13.,tip,46.*w,frost,pearl,light*.9,steps,.035,.97)

		# A wide fracture stays visible against the shaded wing even at 1:6.
		var top := o+x*(271.+185.*j+16.*tilt)-y*(557.-84.*j-102.*fall)
		var crack := top-x*(31.*size)+y*(149.*size)
		var broken := crack+x*(42.+36.*fold)*size+y*(33.+38.*fold)*size
		var point := broken-x*(67.+38.*fall)*size+y*(202.*size)
		var shadow := Color("482439")
		m.vane(top+x*36.,top,crack-x*22.,crack,86.*w,shadow,shadow,.93*light,9)
		m.vane(top+x*38.,top+y*45.,crack-x*8.,crack,62.*w,amber,honey,light,10)
		m.vane(top+x*24.,top+y*49.,crack+x*12.,crack,34.*w,honey,cream,light,9)
		m.vane(broken,broken+y*49.,point-y*60.,point,85.*w,shadow,shadow,.9*light,10)
		m.vane(broken,broken+y*54.,point-y*53.,point+y*11.,62.*w,amber,honey,light,10)
		m.vane(broken,broken+y*61.,point-y*43.,point,36.*w,honey,cream,light,9)
		for side:float in [-1.,1.]:
			var barb := point+x*(34.+106.*side)*size-y*(106.+17.*side)*size
			var elbow := barb.lerp(point,.58)+y*11.*size
			m.vane(barb,barb+y*34.,elbow,point+y*32.*size,77.*w,shadow,amber,light,9)
			m.vane(barb,barb+y*28.,elbow-y*17.,point+y*28.*size,50.*w,honey,cream,light,9)

# Flecks drift down at different speeds. Their final resting shapes are
# flattened, turning into petals on the surface rather than impact sparks.
static func _petals(m:_NightLoom,o:Vector2,u:float,spread:float,height:float,a:float,n:int) -> void:
	for j:int in (24 if n>12 else 12):
		var side := -1. if j%2==0 else 1.
		var phase := fposmod(j*.383+u*(.78+.15*(j%4)),1.)
		var wind := sin(9.4*j+u*9.)
		var pos := o+Vector2(side*(295.+295.*sin(j*5.3)*.61+181.+51.*wind)*spread,-height*(1.-phase)*(608.+98.*sin(j*1.1)))
		var length_v := Vector2(23.*wind,32.-23.*phase)*(1.+.45*sin(2.45*j))
		var bend := length_v.orthogonal()*.84
		var alpha := a*sin(PI*phase)
		var hue := Color("91cfdf") if side<0. else Color("efbd7d")
		m.vane(pos-length_v,pos+bend,pos+bend*.6,pos+length_v,21.*spread,hue,Color("fff2db"),alpha,5)
		if j%3==0:
			m.vane(pos-length_v,pos-bend,pos-bend*.35,pos+length_v*.18,14.*spread,hue,PEARL,alpha*.78,5)

static func _bind(c:Node2D,at:Vector2,u:float,n:int,power:int) -> void:
	if u>=.933: return
	var force := 1.-1./(1.+.6*float(power))
	var rise := smoothstep(.014,.234,u)
	# Hold the open silhouette longer inside the original cast envelope.
	var fold := smoothstep(.398,.689,u)
	var sink := smoothstep(.557,.838,u)
	var spread := (.35+.65*smoothstep(.0,.16,u))*(1.-fold*(.07+.14*force)-.54*sink)
	var height := (.075+.925*rise)*(1.-fold*(.15+.11*force))*(1.-.97*sink)
	var o := at+Vector2(0.,78.+15.*sink)
	var m := _NightLoom.new()
	m.pixel = _pixel(c)
	var water := _gate(u,.0,.09,.636,.933)
	var breadth := (.21+.79*smoothstep(0.,.144,u))*(1.-.77*smoothstep(.61,.936,u))
	_pool(m,o,u,breadth,water,n)
	var a := _gate(u,.028,.165,.625,.811)
	if a>.006:
		for side:float in [-1.,1.]:
			_wing(m,o,side,u,spread,height,fold,a,n)
		_sinking(m,o,u,spread,height,fold,a*smoothstep(.102,.208,u),n)
	_petals(m,o,u,breadth,height,_gate(u,.075,.22,.557,.875),n)
	if not m.ix.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),m.ix,m.xy,m.cc)

# A fan of water at ankle height, with smaller vanes in the wake.
static func _sweep(c:Node2D,at:Vector2,u:float,n:int) -> void:
	var foot := Vector2(161.,-77.)
	var lip := at+Vector2(64.,40.)
	var reach := clampf((at.x-foot.x)/1550.,.45,1.)
	var head := smoothstep(.0,.247,u)
	var a := _gate(u,.001,.097,.306,.592)
	var curl := smoothstep(.144,.434,u)
	var layers := 7 if n>12 else 5
	for i:int in layers:
		var f := float(i)/(layers-1)
		var q := foot.lerp(lip,.33)+Vector2(82.*f,(41.-246.*f)*reach)
		var r := foot.lerp(lip,.86)+Vector2(-179.*f,(34.-174.*f)*reach)
		var end := lip+Vector2(-56.*f,-(35.+97.*curl)*f)
		var tone := IRIS.lerp(BLUE,f)
		_band(c,foot-Vector2(0.,44.*f),q,r,end,59.-19.*f,tone,ICE,a*(.51 if i==0 or i==layers-1 else .18),n,0.,head)
		if i==0 or i==layers-1:
			_band(c,foot,q,r,end,14.,BLUE,PEARL,a,n,0.,head)
	var count := 3 if n>12 else 2
	for j:int in count:
		var f := float(j)/(count-1)
		var age := u-.024-.131*f
		var lift := smoothstep(.005,.268,age)
		var pos := foot.lerp(lip,.10+.30*f)
		pos += Vector2(95.*(lift-.79),-lift*(84.+91.*sin(PI*f)))
		_feather(c,pos,.48+.38*f,-1.13+.96*lift,_gate(age,.0,.093,.162,.377))
	var sweep := _gate(u,.113,.227,.436,.636)
	_band(c,at+Vector2(-308.,36.),at+Vector2(-75.,12.),at+Vector2(118.,65.),at+Vector2(134.,-143.),51.,BLUE,PEARL,sweep,n,0.,smoothstep(.115,.34,u))
	_feather(c,at+Vector2(11.+75.*curl,10.-103.*curl),1.62,-.84+.84*curl,sweep)
	# Two short open cuffs follow the returning wrist. No second shield.
	var wrist := Vector2(211.-61.*curl,-297.-94.*curl)
	for i:int in 2:
		var p := wrist+Vector2(28.*i,41.*i)
		_band(c,p+Vector2(-54.,-42.),p+Vector2(-8.,54.),p+Vector2(77.,45.),p+Vector2(115.,-43.),22.,BLUE,LIGHT,_gate(u,.184,.315,.482,.713),10)

# Grow the diamond on the supplied target from frame one. Only the cast
# flourish moves through the near field. There is no traveling target mark.
static func _reveal(c:Node2D,at:Vector2,u:float,n:int) -> void:
	var a := _gate(u,.0,.105,.519,.837)
	if a < .005: return
	var hand := Vector2(267.,-404.)
	var bloom := smoothstep(.136,.414,u)
	var z := .36+.64*smoothstep(.0,.143,u)
	var center := at+Vector2(0.,-24.)
	for i:float in [-1.,1.]:
		var q := hand.lerp(center,.18)+Vector2(0.,i*174.)
		var r := hand.lerp(center,.42)-Vector2(0.,i*93.)
		_band(c,hand,q,r,hand.lerp(center,.6),34.,RUBY,QUARTZ,_gate(u,.0,.09,.172,.357),n,0.,smoothstep(.0,.187,u))
		var hinge := center+Vector2(i*25.*bloom,138.*z)
		var tip := center+Vector2(i*222.*bloom,-z*(190.-99.*bloom))
		var outer := center+Vector2(i*(139.+88.*bloom)*z,-23.+51.*bloom)
		var seam := center+Vector2(i*(3.+92.*bloom)*z,-20.)
		var heart := center+Vector2(i*(78.+72.*bloom)*z,-14.)
		_facet(c,tip,outer,heart,QUARTZ,PINK,RUBY,a)
		_facet(c,outer,hinge,heart,PINK,NAVY,RUBY,a)
		_facet(c,hinge,seam,heart,RUBY,PINK,QUARTZ,a)
		_facet(c,seam,tip,heart,PINK,QUARTZ,RUBY,a)
		c.draw_polyline(PackedVector2Array([tip,outer,hinge,seam,tip]),Color(PINK,a),9.,true)
		_band(c,hinge,outer+Vector2(61.*i,-3.),outer,tip,13.,PINK,QUARTZ,a,11)
		var inner := center+Vector2(89.*i,-31.)*bloom
		_facet(c,center+Vector2(0.,-132.),inner,center+Vector2(0.,89.),PEARL,ICE,QUARTZ,a*bloom)
		_facet(c,center+Vector2(0.,89.),inner,hinge,IRIS,PEARL,RUBY,a*bloom)
	var crack := PackedVector2Array()
	for v:Vector2 in [Vector2(5.,-146.),Vector2(-28.,-36.),Vector2(23.,-17.),Vector2(-12.,41.),Vector2(1.,124.)]:
		crack.append(center+v*z)
	c.draw_polyline(crack,Color(RUBY,.98*a),19.,true)
	c.draw_polyline(crack,Color(PEARL,a),6.,true)
	for j:int in range(1,4):
		var x := 1. if j==2 else -1.
		var v := crack[j]
		var fork := PackedVector2Array([v,v+Vector2(47.*x,-21.)*z,v+Vector2(108.*x,-37.)*z])
		c.draw_polyline(fork,Color(RUBY,a*bloom),11.,true)
		c.draw_polyline(fork,Color(QUARTZ,a*bloom),4.,true)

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

# Curved woven stroke. Its leading and trailing ends move independently.
static func _band(c:Node2D, p:Vector2, q:Vector2, r:Vector2, s:Vector2, w:float, dye:Color, edge:Color, a:float, n:int, lo:float=0., hi:float=1.) -> void:
	if a < .005 or hi-lo < .008: return
	var xy := PackedVector2Array()
	var cc := PackedColorArray()
	var ix := PackedInt32Array()
	xy.resize((n+1)*5)
	cc.resize((n+1)*5)
	ix.resize(n*24)
	for i in n+1:
		var f := float(i)/n
		var v := lerpf(lo,hi,f)
		var h := sqrt(maxf(0.,sin(PI*f)))
		var center := p.bezier_interpolate(q,r,s,v)
		var axis := (q-p).lerp(r-q,v).lerp((r-q).lerp(s-r,v),v).normalized().orthogonal()
		var span := axis*w*(.025+h)
		var k := 5*i
		xy[k] = center-span
		xy[k+1] = center-span*.57
		xy[k+2] = center+span*.18
		xy[k+3] = center+span*.43
		xy[k+4] = center+span
		var alpha := a*minf(1.,h*2.6)
		cc[k] = Color(NAVY,0.)
		cc[k+1] = Color(dye.darkened(.28),alpha*.76)
		cc[k+2] = Color(dye,alpha)
		cc[k+3] = Color(edge,alpha*.98)
		cc[k+4] = Color(dye,0.)
		if i == n: break
		for j in 4:
			var b := 24*i+j*6
			var m := k+j
			ix[b] = m
			ix[b+1] = m+1
			ix[b+2] = m+5
			ix[b+3] = m+1
			ix[b+4] = m+6
			ix[b+5] = m+5
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),ix,xy,cc)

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

# Alternating depth at each crossing. The ribbon travels on a bowed axis
# and contracts in place, so there is no severed, straight trailing segment.
static func _bind(c:Node2D,at:Vector2,u:float,n:int,power:int) -> void:
	var hand := Vector2(246.,-408.)
	var force := 1.-1./(1.+.6*float(power))
	var pinch := smoothstep(.12,.466,u)
	var a := _gate(u,0.,.075,.45,.737)
	var lead := smoothstep(0.,.209,u)
	var reach := clampf(hand.distance_to(at)/1700.,.53,1.)
	var radius := 257.-pinch*(44.+92.*force)
	for seg:int in 4:
		var lo := .25*seg
		var hi := minf(lo+.25,lead)
		if hi-lo < .002 or a < .005: continue
		for pass_id:int in 2:
			var warm := (pass_id+seg)%2 == 0
			var side := -1. if warm else 1.
			var dye := AMBER if warm else BLUE
			var glow := LIGHT if warm else ICE
			var count := 12 if n > 12 else 8
			var vv := PackedVector2Array()
			var cc := PackedColorArray()
			var ix := PackedInt32Array()
			for j:int in count+1:
				var f := lerpf(lo,hi,float(j)/count)
				var phase := TAU*2.*f
				var lift := sin(PI*f)
				var axis := hand.lerp(at,f)+Vector2(0.,-91.*lift)
				var amp := (21.+(138.-36.*pinch)*lift)*reach
				var p := axis+Vector2(17.*side*sin(phase),side*amp*cos(phase))
				var width := (97.-55.*f)*(.29+.71*smoothstep(0.,.075,f))*(1.+.16*force)
				# Ease through the depth swap. Both adjacent strips share
				# the same edge colour instead of an abrupt opacity step.
				var z := (.89 + .11 * side * sin(phase)) * a
				var normal := Vector2(.31*side*sin(phase),1.)*width
				vv.append(p-normal)
				vv.append(p-normal*.51)
				vv.append(p+normal*.19)
				vv.append(p+normal*.42)
				vv.append(p+normal)
				cc.append(Color(NAVY,0.))
				cc.append(Color(COPPER if warm else BLUE.darkened(.34),z*.92))
				cc.append(Color(dye,z))
				cc.append(Color(glow,z))
				cc.append(Color(dye,0.))
				if j < count:
					for b:int in 4:
						var k := j*5+b
						ix.append_array(PackedInt32Array([k,k+1,k+5,k+1,k+6,k+5]))
			RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),ix,vv,cc)
	var shape := _gate(u,.112,.232,.521,.818)
	var mid := at+Vector2(0.,-31.)
	for sign_y:float in [-1.,1.]:
		var span := Vector2(radius,52.*sign_y)
		var bow := Vector2(85.,sign_y*(142.-51.*pinch))
		_band(c,mid-span,mid-bow,mid+bow,mid+span,44.,AMBER if sign_y>0. else BLUE,LIGHT if sign_y>0. else ICE,shape*.95,n)
	var fall := smoothstep(.132,.514,u)
	_feather(c,mid+Vector2(-radius*.51,-62.+89.*fall),1.53,.27-.74*fall,shape)
	_broken(c,mid+Vector2(radius*.49,-64.+57.*fall),pinch*force,shape)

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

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

# All plumes, glints and loose ends share one transient, normal-blend mesh.
class _NightLoom:
	var xy := PackedVector2Array()
	var cc := PackedColorArray()
	var ix := PackedInt32Array()

	# A translucent vane with an off-centre silver rib and two pointed ends.
	func vane(p:Vector2,q:Vector2,r:Vector2,s:Vector2,width:float,dye:Color,rim:Color,a:float,n:int,lo:float=0.,hi:float=1.) -> void:
		if a < .006 or hi-lo < .012: return
		var start := xy.size()
		var index := ix.size()
		var shade := dye.lerp(Color("342a62"),.55)
		xy.resize(start+(n+1)*5)
		cc.resize(xy.size())
		ix.resize(index+n*24)
		for j:int in n+1:
			var f := float(j)/n
			var t := lerpf(lo,hi,f)
			var center := p.bezier_interpolate(q,r,s,t)
			var axis := (q-p).lerp(r-q,t).lerp((r-q).lerp(s-r,t),t).normalized().orthogonal()
			var h := sin(PI*f)
			var v := axis*width*h*(1.32-.72*f)
			var k := start+5*j
			xy[k] = center-v
			xy[k+1] = center-v*.57
			xy[k+2] = center+v*.21
			xy[k+3] = center+v*.32
			xy[k+4] = center+v
			cc[k] = Color(shade,0.)
			cc[k+1] = Color(shade,.52*a)
			cc[k+2] = Color(dye,.68*a)
			cc[k+3] = Color(rim,a)
			cc[k+4] = Color(dye,0.)
			if j == n: break
			for b:int in 4:
				var m := k+b
				ix[index] = m
				ix[index+1] = m+1
				ix[index+2] = m+5
				ix[index+3] = m+1
				ix[index+4] = m+6
				ix[index+5] = m+5
				index += 6

	func spark(p:Vector2,size:float,rim:Color,a:float) -> void:
		if a < .012: return
		var y := Vector2(.17,1.)*size
		var x := Vector2(y.y,-y.x)*.71
		var k := xy.size()
		xy.append_array(PackedVector2Array([p,p-y,p+(x-y)*.14,p+x,p+(x+y)*.14,p+y,p+(y-x)*.14,p-x,p-(x+y)*.14]))
		cc.append(Color(Color.WHITE,a))
		for j:int in 8:
			cc.append(Color(rim,a*(.83 if j%2==1 else .03)))
			ix.append(k)
			ix.append(k+j+1)
			ix.append(k+1+(j+1)%8)

# A travelling star draws the two threads out of the wrist. Plumes are
# anchored to the curve, so the cast can be interrupted without debris.
static func _flight(mesh:_NightLoom,p:Vector2,q:Vector2,r:Vector2,s:Vector2,span:float,gold:bool,a:float,n:int,lo:float,hi:float,u:float) -> void:
	if hi-lo < .015 or a < .01: return
	var dye := Color("f6b567") if gold else Color("55bfda")
	var light := Color("fff0c6") if gold else Color("d6fcff")
	var offset := Vector2(0.,(1. if gold else -1.)*span)
	var fade := a*minf(1.,(hi-lo)*4.)
	mesh.vane(p,q,r,s,span*1.35,NAVY,IRIS,fade*.32,n,lo,hi)
	mesh.vane(p,q,r,s,span*(1.02 if gold else 1.32),dye,light,fade*.93,n,lo,hi)
	mesh.vane(p,q-offset*.92,r+offset*.98,s,span*.46,dye,light,fade*.91,n,lo,hi)
	mesh.vane(p,q+offset*.72,r+offset*.46,s,maxf(10.,span*.205),light,PEARL,fade*.89,n,lo,hi)
	var count := 4 if n>10 else 2
	for j:int in count:
		var f := .17+.69*float(j)/(count-1)
		var z := fade*smoothstep(f-.09,f+.09,hi)*(1.-smoothstep(f-.04,f+.02,lo))
		if z < .01: continue
		var flutter := sin(19.*u+4.1*j)
		var v := p.bezier_interpolate(q,r,s,f)
		var w := p.bezier_interpolate(q,r,s,maxf(lo,f-.15))
		var lift := offset*(.49+.26*flutter)
		if gold:
			var seed := v+lift*(1. if j%2==0 else -1.2)
			mesh.vane(w,w+lift*.54,seed,seed,span*.27,AMBER,light,z*.96,4)
			mesh.spark(seed,span*(.32+.093*flutter),light,z)
		else:
			mesh.vane(w+lift*1.47,w+lift,v+lift*.17,v,span*.57,dye,light,z*.88,5)
			if n>10: mesh.vane(w-lift,w+lift*.28,v,v,span*.14,IRIS,PEARL,z*.8,4)
	if hi < 1.:
		var tip := p.bezier_interpolate(q,r,s,hi)
		var back := p.bezier_interpolate(q,r,s,maxf(0.,hi-.24))
		var k := fade*(1.-smoothstep(.90,1.,hi))
		var star := tip.lerp(back,.13)
		mesh.vane(back,back+offset*.42,tip,tip,span*.60,NAVY,IRIS,k,5)
		for edge:float in [-1.,1.]:
			mesh.vane(back,back+offset*edge*.53,star+offset*edge*.27,tip,span*.15,dye,PEARL,k,5)
		mesh.spark(star,span*.64,light,k)

# The silver crescent folds down. The amber quills bend, break and point
# down independently. This is a fleeting gesture, never a status marker.
static func _fold(mesh:_NightLoom,at:Vector2,u:float,force:float,n:int) -> void:
	var a := _gate(u,.138,.232,.485,.69)
	if a < .006: return
	var close := smoothstep(.177,.454,u)
	var drop := smoothstep(.159,.49,u)
	var center := at+Vector2(0.,-98.+69.*drop)
	var reach := 352.-close*(33.+78.*force)
	var down := center+Vector2(0.,83.-18.*close)
	var count := 4 if n>10 else 3
	for j:int in count:
		var f := float(j)/(count-1)
		var tip := center+Vector2(-reach*(1.-.24*f),-73.+116.*f+53.*close)
		var q := center+Vector2(-reach*.42,-94.+61.*f)
		var r := center+Vector2(-26.,14.+52.*f)
		mesh.vane(tip,q,r,down,76.-29.*f,BLUE,ICE,a*(.95-.38*f),n)
		mesh.vane(tip,q+Vector2(0.,17.),r,down,11.,ICE,PEARL,a*.94,6)
	# The vanes fan out, then catch in a four-point clasp below the target.
	var snap := _gate(u,.286,.412,.45,.664)
	if snap > .01:
		for sign_x:float in [-1.,1.]:
			var far := center+Vector2(reach*sign_x,-64.)
			var roll := center+Vector2((reach+90.)*sign_x,52.)
			var base := down+Vector2(126.*sign_x,51.)
			var dye := LIGHT if sign_x>0. else ICE
			mesh.vane(far,roll,base,down,38.*snap,AMBER if sign_x>0. else BLUE,dye,a,n)
			mesh.spark(far,28.*snap,dye,a)
		mesh.spark(down-Vector2(0.,24.),41.*snap,LIGHT,.52*a)
	var moon := center+Vector2(-.48*reach,0.)
	mesh.vane(moon+Vector2(-58.,-81.),moon+Vector2(93.,-51.),moon+Vector2(88.,53.),moon+Vector2(-64.,98.),44.,BLUE,PEARL,a,n)
	for j:int in 3:
		var p := center+Vector2(94.+j*(reach-71.)*.50,-91.+absf(j-1.)*31.)
		var v := Vector2(-.16-.14*close,1.)*(1.04-absf(j-1.)*.15)
		var elbow := p+v*65.
		var cut := elbow+v*(12.+12.*force*close)-Vector2(8.,0.)
		var end := cut+v*89.
		mesh.vane(p+Vector2(19.,-15.),p,elbow,elbow,31.,AMBER,LIGHT,a,5)
		mesh.vane(cut,cut+v*29.,end-v*24.,end+v*10.,27.,AMBER,LIGHT,a,5)
		for side:float in [-1.,1.]:
			var arm := end+Vector2(10.+side*51.,-45.)
			mesh.vane(arm,arm.lerp(end,.35),end-v*3.,end+v*9.,33.,AMBER,LIGHT,a,5)
		var chip := smoothstep(.22,.46,u)
		var drift := elbow+Vector2(32.*chip,-35.*chip)
		mesh.spark(drift,29.*(1.-chip),LIGHT,a)
	mesh.vane(center+Vector2(reach,-65.),center+Vector2(.53*reach,-116.),down,down-Vector2(70.,0.),20.,AMBER,LIGHT,.59*a,n)

static func _bind(c:Node2D,at:Vector2,u:float,n:int,power:int) -> void:
	if u >= .782: return
	var mesh := _NightLoom.new()
	var detail := 12 if n>12 else 8
	var force := 1.-1./(1.+.6*float(power))
	var hand := Vector2(246.,-408.)
	var dx := at.x-hand.x
	var scale_k := clampf(absf(dx)/2100.,.39,1.)
	var a := _gate(u,.0,.053,.265,.517)
	if a > .006:
		var sway := scale_k*(1.-.41*smoothstep(.16,.44,u))
		var cross := hand.lerp(at,.315)+Vector2(0.,-76.*sway)
		cross.x = hand.x+clampf(.315*dx,-760.,760.)
		var turn := hand.lerp(at,.822)+Vector2(0.,27.*sway)
		turn.x = hand.x+clampf(dx*.61,-1310.,1310.)
		var near := cross.x-hand.x
		var middle := turn.x-cross.x
		var far := at.x-turn.x
		var head := smoothstep(.0,.222,u)
		var tail := smoothstep(.221,.548,u)
		# Three unequal sails. Exchange foreground at each crossing.
		for part:int in 3:
			var lo := clampf(tail*3.-part,0.,1.)
			var hi := clampf(head*3.-part,0.,1.)
			if hi-lo < .015: continue
			for layer:int in 2:
				var gold := (part+layer)%2 == 0
				var side := (1. if gold else -1.)*sway
				var alpha := a*(.73 if layer==0 else 1.)
				if part == 0:
					var rise := side*(319. if gold else 540.)
					_flight(mesh,hand,hand+Vector2(near*.24,rise),cross+Vector2(-near*.46,rise*.78),cross,157.*sway,gold,alpha,detail,lo,hi,u)
				elif part == 1:
					var fall := -side*(337. if gold else 219.)
					_flight(mesh,cross,cross+Vector2(middle*.29,fall),turn+Vector2(-middle*.405,fall*.64),turn,123.*sway,gold,alpha,detail,lo,hi,u)
				else:
					# Open into one long, oblique fold on the way across a wide enemy row.
					var twist := smoothstep(490.,1440.,absf(far))
					var end := at+Vector2(0.,side*lerpf(30.,-34.,twist))
					var shoulder := turn+Vector2(far*.26,side*(71.+148.*twist))
					var crest := end+Vector2(-far*.31,side*(55.-177.*twist))
					_flight(mesh,turn,shoulder,crest,end,(72.+27.*twist)*sway,gold,alpha,detail,lo,hi,u)
		mesh.spark(cross,47.*sway,LIGHT,a*smoothstep(.29,.41,head)*(1.-smoothstep(.21,.36,tail)))
		mesh.spark(turn,35.*sway,ICE,a*smoothstep(.62,.73,head)*(1.-smoothstep(.55,.69,tail)))
	_fold(mesh,at,u,force,detail)
	if not mesh.ix.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),mesh.ix,mesh.xy,mesh.cc)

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

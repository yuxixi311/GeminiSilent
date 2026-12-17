extends Node2D
## A short, target-local response. No combat access. The caller supplies
## hitbox size and positions the node 58% down the target.
const INK := Color("302349")
const IRIS := Color("8869c8")
const JADE := Color("18ad96")
const ACID := Color("bef885")
const ICE := Color("9ff8ea")
const GOLD := Color("ffd385")
const PEARL := Color("fff7d2")
var _kind := ""
var _age := 0.
var _span := .7
var _hi := false
var _sx := 1.
var _sy := 1.

func setup_poison_impact(kind:String, body_size:Vector2, quality:int) -> bool:
	if kind not in ["snakebite","haze","deadly_poison"] or quality < 1:
		return false
	if not body_size.is_finite() or minf(body_size.x,body_size.y)<8. or not _kind.is_empty():
		return false
	_kind=kind
	_hi=quality>1
	_span=.82 if kind=="haze" else (.84 if kind=="deadly_poison" else .82)
	_sx=minf(body_size.x/300.,body_size.y/134.)
	_sy=minf(body_size.y/190.,body_size.x/172.)
	_sx=minf(_sx,_sy*1.36)
	_sy=minf(_sy,_sx*1.35)
	set_process(true)
	queue_redraw()
	return true

func _process(delta:float) -> void:
	if _kind.is_empty(): return
	_age+=delta
	if _age>=_span:
		set_process(false)
		queue_free()
	else:
		queue_redraw()

func _dot(p:Vector2,rx:float,ry:float,c:Color,a:float,rot:=0.) -> void:
	if a<.005 or rx<.08 or ry<.08: return
	var pts:=PackedVector2Array()
	var cols:=PackedColorArray()
	var count:=14 if rx+ry>16. else 8
	for n in count:
		var t:=TAU*n/count
		pts.append(p+Vector2(rx*cos(t),ry*sin(t)).rotated(rot))
		cols.append(Color(c,a*(.83-.17*sin(t))))
	draw_polygon(pts,cols)

func _wash(p:Vector2,w:float,h:float,c:Color,a:float,theta:=0.) -> void:
	if a<.015: return
	for i in (5 if _hi else 3):
		var u:=1.-float(i)*(.18 if _hi else .29)
		_dot(p,w*u,h*u,c,a*(.10+.36*(1.-u)),theta)

# A tapered curved brush with a different shade at its two edges.
func _leaf(p:Vector2,m:Vector2,q:Vector2,w:float,c:Color,d:Color,a:float,steps:=8) -> void:
	if a<.008 or w<.04: return
	var side:=(q-p).orthogonal().normalized()*w
	if side.length_squared()<.00001: return
	var prev:=p
	var last:=Vector2.ZERO
	for i in range(1,steps+1):
		var u:=float(i)/steps
		var mid:=p.lerp(m,u).lerp(m.lerp(q,u),u)
		var off:=side*(4.*u*(1.-u))*(1.14-.5*u)
		var col:=c.lerp(d,u*.68)
		var shadow:=Color(col.lerp(INK,.28),a*.64)
		var light:=Color(col,a)
		draw_primitive(PackedVector2Array([prev-last,mid-off,mid+off,prev+last]),PackedColorArray([shadow,shadow,light,light]),PackedVector2Array())
		prev=mid
		last=off

func _drop(p:Vector2,r:float,a:float,c:Color) -> void:
	_dot(p,r,r*1.27,INK,a*.64)
	_dot(p,r*.91,r*1.15,c,a*.89)
	_dot(p+Vector2(r*.1,r*.52),r*.68,r*.53,ACID,a*.9)
	_dot(p+Vector2(-r*.3,-r*.56),r*.25,r*.32,PEARL,a)

func _spark(p:Vector2,r:float,a:float) -> void:
	if r<.35 or a<.04: return
	var u:=Vector2(.18,-1.)*r
	var v:=u.orthogonal()*.56
	draw_colored_polygon(PackedVector2Array([p+u,p+.17*v+.12*u,p+v,p+.16*v-.1*u,p-u,p-.15*v-.1*u,p-v,p-.14*v+.1*u]),Color(PEARL,a))

# The palm sends its scales from the left. Both crowns curl back towards
# the same puncture, with the shorter lower tooth on the far side.
func _bite_fang(puncture:Vector2,side:float,open:float,push:float,wet:float,alpha:float) -> void:
	if alpha<.012:return
	var upper:=side<0.
	var size:=.431 if upper else .346
	var tip:=puncture+Vector2(-28.*open+5.*push,side*(16.*open-1.8*push))
	var crown:=tip+Vector2(34.,side*112.)*size
	var neck:=tip+Vector2(-3.,side*102.)*size
	var source:=puncture+Vector2(-83.-12.*open,-7.+side*9.) if upper else puncture+Vector2(-63.-10.*open,8.)
	var bend:=Vector2(lerpf(source.x,neck.x,.51),crown.y+side*7.)
	var cool:=Color("34667c") if upper else Color("494d81")
	var enamel:=Color("92edce") if upper else Color("6fdac6")
	_leaf(source,bend,crown,6.2 if upper else 4.7,cool,JADE,.50*alpha,8)
	var count:=5 if _hi else 3
	for i in count:
		var u:=float(i+1)/float(count)
		var h:=.18+.76*u
		var mid:=source.lerp(bend,h).lerp(bend.lerp(crown,h),h)
		var along:=(bend-source).lerp(crown-bend,h).normalized()
		var length:=along*(4.+7.*u)
		var crest:=Vector2(-along.y,along.x)*side*(2.45+4.6*u)
		var value:=alpha*(.36+.6*u)
		draw_polygon(PackedVector2Array([mid-length,mid+crest,mid+length,mid-crest*.69]),
			PackedColorArray([Color(cool,.24*value),Color(enamel.lerp(PEARL,.35),value),Color(JADE,.86*value),Color(cool,value)]))
	# Section coordinates follow the two hooked fangs at Hakimi's hand.
	# The yellow-green inclusion sits inside the enamel, away from the rim.
	const INNER:=[-28.,-25.,-13.,-10.,-12.,-18.,-29.,-41.]
	const OUTER:=[9.,29.,34.,31.,22.,5.,-16.,-40.8]
	const DEPTH:=[-20.,-8.,10.,34.,55.,75.,90.,99.]
	var xy:=PackedVector2Array()
	var cols:=PackedColorArray()
	var idx:=PackedInt32Array()
	for j in 8:
		var v:=float(j)/7.
		var pool:=1.-smoothstep(wet-.1,wet+.12,v)
		var jade:=Color("137867").lerp(Color("45cb96"),v)
		var liquid:=jade.lerp(ACID,.83*pool)
		var glow:=enamel.lerp(PEARL,.47*smoothstep(.57,1.,v))
		var ridge:=.42-.11*sin(PI*v)
		var lo:float=INNER[j]
		var hi:float=OUTER[j]
		var depth:float=DEPTH[j]
		for fraction in [0.,ridge*.43,ridge*.73,ridge,.79,.94,1.]:
			xy.append(tip+Vector2(41.+lerpf(lo,hi,fraction),side*(99.-depth))*size)
		cols.append(Color(cool,.72*alpha))
		cols.append(Color(liquid,alpha))
		cols.append(Color(liquid.lerp(glow,.18),alpha))
		cols.append(Color(cool.lerp(jade,.36),alpha))
		cols.append(Color(jade.lerp(enamel,.45),.94*alpha))
		cols.append(Color(glow,alpha))
		cols.append(Color(enamel,.52*alpha))
		if j<7:
			for column in 6:
				var k:=7*j+column
				idx.append_array(PackedInt32Array([k,k+1,k+7,k+1,k+8,k+7]))
	# Three overlapping scales lie on the outer face of each tooth.
	# Their raised tips take the light in sequence as the venom descends.
	for j in 3:
		var k:=7*j
		var p:=xy.size()
		var pearl:=enamel.lerp(PEARL,.29+.53*smoothstep(.14+.15*j,.31+.15*j,wet))
		var shade:=cool.lerp(INK,.35)
		xy.append(xy[k+3].lerp(xy[k+5],.38))
		xy.append(xy[k+5].lerp(xy[k+12],.64))
		xy.append(xy[k+17].lerp(xy[k+19],.61))
		xy.append(xy[k+10])
		cols.append(Color(shade,.52*alpha))
		cols.append(Color(pearl,.96*alpha))
		cols.append(Color(pearl,.87*alpha))
		cols.append(Color(JADE,.97*alpha))
		idx.append_array(PackedInt32Array([p,p+1,p+2,p,p+2,p+3]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),idx,xy,cols)

func _bite(t:float,a:float) -> void:
	var puncture:=Vector2(-3.,2.)
	var close:=smoothstep(.015,.133,t)
	var push:=smoothstep(.116,.167,t)*(1.-smoothstep(.20,.31,t))
	var recoil:=smoothstep(.222,.372,t)
	var fade:=1.-smoothstep(.235,.401,t)
	var wet:=.26+.88*smoothstep(.0,.146,t)
	var aperture:=1.-close+.42*recoil
	var f:=a*fade
	_wash(puncture+Vector2(-4.,0.),39.,26.,JADE,.34*f)
	_bite_fang(puncture,1.,aperture,push,wet,.87*f)
	_bite_fang(puncture,-1.,aperture,push,wet,f)
	# One short oblique impression. The bead forms after the jaws close.
	var contact:=smoothstep(.098,.151,t)
	if contact<.004:return
	var p:=puncture+Vector2(4.,0.)
	var dent:=p+Vector2(-14.,6.)*contact
	_wash(p,13.,9.,ACID,.66*push*a,-.38)
	_leaf(dent,p+Vector2(-6.,1.),p,3.8,INK,JADE,.92*a*contact,5)
	_leaf(dent,p+Vector2(-6.,5.),p,1.6,JADE,ICE,.89*a*contact,5)
	var flow:=smoothstep(.169,.547,t)
	if flow<.001:return
	var drop:=p+Vector2(-3.*flow,23.*flow)
	_leaf(p,p+Vector2(-5.,9.*flow),drop,1.84,JADE,ACID,.74*a,5)
	_drop(drop,4.4*smoothstep(.166,.284,t),a,JADE)

func _dose(t:float,a:float) -> void:
	var fall:=smoothstep(.066,.311,t)
	var spread:=smoothstep(.292,.557,t)
	var fade:=1.-smoothstep(.289,.359,t)
	var heart:=Vector2(-7.,-3.)
	var p:=heart+Vector2(-21.,-48.)*(1.-fall)
	_wash(p,26.,24.,JADE,.51*fade)
	_leaf(p+Vector2(-9.,-15.),p+Vector2(-3.,-11.),p,4.,IRIS,ICE,fade)
	_drop(p,8.+2.*fall,fade,JADE)
	if spread<.001: return
	var pulse:=sin(PI*spread)
	_wash(heart,48.+37.*spread,23.+12.*spread,JADE,(.43+.4*pulse)*a)
	_dot(heart,39.*spread,9.*spread,ICE,.25*pulse)
	# Two asymmetric sprays. Each secondary branch grows from the actual
	# quadratic vein, after the leading drop passes its fork.
	for k in 5:
		var dir:=float([-2.83,-1.15,-.28,.81,2.53][k])
		var ray:=Vector2(107.*cos(dir),41.*sin(dir))*float([.87,1.04,1.,.72,.92][k])
		var u:=smoothstep(.274+.014*k,.502+.014*k,t)
		if u<.001: continue
		var elbow:=heart+ray*.44+Vector2(10.*sin(dir),-14.*cos(dir))
		var m:=heart.lerp(elbow,u)
		var end:=m.lerp(elbow.lerp(heart+ray,u),u)
		var w:=smoothstep(0.,.35,u)
		_leaf(heart,m,end,7.1*w,INK,IRIS,.79*a)
		_leaf(heart,m,end,3.8*w,JADE,ACID,a)
		_leaf(heart,m-Vector2(0.,2.),end,1.15*w,PEARL,ICE,a)
		for j in (3 if _hi else 2):
			var f:=.28+j*.213
			var split:=smoothstep(f,.34+f,u)
			if split<.001:continue
			var fork:=heart.lerp(elbow,f).lerp(elbow.lerp(heart+ray,f),f)
			var turn:=-1. if j%2 else 1.
			var spur:=Vector2(cos(dir+1.15*turn)*29.,sin(dir+1.15*turn)*14.)
			var tip:=fork+spur*split
			var mid:=fork.lerp(tip,.62)+Vector2(-6.*turn,4.)*split
			_leaf(fork,mid,tip,3.4*split,JADE,ICE,a*.88,5)
			_leaf(fork,mid+Vector2(0.,1.),tip,1.12*split,ACID,JADE,a,4)
			_dot(tip,1.6*split,1.8*split,ICE,a*.9)
		_drop(end,3.7*w,a,JADE)
	_drop(heart,7.2*a,a,JADE)
	_spark(heart,24.*pulse,a)

func _fog(t:float,a:float) -> void:
	var s:=smoothstep(.01,.65,t)
	var w:=52.+s*68.
	for i in (3 if _hi else 2):
		var phase:=float(i)*2.3
		var y:=21.+float(i)*6.-s*15.
		var b:=Vector2(-w,y+8.*sin(phase))
		var q:=Vector2(w,y-8.*cos(phase))
		var m:=Vector2(-28.+50.*s,y-13.+24.*cos(s*4.+phase))
		_leaf(b,m,q,13.+float(i)*2.,IRIS,JADE,a*.33,14)
		_leaf(b,m-Vector2(0.,7.),q,6.2,JADE,ICE,a*.51,13)
		_leaf(b,m-Vector2(0.,12.),q,1.35,ACID,ICE,a*.68,13)
	for i in (13 if _hi else 7):
		var k:=float(i)
		var u:=k/(12. if _hi else 6.)
		var x:=w*(2.*u-1.)+5.*sin(k*1.7+s*4.)
		var y:=22.-s*(25.+18.*sin(k*3.9))+4.*cos(k*1.9+s*4.)
		var c:=JADE if i%3 else IRIS
		_wash(Vector2(x,y),21.+k*.53,16.+5.*cos(k),c,.53*a)
		_dot(Vector2(x,y-5.-10.*s),1.9,1.3,ACID,.67*a)
		if _hi and i%2==1:
			var spin:=.8*sin(k+s*4.)
			var pivot:=Vector2(x,y-6.)
			_wash(pivot,23.,11.,ICE,.27*a,spin*.44)
			_leaf(pivot+Vector2(-16.,4.),pivot+Vector2(3.,-25.*spin),pivot+Vector2(21.,-2.),6.,JADE,IRIS,a*.47,8)
			_leaf(pivot+Vector2(-15.,4.),pivot+Vector2(1.,-30.*spin),pivot+Vector2(17.,-4.),.91,ICE,ACID,a*.75,8)
		if i%4==2:
			_leaf(Vector2(x-8.,y+13.),Vector2(x-28.,y-32.),Vector2(x+13.,y-17.),3.9,JADE,ICE,a*.88)
			_leaf(Vector2(x+13.,y-17.),Vector2(x+24.,y-5.),Vector2(x,y-5.),2.2,ICE,JADE,a*.72)

func _draw() -> void:
	if _kind.is_empty() or _age>=_span:return
	draw_set_transform(Vector2.ZERO,0.,Vector2(_sx,_sy))
	var a:=(.33+.67*smoothstep(0.,.048,_age))*(1.-smoothstep(.54*_span,_span,_age))
	match _kind:
		"deadly_poison": _dose(_age,a)
		"snakebite":
			# Hold the gathering light until the palm closes (~0.56 s from play).
			if _age>.192: _bite(_age-.192,a*smoothstep(.192,.240,_age))
		"haze": _fog(_age,a)

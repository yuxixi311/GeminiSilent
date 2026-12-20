extends Node2D
## A short, target-local response. No combat access. The caller supplies
## hitbox size and positions the node 58% down the target.
const Art := preload("res://gemini_silent/scripts/hakimi_relics.gd")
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

# Keep the only pair of fangs on the hitbox, with room above the HP bar.
# The sockets mirror vertically. Both tips come together at the same spot.
func _bite(t:float,a:float) -> void:
	var close := smoothstep(.069,.255,t)
	var recoil := smoothstep(.298,.479,t)
	var size := clampf(minf(_sx,_sy),.44,1.22)
	var point := Vector2(-103.+51.*close,-16.)*size
	var op := a*(1.-smoothstep(.318,.501,t))
	var length := (135.-17.*recoil)*size
	var separation := size*(59.-61.*close+27.*recoil)
	for side:float in [-1.,1.]:
		var angle := side*(.36-.22*close+.17*recoil)
		var tip := point+Vector2(-16.*recoil*size,side*separation)
		var extent := Vector2(-.796,-side)*length*(.83 if side>0. else 1.)
		Art.image(self,Art.ALCHEMY,Art.FANG,tip,extent,angle,op,Vector2(.04,.965))
	var wet := smoothstep(.163,.255,t)
	var flow := smoothstep(.255,.534,t)
	if wet>.001:
		Art.image(self,Art.ALCHEMY,Art.VENOM,point+Vector2(1.,24.)*flow*size,
			Vector2(29.,40.)*size*wet,-.19,a*(1.-smoothstep(.449,.647,t)))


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
			# Native impact supplies the clock. Do not wait for an additional cast.
			_bite(_age,a*smoothstep(0.,.066,_age))
		"haze": _fog(_age,a)

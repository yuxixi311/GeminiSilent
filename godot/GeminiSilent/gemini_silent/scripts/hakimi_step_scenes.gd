@static_unload
extends RefCounted
## Three split-second skill scenes. Coordinates are local to the front canvas.
## No timers, damage callbacks or power queries. Negative guarded_at means no block.

const FOLIO := preload("res://gemini_silent/vfx_hd/hakimi_star_folio.png")
const GUARD := preload("res://gemini_silent/vfx_hd/vfx_hd_03_star_prism_shield.png")
const LAMP := Rect2(26,833,387,387)
const ICE := Rect2(444,833,367,387)
const PAGE := Rect2(865,831,348,370)
const HONEY := Color("ffd185")
const MILK := Color("fff1cf")
const LILAC := Color("b89aef")
const POOL := Color("6addd5")
const BLUE := Color("91bdff")
const SNOW := Color("d7ffff")
const INK := Color("453874")

static func paint(c:Node2D, key:String, t:float, dur:float, tier:int, reach:float, guarded_at:float=-1.0) -> void:
	if tier <= 0 or dur <= 0.0 or t <= 0.0 or t >= dur or reach < 530.0:
		return
	# Do not mirror here. The owner already follows the player's facing.
	var w := minf(reach,1800.0)
	var z := clampf(w/1260.0,0.55,1.0)
	var u := t/dur
	match key:
		"sidestep":
			_side(c,u+2.1*u*pow(1.-u,3.),tier,minf(w,1640.),z)
		"anticipate":
			_fork(c,u+.84*u*(1.-u)*(1.-u),tier,minf(w,1220.),z)
		"escape_plan":
			_escape(c,u,tier,minf(w,1160.),z,guarded_at/dur)

static func _gate(u:float, a:float, b:float, x:float, y:float) -> float:
	return smoothstep(a,b,u)*(1.0-smoothstep(x,y,u))

static func _stamp(c:Node2D, src:Rect2, p:Vector2, span:Vector2, tilt:float, a:float, ink:=Color.WHITE) -> void:
	if a < .004:return
	c.draw_set_transform(p,tilt)
	c.draw_texture_rect_region(FOLIO,Rect2(-span*.5,span),src,Color(ink,a))
	c.draw_set_transform(Vector2.ZERO)

static func _star(c:Node2D, p:Vector2, d:float, tilt:float, a:float, cold:=false) -> void:
	_stamp(c,ICE if cold else LAMP,p,Vector2.ONE*d,tilt,a)

static func _bead(p:Vector2, q:Vector2, r:Vector2, s:Vector2, f:float) -> Vector2:
	return p.bezier_interpolate(q,r,s,clampf(f,0.,1.))

# Tapered veil with a soft dark underside and one moving light inside the fold.
# Keep the path continuous when the frame clock advances by a large step.
# All five-rail ribbons use the same topology. Packed arrays are read-only
# after construction, shared by all of the waves in this scene.
static var _rail_cache := {}
static func rails(n:int) -> PackedInt32Array:
	if _rail_cache.has(n):
		return _rail_cache[n]
	var ids := PackedInt32Array()
	ids.resize(n*24)
	for i in n:
		for h in 4:
			var k := 5*i+h
			var b := 24*i+6*h
			ids[b] = k
			ids[b+1] = k+1
			ids[b+2] = k+5
			ids[b+3] = k+1
			ids[b+4] = k+6
			ids[b+5] = k+5
	if n <= 48:
		_rail_cache[n] = ids
	return ids

static func _silk(c:Node2D,p:Vector2,q:Vector2,r:Vector2,s:Vector2,half:float,a:float,ink:Color,light:Color,head:float,n:int) -> void:
	if a<.006 or head<.01:return
	var xy:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=rails(n)
	xy.resize((n+1)*5)
	colors.resize((n+1)*5)
	for i in n+1:
		var f:=float(i)/n
		var x:=f*minf(head,1.)
		var crest:=exp(-39.*(x-head+.135)*(x-head+.135))
		var fade:=maxf(0.,sin(PI*f))
		var v:=_bead(p,q,r,s,x)
		var d:=(q-p).lerp(r-q,x).lerp((r-q).lerp(s-r,x),x).normalized().orthogonal()
		var width:=d*(half*(.15+.85*sqrt(fade))*(1.+.34*crest))
		var j:=5*i
		xy[j]=v-width
		xy[j+1]=v-width*.29
		xy[j+2]=v
		xy[j+3]=v+width*.12
		xy[j+4]=v+width
		var alpha:=a*sqrt(fade)
		colors[j]=Color(INK,0.)
		colors[j+1]=Color(ink,alpha*.54)
		colors[j+2]=Color(ink.lerp(light,.44+.56*crest),alpha*.93)
		colors[j+3]=Color(light,alpha*(.41+.51*crest))
		colors[j+4]=Color(ink,0.)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),indices,xy,colors)

# A cat's paw leaves a small pool of starlight. The toes point back towards her.
static func _paw(c:Node2D,p:Vector2,z:float,tilt:float,a:float,wet:float) -> void:
	if a<.006:return
	c.draw_set_transform(p,tilt,Vector2(z,z*.77))
	var pad:=HONEY.lerp(MILK,wet)
	c.draw_circle(Vector2(13.,0.),38.,Color(INK,.51*a),true,-1.,true)
	c.draw_circle(Vector2(21.,-13.),23.,Color(pad,.83*a),true,-1.,true)
	c.draw_circle(Vector2(21.,13.),23.,Color(pad,.83*a),true,-1.,true)
	c.draw_circle(Vector2(4.,0.),25.,Color(pad,.91*a),true,-1.,true)
	for j in 4:
		var theta:=.70*(j-1.5)
		var toe:=Vector2(5.-cos(theta)*57.,sin(theta)*55.)
		c.draw_circle(toe,13.5,Color(pad,.88*a),true,-1.,true)
		c.draw_circle(toe-Vector2(3.,3.),6.,Color(MILK,a),true,-1.,true)
	c.draw_set_transform(Vector2.ZERO)

static func _side(c:Node2D,u:float,tier:int,w:float,z:float) -> void:
	var n:=18 if tier>1 else 11
	var floor_y:=-112.*z
	# The instep leaves a pool of reflected light, then the gold lifts away.
	var tide:=_gate(u,.002,.15,.55,.80)
	var source:=Vector2(.26*w,-86.*z)
	var edge:=Vector2(.905*w,-129.*z)
	_silk(c,source,Vector2(.47*w,-256.*z),Vector2(.62*w,-5.*z),edge,81.*z,.65*tide,INK,BLUE,smoothstep(.01,.254,u),n)
	var far:=Vector2(.844*w,floor_y-46.*z)
	var step:=Vector2(.33*w,floor_y-9.*z)
	var q:=Vector2(.657*w,42.*z)
	var r:=Vector2(.465*w,-238.*z)
	# Read from the outermost print back to the instep, not towards an enemy.
	var sweep:=smoothstep(.04,.54,u)
	_silk(c,far,q,r,step,46.*z,_gate(u,.045,.19,.52,.80)*.71,LILAC,HONEY,sweep,n)
	for i in 3:
		var f:=.075+.433*i
		var p:=_bead(far,q,r,step,f)+Vector2(0.,z*(24. if i==1 else -23.))
		var age:=u-.061-.136*i
		var appear:=_gate(age,.0,.093,.24,.50)
		if appear<.005:continue
		var ripple:=smoothstep(.0,.38,age)
		var radius:=(86.+128.*ripple)*z
		var bounce:=sin(PI*ripple)
		var lift:=Vector2(0.,-16.*bounce*z)
		_silk(c,p+Vector2(-radius,0.),p+Vector2(-radius,-radius*.43),p+Vector2(radius,-radius*.47),p+Vector2(radius,-2.),12.*z,appear*.81,BLUE,MILK,1.,n)
		_silk(c,p+Vector2(-radius,0.),p+Vector2(-radius,radius*.46),p+Vector2(radius,radius*.43),p+Vector2(radius,0.),17.*z,appear*.85,LILAC,HONEY,1.,n)
		# The heel and toes break the surface at separate times.
		for j in (4 if tier>1 else 2):
			var side:=1. if j%2 else -1.
			var h:=clampf((age-.017*j)*3.62,0.,1.)
			var splash:=sin(h*PI)
			var foot:= p+Vector2(side*46.,-1.)*z
			var drop:=foot+Vector2(side*(71.+17.*j)*h,-splash*(89.+j*19.))*z
			var tail:=foot.lerp(drop,.70)
			_silk(c,foot,tail+Vector2(-side*26.,16.)*z,tail,drop,10.*z,splash*appear*.85,BLUE,MILK,1.,6)
			_star(c,drop,(48.+20.*splash)*z,splash,appear*splash,j%2==1)
		_paw(c,p+lift,z*(1.04+.34*bounce),.36 if i==1 else -.39,appear,1.-ripple)
		if tier>1:
			_star(c,p+Vector2(-radius*.65,-radius*.26),45.*z+bounce*25.,age*2.,appear*.85)
	# Gather the light into a single gold star, then cradle it with two crescents.
	var a:=_gate(u,.225,.42,.846,.996)
	if a<.005:return
	var rise:=smoothstep(.251,.698,u)
	var center:=_bead(Vector2(.678*w,-108.*z),Vector2(.61*w,-423.*z),Vector2(.51*w,-528.*z),Vector2(.42*w,-398.*z),rise)
	center.y-=sin(PI*rise)*54.*z
	var size:=z*(136.+105.*rise+44.*sin(PI*rise))
	var curl:=smoothstep(.451,.779,u)
	_silk(c,Vector2(.83*w,-135.*z),Vector2(.76*w,-400.*z),Vector2(.55*w,-577.*z),center,43.*z,a*(1.-curl)*.73,HONEY,MILK,1.,n)
	for j in 2:
		var axis:=Vector2.RIGHT.rotated(.46+PI*j-.92*curl+.11*sin(9.*u))*size*.65
		var arch:=axis.orthogonal()*(.52+.83*curl)
		_silk(c,center-axis,center-axis+arch,center+axis+arch,center+axis,19.*z,curl*a,BLUE,HONEY,1.,n)
		_star(c,center+axis,52.*z,.35*u,curl*a,true)
	_star(c,center,size*(1.-curl*.46),-.55+1.03*rise,a*(1.-.6*curl))
	_paw(c,center,z*(.6+.72*curl),.99+.54*curl,a*curl,1.-curl)

# Two possible evasions appear together. The near path loses its compass
# points first. The high path curls back on itself, with no impact or projectile.
static func _fork(c:Node2D,u:float,tier:int,w:float,z:float) -> void:
	var n:=20 if tier>1 else 12
	var root:=Vector2(.225*w,-110.*z)
	var split:=Vector2(.394*w,-197.*z)
	var lead:=smoothstep(.014,.247,u)
	_silk(c,root,Vector2(.266*w,-180.*z),Vector2(.33*w,-84.*z),split,60.*z,_gate(u,.018,.124,.73,.971),LILAC,SNOW,lead,n)
	var choose:=smoothstep(.484,.701,u)
	for i in 2:
		var high:=i==1
		var a:=_gate(u,.089,.237,.794,.991) if high else _gate(u,.07,.209,.462,.703)
		if a<.006:continue
		var way:=smoothstep(.086,.467,u)
		if not high:way*=1.-.69*choose
		var q:=Vector2(.44*w,-639.*z) if high else Vector2(.55*w,-68.*z)
		var r:=Vector2(.642*w,-709.*z) if high else Vector2(.71*w,-128.*z)
		var end:=Vector2(.802*w,-535.*z) if high else Vector2(.812*w,-207.*z)
		var light:=SNOW.lerp(MILK,choose) if high else Color("ffdbef")
		var shade:=POOL if high else LILAC
		var wing:=Vector2(0.,(-53. if high else 48.)*z)
		_silk(c,split,q,r,end,z*(60.+18.*choose),a,shade,light,way,n)
		_silk(c,split,q+wing,r+wing*1.64,end,19.*z,a*.74,shade,light,way,n)
		var count:=6 if tier>1 else 4
		for j in count:
			var f:=(j+.66)/float(count)
			var visible:=smoothstep(f-.12,f+.025,way)*a
			if visible<.006:continue
			var seed:=_bead(split,q,r,end,f)
			var drift:=_bead(split,q+wing,r+wing*1.64,end,f)
			var dot:=seed.lerp(drift,.27+.33*sin(8.*f+9.*u))
			var flash:=exp(-42.*(f-1.+choose)*(f-1.+choose)) if high else .0
			_star(c,dot,(46.+41.*flash)*z,.41-f*.69,visible,high and flash<.35)
		# Rolled crescents held at the two possible landing points.
		var d:=_bead(split,q,r,end,way)
		var open:=smoothstep(.18,.54,way)
		var axis:=Vector2(74.,0.).rotated((-.27 if high else .29)+.45*choose)*z*open
		var normal:=axis.orthogonal()*(1.08+.33*choose)
		_silk(c,d-normal,d-normal+1.68*axis,d+normal+1.47*axis,d+normal,z*32.,a,shade,light,1.,n)
		_star(c,d,(158.+21.*choose)*z*open,.84*way-.44,a,high)
		# A cat-shaped constellation takes the high escape. Its reflection
		# takes the other path, fading first as the motion resolves.
		var shown:=smoothstep(.13,.39,u)*a
		if shown>.02:
			var place:=d+Vector2(-68.,-132. if high else 30.)*z
			_cat_map(c,place,z*(.67+.28*open),shown,high,u,n)
	# Selection travels home along the curve, settling at the fork.
	var tip:=_bead(split,Vector2(.44*w,-639.*z),Vector2(.642*w,-709.*z),Vector2(.802*w,-535.*z),1.-smoothstep(.46,.776,u))
	_star(c,tip,133.*z,u*.58,_gate(u,.46,.56,.758,.917))
	_star(c,split,(100.+48.*choose)*z,-.25,_gate(u,.112,.23,.824,.987),true)

# One physical ticket, twisting in a paper wake. It remains a ticket on a miss.
static func _escape(c:Node2D,u:float,tier:int,w:float,z:float,guard_time:float) -> void:
	var n:=18 if tier>1 else 11
	var a:=_gate(u,.025,.155,.815,.993)
	if a<.005:return
	var start:=Vector2(.276*w,-266.*z)
	var q:=Vector2(.443*w,-697.*z)
	var r:=Vector2(.875*w,-633.*z)
	var end:=Vector2(.733*w,-305.*z)
	var travel:=smoothstep(.028,.292,u)
	# On a delayed block, fold from the exact paper position at the callback.
	# Disappearing ink never jumps back to the unturned face of the ticket.
	var confirmed:=guard_time>=0. and u>=guard_time
	var seam:=maxf(.277,guard_time)
	var fold:=smoothstep(.587,.911,minf(u,seam) if confirmed else u)
	var offset:=Vector2(-.083*w,-102.*z)*fold
	var center:=_bead(start,q,r,end,travel)+offset
	var turn:=smoothstep(seam,seam+.092,u) if confirmed else 0.
	var home:=Vector2(.558*w,-293.*z)
	var slide:=smoothstep(seam,seam+.153,u) if confirmed else 0.
	if confirmed and u>seam:
		var pivot:=_bead(start,q,r,end,smoothstep(.028,.292,seam))+offset
		center=_bead(pivot,Vector2(.692*w,-222.*z),Vector2(.496*w,-219.*z),home,slide)
	var span:=_gate(u,.013,.167,.51,.806)
	var ribbon:=Vector2(0.,-95.*z*(.47+.53*sin(PI*travel)))
	_silk(c,start,q,r,end,66.*z,.78*span,LILAC,BLUE,travel,n)
	_silk(c,start,q+ribbon,r-ribbon*.36,end,21.*z,.86*span,LILAC,MILK,travel,n)
	# Unspooling stitches break away into asymmetric islands of starlight.
	var count:=10 if tier>1 else 6
	for i in count:
		var f:=(i+.32)/count
		var age:=travel-f
		if age<0.:continue
		var tear:=smoothstep(.43,.82,u)
		var p:=_bead(start,q,r,end,f)
		p+=Vector2(26.*sin(11.*i+u*3.),-45.*cos(i*3.4)-129.*tear)*z
		var size:=(47.+32.*sin(34.*f))*z
		_star(c,p,size,.68*f-u*.57,span*smoothstep(.0,.11,age),i%3==1)
	var angle:=-.74+1.03*travel+.28*sin(travel*TAU)
	var ink:=a*(1.-turn)
	var width:=(.24+.76*absf(cos(PI*travel)))*(1.-.78*turn)
	width*=1.-.79*fold
	var paper:=Vector2(213.*width,307.-79.*turn)*z
	var tail:=Vector2.DOWN.rotated(angle)
	var across:=tail.orthogonal()
	for i:float in [-1.,1.]:
		var lip:=center+(tail*paper.y*.26+across*paper.x*i*.23)
		var tab:=lip+tail*(127.*z)+across*(i*39.-68.*sin(12.*u))*z
		_silk(c,lip,lip+tail*71.*z,tab-tail*48.*z,tab,24.*z,ink,LILAC,HONEY,1.,n)
	_stamp(c,PAGE,center,paper,angle,ink)
	_star(c,center,(64.+45.*sin(PI*travel))*z,angle,ink*.86)
	if not confirmed or turn<=0.:return
	# A real positive block result converts the mark into the native prism seal.
	_silk(c,end,Vector2(.692*w,-222.*z),Vector2(.496*w,-219.*z),home,39.*z,turn*a,POOL,MILK,slide,n)
	var dims:=Vector2(433.*turn,359.+56.*turn)*z*(1.+.17*sin(PI*turn))
	c.draw_set_transform(center,.25*(1.-turn))
	c.draw_texture_rect(GUARD,Rect2(-dims*.5,dims),false,Color(1.,1.,1.,turn*a))
	c.draw_set_transform(Vector2.ZERO)
	_star(c,center,132.*z,-.16,a*sin(PI*turn))

# Swept ears and a curved tail join points on the chart. Two stances, one sky.
static func _cat_map(c:Node2D,p:Vector2,z:float,a:float,high:bool,u:float,n:int) -> void:
	var tilt:=-.31 if high else .14
	c.draw_set_transform(p,tilt,Vector2(z,z))
	var fur:=Color("75deff") if high else Color("f8b96d")
	var ink:=Color("6561ba") if high else Color("b65997")
	var lift:=sin(PI*smoothstep(.29,.74,u))
	var rump:=Vector2(-162.,4.-28.*lift)
	var fore:=Vector2(-39.,-6.)
	var ear:=Vector2(6.,-30.)
	var end:=Vector2(-294.,-38.-67.*lift)
	_silk(c,rump,Vector2(-227.,37.),Vector2(-248.,-150.),end,21.,a,ink,fur,1.,n)
	_silk(c,rump,Vector2(-145.,-32.),Vector2(-81.,-42.),fore,39.,a*.92,ink,fur,1.,n)
	var outline:=PackedVector2Array([rump,Vector2(-115.,-30.-16.*lift),fore,Vector2(-53.,-58.),Vector2(-22.,-39.),ear,Vector2(3.,-2.),Vector2(-25.,17.),fore])
	for j in 2:
		var knee:=Vector2(-177.+j*43.,41.+19.*j)
		var paw:=Vector2(-218.+j*92.,54.+26.*j)
		var claw:=Vector2(68.-j*38.,17.+39.*j)
		_silk(c,rump,knee,knee,paw,14.,a,ink,fur,1.,7)
		_silk(c,fore,Vector2(-19.,32.),claw+Vector2(-30.,9.),claw,12.,a,ink,fur,1.,7)
		c.draw_circle(claw,8.,Color(MILK,a))
	c.draw_polyline(outline,Color(fur,a*.83),8.,true)
	for pt in [rump,fore,ear,end,outline[1],outline[3]]:
		c.draw_circle(pt,14.,Color(fur,a*.37))
		c.draw_circle(pt,7.,Color(MILK,a))
	c.draw_set_transform(Vector2.ZERO)

extends RefCounted
## Five single-target gestures. Every position is in the stage's local space.
## The marks are visual only. Damage, block and status displays stay native.
const Metal := preload("res://gemini_silent/scripts/hakimi_blade_scenes.gd")
const INK := Color("241b4e")
const PLUM := Color("723776")
const MOON := Color("a6faff")
const SNOW := Color("fffce7")
const BLUE := Color("4a80c3")
const JADE := Color("32c4bc")
const HONEY := Color("ffa852")
const ROSE := Color("e86588")
const LILAC := Color("cdacff")

# Each curved brush stroke has a soft shadow, a broad lit belly, a brushed
# highlight and a feathered outer edge. Reuse topology for every cast.
static var _large := Metal._grid(18,7)
static var _small := Metal._grid(10,7)
static var _round := Metal._grid(24,5)

static func _brush(c:Node2D, p:Vector2, q:Vector2, r:Vector2, s:Vector2, width:float, dark:Color, dye:Color, light:Color, a:float, n:int, bias:float=0.) -> void:
	if a < .008: return
	var xy := PackedVector2Array()
	var colors := PackedColorArray()
	xy.resize(7*(n+1))
	colors.resize(7*(n+1))
	var d1 := q-p
	var d2 := r-q
	var d3 := s-r
	for i in n+1:
		var t := float(i)/n
		var v := maxf(0.,sin(PI*t))
		var mid := p.bezier_interpolate(q,r,s,t)
		var axis := d1.lerp(d2,t).lerp(d2.lerp(d3,t),t).normalized().orthogonal()
		var span := axis*width*sqrt(v)*(1.+bias*(t*2.-1.))
		var w := a*minf(v*4.,1.)
		var j := i*7
		xy[j]=mid-span*1.44
		xy[j+1]=mid-span*.86
		xy[j+2]=mid-span*.32
		xy[j+3]=mid+span*.19
		xy[j+4]=mid+span*(.46+.14*v)
		xy[j+5]=mid+span*.82
		xy[j+6]=mid+span*1.14
		colors[j]=Color(dark,0.)
		colors[j+1]=Color(dark,w*.66)
		colors[j+2]=Color(dark.lerp(dye,.78),w)
		colors[j+3]=Color(dye.lerp(light,v*.32),w)
		colors[j+4]=Color(light,w)
		colors[j+5]=Color(dye,w*.85)
		colors[j+6]=Color(dye,0.)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_large if n==18 else _small,xy,colors)

# The specular spot sits above and to the left of the centre of a raised
# form, not on the contour. The rings share a centre even when squashed.
static func _dome(c:Node2D, p:Vector2, radii:Vector2, angle:float, base:Color, color:Color, gleam:Color, a:float) -> void:
	if a < .006: return
	var vs := PackedVector2Array()
	var col := PackedColorArray()
	vs.resize(125)
	col.resize(125)
	var axis := Vector2.from_angle(angle)
	var normal := Vector2(-axis.y,axis.x)
	var hot := -axis*radii.x*.14-normal*radii.y*.39
	for i in 25:
		var ray := Vector2.from_angle(i*(TAU/24.))
		var d := axis*(radii.x*ray.x)+normal*(radii.y*ray.y)
		var k := i*5
		vs[k]=p+hot
		vs[k+1]=p+hot*.8+d*.22
		vs[k+2]=p+hot*.25+d*.66
		vs[k+3]=p+d*.94
		vs[k+4]=p+d*1.09
		col[k]=Color(gleam,a)
		col[k+1]=Color(color.lerp(gleam,.43),a)
		col[k+2]=Color(color,a)
		col[k+3]=Color(base,a*.9)
		col[k+4]=Color(base,0.)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_round,vs,col)

static func _flare(c:Node2D,p:Vector2,size:float,alpha:float,cold:bool=true) -> void:
	if alpha > .01:
		var span := Vector2.ONE*size
		c.draw_texture_rect_region(Metal.GLINT,Rect2(p-span*.5,span),Metal.MOON if cold else Metal.SUN,Color(1.,1.,1.,alpha))

static func paint(c:Node2D,key:String,t:float,dur:float,tier:int,targets:Array[Vector2]) -> void:
	if tier < 1 or targets.is_empty() or not is_finite(t) or t <= 0. or t >= dur or t >= .79: return
	var at := targets[0]
	if not at.is_finite() or at.is_zero_approx(): return
	# Reflect the artwork about the owner, including the blade bevel.
	# Scale overlapping melee at point-blank distance; keep true anchor.
	var hand := Vector2(minf(310.,absf(at.x)*.28),-375.)
	var scale := clampf(absf(at.x)/1020.,.36,1.)
	var side := -1. if at.x < 0. else 1.
	c.draw_set_transform(at,0.,Vector2(side*scale,scale))
	var lead := (hand-Vector2(absf(at.x),at.y))/scale
	var n := 18 if tier >= 2 else 10
	match key:
		"slice": _slice(c,t,n)
		"dash": _dash(c,t,n,lead)
		"pounce": _pounce(c,t,n)
		"suppress": _press(c,t,n)
		"assassinate": _eclipse(c,t,n)
	c.draw_set_transform(Vector2.ZERO)

# A single edge cuts up and out of the screen. The luminous belly and
# thin wake share one line of action and peel away after the incision.
static func _slice(c:Node2D,t:float,n:int) -> void:
	var u := smoothstep(.022,.248,t)
	var fade := smoothstep(.008,.095,t)*(1.-smoothstep(.31,.58,t))
	if fade <= .004: return
	var drift := smoothstep(.23,.55,t)
	var start := Vector2(-733.+386.*drift,39.-82.*drift)
	var end := Vector2(-388.+980.*u,-55.-544.*u-184.*drift)
	var ctrl := Vector2(-270.,252.-186.*u)
	var bow := Vector2(-60.+546.*u,59.-65.*u)
	_brush(c,start,ctrl,bow,end,162.-80.*drift,INK,BLUE,MOON,.77*fade,n,.12)
	_brush(c,start,ctrl+Vector2(0.,30.),bow+Vector2(0.,47.),end,72.-49.*drift,BLUE,MOON,SNOW,fade,n,.34)
	var tail := end.lerp(bow,.45)
	_brush(c,start+Vector2(0.,-76.),ctrl-Vector2(14.,26.),bow-Vector2(38.,167.),tail,29.,INK,JADE,MOON,fade*.85,n)
	_flare(c,start.bezier_interpolate(ctrl,bow,end,.45+.38*u),349.,.9*fade)
	for i in (5 if n==18 else 3):
		var f := smoothstep(.11+i*.023,.53,t)
		var p := Vector2(67.+i*42.+139.*f,23.-i*47.-267.*f)
		_brush(c,p,p+Vector2(5.,-18.),p+Vector2(30.,-31.),p+Vector2(26.,-83.),17.,BLUE,MOON,SNOW,fade*4.*f*(1.-f),10)

# The guard sweeps forward before the strike. Long pinions stream
# behind the shield, leaving the actor and the HUD outside the sweep.
static func _dash(c:Node2D,t:float,n:int,lead:Vector2) -> void:
	var drive := smoothstep(.055,.321,t)
	var rebound := smoothstep(.332,.64,t)
	var a := smoothstep(.006,.079,t)*(1.-smoothstep(.37,.66,t))
	if a < .01:return
	var center := lead.lerp(Vector2(-166.,-127.),drive)+Vector2(-60.*rebound,-163.*sin(PI*drive))
	var span := .69+.54*drive-.15*rebound
	var trail := minf(1340.,maxf(80.,center.x-lead.x+109.))
	for i in (4 if n==18 else 3):
		var f := i/3.
		var root := center+Vector2(-45.,-143.+230.*f)
		var tip := root+Vector2(-trail*(1.-.34*f),-220.+421.*f+122.*sin(t*10.+f*2.))
		_brush(c,tip,tip+Vector2(280.,171.-275.*f),root+Vector2(-240.,-134.+277.*f),root,93.-28.*f,PLUM,HONEY.lerp(ROSE,.57*f),SNOW,a*drive,n,.45)
	var crown := center+Vector2(-42.,-374.)*span
	var foot := center+Vector2(-160.,299.)*span
	var nose := center+Vector2(342.,-27.)*span
	_brush(c,foot,foot+Vector2(296.,-140.)*span,nose+Vector2(-128.,-152.)*span,crown,196.*span,INK,BLUE,MOON,a,n)
	_brush(c,crown,crown+Vector2(343.,127.)*span,nose,foot,69.*span,PLUM,HONEY,SNOW,a,n)
	_brush(c,crown,center+Vector2(-83.,-180.),center+Vector2(15.,60.),foot,43.*span,INK,MOON,SNOW,a,n)
	_flare(c,center+Vector2(105.,-37.),414.*span,a,false)
	_flare(c,nose-Vector2(82.,23.),525.,a*drive)

# A high pouncing arc ends in a soft paw print. The three slanting
# claw trails shear away together, never marking three separate hits.
static func _pounce(c:Node2D,t:float,n:int) -> void:
	var u := smoothstep(.005,.175,t)
	var lift := smoothstep(.21,.56,t)
	var a := smoothstep(.0,.061,t)*(1.-smoothstep(.317,.554,t))
	if a <= .008: return
	var p := Vector2(520.-163.*u-14.*lift,-563.+301.*u+95.*lift)
	var k := .95+.16*u-.20*lift
	_brush(c,p+Vector2(420.,-553.),p+Vector2(150.,-420.),p+Vector2(130.,-351.),p,199.,INK,PLUM,LILAC,a*.7,n)
	_dome(c,p,Vector2(221.,179.)*k,-.39,INK,PLUM,LILAC,a)
	_dome(c,p+Vector2(-6.,4.),Vector2(146.,108.)*k,-.28,PLUM,ROSE,Color("ffedcd"),a)
	for i in 4:
		var z := (i-1.5)/1.5
		var at := p+Vector2(z*241.,-270.+119.*z*z).rotated(.31)*k
		var size := Vector2(80.,109.)*(1.-.13*absf(z))*k
		_dome(c,at,size,.24+.61*z,INK,PLUM,LILAC,a)
		_dome(c,at+Vector2(0.,-13.),size*.64,.24+.61*z,PLUM,ROSE,SNOW,a)
	for i in 3:
		var x := i-1.
		var v := smoothstep(.035,.187,t)
		var heel := p+Vector2(69.+155.*x,-96.+61.*x)
		var tip := p+Vector2(-63.-(322.-74.*x)*v+98.*x,-99.+(394.+62.*x)*v)
		_brush(c,heel,heel+Vector2(26.,148.),tip-Vector2(-182.,69.),tip,61.,PLUM,Color("ffa3ab"),SNOW,a*v,n,-.49)
	_flare(c,p+Vector2(-283.,194.),216.,a*u,false)

# A heavy, wide mallet with a trailing handle. Its striking face
# levels out at the bottom. Flat pressure ripples follow contact.
static func _press(c:Node2D,t:float,n:int) -> void:
	var fall := smoothstep(.033,.29,t)
	var release := smoothstep(.302,.65,t)
	var a := smoothstep(.0,.095,t)*(1.-smoothstep(.365,.67,t))
	if a <= .006:return
	var p := Vector2(257.-257.*fall,-678.+579.*fall-110.*release)
	var tilt := .65*(1.-fall)-.16*release
	var x := Vector2.from_angle(tilt)
	var y := -x.orthogonal()
	var grip := p+x*744.-y*387.
	var gold := Color("d99957")
	var dusk := Color("39347b")
	var under := p-y*130.
	_brush(c,p-y*172.,p+x*138.-y*217.,grip-x*130.,grip,73.,INK,BLUE,MOON,a,n)
	for j in 4:
		var q := grip.lerp(p-y*172.,.053+.080*j)
		_brush(c,q-x*42.-y*74.,q+x*12.-y*47.,q+x*18.+y*51.,q+x*28.+y*80.,21.,PLUM,gold,SNOW,a,10)
	_dome(c,grip,Vector2(56.,86.),tilt-.29,dusk,gold,SNOW,a)
	# A stylized forged head. The layered cheeks curve into the wider plate.
	_brush(c,under-x*433.,under-x*300.-y*25.,under+x*251.-y*25.,under+x*429.,222.,INK,BLUE,MOON,a,n)
	for v:float in [-1.,1.]:
		var side := x*v
		var head := under+side*276.
		_brush(c,head-y*166.,head-y*80.-side*54.,head+y*67.-side*60.,head+y*201.,50.,PLUM,gold,SNOW,a,n)
		_brush(c,p-y*301.+side*402.,p-y*224.+side*215.,p-y*125.+side*164.,p-y*31.,43.,INK,MOON,SNOW,a,10)
		var ripple := p+y*98.
		var tip := ripple+side*(324.+486.*release)-y*125.*release
		_brush(c,ripple,ripple+side*357.-y*50.,tip-side*125.+y*23.,tip,64.,BLUE,MOON,SNOW,a*fall,n)
	_brush(c,p-x*495.+y*39.,p-x*318.+y*49.,p+x*296.+y*49.,p+x*473.+y*39.,77.,PLUM,gold,SNOW,a,n)
	_flare(c,p-y*112.,260.,a,false)
	_flare(c,p+y*78.,394.,a*fall)

# A rose-coloured eclipse breaks in two around a descending stiletto.
static func _eclipse(c:Node2D,t:float,n:int) -> void:
	var f := smoothstep(.007,.172,t)
	var spread := smoothstep(.145,.47,t)
	var a := smoothstep(.0,.063,t)*(1.-smoothstep(.313,.62,t))
	if a < .005: return
	var mid := Vector2(43.,-85.)
	_dome(c,mid,Vector2(344.,307.)*(1.-.57*spread),0.,PLUM,INK,PLUM,.87*a)
	var tilt := .93
	for sign_x:float in [-1.,1.]:
		var origin := mid+Vector2(sign_x*(30.+214.*spread),sign_x*47.*spread)
		var top := origin+Vector2(0.,-398.).rotated(tilt)
		var end := origin+Vector2(0.,335.).rotated(tilt)
		var q := top+Vector2(446.*sign_x,85.).rotated(tilt)
		var r := end+Vector2(468.*sign_x,-148.).rotated(tilt)
		_brush(c,top,q,r,end,106.,INK,Color("ac2358"),Color("ff9a79"),a*(.43 if sign_x>0. else .92),n,sign_x*.34)
		for j in (3 if n==18 else 2):
			var s := .31+.22*j
			var at := top.bezier_interpolate(q,r,end,s)
			var to := at+Vector2(sign_x*(87.+85.*spread),138.*(j-1.)).rotated(tilt)
			_brush(c,at,at+Vector2(12.,47.),to+Vector2(-43.*sign_x,-19.),to,36.,PLUM,ROSE,SNOW,a*spread,10)
	var axis := Vector2.DOWN.rotated(tilt)
	var tip := mid+axis*(-206.+328.*f+160.*spread)
	var hilt := tip-axis*1112.
	_brush(c,hilt,hilt+axis*275.,tip-axis*359.,tip,126.,INK,ROSE,SNOW,a,n,-.48)
	_brush(c,hilt,hilt+axis*459.,tip-axis*260.,tip,61.,Color("d697c0"),Color("ffe1cf"),SNOW,a,n,-.27)
	var bevel := axis.orthogonal()*49.
	_brush(c,hilt+axis*260.,hilt+axis*321.+bevel,tip-axis*296.+bevel,tip,27.,INK,ROSE,Color("ffe4d6"),a,n,-.36)
	var guard := hilt+axis*256.
	var cross := axis.orthogonal()
	_brush(c,guard-cross*253.+axis*58.,guard-cross*155.-axis*108.,guard+cross*181.-axis*72.,guard+cross*243.+axis*72.,59.,PLUM,HONEY,SNOW,a,n)
	_dome(c,guard,Vector2(65.,82.),tilt,PLUM,ROSE,SNOW,a)
	_flare(c,guard,248.,a,false)
	_flare(c,mid,383.,a*(1.-spread),false)

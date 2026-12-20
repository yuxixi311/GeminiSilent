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

# Each profile is opaque up to the last screen pixel. Keep the reflected
# light inside the silhouette, where it describes the turning surface.
static var _large := Metal._grid(18,7)
static var _small := Metal._grid(10,7)
static var _round := Metal._grid(24,5)
static var _facet_grid := Metal._grid(5,9)

static func _pixel(c:Node2D) -> float:
	return clampf(1./maxf(.001,c.get_screen_transform().x.length()),.35,12.)

static func _brush(c:Node2D, p:Vector2, q:Vector2, r:Vector2, s:Vector2, width:float, dark:Color, dye:Color, light:Color, a:float, n:int, bias:float=0.) -> void:
	if a < .008: return
	var xy := PackedVector2Array()
	var colors := PackedColorArray()
	xy.resize(7*(n+1))
	colors.resize(7*(n+1))
	var d1 := q-p
	var d2 := r-q
	var d3 := s-r
	var aa := _pixel(c)*.5
	var shade := dark.lerp(dye,.51)
	var reflected := dye.lerp(light,.19)
	for i in n+1:
		var t := float(i)/n
		var v := maxf(0.,sin(PI*t))
		var mid := p.bezier_interpolate(q,r,s,t)
		var axis := d1.lerp(d2,t).lerp(d2.lerp(d3,t),t).normalized().orthogonal()
		var radius := width*sqrt(v)*(1.+bias*(t*2.-1.))
		var lip := minf(aa,radius*.32)
		var span := axis*radius
		var w := a*minf(1.,radius/maxf(aa,.01))
		var j := i*7
		xy[j]=mid-axis*(radius+lip)
		xy[j+1]=mid-axis*(radius-lip)
		xy[j+2]=mid-span*.32
		xy[j+3]=mid+span*.19
		xy[j+4]=mid+span*(.46+.14*v)
		xy[j+5]=mid+axis*(radius-lip)
		xy[j+6]=mid+axis*(radius+lip)
		colors[j]=Color(dark,0.)
		colors[j+1]=Color(dark,w)
		colors[j+2]=Color(shade.lerp(dye,.49*v),w)
		colors[j+3]=Color(reflected,w)
		colors[j+4]=Color(dye.lerp(light,.31+.58*v),w)
		colors[j+5]=Color(shade,w)
		colors[j+6]=Color(shade,0.)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_large if n==18 else _small,xy,colors)

# The specular spot sits above and to the left of the centre of a raised
# form, not on the contour. The rings share a centre even when squashed.
static func _dome(c:Node2D, p:Vector2, radii:Vector2, angle:float, base:Color, color:Color, gleam:Color, a:float, pad:float=0.) -> void:
	if a < .006: return
	var vs := PackedVector2Array()
	var col := PackedColorArray()
	vs.resize(125)
	col.resize(125)
	var axis := Vector2.from_angle(angle)
	var normal := Vector2(-axis.y,axis.x)
	var hot := -axis*radii.x*.14-normal*radii.y*.39
	var aa := _pixel(c)*.5
	for i in 25:
		var ray := Vector2.from_angle(i*(TAU/24.))
		var d := axis*(radii.x*ray.x)+normal*(radii.y*ray.y)
		if pad>0.:
			d *= 1.+pad*(.115*sin(3.*i*TAU/24.)-.052*cos(6.*i*TAU/24.))
		var lip := (axis*(ray.x/radii.x)+normal*(ray.y/radii.y)).normalized()*aa
		var k := i*5
		vs[k]=p+hot
		vs[k+1]=p+hot*.8+d*.22
		vs[k+2]=p+hot*.25+d*.66
		vs[k+3]=p+d-lip
		vs[k+4]=p+d+lip
		col[k]=Color(gleam,a)
		col[k+1]=Color(color.lerp(gleam,.43),a)
		col[k+2]=Color(color,a)
		col[k+3]=Color(base.lerp(color,.18),a)
		col[k+4]=Color(base,0.)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_round,vs,col)

static func _flare(c:Node2D,p:Vector2,size:float,alpha:float,cold:bool=true) -> void:
	if alpha > .01:
		var span := Vector2.ONE*size*.63
		c.draw_texture_rect_region(Metal.GLINT,Rect2(p-span*.5,span),Metal.MOON if cold else Metal.SUN,Color(1.,1.,1.,alpha*.72))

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
	var count := 6 if n==18 else 4
	for i in count:
		var f := float(i)/(count-1)
		var curl := sin(PI*f)
		var root := center+Vector2(-35.-81.*curl,-166.+312.*f)
		var length_k := trail*(.96-.48*f+.09*sin(5.3*f))
		var tip := root+Vector2(-length_k,(-270.+442.*f+102.*sin(t*10.+f*2.))*drive)
		var bend := tip+Vector2(length_k*.39,(222.-321.*f)*drive)
		var stem := root+Vector2(-length_k*.23,(-133.+167.*f+62.*curl)*drive)
		var width := 91.+25.*curl-37.*f
		var tint := Color("e79a59").lerp(Color("be6078"),f)
		var plume := a*drive
		_brush(c,tip,bend,stem,root,width,Color("502a54"),tint,Color("ffdb99"),plume,n,.24)
		# Stagger the overlapping coverts along the pinion, away from the face.
		var barb := tip.lerp(bend,.84)+Vector2(33.,-61.*drive)
		_brush(c,barb,bend+Vector2(64.,-89.*drive),stem+Vector2(33.,-51.*drive),root,width*.53,PLUM,tint,SNOW,plume*.84,10,.32)
		if i<3 and n==18:
			_brush(c,tip.lerp(bend,.16),bend,stem,root,14.,tint,Color("ffdc98"),SNOW,plume*.72,10)
	var crown := center+Vector2(-42.,-374.)*span
	var foot := center+Vector2(-160.,299.)*span
	var nose := center+Vector2(342.,-27.)*span
	_brush(c,foot,foot+Vector2(296.,-140.)*span,nose+Vector2(-128.,-152.)*span,crown,196.*span,INK,BLUE,MOON,a,n)
	_brush(c,crown,crown+Vector2(343.,127.)*span,nose,foot,69.*span,PLUM,HONEY,SNOW,a,n)
	_brush(c,crown,center+Vector2(-83.,-180.),center+Vector2(15.,60.),foot,43.*span,INK,MOON,SNOW,a,n)
	_flare(c,center+Vector2(105.,-37.),414.*span,a,false)
	_flare(c,nose-Vector2(82.,23.),525.,a*drive)

# The heel rolls into the landing and the four toes splay in sequence.
# Rest the pad beside the damage column. Only the rake crosses the target.
static func _pounce(c:Node2D,t:float,n:int) -> void:
	var u := smoothstep(.005,.175,t)
	var lift := smoothstep(.21,.56,t)
	var a := smoothstep(.0,.061,t)*(1.-smoothstep(.317,.554,t))
	if a <= .008: return
	var squash := smoothstep(.105,.185,t)*(1.-smoothstep(.194,.29,t))
	var spring := sin(PI*smoothstep(.193,.342,t))
	var reach := smoothstep(.013,.132,t)*(1.-smoothstep(.218,.435,t))
	var roll := .46-.28*u+.13*lift-.09*spring
	var p := Vector2(568.-222.*u+31.*lift,-603.+387.*u+39.*squash-53.*spring-131.*lift)
	var sx := .92+.13*u+.12*squash-.055*spring
	var sy := (1.+.16*(1.-u)-.21*squash+.10*spring)*(1.-.14*lift)
	var x := Vector2.from_angle(roll)*sx
	var y := Vector2(-sin(roll),cos(roll))*sy
	var fur := Color("5f416f")
	var suede := Color("a04769")
	var coral := Color("f28d99")
	var warm := Color("ffdfbd")
	_brush(c,p+Vector2(408.,-497.),p+x*178.-y*384.,p+x*103.-y*229.,p,161.,INK,fur,LILAC,a*.41,n,.46)
	for i in 3:
		var f := i-1.
		var heel := p+x*(67.+128.*f)-y*(43.-59.*f)
		var tip := p+Vector2(-105.-(503.-58.*f)*reach+118.*f,52.+(178.+22.*f)*reach)
		tip = tip.lerp(Vector2(-45.+107.*f,22.+55.*f),reach)
		_brush(c,heel,heel+y*173.,tip+x*183.-y*47.,tip,53.-8.*absf(f),suede,Color("f5a7a2"),SNOW,a*reach,n,-.47)
	_dome(c,p,Vector2(233.*sx,174.*sy),roll,INK,fur,Color("b494cc"),a,.31)
	for i in 4:
		var z := (i-1.5)/1.5
		var pad := smoothstep(.118+.011*i,.174+.011*i,t)*(1.-smoothstep(.213,.311,t))
		var toe := p+x*z*(213.+16.*pad)-y*(245.-103.*z*z+19.*sin(3.6*i)-21.*pad)
		var angle := roll+z*(.38+.23*pad)
		var size := Vector2((81.+10.*pad)*sx,(108.-19.*pad)*sy)*(1.-.14*absf(z))
		var claw := Vector2(sin(angle),-cos(angle))
		var tip := toe+claw*(size.y+89.*reach)+Vector2(-38.*reach,9.)
		_brush(c,toe,toe+claw*85.,tip+Vector2(37.,22.),tip,28.,fur,Color("e3c8ba"),SNOW,a*reach,10,-.56)
		_dome(c,toe,size,angle,INK,fur,Color("ceabc7"),a)
		_dome(c,toe+claw*10.,size*Vector2(.69,.68),angle,suede,coral,warm,a)
		_dome(c,toe+claw*31.-x*14.,size*Vector2(.21,.13),angle,coral,warm,SNOW,a*.68)
	_dome(c,p+y*9.,Vector2((151.+18.*squash)*sx,116.*sy),roll,suede,coral,warm,a,1.)
	_dome(c,p-x*39.-y*41.,Vector2(39.*sx,18.*sy),roll-.42,coral,warm,SNOW,a*.69)
	_flare(c,p+Vector2(-278.,132.),143.,a*squash,false)

# A forged bar has two chamfered ends, a rolled top bevel and a much
# darker underside. Interpolate the finish across the planes, not the air.
static func _forge(c:Node2D,p:Vector2,q:Vector2,h:float,bevel:float,dark:Color,body:Color,lit:Color,a:float) -> void:
	var axis := (q-p).normalized()
	var normal := -axis.orthogonal()
	var length_px := p.distance_to(q)
	var aa := minf(_pixel(c)*.5,h*.08)
	var cut := minf(bevel,minf(length_px*.33,h*.54))
	var run := PackedFloat32Array([-aa,aa,cut,length_px-cut,length_px-aa,length_px+aa])
	var vs := PackedVector2Array()
	var cc := PackedColorArray()
	vs.resize(54)
	cc.resize(54)
	for j:int in 6:
		var center := p+axis*run[j]
		var d := h if j==2 or j==3 else h-cut
		var end := j==0 or j==5
		var shade := .24 if j==1 else (.39 if j==4 else 0.)
		var metal := body.lerp(dark,shade)
		var high := lit.lerp(body,shade+.05)
		var base := dark.lerp(body,.12)
		var offset := PackedFloat32Array([-d-aa,-d+aa,-d*.72,-d*.57,-d*.33,d*.35,d*.71,d-aa,d+aa])
		var pigment := PackedColorArray([metal,metal,high,metal.lerp(high,.46),metal,metal.lerp(base,.36),base,metal,metal])
		for k:int in 9:
			vs[j*9+k]=center+normal*offset[k]
			cc[j*9+k]=Color(pigment[k],0. if end or k==0 or k==8 else a)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_facet_grid,vs,cc)

# Gold embossed on each cheek, leaving the central intent slot visible.
static func _stamp_star(c:Node2D,p:Vector2,x:Vector2,y:Vector2,a:float) -> void:
	for i in 4:
		var ray := x.rotated(i*PI*.5)
		var wing := -ray.orthogonal()
		var tip := p+ray*(69. if i%2==0 else 104.)
		_brush(c,p-ray*14.,p+ray*26.+wing*6.,tip-ray*37.,tip,27.,Color("84421f"),Color("f3b75f"),SNOW,a,10,-.54)
	_dome(c,p-y*4.,Vector2(28.,29.),0.,Color("763e26"),Color("e69d48"),SNOW,a)

static func _press(c:Node2D,t:float,n:int) -> void:
	var fall := smoothstep(.033,.338,t)
	var release := smoothstep(.374,.65,t)
	var a := smoothstep(.0,.095,t)*(1.-smoothstep(.365,.67,t))
	if a <= .006:return
	var p := Vector2(257.-257.*fall,-678.+579.*fall-110.*release)
	var tilt := .65*(1.-fall)-.16*release
	var x := Vector2.from_angle(tilt)
	var y := -x.orthogonal()
	var iron := Color("181834")
	var steel := Color("405381")
	var glint := Color("bfdde6")
	var bronze := Color("63352c")
	var gold := Color("d7964b")
	var sun := Color("ffdf98")
	var neck := p-y*196.+x*17.
	var grip := p+x*789.-y*610.
	var shaft := (grip-neck).normalized()
	var h := -shaft.orthogonal()
	_forge(c,neck,grip,61.,19.,iron,steel,glint,a)
	_forge(c,grip-shaft*338.,grip-shaft*31.,67.,16.,Color("311c39"),Color("6b364b"),Color("bc826d"),a)
	for j in 5:
		var wrap := grip-shaft*(53.+j*65.)
		_forge(c,wrap-h*65.-shaft*17.,wrap+h*65.+shaft*17.,10.,4.,bronze,gold,sun,a)
	_forge(c,grip-shaft*36.,grip+shaft*42.,82.,24.,bronze,gold,sun,a)
	_forge(c,neck,neck+shaft*304.,93.,32.,bronze,gold,sun,a)
	_forge(c,neck+shaft*96.,neck+shaft*231.,96.,23.,iron,steel,glint,a)
	# A broad shoe remains level at contact. The gold collars wrap the
	# narrower waist of the head, with steel showing between the castings.
	var cheek := p-y*172.
	_forge(c,cheek-x*392.,cheek+x*393.,177.,64.,iron,steel,glint,a)
	_forge(c,cheek-x*347.-y*164.,cheek+x*349.-y*164.,29.,15.,bronze,gold,sun,a)
	for side:float in [-1.,1.]:
		var band := cheek+x*side*329.
		_forge(c,band-y*183.,band+y*181.,64.,21.,bronze,gold,sun,a)
		_forge(c,band-y*137.,band+y*128.,37.,15.,iron,steel,glint,a)
		_stamp_star(c,cheek+x*side*201.,x,y,a)
		for k:float in [-1.,1.]:
			_dome(c,band+y*99.*k,Vector2(21.,21.),tilt,bronze,gold,sun,a)
		var ripple := p+y*98.
		var tip := ripple+x*side*(324.+486.*release)-y*125.*release
		_brush(c,ripple,ripple+x*side*357.-y*50.,tip-x*side*125.+y*23.,tip,49.,BLUE,MOON,SNOW,a*fall*(1.-release),n)
	_forge(c,p-x*431.-y*5.,p+x*431.-y*5.,51.,22.,bronze,gold,sun,a)
	_forge(c,p-x*460.+y*54.,p+x*460.+y*54.,47.,22.,iron,steel,glint,a)
	_flare(c,p-x*282.+y*77.,190.,a*fall*(1.-release))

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

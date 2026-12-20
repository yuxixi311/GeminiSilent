extends RefCounted
## Five single-target gestures. Every position is in the stage's local space.
## The marks are visual only. Damage, block and status displays stay native.
const Relics := preload("res://gemini_silent/scripts/hakimi_relics.gd")
const Metal := preload("res://gemini_silent/scripts/hakimi_blade_scenes.gd")
# Each profile is opaque up to the last screen pixel. Keep the reflected
# light inside the silhouette, where it describes the turning surface.
static var _large := Metal._grid(18,7)
static var _small := Metal._grid(10,7)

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
		"slice": _slice(c,t,at,side,scale)
		"dash": _dash(c,t,lead,at,side,scale)
		"pounce": _pounce(c,t,at,side,scale)
		"suppress": _press(c,t,n,at,side,scale)
		"assassinate": _eclipse(c,t,at,side,scale)
	c.draw_set_transform(Vector2.ZERO)

# Keep the broad side of the stroke in the central play area, even on
# the rightmost monster. No second ribbon behind the travelling edge.
static func _slice(c:Node2D,t:float,at:Vector2,side:float,scale:float) -> void:
	var u := smoothstep(.022,.246,t)
	var drift := smoothstep(.236,.56,t)
	var fade := smoothstep(.008,.095,t)*(1.-smoothstep(.304,.552,t))
	if fade <= .004: return
	var tip := Vector2((-569.+854.*u)*side,-41.-547.*u-214.*drift)
	var heel := Vector2((-1082.+693.*drift)*side,-83.-136.*drift)
	var edge := tip-heel
	var center := at+scale*(tip+heel)*.5
	c.draw_set_transform(Vector2.ZERO)
	Relics.streak(c,center,edge.length()*scale,(314.-128.*drift)*scale,edge.angle(),fade)
	_flare(c,center+edge*scale*.287+Vector2(0.,83.*scale),173.*scale,fade*.75)

# One long fletching streams from a curved, moving edge. The gold quill
# follows the leading edge, so the wing reads as one piece at game size.
static func _dash(c:Node2D,t:float,lead:Vector2,at:Vector2,side:float,scale:float) -> void:
	var drive := smoothstep(.055,.321,t)
	var rebound := smoothstep(.332,.64,t)
	var a := smoothstep(.006,.079,t)*(1.-smoothstep(.37,.66,t))
	if a < .01:return
	var center := lead.lerp(Vector2(-166.,-127.),drive)+Vector2(-60.*rebound,-163.*sin(PI*drive))
	var span := .69+.54*drive-.15*rebound
	var trail := clampf(center.x-lead.x+109.,81.,1280.)
	var edge := at+(center*Vector2(side,1.))*scale
	var angle := (-.25+.38*drive-.28*rebound)*side
	c.draw_set_transform(Vector2.ZERO)
	Relics.image(c,Relics.BRUSH,Rect2(2,38,409,191),edge,Vector2(trail,518.*span)*scale,
			angle+(PI if side<0. else 0.),a*drive,Vector2(.98,.5),Color(1.51,1.38,1.23))
	Relics.streak(c,edge,914.*span*scale,285.*span*scale,angle-PI*.5*side,a,1)
	_flare(c,edge+Vector2(side*106.,-62.)*scale,194.*scale,a*drive,false)

# Each dry-brush cut is drawn once. Stagger the tips within one rake.
# The streak art bends away from the chord, so shift its bounding-box
# centre by half the arc depth to keep the pointed end on the creature.
static func _pounce(c:Node2D,t:float,at:Vector2,side:float,scale:float) -> void:
	if t>=.63: return
	c.draw_set_transform(Vector2.ZERO)
	for i:int in 3:
		var delay := .016 if i==0 else (.006 if i==1 else .027)
		var front := smoothstep(delay,delay+.151,t)
		var back := smoothstep(.315+.014*i,.573+.018*i,t)
		var a := smoothstep(delay,delay+.053,t)*(1.-smoothstep(.367+.01*i,.585+.02*i,t))
		if a<.008 or front-back<.055: continue
		var start := Vector2(314.,-1072.) if i==0 else (Vector2(643.,-1142.) if i==1 else Vector2(821.,-877.))
		var end := Vector2(-415.,-142.) if i==0 else (Vector2(-218.,9.) if i==1 else Vector2(54.,63.))
		var axis := (end-start)*Vector2(side,1.)
		var chord := axis.length()*scale*(front-back)
		var height := chord*(.145 if i==0 else (.16 if i==1 else .139))
		var mid := start*Vector2(side,1.)+axis*((front+back)*.5)
		var center := at+mid*scale+axis.orthogonal().normalized()*(side*.43*height)
		Relics.streak(c,center,chord,height,axis.angle(),a*(1. if i==1 else .91),0 if i==1 else 1,false)

# A few flecks escape at the foot of the stamp. Airborne grains get one
# ballistic arc each, without a separate flash or a circular shockwave.
static func _grit(c:Node2D,t:float,n:int) -> void:
	if t<=.35 or t>=.638: return
	for i:int in (9 if n==18 else 5):
		var age := t-.35-.006*(i%4)
		var f := clampf(age/(.165+.025*(i%5)),0.,1.)
		var a := smoothstep(.0,.09,f)*(1.-smoothstep(.42,1.,f))
		if a<.01: continue
		var sign_x := -1. if i%2==0 else 1.
		var travel := 102.+57.*sin(i*4.1)
		var lift := 118.+67.*cos(i*3.7)
		var p := Vector2(sign_x*(334.+26.*(i%3)+travel*f),-91.-4.*lift*f*(1.-f)+53.*f)
		var tangent := Vector2(sign_x*travel,4.*lift*(2.*f-1.)+53.).normalized()
		var d := tangent*(22.+9.*sin(i*1.9))
		var gold := i%3!=0
		_brush(c,p-d,p-d*.3,p+d*.55,p+d,8.+4.*(i%2),Color("63474a"),
				Color("dfac68") if gold else Color("a795ad"),Color("ffe1a3") if gold else Color("ded4c9"),a*(.89 if gold else .52),10,-.26)

static func _press(c:Node2D,t:float,n:int,at:Vector2,side:float,scale:float) -> void:
	if t>=.683: return
	var a := smoothstep(.0,.076,t)*(1.-smoothstep(.447,.683,t))
	if a<.006: return
	# Brief suspension, accelerating descent, then a short, damped recoil.
	# The pivot is the bottom centre of the print. It stays on the target.
	var fall := clampf((t-.064)/.286,0.,1.)
	var travel := fall*fall*(.77+.23*fall)
	var lift := smoothstep(.0,.064,t)
	var bounce := sin(PI*clampf((t-.367)/.071,0.,1.))
	var release := smoothstep(.477,.683,t)
	var y := lerpf(-716.-49.*lift,-82.,travel)-29.*bounce-134.*release
	var angle := -.104*(1.-travel)+.013*bounce+.032*release
	var p := at+Vector2(0.,y*scale)
	_grit(c,t,n)
	# Supply stage coordinates to the texture helper. Its local transform
	# must not replace the caller's translation with the world origin.
	c.draw_set_transform(Vector2.ZERO)
	Relics.seal(c,p,860.*scale,angle*side,a)

# A rose stiletto parts the dark arc. The upper and lower edges peel
# away from the same point, leaving clear space around the blade.
static func _eclipse(c:Node2D,t:float,at:Vector2,side:float,scale:float) -> void:
	var f := smoothstep(.007,.172,t)
	var spread := smoothstep(.145,.47,t)
	var a := smoothstep(.0,.063,t)*(1.-smoothstep(.313,.62,t))
	if a < .005: return
	var mid := at+Vector2(side*36.,-85.)*scale
	var axis := Vector2(-.72*side,.694).normalized()
	var tip := mid+axis*(-206.+328.*f+160.*spread)*scale
	var length := 1470.*scale
	c.draw_set_transform(Vector2.ZERO)
	for half:float in [-1.,1.]:
		var pos := mid+axis.orthogonal()*half*scale*(124.+235.*spread)
		Relics.streak(c,pos,985.*scale,258.*scale,axis.angle()+(.0 if half<0. else PI),a*.92,2 if half<0. else 1)
	Relics.blade(c,tip-axis*(length*.5),axis.angle(),length,.37-f*.58,f,a,false)
	_flare(c,tip-axis*length*.71,171.*scale,a,false)

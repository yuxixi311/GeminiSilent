@static_unload
extends RefCounted
## These are gestures. Only a confirmed gain from this cast can fill the pool.
const PAGE := preload("res://gemini_silent/vfx_hd/hakimi_moonlit_atlas.png")
const Paint := preload("res://gemini_silent/scripts/hakimi_relics.gd")
const GLASS := Rect2(112,39,350,450)
const WAKE := preload("res://gemini_silent/vfx_hd/hakimi_dreamwake_atlas.png")
const BREAKER := Rect2(3,146,638,375)
const WISP := Rect2(1025,106,461,310)
const SHADE := Rect2(87,529,449,432)
const SEA := Rect2(608,513,407,452)
const CHIP := Rect2(1176,517,166,423)


# The optional last argument accepts verified poisoned foot positions in
# local canvas coordinates only. Never borrow the generic attack targets.
static func paint(c:Node2D,key:String,t:float,hand:Vector2,earned:float,poison_feet:Array[Vector2]=[]) -> void:
	if not is_finite(t) or t<=0. or t>1.27: return
	match key:
		"deflect": _parry(c,t,hand)
		"dodge_and_roll": _turn(c,t)
		"blur": _skip(c,t)
		"shadowmeld": _sink(c,t)
		"mirage": _water(c,t,earned,poison_feet)


# An incoming point of glass catches the mirror and departs above the hand.
static func _parry(c:Node2D,t:float,hand:Vector2) -> void:
	var show := smoothstep(.006,.146,t)
	var release := smoothstep(.254,.572,t)
	var a := show*(1.-release)
	if a<=.006:return
	# Hold the handle still through contact. The glass catches the
	# incoming shard edge-on, tips back and sends it above the caster.
	var strike := smoothstep(.17,.24,t)
	var spring := smoothstep(.245,.437,t)
	var kick := strike-spring
	var hilt := hand+Vector2(28.+54.*show-37.*kick,-19.+31.*kick)
	var span := 341.+282.*show-154.*release
	var angle := .04+.35*show-.28*kick+.49*spring
	var reach := Vector2(0.,-.51*span).rotated(angle)
	var touch := hilt+reach
	var wrist := Vector2(.5,.888)
	var width := (.37+.43*show-.21*kick)*span
	Paint.image(c,PAGE,GLASS,hilt,Vector2(width,span),angle,a,wrist)
	var inbound := clampf(t/.207,0.,1.)
	var outbound := clampf((t-.207)/.319,0.,1.)
	var at := touch+Vector2(990.,105.)*(1.-inbound)+Vector2(672.,-660.)*outbound
	var point := -1.46+smoothstep(.182,.244,t)*2.22
	Paint.image(c,PAGE,CHIP,at,Vector2(130.,354.),point,a)
	var flash := sin(PI*smoothstep(.154,.347,t))
	if flash>.001:
		Paint.streak(c,touch,485.*flash,57.*flash,-.80,a*flash)
		Paint.streak(c,touch.lerp(at,.5),touch.distance_to(at),39.,(at-touch).angle(),flash*.86,1)


const ECHO := preload("res://gemini_silent/vfx_hd/hakimi_four_motifs.png")
const SHELL := Rect2(5,665,623,560)
const FLOOD := preload("res://gemini_silent/vfx_hd/hakimi_weft.png")
const FOAM := Rect2(1029,495,489,470)
const SLICES := 16
static var _strips := PackedInt32Array()

# The feet stay fixed while the upper surface bends under the load. Use
# the original painted edges as the silhouette, also on the receding fold.
static func _bend(c:Node2D,tex:Texture2D,src:Rect2,foot:Vector2,size:Vector2,lean:float,bow:float,pinch:float,a:float,tint:=Color.WHITE) -> void:
	if a<.006 or size.y<1.:return
	if _strips.is_empty():
		_strips.resize(SLICES*6)
		for j in SLICES:
			var b := j*6
			var v := j*2
			_strips[b]=v
			_strips[b+1]=v+1
			_strips[b+2]=v+2
			_strips[b+3]=v+2
			_strips[b+4]=v+1
			_strips[b+5]=v+3
	var xy := PackedVector2Array()
	var uv := PackedVector2Array()
	xy.resize((SLICES+1)*2)
	uv.resize(xy.size())
	var source := src.position/tex.get_size()
	var extent := src.size/tex.get_size()
	for j in SLICES+1:
		var f := float(j)/SLICES
		var crest := sin(f*PI)
		var row := foot+Vector2(lean*(1.-f)+bow*crest,(f-1.)*size.y)
		var half := .5*size.x*(1.-pinch*crest)
		xy[2*j]=row-Vector2(half,0.)
		xy[2*j+1]=row+Vector2(half,0.)
		uv[2*j]=source+Vector2(0.,f*extent.y)
		uv[2*j+1]=uv[2*j]+Vector2(extent.x,0.)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_strips,xy,PackedColorArray([Color(tint,a)]),uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())


# Roll the crest from heel to leading toe. The wake stays at the first
# footfall; the delayed grant is a different turn and has no second hit here.
static func _turn(c:Node2D,t:float) -> void:
	var roll := smoothstep(.012,.346,t)
	var brake := smoothstep(.268,.502,t)
	var out := smoothstep(.405,.734,t)
	var a := smoothstep(.006,.092,t)*(1.-out)
	var trail := smoothstep(.046,.259,t)*(1.-smoothstep(.61,1.062,t))
	if trail>.006:
		var heel := Vector2(-123.-68.*brake,-42.)
		var wake := Vector2(334.+351.*brake+124.*out,185.-81.*out)
		Paint.image(c,FLOOD,FOAM,heel,wake,-.034,.83*trail,Vector2(.51,.72))
	if a<.006:return
	var boot := Vector2(-273.+553.*roll-71.*brake,-36.-19.*brake)
	var arc := sin(PI*roll)
	# Keep the contact low and broad. The leading lip rolls inward
	# across the sole rather than rising beside the face.
	var angle := -.035-.51*roll+.44*out
	var span := 618.+316.*arc+222.*roll-385.*out
	var height := 244.+289.*arc+242.*roll-195.*brake
	Paint.image(c,WAKE,BREAKER,boot,Vector2(span,height),angle,a,Vector2(.34+.105*brake,.805))
	var pressure := sin(PI*smoothstep(.19,.476,t))
	if pressure>.008:
		Paint.streak(c,boot+Vector2(75.,-9.),648.*pressure,86.,-.045,a*pressure)


# A single full-height guard held behind the retreating shoulder. After
# separation only the hem drifts. Never walk a miniature towards the enemy.
static func _skip(c:Node2D,t:float) -> void:
	var draw := smoothstep(.005,.225,t)
	var settle := smoothstep(.207,.367,t)
	var lift := smoothstep(.614,.964,t)
	var a := smoothstep(.016,.135,t)*(1.-lift)
	if a<.007:return
	var foot := Vector2(62.-233.*draw-43.*lift,-45.)
	var h := 605.+129.*draw-43.*settle-78.*lift
	var lean := -165.*draw+49.*settle
	var bow := -89.*sin(PI*draw)+33.*sin(PI*lift)
	_bend(c,ECHO,SHELL,foot,Vector2(1.09*h,h),lean,bow,.095*settle,.78*a)
	var drag := sin(PI*smoothstep(.014,.489,t))
	Paint.streak(c,foot+Vector2(76.,-11.),726.*drag,109.,-.035,.87*a*drag,2)


# One cast shadow folds down under both soles. The two reflected sides
# remain flat and unspent; there is no block gain on this cast.
static func _sink(c:Node2D,t:float) -> void:
	var fan := smoothstep(.0,.196,t)
	var sink := smoothstep(.184,.487,t)
	var draw := smoothstep(.405,.802,t)
	var a := smoothstep(.01,.118,t)*(1.-smoothstep(.659,.972,t))
	if a<.008:return
	var root := Vector2(15.,-13.)
	var width := 353.+503.*fan+142.*sink-393.*draw
	var depth := 261.+154.*fan-329.*sink
	_bend(c,PAGE,SHADE,root,Vector2(width,depth),-249.*fan*(1.-sink),-108.*fan*(1.-draw),.15-.22*sink,.92*a,Color("d2c2f7"))
	var edge := smoothstep(.106,.403,t)
	var ripple := sin(PI*smoothstep(.27,.835,t))
	if ripple>.02:
		Paint.streak(c,root+Vector2(-73.,-27.),width*ripple,61.,-.025,a*ripple*.87)
	for side in [-1.,1.]:
		var at := root+Vector2(side*(94.+152.*edge-132.*draw),-28.-25.*side)
		var size := Vector2(side*(323.+298.*edge-164.*draw),138.+92.*fan-97.*sink)
		Paint.image(c,Paint.PAPER,Paint.INK,at,size,.045*side,a*edge*.92,Vector2(.5,.69))


# A dry shore until a gain from this cast. Absent source data, let a
# low current enter from the open side without marking any creature.
static func _water(c:Node2D,t:float,earned:float,poison_feet:Array[Vector2]) -> void:
	var shore := smoothstep(.004,.155,t)*(1.-smoothstep(.315,.731,t))
	var p := Vector2(254.,-31.)
	Paint.image(c,PAGE,SEA,p,Vector2(802.*shore,79.),-.014,shore*.64)
	if not is_finite(earned) or earned<0. or t<=earned:return
	var dt := (t-earned)/maxf(.01,minf(1.,1.27-earned))
	var a := smoothstep(.0,.107,dt)*(1.-smoothstep(.56,.948,dt))
	if a<.006:return
	var collect := smoothstep(.0,.339,dt)
	var swell := smoothstep(.136,.468,dt)
	var fall := smoothstep(.535,.917,dt)
	var streams := 0
	if collect<1.:
		for point in poison_feet:
			if not point.is_finite() or point.is_zero_approx() or streams>=5:continue
			_current(c,point,p,collect,a,true)
			streams+=1
		if streams==0:_current(c,p+Vector2(967.,-29.),p,collect,a,false)
	# The same water folds up across the forearm then drains out at the heel.
	var h := 87.+554.*swell-489.*fall
	var w := 651.-231.*swell+264.*fall
	var push := sin(PI*smoothstep(.296,.594,dt))
	_bend(c,PAGE,SEA,p,Vector2(w,h),129.*swell-97.*fall,163.*swell-74.*push-124.*fall,.17*push,a)
	var froth := sin(PI*smoothstep(.104,.624,dt))
	Paint.image(c,FLOOD,FOAM,p,Vector2(813.,244.+115.*push),-.03,froth*a,Vector2(.49,.83))


static func _current(c:Node2D,origin:Vector2,dest:Vector2,u:float,a:float,reflected:bool) -> void:
	var alpha := a*(1.-smoothstep(.56,1.,u))
	if reflected:
		Paint.image(c,PAGE,SEA,origin,Vector2(544.,-95.),0.,alpha*.78)
	var spot := origin.lerp(dest,u)+Vector2(0.,-68.*sin(PI*u))
	var size := Vector2(438.+271.*sin(PI*u),104.+97.*u)
	Paint.image(c,WAKE,BREAKER,spot,Vector2(-size.x,size.y),.012,alpha,Vector2(.51,.72),Color("97f6ce"))

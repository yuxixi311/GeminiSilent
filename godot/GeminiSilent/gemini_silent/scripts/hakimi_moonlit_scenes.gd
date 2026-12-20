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


static func paint(c:Node2D,key:String,t:float,hand:Vector2,earned:float) -> void:
	if not is_finite(t) or t<=0. or t>1.27: return
	match key:
		"deflect": _parry(c,t,hand)
		"dodge_and_roll": _turn(c,t)
		"blur": _skip(c,t)
		"shadowmeld": _sink(c,t)
		"mirage": _water(c,t,earned)


# An incoming point of glass catches the mirror and departs above the hand.
static func _parry(c:Node2D,t:float,hand:Vector2) -> void:
	var show := smoothstep(.006,.146,t)
	var release := smoothstep(.254,.572,t)
	var a := show*(1.-release)
	if a<=.006:return
	var touch := hand+Vector2(77.+165.*show,-188.+94.*release)
	var span := (372.+329.*show-244.*release)
	var angle := -.54+.24*show+.54*release
	Paint.image(c,PAGE,GLASS,touch,Vector2(.78,1.)*span,angle,a)
	var inbound := clampf(t/.207,0.,1.)
	var outbound := clampf((t-.207)/.309,0.,1.)
	var at := touch+Vector2(925.,123.)*(1.-inbound)+Vector2(515.,-696.)*outbound
	var point := -1.46+smoothstep(.172,.251,t)*2.22
	Paint.image(c,PAGE,CHIP,at,Vector2(98.,291.),point,a)
	var flash := sin(PI*smoothstep(.159,.32,t))
	if flash>.001: Paint.streak(c,touch,373.*flash,42.*flash,-.84,a*flash)


# A low wake curls over the forward boot. Its trailing edge stays planted
# until the leading edge crests. Do not add a second shield on this turn.
static func _turn(c:Node2D,t:float) -> void:
	var open := smoothstep(.015,.234,t)
	var roll := smoothstep(.154,.479,t)
	var tail := smoothstep(.415,.772,t)
	var a := smoothstep(.004,.119,t)*(1.-smoothstep(.433,.74,t))
	if a<.006:return
	var foot := Vector2(128.+116.*open+298.*tail,-61.-71.*roll)
	var span := 264.+511.*open-259.*tail
	var crest := .47+.18*open+.13*roll
	var angle := .08-.34*open-.25*roll+.32*tail
	Paint.image(c,WAKE,BREAKER,foot,Vector2(span,span*crest),angle,a,Vector2(.091,.766))
	# Only the crest sends out a little white spray. No enemy cue.
	var spray := sin(PI*smoothstep(.189,.543,t))
	if spray>.005:
		var tip := foot+Vector2(span*.64,-span*crest*.40).rotated(angle)
		Paint.streak(c,tip+Vector2(-54.*roll,-31.*roll),214.*spray,33.*spray,angle-.42,.74*a*spray)


# A pale double takes the longer, higher line over the guard and fades.
static func _skip(c:Node2D,t:float) -> void:
	var f := clampf(t/.797,0.,1.)
	var u := 1.-pow(1.-f,1.64)
	var a := smoothstep(.0,.106,t)*(1.-smoothstep(.411,.769,t))
	if a<.01:return
	var pos := Vector2(175.+696.*u-83.*smoothstep(.52,.96,f),-225.-532.*sin(f*PI))
	var size := 310.+409.*sin(f*PI)
	var pitch := -.42*cos(PI*f)
	Paint.image(c,PAGE,WISP,pos,Vector2(size,size*.672),pitch,a)
	# A single fading echo, shorter and lower than the leading leap.
	var fade := smoothstep(.128,.219,t)*(1.-smoothstep(.298,.529,t))
	if fade>.01:
		Paint.image(c,PAGE,WISP,pos-Vector2(288.,-135.),Vector2(size*.68,size*.454),pitch-.21,fade*.34)


# Keep both paws planted while winding up. Dissolve into the floor rather
# than firing a black animal across the enemy row.
static func _sink(c:Node2D,t:float) -> void:
	var arrive := smoothstep(.004,.208,t)
	var crouch := smoothstep(.211,.376,t)
	var return_to_feet := smoothstep(.422,.714,t)
	var sink := smoothstep(.553,.826,t)
	var at := Vector2(318.+345.*arrive+59.*crouch-466.*return_to_feet,-52.-54.*arrive+55.*sink)
	var size := 395.+246.*arrive+26.*crouch-221.*return_to_feet
	var alpha := smoothstep(.008,.155,t)*(1.-sink)
	if alpha<.005:return
	var h := size*(.82-.086*crouch)*(1.-.74*sink)
	Paint.image(c,PAGE,SHADE,at,Vector2(size,h),-.089+.085*crouch,alpha,Vector2(.52,.92))


static func _water(c:Node2D,t:float,earned:float) -> void:
	# The empty waterline is also the zero-poison outcome.
	var shore := smoothstep(.007,.186,t)*(1.-smoothstep(.421,.85,t))
	var p := Vector2(604.,-112.)
	Paint.image(c,PAGE,SEA,p,Vector2(824.,104.)*shore,0.,shore*.73)
	if earned<0. or t<=earned:return
	var dt := t-earned
	var a := smoothstep(.003,.131,dt)*(1.-smoothstep(.583,.927,dt))
	var lift := smoothstep(.005,.284,dt)
	var fall := smoothstep(.476,.93,dt)
	var h := (109.+743.*lift)*(1.-.88*fall)
	var size := Vector2(735.-166.*(1.-lift)+89.*fall,h)
	# Scrolling ripples across the reflected moon. The oval remains intact.
	if a>.007:
		var xy:=PackedVector2Array()
		var uv:=PackedVector2Array()
		var idx:=PackedInt32Array()
		for j in 21:
			var v:=float(j)/20.
			var dx:=sin(32.*v-13.*dt)*smoothstep(.42,.89,v)*(8.+41.*fall)
			for k in 2:
				var f:=Vector2(float(k),v)
				xy.append(p+Vector2(dx,0.)+(f-Vector2(.5,1.))*size)
				uv.append((SEA.position+f*SEA.size)/PAGE.get_size())
			if j>0:
				var z:=2*j
				idx.append_array(PackedInt32Array([z-2,z-1,z,z,z-1,z+1]))
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),idx,xy,PackedColorArray([Color(1.,1.,1.,a)]),uv,PackedInt32Array(),PackedFloat32Array(),PAGE.get_rid())

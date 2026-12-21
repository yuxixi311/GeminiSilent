extends Node2D
## A short, target-local response. No combat access. The caller supplies
## hitbox size and positions the node 58% down the target.
const Art := preload("res://gemini_silent/scripts/hakimi_relics.gd")
const _MIST41 := preload("res://gemini_silent/vfx_hd/vfx_hd_10_toxic_fog_plume.png")
var _kind := ""
var _age := 0.
var _span := .7
var _hi := false
var _body := Vector2.ZERO
var _lag := 0.

func setup_poison_impact(kind:String, body_size:Vector2, quality:int) -> bool:
	if kind not in ["snakebite","haze","deadly_poison"] or quality < 1:
		return false
	if not body_size.is_finite() or minf(body_size.x,body_size.y)<8. or not _kind.is_empty():
		return false
	_kind=kind
	_hi=quality>1
	_span=.82 if kind=="haze" else (.84 if kind=="deadly_poison" else .82)
	_body=body_size
	_lag=clampf((position.x-910.)*.000144,0.,.149) if kind=="haze" else 0.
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

# Build the mirrored bases explicitly. The signed scale in draw_set_transform
# reflects the rotation on one axis. Both teeth must aim at the same point.
static func _fang_basis(p:Vector2, angle:float, upper:bool) -> Transform2D:
	var x:=Vector2.from_angle(-angle if upper else angle)
	return Transform2D(-x,-x.orthogonal() if upper else x.orthogonal(),p)

func _tooth(p:Vector2,l:float,angle:float,upper:bool,ink:float) -> void:
	var extent:=Vector2(.796,1.)*l
	draw_set_transform_matrix(_fang_basis(p,angle,upper))
	var tint:=Color.WHITE if upper else Color("bddce0")
	draw_texture_rect_region(Art.ALCHEMY,Rect2(-Vector2(.70,.17)*extent,extent),Art.FANG,Color(tint,ink))
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _bite(t:float,a:float) -> void:
	var l := minf(134.,minf(_body.x*.55,_body.y*.66))
	var stalk := smoothstep(.0,.119,t)
	var snap := smoothstep(.117,.224,t)
	var let_go := smoothstep(.331,.506,t)
	var withdraw := smoothstep(.403,.657,t)
	var ink := a*(1.-smoothstep(.427,.658,t))
	# A shared hinge advances into the left flank. The two painted tips
	# meet below the title; neither the socket nor the tip orbits the text.
	var seat := Vector2(-.115*_body.x,.042*_body.y)
	var lunge := -.237*(1.-stalk)-.145*(1.-snap)-.244*withdraw
	var pivot := seat+Vector2(-.906+lunge,.045*(1.-stalk))*l
	var gape := .122+.063*stalk-.486*snap+.434*let_go
	if ink>.005:
		_tooth(pivot+Vector2(0.,.288*l),l,.977+gape,false,ink)
		_tooth(pivot-Vector2(0.,.288*l),l,.977+gape,true,ink)
	var wet := smoothstep(.190,.254,t)
	if wet<.002:return
	var sink := smoothstep(.264,.642,t)
	var squeeze := sin(PI*smoothstep(.206,.372,t))
	var core := seat+Vector2(.025*sink,.018+.145*sink)*l
	Art.image(self,Art.ALCHEMY,Art.VENOM,core,
		Vector2(.37+.13*squeeze,.46-.15*squeeze)*l*wet,-.22+.32*sink,a)
	if _hi and squeeze>.01:
		Art.image(self,Art.ALCHEMY,Art.VENOM,seat+Vector2(.24,-.075)*l*squeeze,
			Vector2(.094,.139)*l,1.26,a*squeeze)


# One falling bead, a short compression, then a capillary wash.
# Keep the spill on the lower torso, independent of the label animation.
func _dose(t:float,a:float) -> void:
	var l := minf(158.,minf(_body.x*.64,_body.y*.85))
	var seat := Vector2(.034*_body.x,.064*_body.y)
	var fall := smoothstep(.012,.239,t)
	var squash := sin(PI*smoothstep(.198,.383,t))
	var soak := smoothstep(.24,.61,t)
	var drop := seat+Vector2(-.526+.526*fall,-.453*(1.-fall)-.097*sin(PI*fall))*l
	var w := .47+.213*squash-.308*soak
	var h := .64-.354*squash-.446*soak
	var wet := a*(1.-smoothstep(.374,.72,t))
	if t>.215:
		var open := smoothstep(.215,.539,t)
		var wide := l*(.14+1.076*open)
		Art.image(self,Art.BRUSH,Art.DARK,seat+Vector2(.039,.037)*l,
			Vector2(wide,.209*l),-.062,a*.78*open,Vector2(.5,.5),Color("74dbc9"))
		for i in 2:
			var side := 1. if i==0 else -1.
			var u := smoothstep(.211+i*.055,.513+i*.084,t)
			if u<.006:continue
			var run := Vector2(side*(.593-.13*i)*u,-(.091+.128*i)*u*u)*l
			var bend := -.262 if i==0 else .488
			Art.image(self,Art.BRUSH,Art.SILVER,seat+run*.49,
				Vector2(l*u*(.682-.15*i),l*(.24-.066*i)*u),bend,
				a*(.89-.18*i),Vector2(.5,.5),Color("62e4b3"))
			var tip := seat+run
			Art.image(self,Art.ALCHEMY,Art.VENOM,tip,
				Vector2(.172,.249)*l*u,side*1.16,a*(1.-.51*soak))
	Art.image(self,Art.ALCHEMY,Art.VENOM,drop,Vector2(w,h)*l,
		-.787*(1.-fall)+.18*soak,wet)


# The fan travels along the lower edge of each confirmed hitbox.
# Offset the curl by screen position, never by an assumed target count.
func _fog(t:float,a:float) -> void:
	var sweep := smoothstep(.0,.521,t-_lag)
	var lift := smoothstep(.162,.699,t-_lag)
	var ink := a*smoothstep(.0,.105,t-_lag)
	if ink<.008:return
	var w := minf(396.,_body.x*1.47)
	var h := minf(_body.y*.76,w*.53)
	var bank := Vector2(w*(-.345+.369*sweep),_body.y*.117-h*.081*lift)
	var edge := bank+Vector2(w*(.11+.19*sweep),h*(-.042-.178*lift))
	var rise := sin(PI*sweep)
	var span := Vector2(w*(.37+.62*sweep),h*(.43+.468*rise+.294*lift))
	Art.image(self,_MIST41,Rect2(Vector2.ZERO,_MIST41.get_size()),bank,
		span,.106-.217*sweep,ink*.91,Vector2(.5,.5),Color("bac6fc"))
	# Bend the lip back into the wake rather than filling the silhouette.
	var roll := edge+Vector2(-.132*w*lift,-.083*h*rise)
	Art.image(self,_MIST41,Rect2(Vector2.ZERO,_MIST41.get_size()),roll,
		Vector2(-w*(.31+.21*lift),h*(.59+.27*rise)),.221-.647*lift,
		ink*.88,Vector2(.5,.5),Color("ceffc2"))
	if _hi:
		Art.image(self,Art.BRUSH,Art.SILVER,bank+Vector2(-.079*w,.052*h),
			Vector2(.648*span.x,.174*h),-.092,ink*.61,Vector2(.5,.5),Color("99eed1"))


func _draw() -> void:
	if _kind.is_empty() or _age>=_span:return
	var a:=(.33+.67*smoothstep(0.,.048,_age))*(1.-smoothstep(.54*_span,_span,_age))
	match _kind:
		"deadly_poison": _dose(_age,a)
		"snakebite":
			# Native impact supplies the clock. Do not wait for an additional cast.
			_bite(_age,a*smoothstep(0.,.066,_age))
		"haze": _fog(_age,a)

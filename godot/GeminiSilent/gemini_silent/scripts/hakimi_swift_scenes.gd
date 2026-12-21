@static_unload
extends RefCounted
## Single-target gestures. No hit, draw, discard or next-turn forecasts.
const Paint := preload("res://gemini_silent/scripts/hakimi_relics.gd")

static func paint(c: Node2D, key: String, t: float, points: Array[Vector2],
		_sprite: Node, front_seat: float) -> void:
	if points.is_empty() or not points[0].is_finite() or points[0].is_zero_approx() or not is_finite(t):
		return
	if key == "dagger_throw":
		_stream(c, t, points[0], front_seat)
	elif key == "predator":
		_stoop(c, t, points[0], front_seat)


# A single throw. The guard catches up to the tip, never crosses it.
# Leave the actual draw and the selected discard to the native hand.
static func _stream(c:Node2D,t:float,at:Vector2,front_seat:float) -> void:
	if t<.002 or t>.54:return
	var side := signf(at.x)
	var distance := absf(at.x)
	if distance<110.:return
	var start := Vector2(side*minf(distance*.31,257.),-411.)
	var touch := at+Vector2(-side*minf(45.,.09*distance),-14.)
	var z := clampf(distance/1290.,.26,1.)
	# Roll about the middle, not around a tip sweeping across the face.
	# Use the old .143 aim time and leave the blade resting on its bevel
	# while the first thrust of the native number goes by.
	var u:=smoothstep(.016,.143,t)
	var grip:=smoothstep(0.,.049,t)
	var roll:=smoothstep(.02,.115,t)
	var fold:=smoothstep(.19,.343,t)
	var rise:=minf(351.,distance*.137)
	var pivot:=start.lerp(touch,u)-Vector2(0.,rise*4.*u*(1.-u))
	var axis:=(touch-start+Vector2(0.,4.*rise*(2.*u-1.))).normalized()
	var angle:=axis.angle()+side*(-.65*(1.-grip)+TAU*(roll-1.)+.24*fold)
	var length:=(473.+275.*grip-265.*fold)*z
	var center:=pivot+Vector2(side*length*.39,0.)*(1.-u)-axis*length*.50*u
	center-=axis*(119.*fold*z)
	var alpha:=smoothstep(.0,.026,t)*(1.-fold)
	if front_seat>0. and side>0.:
		alpha*=smoothstep(176.,442.,absf(center.x-front_seat))
	if alpha>.006:
		var spine:=Vector2.from_angle(angle)
		var edge:=spine.orthogonal()
		var heel:=center-spine*length*.32
		Paint.streak(c,center,length*1.095,.24*length,angle,.85*alpha,2)
		var sweep:=sin(PI*roll)
		Paint.streak(c,heel-axis*length*.23,length*(.5+.67*sweep),length*.126,axis.angle(),alpha*(.34+.61*sweep),1)
		Paint.blade(c,center,angle,length,.87*cos(TAU*roll)-.56*u,grip-.48*fold,alpha,true)
		var pass_at:=smoothstep(.089,.226,t)
		var glint:=center+spine*length*(-.19+.56*pass_at)+edge*length*.018
		Paint.streak(c,glint,length*.212,length*.046,angle-.13*side,sin(PI*pass_at)*alpha)


	# Wrist recoils in two directions. No fake cards or guaranteed draws.
	var home := smoothstep(.208,.476,t)
	var w := start+Vector2(-side*123.*home,82.*sin(PI*home))
	Paint.image(c,Paint.BRUSH,Paint.SILVER,w,Vector2(276.*side,88.),-.44*side,.69*sin(PI*home),Vector2(.73,.5))

# The diving steel rolls from edge to broadside at the 173 ms arm cue.
# End the sweep on the near edge, leaving the game's damage number alone.
static func _stoop(c: Node2D, t: float, at: Vector2, front_seat: float) -> void:
	if t <= .025 or t >= .436: return
	var side := -1. if at.x < 0. else 1.
	var room := absf(at.x) - (front_seat if side > 0. else 0.) - 228.
	if room < 134.: return
	var scale := clampf(room / 975., .16, 1.)
	var drop := smoothstep(.063, .222, t)
	var shed := smoothstep(.194, .404, t)
	var light := smoothstep(.025, .098, t) * (1.-smoothstep(.203, .436, t))
	var axis := Vector2.from_angle(.29+.68*drop+.10*shed)
	axis.x *= side
	var tip := at + Vector2((-313.+271.*drop+32.*shed)*side, -413.+390.*drop+19.*shed)*scale
	var length := (610.+194.*drop-140.*shed)*scale
	var middle := tip-axis*length*.5
	var edge := Vector2(axis.y*side,-axis.x*side)
	var pressure := smoothstep(.079,.181,t)
	Paint.streak(c, middle+edge*(57.+51.*shed)*scale, length*1.08,
			(98.+156.*pressure)*scale, axis.angle(), .81*light, 2, side < 0.)
	Paint.blade(c, middle, axis.angle(), length, .96-1.45*drop, pressure, light, true)

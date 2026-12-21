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
	var u := smoothstep(0.,.143,t)
	var spin := smoothstep(.008,.104,t)
	var fold := smoothstep(.139,.254,t)
	var rise := minf(486.,.174*distance)
	var pivot := start.lerp(touch,u)-Vector2(0.,rise*4.*u*(1.-u))
	var axis := (touch-start+Vector2(0.,4.*rise*(2.*u-1.))).normalized()
	var roll := side*TAU*(spin-1.)
	var length := (398.+237.*spin-239.*fold)*z
	var tip := pivot-axis*39.*fold
	var blade := tip-axis.rotated(roll)*(.5*length)
	var a := smoothstep(.0,.028,t)*(1.-fold)
	if front_seat>0. and side>0. and absf(blade.x-front_seat)<295.:a*=.19
	if a>.012:
		var tail := tip-axis*length*.62
		Paint.streak(c,tail,length*.98,135.*z,axis.angle(),a*.74,2)
		Paint.blade(c,blade,axis.angle()+roll,length,cos(roll),u,a,true)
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

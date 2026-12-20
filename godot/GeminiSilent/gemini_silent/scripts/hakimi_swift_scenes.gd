@static_unload
extends RefCounted
## Single-target gestures. No hit, draw, discard or next-turn forecasts.
const Paint := preload("res://gemini_silent/scripts/hakimi_relics.gd")

static func paint(c: Node2D, key: String, t: float, points: Array[Vector2],
		sprite: Node, front_seat: float) -> void:
	if points.is_empty() or not points[0].is_finite() or points[0].is_zero_approx() or not is_finite(t):
		return
	if key == "dagger_throw":
		_stream(c, t, sprite, front_seat)
	elif key == "predator":
		_stoop(c, t, points[0], front_seat)


# One crystal dagger already leaves the hand on the 190 ms Spine key.
# Fold the ink back behind its actual hilt. Never draw a second missile.
static func _stream(c: Node2D, t: float, sprite: Node, front_seat: float) -> void:
	if t <= .19 or t >= .56 or not is_instance_valid(sprite) or not sprite.has_method("get_skeleton"):
		return
	var rig = sprite.call("get_skeleton")
	if not is_instance_valid(rig): return
	var slot = rig.find_slot("vfx_blade_01")
	if not is_instance_valid(slot): return
	var item = slot.get_attachment()
	if not is_instance_valid(item) or item.get_attachment_name() != "vfx2_crystal_shiv_hero":
		return
	var blade = rig.find_bone("vfx_blade_01")
	if not is_instance_valid(blade): return
	var pin: Vector2 = blade.local_to_world(Vector2(-73., 0.))
	if not pin.is_finite() or pin.x < 248.: return
	var a := smoothstep(.19, .235, t) * (1. - smoothstep(.403, .56, t))
	if front_seat > 0.:
		a *= 1. - smoothstep(front_seat-270., front_seat-146., pin.x)
	if a < .01: return
	var fan := smoothstep(.21, .44, t)
	var turn := smoothstep(.32, .54, t)
	var width := minf(pin.x-193., 166.+267.*fan)
	var height := 91.+53.*fan-49.*turn
	# Two painted folds share the same clasp. The paper curls away
	# without displaying cards, even when the player cannot draw.
	Paint.image(c, Paint.PAPER, Paint.INK, pin, Vector2(width,height),
			-.18+.25*turn, .93*a, Vector2(.965,.21))
	Paint.image(c, Paint.BRUSH, Paint.SILVER, pin, Vector2(.89*width,-.62*height),
			.22-.19*turn, .86*a, Vector2(.96,.12))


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

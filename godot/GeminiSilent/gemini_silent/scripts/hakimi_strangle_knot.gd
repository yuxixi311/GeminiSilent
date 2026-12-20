extends Node2D
## The thread lives on the same canvas as the attack but follows the enemy.
## Node lifetime is owned by the actual StranglePower, independent of casts.
const Brush := preload("res://gemini_silent/scripts/hakimi_step_scenes.gd")
const INK := Color("3e285d")
const GOLD := Color("fcb873")
const SILVER := Color("fff0c3")
var anchor: CanvasItem
var socket: Vector2
var director: Node
var age := 0.
var pulse := 1.
var pulls := 0

func tighten() -> void:
	pulse = 0.
	pulls += 1
	queue_redraw()

func _process(dt:float) -> void:
	if not is_instance_valid(anchor) or not anchor.is_inside_tree() or anchor.is_queued_for_deletion() or not is_instance_valid(director):
		queue_free()
		return
	visible = anchor.is_visible_in_tree() and director._persistent_auras_enabled and director._extended_combat_vfx_enabled and director._quality_tier > 0
	global_position = anchor.get_global_transform() * socket
	age += dt
	pulse += dt
	if visible and (age < .29 or pulse < .42):
		queue_redraw()

func _draw() -> void:
	var a := smoothstep(0.,.14,age)
	var tug := smoothstep(0.,.046,pulse)*(1.-smoothstep(.08,.33,pulse))
	var width := 173.-tug*62.
	var offset := Vector2(0., 38. + tug*16.)
	var x := Vector2(width,-18.)
	var knot := offset - x*.69 + Vector2(0.,28.)
	for i:float in [-1.,1.]:
		var height := Vector2(0.,i*(69.-tug*25.))
		var depth := .48 if i < 0. else .94
		Brush._silk(self,offset-x,offset-x+height,offset+x+height,offset+x,33.+tug*12.,a*depth,INK,GOLD,1.,16)
		Brush._silk(self,offset-x,offset-x+height,offset+x+height,offset+x,12.+tug*7.,a*depth,GOLD,SILVER,1.,16)
		var tail := knot+Vector2(-94.-tug*64.,i*53.)
		Brush._silk(self,knot,knot+Vector2(-92.,-i*51.),tail+Vector2(31.,-37.),tail,17.,a,INK,GOLD,1.,10)
		if tug>.01:
			var fleck := knot+Vector2(-85.,i*43.-21.)*(1.+pulse*1.5)
			Brush._star(self,fleck,56.,i*.4,tug)
	Brush._star(self,knot,92.+tug*66.,.08+tug*.45,a)

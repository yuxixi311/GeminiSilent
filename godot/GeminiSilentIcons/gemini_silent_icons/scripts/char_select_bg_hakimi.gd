extends Control
## Module C-2 (Wave 2 v1.1) — Hakimi Starlit Spire Observatory Character Select Background!
## Mounts panoramic `char_select_hakimi_bg.png` (2561x1201) + live Hakimi SpineSprite
## (`res://gemini_silent/skeleton/hakimi_skel_data.tres` playing sealed `idle_loop`)
## + delicate sapphire-gold starlight CPUParticles2D (ZERO vanilla green stink/ash!).

const SKEL_DATA_PATH := "res://gemini_silent/skeleton/hakimi_skel_data.tres"

@onready var _hakimi_anchor: Node2D = $HakimiAnchor
@onready var _starlight_particles: CPUParticles2D = $StarlightParticles

var _spine_sprite: Node2D = null
var _particles_gold: CPUParticles2D = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mount_live_hakimi_spine()
	_setup_starlight_particles()
	_sync_responsive_layout()
	resized.connect(_sync_responsive_layout)


func _exit_tree() -> void:
	if is_instance_valid(_spine_sprite):
		_spine_sprite.queue_free()
		_spine_sprite = null
	if is_instance_valid(_particles_gold):
		_particles_gold.queue_free()
		_particles_gold = null


func _mount_live_hakimi_spine() -> void:
	if not is_instance_valid(_hakimi_anchor):
		return
	if not ClassDB.class_exists("SpineSprite") or not ResourceLoader.exists(SKEL_DATA_PATH):
		return
	var skel_data := ResourceLoader.load(SKEL_DATA_PATH)
	if skel_data == null:
		return
	_spine_sprite = ClassDB.instantiate("SpineSprite") as Node2D
	if _spine_sprite == null:
		return
	_spine_sprite.name = "HakimiCharSelectVisuals"
	_spine_sprite.set("skeleton_data_res", skel_data)
	_hakimi_anchor.add_child(_spine_sprite)
	var st = _spine_sprite.call("get_animation_state")
	if st != null:
		st.call("set_animation", "idle_loop", true, 0)


func _setup_starlight_particles() -> void:
	if is_instance_valid(_starlight_particles):
		# Soft sapphire-cyan stardust motes drifting gracefully upward across the observatory sky
		_starlight_particles.amount = 36
		_starlight_particles.lifetime = 5.5
		_starlight_particles.preprocess = 2.5
		_starlight_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_starlight_particles.direction = Vector2(0.18, -1.0)
		_starlight_particles.spread = 28.0
		_starlight_particles.gravity = Vector2(0.0, -4.0)
		_starlight_particles.initial_velocity_min = 12.0
		_starlight_particles.initial_velocity_max = 36.0
		_starlight_particles.scale_amount_min = 2.5
		_starlight_particles.scale_amount_max = 6.5
		_starlight_particles.color = Color(0.42, 0.94, 1.0, 0.72)

	# Secondary champagne-gold star sparkles (0 vanilla stink/ash!)
	_particles_gold = CPUParticles2D.new()
	_particles_gold.name = "StarlightGoldParticles"
	_particles_gold.amount = 22
	_particles_gold.lifetime = 4.8
	_particles_gold.preprocess = 2.0
	_particles_gold.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_particles_gold.direction = Vector2(-0.12, -1.0)
	_particles_gold.spread = 32.0
	_particles_gold.gravity = Vector2(0.0, -3.0)
	_particles_gold.initial_velocity_min = 10.0
	_particles_gold.initial_velocity_max = 28.0
	_particles_gold.scale_amount_min = 2.0
	_particles_gold.scale_amount_max = 5.5
	_particles_gold.color = Color(0.98, 0.86, 0.50, 0.78)
	add_child(_particles_gold)


func _sync_responsive_layout() -> void:
	var vp := size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = get_viewport().get_visible_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1920.0, 1080.0)
	var sy := vp.y / 1080.0

	# Position Hakimi firmly on the starry observatory terrace (lifted to 0.835 matching STS2 AnimatedBg scale=1.1 parallax!)
	if is_instance_valid(_hakimi_anchor):
		_hakimi_anchor.position = Vector2(vp.x * 0.635, vp.y * 0.835)
		var sc := 0.56 * sy
		_hakimi_anchor.scale = Vector2(sc, sc)

	if is_instance_valid(_starlight_particles):
		_starlight_particles.position = Vector2(vp.x * 0.55, vp.y * 0.58)
		_starlight_particles.emission_rect_extents = Vector2(vp.x * 0.48, vp.y * 0.42)
	if is_instance_valid(_particles_gold):
		_particles_gold.position = Vector2(vp.x * 0.62, vp.y * 0.54)
		_particles_gold.emission_rect_extents = Vector2(vp.x * 0.42, vp.y * 0.38)

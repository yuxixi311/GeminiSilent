extends SceneTree
# A window may outlive a room. Releasing an overlay must not dispose a
# texture used by a different UI slot, including on interrupted shows.
var failures := 0
var checks := 0

func expect(value:bool, message:String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var pack := OS.get_environment("HAKIMI_ICONS_PACK")
	if pack.is_empty() or not ProjectSettings.load_resource_pack(pack,true):
		quit(2)
		return
	var cut_in = load("res://gemini_silent_icons/scripts/hakimi_cutin_overlay.gd").new()
	var show = load("res://gemini_silent_icons/scripts/hakimi_killshow_overlay.gd").new()
	root.add_child(cut_in)
	root.add_child(show)
	var released: Array[WeakRef] = []
	for i in 32:
		var art := GradientTexture2D.new()
		art.gradient = Gradient.new()
		released.append(weakref(art))
		cut_in._portrait_rect.texture = art
		show._hero_tex_rect.texture = art
		cut_in._active = true
		cut_in.dismiss_cutin()
		cut_in.dismiss_cutin()
		expect(cut_in._portrait_rect.texture == null,"Hidden portrait still bound")
		expect(show._hero_tex_rect.texture == art and is_instance_valid(art),"Unrelated slot affected")
		if i%2 == 0:
			show._active = true
			show.dismiss_kill_show()
		else:
			show._stop_media()
		expect(show._hero_tex_rect.texture == null,"Previous show still bound")
		expect(is_instance_valid(art) and art.gradient!=null,"Shared art invalidated")
		art = null
	# Repeated shows use long-lived nodes. Check liveness before deleting
	# those nodes, with no strong test reference left to the artwork.
	await process_frame
	await process_frame
	for prior in released:
		expect(prior.get_ref() == null,"Hidden overlay retained the previous art")
	cut_in.queue_free()
	show.queue_free()
	await process_frame
	await process_frame
	expect(not is_instance_valid(cut_in) and not is_instance_valid(show),"Overlay retained")
	print("OVERLAY_RELEASE checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

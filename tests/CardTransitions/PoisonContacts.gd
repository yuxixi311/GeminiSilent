extends SceneTree

# Exercise the installed resource, including the actual transform that is
# passed to the canvas. Checking only signed angles misses a reflected basis.
var failures := 0
var checks := 0

func expect(value: bool, note: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr(note)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var pack := OS.get_environment("HAKIMI_CORE_PACK")
	if not pack.is_empty() and not ProjectSettings.load_resource_pack(pack, true):
		quit(2)
		return
	var script = load("res://gemini_silent/scripts/hakimi_poison_impact.gd")
	if script == null or not script.can_instantiate():
		quit(2)
		return
	# Tip and hinge in units of tooth height, measured on the alchemy sheet.
	var tip := Vector2(.018-.70,.985-.17)*Vector2(.796,1.)
	for length in [20., 84., 134.]:
		for closed in [false, true]:
			var angle := .977 + (-.301 if closed else .185)
			var pivot := Vector2(0.,.288)*float(length)
			var up: Transform2D = script._fang_basis(-pivot,angle,true)
			var down: Transform2D = script._fang_basis(pivot,angle,false)
			var a: Vector2 = up * (tip * float(length))
			var b: Vector2 = down * (tip * float(length))
			expect(a.x > .72*length and absf(a.x-b.x)<.01, "A fang points away from the target")
			expect(absf(a.y+b.y)<.01,"Asymmetric bite")
			expect(absf(a.y-b.y)<.04*length if closed else b.y-a.y>.75*length,"Incorrect gap")
	var before := root.get_child_count()
	var refs: Array[WeakRef] = []
	for i in 96:
		var pulse = script.new()
		refs.append(weakref(pulse))
		root.add_child(pulse)
		var size := Vector2(178.66,127.74)
		pulse.position = Vector2(730.+(i%4)*175.,420.)
		var kind: String = ["deadly_poison","snakebite","haze"][i%3]
		expect(not pulse.setup_poison_impact(kind,size,0),"Low setting needs native fallback")
		expect(not pulse.setup_poison_impact(kind,Vector2.ZERO,2),"Invalid hitbox")
		expect(pulse.setup_poison_impact(kind,size,i%2+1),"Impact setup")
		expect(not pulse.setup_poison_impact(kind,size,2),"Rearmed live node")
		pulse.set_process(false)
	for i in 18:
		for ref in refs:
			var pulse = ref.get_ref()
			if is_instance_valid(pulse):
				pulse._process(.05)
		await process_frame
	await process_frame
	for ref in refs:
		expect(ref.get_ref()==null,"Impact still live")
	expect(root.get_child_count()==before, "Orphaned scene children")
	print("POISON_CONTACTS checks=",checks," failures=",failures)
	quit(0 if failures == 0 else 1)

extends SceneTree
## Run against a clean imported core project: --headless --script <this file>.
## Calls the production normalizer before/after setup and the real sync path.
var checks := 0
var failures: Array[String] = []

func expect(ok: bool, context: String) -> void:
	checks += 1
	if not ok:
		failures.append(context)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var source = load("res://gemini_silent/scripts/hakimi_cinema_auras.gd")
	if source == null or not source.can_instantiate():
		printerr("Cannot load the production aura controller")
		quit(2)
		return
	var auras = source.new()
	root.add_child(auras)
	var stems := {"Dexterity": "footwork", "Thorns": "abrasive"}
	for after_setup in [false, true]:
		if after_setup:
			# No renderer or art doubles: null back only omits the drawing node.
			auras.setup_auras(null, null, null, null, null, 2)
		for stem in stems:
			var target: String = stems[stem]
			var snake := "TEMPORARY_%s_POWER" % str(stem).to_upper()
			var keys := ["Temporary%sPower" % stem, snake, "temporary_%s" % str(stem).to_lower(),
				"POWER." + snake, "visible." + snake, "visible.POWER." + snake]
			for key in keys:
				var detail := "%s setup=%s" % [key, after_setup]
				expect(auras.normalize_power_key_to_aura_id(key) == target, detail)
				if after_setup:
					var snapshot := {}
					snapshot[key] = 2
					snapshot[str(stem).to_upper()] = 3
					var before: int = auras._auras.size()
					auras.sync_auras(snapshot)
					expect(auras._auras[target]["active"], detail + " active")
					expect(auras._auras[target]["amount"] == 5, detail + " merge")
					expect(auras._auras.size() == before, detail + " no extra aura")
					auras.sync_auras({})
					expect(not auras._auras[target]["active"], detail + " remove")
	auras.free()
	for failure in failures:
		printerr(failure)
	print("Temporary aura aliases: %d/%d" % [checks - failures.size(), checks])
	quit(0 if failures.is_empty() else 1)

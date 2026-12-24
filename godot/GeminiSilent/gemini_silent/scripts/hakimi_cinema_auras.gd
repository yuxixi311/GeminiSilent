extends Node
## One value per actual status. Cards are cues, the combat snapshot owns the lifetime.
## No timer here predicts the outcome of a turn, consumes a charge or mutates a power.
const Costume := preload("res://gemini_silent/scripts/hakimi_constellation.gd")
const IDS := {
	"tracking": "tracking",
	"well_laid_plans": "well_laid_plans",
	"blur": "blur",
	"burst": "burst",
	"noxious_fumes": "noxious_fumes",
	"corrosive_wave": "corrosive_wave",
	"envenom": "envenom",
	"accelerant": "accelerant",
	"infinite_blades": "infinite_blades",
	"phantom_blades": "phantom_blades",
	"fan_of_knives": "fan_of_knives",
	"accuracy": "accuracy",
	"the_hunt": "the_hunt",
	"dexterity": "footwork",
	"thorns": "abrasive",
	"anticipate": "anticipate",
	"block_next_turn": "dodge_and_roll",
	"sneaky": "sneaky",
	"speedster": "speedster",
	"shadow_step": "shadow_step",
	"double_damage": "double_damage",
	"tools_of_the_trade": "tools_of_the_trade",
	"master_planner": "master_planner",
	"retain_hand": "retain_hand",
	"energy_next_turn": "energy_next_turn",
	"draw_cards_next_turn": "draw_cards_next_turn",
	"free_skill": "free_skill",
	"no_draw": "no_draw",
	"nightmare": "nightmare",
	"afterimage": "afterimage",
	"shadowmeld": "shadowmeld",
	"intangible": "intangible",
	"wraith_form": "wraith_form",
	"serpent_form": "serpent_form"
}
const OTHER := Costume.CHARMS
const ALIASES := {
	"after_image":"afterimage", "catalyst":"accelerant",
	"temporarydexterity":"footwork", "temporarythorns":"abrasive"
}
var _phase_sec := 0.0
var _quality_tier := 2
var _active_count_cached := 0
var _auras_enabled := true
var _bullet_time_turn_latch := false
var _tier1_softening_mul := 1.0
var _secondary_softening_mul := 1.0
var _spine_sprite: Node
var _constellation: Costume
var _auras := {}
# Rebuild the queue only when the snapshot or quality changes.
# Keys keep the original dictionary order. Always include fading removals.
var _fading_ids:Array[String]=[]
var _lookup := {}
var _permanent := {}
var _last_snapshot := {}


func _register(id: String) -> void:
	_auras[id] = {"active":false, "alpha":0.0, "target":0.0, "amount":0}


func setup_auras(_floor: Node2D, front: Node2D, back: Node2D, _ghost: Node2D, sprite: Node, quality_tier: int = 2) -> void:
	_spine_sprite = sprite
	_quality_tier = clampi(quality_tier,0,2)
	for raw in IDS.keys() + OTHER + ["bullet_time"]:
		var id := str(IDS.get(raw,raw))
		_register(id)
		_permanent[id] = true
		_lookup[str(raw).replace("_","")] = id
		_lookup[id.replace("_","")] = id
	if is_instance_valid(back):
		_constellation = Costume.new()
		_constellation.name = "HakimiConstellation"
		back.add_child(_constellation)
		_constellation.attach_rig(sprite,front)


func normalize_power_key_to_aura_id(raw_key: String) -> String:
	var key := raw_key.strip_edges().to_lower().trim_prefix("visible.").trim_prefix("power.")
	var name_only := key.trim_suffix("_power").trim_suffix("power")
	var compact := name_only.replace("_","")
	return str(_lookup.get(compact,ALIASES.get(name_only,ALIASES.get(compact,""))))


func sync_auras(active_dict: Dictionary) -> void:
	_last_snapshot = active_dict.duplicate()
	var resolved := {}
	for raw in active_dict:
		var amount := int(active_dict[raw])
		if amount <= 0:
			continue
		var key := str(raw).to_lower()
		var id := normalize_power_key_to_aura_id(key.trim_prefix("visible."))
		if id.is_empty() and key.begins_with("visible."):
			# Optional content from another pool has its own quiet stitch.
			id = key.trim_prefix("visible.").trim_suffix("_power")
			if not id.is_empty() and not _auras.has(id):
				_register(id)
		if id.is_empty():
			continue
		if id == "no_draw" and _bullet_time_turn_latch:
			id = "bullet_time"
		resolved[id] = int(resolved.get(id,0))+amount
	if not resolved.has("bullet_time") and bool(_auras["bullet_time"]["active"]):
		_bullet_time_turn_latch = false
	for id in _auras:
		var amount := int(resolved.get(id,0))
		_auras[id]["active"] = _auras_enabled and amount>0
		_auras[id]["amount"] = amount if _auras_enabled else 0
	if is_instance_valid(_constellation):
		_constellation.observe(resolved if _auras_enabled else {}, _auras_enabled and _quality_tier>0)
	_recompute_targets()


func _recompute_targets() -> void:
	_fading_ids.clear()
	_active_count_cached = 0
	for state in _auras.values():
		if state["active"]:
			_active_count_cached += 1
	var excess := maxi(0,_active_count_cached-3)
	_tier1_softening_mul = maxf(0.76,1.0-0.035*excess)
	_secondary_softening_mul = maxf(0.64,1.0-0.05*excess)
	var level := 0.0 if _quality_tier==0 else (0.80 if _quality_tier==1 else 1.0)
	for id in _auras:
		var primary: bool = id in ["serpent_form","wraith_form","nightmare","bullet_time","burst"]
		var cap := _tier1_softening_mul if primary else _secondary_softening_mul
		_auras[id]["target"] = level*cap if _auras[id]["active"] else 0.0
		var state:Dictionary=_auras[id]
		if float(state["alpha"])!=float(state["target"]) or (not state["active"] and not _permanent.has(id)):
			_fading_ids.append(id)


func notify_bullet_time_cast() -> void:
	_bullet_time_turn_latch = true


func notify_turn_end() -> void:
	if _bullet_time_turn_latch:
		_bullet_time_turn_latch = false
		sync_auras(_last_snapshot)


func clear_active_powers() -> void:
	_bullet_time_turn_latch = false
	sync_auras({})
	if is_instance_valid(_constellation):
		_constellation.cancel_emphasis()
		_constellation._forget_gesture()
		_constellation.reset_opening()


func set_auras_enabled(enabled: bool) -> void:
	_auras_enabled = enabled
	sync_auras(_last_snapshot)


func set_quality_tier(tier: int) -> void:
	_quality_tier = clampi(tier,0,2)
	if _quality_tier == 0 and is_instance_valid(_constellation):
		_constellation.cancel_emphasis()
	_recompute_targets()


func update_auras(dt: float) -> void:
	_phase_sec += dt
	var changing:=not _fading_ids.is_empty()
	var fade:=1.0-exp(-6.5*dt) if changing else 0.0
	var keep:=0
	for index in _fading_ids.size():
		var id:=_fading_ids[index]
		var state: Dictionary = _auras[id]
		var target := float(state["target"])
		var current := lerpf(float(state["alpha"]),target,fade)
		state["alpha"] = target if absf(current-target)<0.0015 else current
		if state["alpha"]==0.0 and not state["active"] and not _permanent.has(id):
			_auras.erase(id)
		elif float(state["alpha"])!=target:
			if keep!=index:
				_fading_ids[keep]=id
			keep+=1
	if keep!=_fading_ids.size():
		_fading_ids.resize(keep)
	if is_instance_valid(_constellation):
		# Send the final snap-to-target frame as well. Wind, gestures, and
		# all independent pulses continue to advance even if nothing fades.
		_constellation.advance(dt,_phase_sec,_auras,_quality_tier if _auras_enabled else 0,_spine_sprite,changing)


func light_costume(material: ShaderMaterial) -> void:
	if is_instance_valid(_constellation) and is_instance_valid(material):
		_constellation.light_costume(material)


func get_wraith_rim_pulse() -> float:
	return float(_auras["wraith_form"]["alpha"])*(0.18 + 0.09*sin(_phase_sec*3.0))


func get_debug_state() -> Dictionary:
	var active := []
	for id in _auras:
		if _auras[id]["active"]:
			active.append(id)
	return {
		"phase_sec":_phase_sec, "aura_total_supported":_auras.size(),
		"active_aura_count":_active_count_cached, "active_aura_ids":active,
		"tier1_softening_mul":_tier1_softening_mul, "secondary_softening_mul":_secondary_softening_mul,
		"bullet_time_turn_latch":_bullet_time_turn_latch, "auras":_auras.duplicate(true),
		"lead":_constellation.current_lead() if is_instance_valid(_constellation) else ""
	}

func scabbard_at() -> Vector2:
	return _constellation.scabbard_at() if is_instance_valid(_constellation) else Vector2(-487,-401)

func claim_ward_echo(raw_key:String) -> bool:
	if not _auras_enabled or _quality_tier<1 or not is_instance_valid(_constellation):return false
	if normalize_power_key_to_aura_id(raw_key.to_lower().trim_prefix("visible."))!="afterimage":return false
	return _constellation.allow_ward_echo()

func notify_power_flash(raw_key:String) -> void:
	var id:=normalize_power_key_to_aura_id(raw_key.to_lower().trim_prefix("visible."))
	if _auras_enabled and _quality_tier>0 and is_instance_valid(_constellation) and _auras.has(id) and _auras[id]["active"]:
		_constellation.on_benefit(id)


func discard_reaction() -> void:
	if is_instance_valid(_constellation):
		_constellation._forget_gesture()

func notify_power_cast(card_id:String,ink_fan:bool=false) -> void:
	if _auras_enabled and _quality_tier>0 and is_instance_valid(_constellation):
		_constellation.cast_card(card_id,ink_fan)

func set_party_layout(rear:float,front:float) -> void:
	if is_instance_valid(_constellation):
		_constellation.set_party_layout(rear,front)

func drop_old_opening(incoming:String) -> void:
	if is_instance_valid(_constellation) and _constellation._cast!=incoming.to_lower():
		_constellation.reset_opening()

func neutral_card_cast() -> bool:
	return is_instance_valid(_constellation) and _constellation.neutral_card_cast()

func ward_at_rest() -> bool:
	return _auras_enabled and _quality_tier>0 and is_instance_valid(_constellation) and _constellation.ward_at_rest()

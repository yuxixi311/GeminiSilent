extends SceneTree
# Run with an imported, isolated Spine project: godot --headless --path <host>
# --script <absolute path to this script>. For a PCK-only host, set HAKIMI_CORE_PACK
# and HAKIMI_RIG_JSON (source JSON from the same build). No game process required.

const ROOT := "res://gemini_silent/skeleton/"
const LENGTHS := {"react_guard": 0.72, "react_hit": 0.48, "react_heavy": 0.90, "react_critical": 1.20}
const LIMITS := {"arm_r_upper": [-28, 30], "arm_r_forearm": [-45, 45],
	"arm_l_upper": [-65, 95], "arm_l_forearm": [-55, 55],
	"ear_cat_r": [-18, 24], "ear_cat_l": [-24, 18]}
var meshes := {}
var samples := 0
var triangles := 0
var reach := 0.0
var ankle_error := 0.0

func _initialize():
	call_deferred("run")

func run():
	var pack := OS.get_environment("HAKIMI_CORE_PACK")
	if not pack.is_empty() and not ProjectSettings.load_resource_pack(pack):
		printerr("Could not mount Spine pack")
		quit(2)
		return
	var source := OS.get_environment("HAKIMI_RIG_JSON")
	if source.is_empty():
		source = ROOT + "hakimi.spine-json"
	var rig = JSON.parse_string(FileAccess.get_file_as_string(source))
	if rig == null or rig.animations.size() not in [59, 75, 80, 87]:
		printerr("Expected the 59-, 75-, 80- or 87-track release rig with four reactions")
		quit(2)
		return
	var body = ClassDB.instantiate("SpineSprite")
	body.skeleton_data_res = load(ROOT + "hakimi_skel_data.tres")
	body.set_update_mode(2)
	root.add_child(body)
	var state = body.get_animation_state()
	var skeleton = body.get_skeleton()
	var bones: Array = skeleton.get_bones()
	var index := {}
	for i in rig.bones.size():
		var bone_name = rig.bones[i].name
		if bones[i].get_data().get_bone_name() != bone_name:
			printerr("Source and imported skeleton differ at ", bone_name)
			quit(2)
			return
		index[bone_name] = i
	var attachments = rig.skins[0].attachments
	for slot in skeleton.get_slots():
		var key = slot.get_data().get_name()
		if attachments.has(key) and attachments[key].has(key) and attachments[key][key].get("type") == "mesh":
			meshes[key] = [attachments[key][key], slot]
	if meshes.size() != 16:
		printerr("Expected all 16 weighted meshes")
		quit(2)
		return
	for name in LENGTHS:
		state.clear_track(0)
		skeleton.set_to_setup_pose()
		var track = state.set_animation(name, false, 0)
		if not is_instance_valid(track) or absf(track.get_animation_end() - LENGTHS[name]) > 0.0001:
			printerr("Missing track or incorrect duration ", name)
			quit(2)
			return
		track.set_mix_duration(0.0)
		var timeline = rig.animations[name]
		if timeline.has("events"):
			printerr("Reaction should not dispatch effects ", name)
			quit(2)
			return
		var times := {}
		for i in ceili(180.0 * LENGTHS[name]) + 1:
			times[minf(LENGTHS[name], i / 180.0)] = true
		for props in timeline.bones.values():
			for keys in props.values():
				for key in keys:
					times[key.time] = true
		var sorted_times := times.keys()
		sorted_times.sort()
		for t in sorted_times:
			track.set_track_time(t)
			body.update_skeleton(0.0)
			if not audit_pose(bones, rig, index):
				printerr("Failed pose ", name, " at ", t)
				quit(1)
				return
			samples += 1
	print("REACTIONS_OK samples=", samples, " triangles=", triangles,
		" max_leg_reach=", reach, " max_foot_error=", ankle_error)
	quit()

func audit_pose(bones: Array, rig: Dictionary, index: Dictionary) -> bool:
	var world: Array[Transform2D] = []
	for b in bones:
		world.append(Transform2D(Vector2(b.get_a(), b.get_c()), Vector2(b.get_b(), b.get_d()),
			Vector2(b.get_world_x(), b.get_world_y())))
	for key in LIMITS:
		var angle: float = bones[index[key]].get_rotation()
		if angle < LIMITS[key][0] - 0.001 or angle > LIMITS[key][1] + 0.001:
			printerr("Outside anatomical limits ", key, " ", angle)
			return false
	for side in ["l", "r"]:
		var thigh = index["leg_" + side + "_thigh"]
		var shin = index["leg_" + side + "_shin"]
		var foot = index["leg_" + side + "_foot"]
		var target = index["ik_foot_" + side]
		var fixed_point := Vector2(rig.bones[target].x, -rig.bones[target].y)
		var full: float = rig.bones[thigh].length + rig.bones[shin].length
		reach = maxf(reach, fixed_point.distance_to(world[thigh].origin) / full)
		ankle_error = maxf(ankle_error, fixed_point.distance_to(world[foot].origin))
		if reach > 0.978 or ankle_error > 0.001:
			printerr("Leg reach or drift ", side, " ", reach, " ", ankle_error)
			return false
	for key in meshes:
		var mesh: Dictionary = meshes[key][0]
		var deform = meshes[key][1].get_deform()
		if key.begins_with("foot_") and deform.is_empty():
			printerr("Missing cuff deformation ", key)
			return false
		var point := PackedVector2Array()
		var v: Array = mesh.vertices
		var vi := 0
		var di := 0
		while vi < v.size():
			var xy := Vector2.ZERO
			var n := int(v[vi])
			vi += 1
			for i in n:
				var local := Vector2(v[vi+1], v[vi+2])
				if not deform.is_empty():
					local += Vector2(deform[di], deform[di+1])
				xy += (world[int(v[vi])] * local) * float(v[vi+3])
				vi += 4
				di += 2
			point.append(xy)
		# All 16 original UV grids have positive winding in Godot's y-down coordinates.
		var tri: Array = mesh.triangles
		for i in range(0, tri.size(), 3):
			var a := point[int(tri[i])]
			var b := point[int(tri[i+1])]
			var c := point[int(tri[i+2])]
			if (b-a).cross(c-a) <= 0.0001:
				printerr("Inverted triangle ", key, " ", i / 3)
				return false
			triangles += 1
	return true

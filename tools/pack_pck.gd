extends SceneTree

## Godot 4.5.1 Headless PCK v3 Packer for GeminiSilent 4-package builds.
## Usage:
##   Godot_v4.5.1-stable_mono_win64_console.exe --headless --path <proj_dir> --script res://../../tools/pack_pck.gd -- <out.pck>
## Packs project files + .godot/imported/* (excluding addons/spine_godot/bin/* editor DLLs and .godot/editor/*).

# On a clean checkout the first import can register Spine but skip both
# resources. Read the editor's actual remaps before creating the output file.
func _spine_ready(source: String) -> bool:
	var config := ConfigFile.new()
	var sidecar := "res://gemini_silent/skeleton/" + source + ".import"
	var path := ""
	if config.load(sidecar) == OK:
		path = str(config.get_value("remap", "path", ""))
	if path.begins_with("res://.godot/imported/") and FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		if file != null and file.get_length() > 0:
			return true
	printerr("[pack_pck] Missing or empty Spine import: ", sidecar, " -> ", path,
		". Check the Spine editor extension and rerun --import before packing.")
	return false


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		printerr("[pack_pck] Missing output .pck path argument.")
		quit(2)
		return

	var out_pck: String = args[0]
	if FileAccess.file_exists("res://GeminiSilent.json") or out_pck.get_file().to_lower() == "geminisilent.pck":
		var atlas_ok := _spine_ready("hakimi.atlas")
		var rig_ok := _spine_ready("hakimi.spine-json")
		if not atlas_ok or not rig_ok:
			quit(5)
			return
	var packer := PCKPacker.new()
	var err := packer.pck_start(out_pck)
	if err != OK:
		printerr("[pack_pck] pck_start failed: ", err)
		quit(3)
		return

	var added := 0
	added += _walk_and_add(packer, "res://", "")

	err = packer.flush(false)
	if err != OK:
		printerr("[pack_pck] flush failed: ", err)
		quit(4)
		return

	print("[pack_pck] Packed ", added, " files -> ", out_pck)
	quit(0)


func _should_skip(rel_path: String) -> bool:
	var low := rel_path.to_lower()
	if low.begins_with(".godot/editor/") or low.begins_with(".godot/shader_cache/"):
		return true
	if low.begins_with(".godot/") and not low.begins_with(".godot/imported/") and low != ".godot/uid_cache.bin":
		return true
	if low.begins_with("addons/spine_godot/"):
		return true
	if low.ends_with(".dll") or low.ends_with(".lib") or low.ends_with(".exp") or low.ends_with(".pdb"):
		return true
	if low.ends_with(".md5") or low.ends_with(".pck") or low.ends_with(".cfg") or low == "project.godot":
		return true
	if low.ends_with(".json") and not low.contains("/"):
		# Top-level mod manifest JSON sits beside the .pck, not inside it
		return true
	if low.ends_with(".png") and FileAccess.file_exists("res://" + rel_path + ".import"):
		# Imported textures are served via .png.import -> .godot/imported/*.ctex; skip raw PNG to avoid 2x bloat
		return true
	return false


func _walk_and_add(packer: PCKPacker, base_res: String, rel_dir: String) -> int:
	var count := 0
	var dir_path := base_res + rel_dir
	var d := DirAccess.open(dir_path)
	if d == null:
		return 0

	d.list_dir_begin()
	while true:
		var name := d.get_next()
		if name == "":
			break
		if name == "." or name == "..":
			continue
		var rel := (rel_dir + "/" + name) if rel_dir != "" else name
		if d.current_is_dir():
			if name == ".git" or name == "addons":
				continue
			if rel == ".godot":
				count += _walk_and_add(packer, base_res, ".godot")
			elif rel_dir == ".godot" and name != "imported":
				continue
			else:
				count += _walk_and_add(packer, base_res, rel)
		else:
			if _should_skip(rel):
				continue
			var res_file := "res://" + rel
			var add_err := packer.add_file(res_file, res_file)
			if add_err == OK:
				count += 1
			else:
				printerr("[pack_pck] Failed adding ", res_file, " err=", add_err)
	d.list_dir_end()
	return count

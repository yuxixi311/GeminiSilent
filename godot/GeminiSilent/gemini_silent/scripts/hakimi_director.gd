extends Node

## GeminiSilent 演出控制器（Phase 1 MVP 骨架）
## 硬性铁律（AGENTS.md #4）：
##   任何跨帧持有的节点引用（_visuals_ref、_spine_ref、_vfx_pool），
##   在每次访问或原生信号回调（如 SpineSprite.animation_started）中
##   必须先校验 is_instance_valid()，失效则安全忽略或重建，严防 Release 版 Use-After-Free。

var _visuals_ref: Node = null
var _spine_ref: Node = null
var _vfx_container_ref: Node = null
var _quality_tier: int = 2
var _signal_connected: bool = false


func setup_director(visuals: Node, quality_tier: int = 2) -> void:
	_quality_tier = clampi(quality_tier, 0, 2)
	if not is_instance_valid(visuals):
		return
	_visuals_ref = visuals
	_bind_spine_safely()


func set_quality_tier(quality_tier: int) -> void:
	_quality_tier = clampi(quality_tier, 0, 2)


func _bind_spine_safely() -> void:
	if not is_instance_valid(_visuals_ref):
		_spine_ref = null
		_signal_connected = false
		return

	var candidate := _visuals_ref.get_node_or_null("Visuals")
	if not is_instance_valid(candidate):
		_spine_ref = null
		_signal_connected = false
		return

	_spine_ref = candidate
	if not _signal_connected and _spine_ref.has_signal("animation_started"):
		var cb := Callable(self, "_on_spine_animation_started")
		if not _spine_ref.is_connected("animation_started", cb):
			_spine_ref.connect("animation_started", cb)
		_signal_connected = true


func _ensure_vfx_container() -> Node2D:
	if is_instance_valid(_vfx_container_ref):
		return _vfx_container_ref as Node2D
	if not is_instance_valid(_visuals_ref):
		return null

	var existing := _visuals_ref.get_node_or_null("HakimiVfxLayer")
	if is_instance_valid(existing) and existing is Node2D:
		_vfx_container_ref = existing
		return existing as Node2D

	var layer := Node2D.new()
	layer.name = "HakimiVfxLayer"
	layer.z_index = 5
	_visuals_ref.add_child(layer)
	_vfx_container_ref = layer
	return layer


func _on_spine_animation_started(_spine_sprite: Object, _animation_state: Object, _track_entry: Object) -> void:
	# 严格遵循 Godot 4 Release 防闪退铁律：回调中再次核验全部缓存节点引用
	if not is_instance_valid(self) or not is_instance_valid(_visuals_ref):
		return
	if not is_instance_valid(_spine_ref):
		_bind_spine_safely()
		if not is_instance_valid(_spine_ref):
			return

	# Phase 1 MVP 仅确保容器按需安全创建；Phase 2/4 接入全卡流派星刃/毒雾/残影 VFX 调度
	if _quality_tier > 0:
		var _layer := _ensure_vfx_container()


func _exit_tree() -> void:
	if is_instance_valid(_spine_ref) and _signal_connected and _spine_ref.has_signal("animation_started"):
		var cb := Callable(self, "_on_spine_animation_started")
		if _spine_ref.is_connected("animation_started", cb):
			_spine_ref.disconnect("animation_started", cb)
	_signal_connected = false
	_spine_ref = null
	_vfx_container_ref = null
	_visuals_ref = null

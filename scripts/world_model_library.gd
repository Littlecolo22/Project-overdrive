extends Node
class_name WorldModelLibrary

signal model_loaded(asset_path: String)
signal model_failed(asset_path: String, reason: String)

const MODEL_ROOTS := [ "res://assets/models", "user://asset_packs" ]
const MODEL_EXTENSIONS := [ "glb", "gltf" ]
var _model_paths: Array[String] = []
var _scene_cache: Dictionary = {}
var _scan_complete := false

func _ready() -> void:
	scan_models()

func scan_models() -> Array[String]:
	_model_paths.clear()
	for root in MODEL_ROOTS:
		_scan_directory(root)
	_model_paths.sort()
	_scan_complete = true
	return _model_paths.duplicate()

func _scan_directory(path: String) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.list_dir_begin()
	var entry := directory.get_next()
	while not entry.is_empty():
		if entry != "." and entry != "..":
			var child := path.path_join(entry)
			if directory.current_is_dir():
				_scan_directory(child)
			elif entry.get_extension().to_lower() in MODEL_EXTENSIONS:
				_model_paths.append(child)
		entry = directory.get_next()
	directory.list_dir_end()

func get_models(category: String = "") -> Array[Dictionary]:
	if not _scan_complete:
		scan_models()
	var results: Array[Dictionary] = []
	for asset_path in _model_paths:
		var relative := asset_path
		for root in MODEL_ROOTS:
			if asset_path.begins_with(root + "/"):
				relative = asset_path.trim_prefix(root + "/")
				if root == "user://asset_packs":
					var pack_separator := relative.find("/")
					if pack_separator >= 0:
						relative = relative.substr(pack_separator + 1)
				break
		var asset_category := relative.get_base_dir()
		if category.is_empty() or asset_category == category or asset_category.begins_with(category + "/"):
			results.append({
				"id": relative.get_basename(),
				"path": asset_path,
				"category": asset_category,
				"format": asset_path.get_extension().to_lower()
			})
	return results

func instantiate_model(asset_path: String) -> Node3D:
	if not _is_managed_model_path(asset_path):
		model_failed.emit(asset_path, "Model path is outside the managed model folders")
		return null
	if not FileAccess.file_exists(asset_path):
		model_failed.emit(asset_path, "Model file does not exist")
		return null
	var packed: PackedScene = _scene_cache.get(asset_path)
	if packed == null:
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		var error := document.append_from_file(asset_path, state)
		if error != OK:
			model_failed.emit(asset_path, "Godot could not import this glTF/GLB file: " + error_string(error))
			return null
		var generated := document.generate_scene(state)
		if generated == null:
			model_failed.emit(asset_path, "The glTF importer returned an empty scene")
			return null
		packed = PackedScene.new()
		var pack_error := packed.pack(generated)
		generated.free()
		if pack_error != OK:
			model_failed.emit(asset_path, "Could not cache imported model: " + error_string(pack_error))
			return null
		_scene_cache[asset_path] = packed
	var instance := packed.instantiate() as Node3D
	if instance == null:
		model_failed.emit(asset_path, "Imported root node is not Node3D")
		return null
	model_loaded.emit(asset_path)
	return instance

func clear_model_cache() -> void:
	_scene_cache.clear()

func _is_managed_model_path(path: String) -> bool:
	for root in MODEL_ROOTS:
		if path.begins_with(root + "/"):
			return true
	return false

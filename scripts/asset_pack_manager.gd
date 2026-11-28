extends Node
class_name AssetPackManager

signal pack_progress(pack_id: String, downloaded_bytes: int, total_bytes: int)
signal pack_installed(pack_id: String, install_path: String)
signal pack_failed(pack_id: String, reason: String)

# Pack URLs are deliberately unset until files are published to a stable release/CDN.
# The manager supports optional, user-controlled downloads rather than bloating the base APK.
const PACKS := {
	"city_hd": {"label": "HD City & Buildings", "target_mb": 1200, "url": ""},
	"vehicles": {"label": "Vehicles & Traffic", "target_mb": 300, "url": ""},
	"world": {"label": "World Environments & Props", "target_mb": 300, "url": ""},
	"animals": {"label": "Animals & Pets", "target_mb": 100, "url": ""},
	"audio": {"label": "Ambient Audio & Music", "target_mb": 100, "url": ""}
}
const PACK_ROOT := "user://asset_packs"
var active_downloads: Dictionary = {}

func get_pack_info(pack_id: String) -> Dictionary:
	return PACKS.get(pack_id, {}).duplicate(true)

func get_total_target_mb() -> int:
	var total := 0
	for pack in PACKS.values():
		total += int(pack.target_mb)
	return total

func is_installed(pack_id: String) -> bool:
	return DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(_pack_path(pack_id)))

func _pack_path(pack_id: String) -> String:
	return PACK_ROOT.path_join(pack_id)

func download_pack(pack_id: String, url_override: String = "") -> bool:
	if not PACKS.has(pack_id):
		pack_failed.emit(pack_id, "Unknown pack ID")
		return false
	if active_downloads.has(pack_id):
		return false
	var url: String = url_override if not url_override.is_empty() else str(PACKS[pack_id].url)
	if url.is_empty():
		pack_failed.emit(pack_id, "Pack has not been published yet. A release/CDN URL is required.")
		return false
	var request := HTTPRequest.new()
	request.timeout = 0.0
	add_child(request)
	active_downloads[pack_id] = request
	request.download_file = _pack_path(pack_id) + ".zip.part"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PACK_ROOT))
	request.request_completed.connect(_on_download_complete.bind(pack_id, request), CONNECT_ONE_SHOT)
	var err := request.request(url)
	if err != OK:
		active_downloads.erase(pack_id)
		request.queue_free()
		pack_failed.emit(pack_id, "HTTP request failed to start: " + error_string(err))
		return false
	return true

func _on_download_complete(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, pack_id: String, request: HTTPRequest) -> void:
	active_downloads.erase(pack_id)
	request.queue_free()
	var partial := _pack_path(pack_id) + ".zip.part"
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(partial))
		pack_failed.emit(pack_id, "Download failed (result %s, HTTP %s)" % [result, response_code])
		return
	var partial_abs := ProjectSettings.globalize_path(partial)
	if not FileAccess.file_exists(partial_abs) or FileAccess.get_file_as_bytes(partial_abs).is_empty():
		pack_failed.emit(pack_id, "Downloaded archive is missing or empty")
		return
	var zip_path := _pack_path(pack_id) + ".zip"
	var rename_err := DirAccess.rename_absolute(ProjectSettings.globalize_path(partial), ProjectSettings.globalize_path(zip_path))
	if rename_err != OK:
		pack_failed.emit(pack_id, "Could not finalize downloaded archive: " + error_string(rename_err))
		return
	var install_dir := _pack_path(pack_id)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(install_dir))
	var zip := ZIPReader.new()
	var open_err := zip.open(zip_path)
	if open_err != OK:
		pack_failed.emit(pack_id, "Archive is invalid or unsupported")
		return
	for entry in zip.get_files():
		if entry.begins_with("/") or entry.contains("..") or entry.contains(":"):
			zip.close()
			pack_failed.emit(pack_id, "Archive contains an unsafe path")
			return
		var destination := install_dir.path_join(entry)
		if entry.ends_with("/"):
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(destination))
			continue
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(destination.get_base_dir()))
		var file := FileAccess.open(destination, FileAccess.WRITE)
		if file == null:
			zip.close()
			pack_failed.emit(pack_id, "Unable to write extracted file: " + entry)
			return
		file.store_buffer(zip.read_file(entry))
		file.close()
	zip.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(zip_path))
	pack_installed.emit(pack_id, install_dir)

func remove_pack(pack_id: String) -> bool:
	if not PACKS.has(pack_id) or active_downloads.has(pack_id):
		return false
	var path := ProjectSettings.globalize_path(_pack_path(pack_id))
	if not DirAccess.dir_exists_absolute(path):
		return false
	return _remove_tree(path)

func _remove_tree(path: String) -> bool:
	var dir := DirAccess.open(path)
	if dir == null:
		return false
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		if entry != "." and entry != "..":
			var child := path.path_join(entry)
			if dir.current_is_dir():
				if not _remove_tree(child):
					dir.list_dir_end()
					return false
			else:
				DirAccess.remove_absolute(child)
		entry = dir.get_next()
	dir.list_dir_end()
	return DirAccess.remove_absolute(path) == OK

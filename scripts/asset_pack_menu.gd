extends CanvasLayer
class_name AssetPackMenu

const MANAGER_SCRIPT := preload("res://scripts/asset_pack_manager.gd")
var manager: Node
var panel: PanelContainer
var status_label: Label
var model_count_label: Label

func _ready() -> void:
	manager = Node.new()
	manager.set_script(MANAGER_SCRIPT)
	add_child(manager)
	manager.pack_installed.connect(_on_pack_installed)
	manager.pack_failed.connect(_on_pack_failed)
	_build_ui()
	_refresh_model_status()

func _build_ui() -> void:
	var toggle := Button.new()
	toggle.text = "CONTENT"
	toggle.position = Vector2(18, 18)
	toggle.size = Vector2(116, 48)
	toggle.add_theme_font_size_override("font_size", 18)
	toggle.pressed.connect(_toggle_panel)
	add_child(toggle)
	panel = PanelContainer.new()
	panel.position = Vector2(18, 74)
	panel.size = Vector2(360, 480)
	panel.visible = false
	add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	panel.add_child(outer)
	var title := Label.new()
	title.text = "WORLD EXPANSION PACKS"
	title.add_theme_font_size_override("font_size", 22)
	outer.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "2 GB target • Optional downloads"
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outer.add_child(subtitle)
	for pack_id in ["city_hd", "vehicles", "world", "animals", "audio"]:
		var info: Dictionary = manager.get_pack_info(pack_id)
		var row := HBoxContainer.new()
		outer.add_child(row)
		var label := Label.new()
		label.text = "%s  (%d MB)" % [info.label, info.target_mb]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(label)
		var button := Button.new()
		button.text = "Installed" if manager.is_installed(pack_id) else "Unavailable"
		button.disabled = true
		row.add_child(button)
	model_count_label = Label.new()
	model_count_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outer.add_child(model_count_label)
	status_label = Label.new()
	status_label.text = "Pack files are being sourced and hosted; download links are not live yet."
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outer.add_child(status_label)
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(func(): panel.visible = false)
	outer.add_child(close)

func _toggle_panel() -> void:
	panel.visible = not panel.visible

func _on_pack_installed(pack_id: String, _path: String) -> void:
	WorldModels.scan_models()
	_refresh_model_status()
	status_label.text = "Installed: " + pack_id

func _on_pack_failed(pack_id: String, reason: String) -> void:
	status_label.text = "%s: %s" % [pack_id, reason]

func _refresh_model_status() -> void:
	if model_count_label == null:
		return
	var models: Array[Dictionary] = WorldModels.get_models()
	var categories: Dictionary = {}
	for model in models:
		var category := str(model.get("category", "uncategorized"))
		categories[category] = int(categories.get(category, 0)) + 1
	var category_lines: PackedStringArray = []
	for category in categories.keys():
		category_lines.append("%s: %d" % [category, categories[category]])
	category_lines.sort()
	model_count_label.text = "Imported 3D models: %d" % models.size()
	if not category_lines.is_empty():
		model_count_label.text += "\\n" + "\\n".join(category_lines)

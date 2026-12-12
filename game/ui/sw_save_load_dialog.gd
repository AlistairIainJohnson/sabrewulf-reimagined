class_name SwSaveLoadDialog
extends CanvasLayer

signal save_requested(slot: int)
signal load_requested(slot: int)
signal closed()

const SAVES_PATH: String = "user://saves.json"

var _panel: PanelContainer
var _slot_labels: Array[Label] = []
var _saves: Array = [{}, {}, {}]

func _init() -> void:
	layer = 35

func _ready() -> void:
	_load_file()
	_build_ui()

func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(580, 220)
	_panel.size = Vector2(760, 560)
	_panel.visible = false
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	_panel.add_child(vbox)

	var title := Label.new()
	title.text = "EXPEDITION SAVE / LOAD (3 SLOTS)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	vbox.add_child(title)

	for i in range(3):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		vbox.add_child(row)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 20)
		row.add_child(lbl)
		_slot_labels.append(lbl)

		var idx := i
		var sb := Button.new()
		sb.text = "Save"
		sb.add_theme_font_size_override("font_size", 20)
		sb.pressed.connect(func(): save_requested.emit(idx))
		row.add_child(sb)

		var lb := Button.new()
		lb.text = "Load"
		lb.add_theme_font_size_override("font_size", 20)
		lb.pressed.connect(func(): load_requested.emit(idx))
		row.add_child(lb)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.add_theme_font_size_override("font_size", 22)
	close_btn.pressed.connect(func():
		_panel.visible = false
		closed.emit()
	)
	vbox.add_child(close_btn)
	refresh_labels()

func open() -> void:
	_load_file()
	refresh_labels()
	_panel.visible = true

func write_slot(slot: int, state: Dictionary) -> void:
	if slot < 0 or slot >= 3:
		return
	state["saved_at"] = Time.get_datetime_string_from_system()
	_saves[slot] = state
	var f := FileAccess.open(SAVES_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_saves, "\t"))
	refresh_labels()

func read_slot(slot: int) -> Dictionary:
	_load_file()
	if slot < 0 or slot >= 3:
		return {}
	return _saves[slot]

func _load_file() -> void:
	if not FileAccess.file_exists(SAVES_PATH):
		return
	var f := FileAccess.open(SAVES_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_ARRAY and parsed.size() == 3:
		_saves = parsed

func refresh_labels() -> void:
	for i in range(3):
		var d: Dictionary = _saves[i] if typeof(_saves[i]) == TYPE_DICTIONARY else {}
		if d.is_empty():
			_slot_labels[i].text = "Slot %d: — Empty —" % (i + 1)
		else:
			var sc: Array = d.get("scores", [0, 0])
			var ap := int(d.get("active_player", 0))
			var rm := int(d.get("room", 0))
			var ts := str(d.get("saved_at", ""))
			_slot_labels[i].text = "Slot %d: Score %06d | Room 0x%02X | %s" % [i + 1, int(sc[ap]), rm, ts]

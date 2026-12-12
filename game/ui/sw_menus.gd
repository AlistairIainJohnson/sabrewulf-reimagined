class_name SwMenus
extends CanvasLayer

signal start_requested(mode: int, two_player: bool)
signal resume_requested()
signal settings_requested()
signal save_load_requested()
signal refresh_leaderboard_requested()
signal quit_to_title_requested()

var _title_panel: PanelContainer
var _pause_panel: PanelContainer
var _hof_label: Label
var _start_btn: Button

func _init() -> void:
	layer = 30

func _ready() -> void:
	_build_title()
	_build_pause()

func _build_title() -> void:
	_title_panel = PanelContainer.new()
	_title_panel.position = Vector2(520, 40)
	_title_panel.size = Vector2(880, 1000)
	_title_panel.visible = false
	add_child(_title_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_title_panel.add_child(vbox)

	var logo_tex := load("res://assets/ui/title_logo.png") as Texture2D
	if logo_tex != null:
		var logo := TextureRect.new()
		logo.texture = logo_tex
		logo.custom_minimum_size = Vector2(490, 436)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vbox.add_child(logo)
	else:
		var title := Label.new()
		title.text = "SABRE WULF REIMAGINED"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 46)
		vbox.add_child(title)

	var sub := Label.new()
	sub.text = "1984 Ultimate Play the Game Homage"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 20)
	vbox.add_child(sub)

	_start_btn = Button.new()
	_start_btn.text = "Start Expedition  (1P)"
	_start_btn.add_theme_font_size_override("font_size", 24)
	_start_btn.pressed.connect(func():
		_title_panel.visible = false
		start_requested.emit(SwConstants.GameMode.REIMAGINED, false)
	)
	vbox.add_child(_start_btn)
	_add_btn(vbox, "Load Saved Expedition (3 Slots)", func(): save_load_requested.emit())
	_add_btn(vbox, "Settings & Accessibility", func(): settings_requested.emit())
	_add_btn(vbox, "Refresh Global Leaderboard", func(): refresh_leaderboard_requested.emit())

	_hof_label = Label.new()
	_hof_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hof_label.add_theme_font_size_override("font_size", 17)
	vbox.add_child(_hof_label)

func _build_pause() -> void:
	_pause_panel = PanelContainer.new()
	_pause_panel.position = Vector2(640, 220)
	_pause_panel.size = Vector2(640, 600)
	_pause_panel.visible = false
	add_child(_pause_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_pause_panel.add_child(vbox)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	vbox.add_child(title)

	_add_btn(vbox, "Resume", func():
		_pause_panel.visible = false
		resume_requested.emit()
	)
	_add_btn(vbox, "Save / Load Expedition", func(): save_load_requested.emit())
	_add_btn(vbox, "Settings & Accessibility", func(): settings_requested.emit())
	_add_btn(vbox, "Quit to Title", func():
		_pause_panel.visible = false
		quit_to_title_requested.emit()
	)

func _add_btn(parent: Control, text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(cb)
	parent.add_child(b)

func update_start_label(_mode: int, two_player: bool) -> void:
	if _start_btn == null:
		return
	var p_str := "2P" if two_player else "1P"
	_start_btn.text = "Start Expedition  (%s)" % p_str

func show_title(hall_of_fame: Array, is_global: bool = false) -> void:
	update_leaderboard(hall_of_fame, is_global)
	_title_panel.visible = true
	_pause_panel.visible = false

func update_leaderboard(entries: Array, is_global: bool = false) -> void:
	var header := "— GLOBAL LEADERBOARD —" if is_global else "— LOCAL HALL OF FAME —"
	var lines: Array[String] = [header]
	var max_rows := mini(8, entries.size())
	for i in range(max_rows):
		var entry: Dictionary = entries[i]
		var pname := str(entry.get("name", entry.get("initials", "SABREMAN")))
		var sc := int(entry.get("score", 0))
		var m := str(entry.get("mode", "HD"))
		var pct := float(entry.get("pct", 0.0))
		lines.append("%d. %-12s %06d  [%s %.0f%%]" % [i + 1, pname, sc, m, pct])
	_hof_label.text = "\n".join(lines)

func hide_all() -> void:
	_title_panel.visible = false
	_pause_panel.visible = false

func toggle_pause() -> bool:
	if _title_panel.visible:
		return false
	_pause_panel.visible = not _pause_panel.visible
	return _pause_panel.visible

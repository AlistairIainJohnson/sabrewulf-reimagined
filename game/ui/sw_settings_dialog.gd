class_name SwSettingsDialog
extends CanvasLayer

signal settings_changed(cfg: Dictionary)
signal closed()

const SETTINGS_PATH: String = "user://settings.json"

var _panel: PanelContainer
var _players_opt: OptionButton
var _invuln_chk: CheckButton
var _inf_lives_chk: CheckButton
var _modern_sword_chk: CheckButton
var _shared_orchid_chk: CheckButton
var _reveal_amulets_chk: CheckButton
var _music_slider: HSlider
var _sfx_slider: HSlider
var _amb_slider: HSlider

var config: Dictionary = {
	"players": 1,
	"invulnerable": false,
	"infinite_lives": false,
	"modern_sword": false,
	"shared_orchid": false,
	"reveal_amulets_on_map": false,
	"music_vol": 0.8,
	"sfx_vol": 0.9,
	"ambience_vol": 0.7,
}

func _init() -> void:
	layer = 35

func _ready() -> void:
	load_settings()
	_build_ui()

func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(590, 120)
	_panel.size = Vector2(740, 840)
	_panel.visible = false
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_panel.add_child(vbox)

	var title := Label.new()
	title.text = "SETTINGS & ACCESSIBILITY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	vbox.add_child(title)

	_players_opt = _add_option(vbox, "Players", ["1 Player", "2 Players (Alternating)"], 1 if int(config.get("players", 1)) == 2 else 0, func(idx: int):
		config["players"] = 2 if idx == 1 else 1
		_emit_and_save()
	)

	_invuln_chk = _add_toggle(vbox, "Invulnerability", bool(config["invulnerable"]), func(v: bool): config["invulnerable"] = v; _emit_and_save())
	_inf_lives_chk = _add_toggle(vbox, "Infinite Lives", bool(config["infinite_lives"]), func(v: bool): config["infinite_lives"] = v; _emit_and_save())
	_modern_sword_chk = _add_toggle(vbox, "Modern Sword Forgiveness (Wider Reach)", bool(config["modern_sword"]), func(v: bool): config["modern_sword"] = v; _emit_and_save())
	_shared_orchid_chk = _add_toggle(vbox, "Shared Orchid Timer Across Rooms", bool(config["shared_orchid"]), func(v: bool): config["shared_orchid"] = v; _emit_and_save())
	_reveal_amulets_chk = _add_toggle(vbox, "Reveal Amulets on Map (Cheat)", bool(config["reveal_amulets_on_map"]), func(v: bool): config["reveal_amulets_on_map"] = v; _emit_and_save())

	_music_slider = _add_slider(vbox, "Music Volume", float(config["music_vol"]), func(v: float): config["music_vol"] = v; _emit_and_save())
	_sfx_slider = _add_slider(vbox, "SFX Volume", float(config["sfx_vol"]), func(v: float): config["sfx_vol"] = v; _emit_and_save())
	_amb_slider = _add_slider(vbox, "Ambience Volume", float(config["ambience_vol"]), func(v: float): config["ambience_vol"] = v; _emit_and_save())

	var close_btn := Button.new()
	close_btn.text = "Done"
	close_btn.add_theme_font_size_override("font_size", 24)
	close_btn.pressed.connect(func():
		_panel.visible = false
		closed.emit()
	)
	vbox.add_child(close_btn)

func _add_option(parent: Control, label: String, items: Array[String], init_idx: int, cb: Callable) -> OptionButton:
	var hbox := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size = Vector2(240, 0)
	lbl.add_theme_font_size_override("font_size", 22)
	hbox.add_child(lbl)
	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt.add_theme_font_size_override("font_size", 20)
	for item in items:
		opt.add_item(item)
	opt.selected = clampi(init_idx, 0, items.size() - 1)
	opt.item_selected.connect(cb)
	hbox.add_child(opt)
	parent.add_child(hbox)
	return opt

func _add_toggle(parent: Control, label: String, init_val: bool, cb: Callable) -> CheckButton:
	var chk := CheckButton.new()
	chk.text = label
	chk.button_pressed = init_val
	chk.add_theme_font_size_override("font_size", 22)
	chk.toggled.connect(cb)
	parent.add_child(chk)
	return chk

func _add_slider(parent: Control, label: String, init_val: float, cb: Callable) -> HSlider:
	var hbox := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size = Vector2(240, 0)
	lbl.add_theme_font_size_override("font_size", 20)
	hbox.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = init_val
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(cb)
	hbox.add_child(sl)
	parent.add_child(hbox)
	return sl

func open() -> void:
	_panel.visible = true

func _emit_and_save() -> void:
	save_settings()
	settings_changed.emit(config)

func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		for k in parsed.keys():
			config[k] = parsed[k]

func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(config, "\t"))

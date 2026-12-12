class_name SwEndScreen
extends CanvasLayer

signal score_submitted(initials: String)
signal retry_requested()
signal title_requested()

var _panel: PanelContainer
var _header_lbl: Label
var _stats_lbl: Label
var _initials_edit: LineEdit

func _init() -> void:
	layer = 32

func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(580, 220)
	_panel.size = Vector2(760, 560)
	_panel.visible = false
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	_panel.add_child(vbox)

	_header_lbl = Label.new()
	_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_lbl.add_theme_font_size_override("font_size", 42)
	vbox.add_child(_header_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.add_theme_font_size_override("font_size", 24)
	vbox.add_child(_stats_lbl)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 12)
	vbox.add_child(hbox)

	var ilbl := Label.new()
	ilbl.text = "Explorer Name:"
	ilbl.add_theme_font_size_override("font_size", 22)
	hbox.add_child(ilbl)

	_initials_edit = LineEdit.new()
	_initials_edit.text = "SABREMAN"
	_initials_edit.max_length = 12
	_initials_edit.custom_minimum_size = Vector2(220, 0)
	_initials_edit.add_theme_font_size_override("font_size", 22)
	hbox.add_child(_initials_edit)

	var sub_btn := Button.new()
	sub_btn.text = "Record Score"
	sub_btn.add_theme_font_size_override("font_size", 22)
	sub_btn.pressed.connect(func():
		score_submitted.emit(_initials_edit.text)
		sub_btn.disabled = true
	)
	hbox.add_child(sub_btn)

	var retry_btn := Button.new()
	retry_btn.text = "Play Again"
	retry_btn.add_theme_font_size_override("font_size", 24)
	retry_btn.pressed.connect(func():
		_panel.visible = false
		retry_requested.emit()
	)
	vbox.add_child(retry_btn)

	var title_btn := Button.new()
	title_btn.text = "Title Menu"
	title_btn.add_theme_font_size_override("font_size", 24)
	title_btn.pressed.connect(func():
		_panel.visible = false
		title_requested.emit()
	)
	vbox.add_child(title_btn)

func show_summary(victory: bool, score: int, pct: float, elapsed_ticks: int) -> void:
	_header_lbl.text = "VICTORY — THE UNDERWURLDE AWAITS!" if victory else "EXPEDITION ENDED"
	var sec := elapsed_ticks / 50
	@warning_ignore("integer_division")
	var mins := sec / 60
	_stats_lbl.text = "Final Score: %06d\nMap Completion (2x): %.1f%%\nTime: %02d:%02d" % [score, pct, mins, sec % 60]
	_panel.visible = true

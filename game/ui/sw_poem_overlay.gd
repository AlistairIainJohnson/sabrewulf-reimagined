class_name SwPoemOverlay
extends CanvasLayer

var _panel: PanelContainer
var _text_lbl: Label
var _timer: float = 0.0

func _init() -> void:
	layer = 20

func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(510, 680)
	_panel.size = Vector2(900, 260)
	_panel.visible = false
	add_child(_panel)

	_text_lbl = Label.new()
	_text_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text_lbl.add_theme_font_size_override("font_size", 30)
	_panel.add_child(_text_lbl)

func show_poem(lines: Array) -> void:
	var joined := "\n".join(lines)
	_text_lbl.text = joined
	_panel.visible = true
	_timer = 4.5

func _process(delta: float) -> void:
	if _panel.visible:
		_timer -= delta
		if _timer <= 0.0:
			_panel.visible = false

class_name SwOrchidToast
extends CanvasLayer

var _panel: PanelContainer
var _label: Label
var _timer: float = 0.0

func _init() -> void:
	layer = 22

func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(540, 126)
	_panel.size = Vector2(840, 64)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	add_child(_panel)

	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 24)
	_panel.add_child(_label)

func show_orchid_effect(effect_state: int) -> void:
	var msg := "PURE LOTUS! Mind cleared — back to normal."
	var col := Color(0.95, 0.94, 0.88, 1.0)
	match effect_state:
		SwConstants.OrchidEffectState.CYAN_TURBO_INVULN:
			msg = "SAPPHIRE RUSH! Turbo boots & iron skin!"
			col = Color(0.35, 0.95, 1.0, 1.0)
		SwConstants.OrchidEffectState.RED_SLOW_INVULN:
			msg = "CRIMSON HEAVY! Slow march, unbreakable!"
			col = Color(1.0, 0.42, 0.42, 1.0)
		SwConstants.OrchidEffectState.PURPLE_INVERT_INVULN:
			msg = "VERTIGO VIOLET! Left is right, up is down!"
			col = Color(0.92, 0.48, 1.0, 1.0)
		SwConstants.OrchidEffectState.YELLOW_STUN_INVULN:
			msg = "DROWSY GOLD! Jungle nap — untouchable!"
			col = Color(1.0, 0.90, 0.30, 1.0)

	_label.text = msg
	_label.modulate = col
	_panel.modulate.a = 1.0
	_panel.visible = true
	_timer = 2.6

func _process(delta: float) -> void:
	if not _panel.visible:
		return
	_timer -= delta
	if _timer <= 0.0:
		_panel.visible = false
	elif _timer < 0.6:
		_panel.modulate.a = clampf(_timer / 0.6, 0.0, 1.0)

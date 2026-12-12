class_name SwHud
extends CanvasLayer

var _session: SwGameSession = null
var _score_lbl: Label
var _lives_lbl: Label
var _pct_lbl: Label
var _orchid_lbl: Label
var _amulet_slots: Array[TextureRect] = []
var _last_score: int = -1
var _last_lives: int = -1
var _last_mask: int = -1
var _last_orchid: int = -1
var _last_orchid_sec: int = -1
var _last_pct: int = -1

func _init() -> void:
	layer = 5

func setup(session: SwGameSession) -> void:
	_session = session
	_build_ui()

func _build_ui() -> void:
	var bar := PanelContainer.new()
	bar.position = Vector2(240, 10)
	bar.size = Vector2(1440, 100)
	add_child(bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 28)
	bar.add_child(hbox)

	_score_lbl = Label.new()
	_score_lbl.add_theme_font_size_override("font_size", 28)
	hbox.add_child(_score_lbl)

	_lives_lbl = Label.new()
	_lives_lbl.add_theme_font_size_override("font_size", 26)
	hbox.add_child(_lives_lbl)

	_pct_lbl = Label.new()
	_pct_lbl.add_theme_font_size_override("font_size", 24)
	hbox.add_child(_pct_lbl)

	var amulet_box := HBoxContainer.new()
	amulet_box.add_theme_constant_override("separation", 8)
	hbox.add_child(amulet_box)
	var albl := Label.new()
	albl.text = "AMULET:"
	albl.add_theme_font_size_override("font_size", 22)
	amulet_box.add_child(albl)
	for i in range(4):
		var slot := TextureRect.new()
		slot.custom_minimum_size = Vector2(36, 36)
		slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		slot.texture = load("res://assets/sprites/amulet_%d.png" % i) as Texture2D
		slot.modulate = Color(0.22, 0.22, 0.25, 0.45)
		amulet_box.add_child(slot)
		_amulet_slots.append(slot)

	_orchid_lbl = Label.new()
	_orchid_lbl.add_theme_font_size_override("font_size", 22)
	hbox.add_child(_orchid_lbl)

func _process(_delta: float) -> void:
	if _session == null or not visible:
		return
	var p := _session.active_player
	var sc: int = _session.scores[p]
	if sc != _last_score:
		_last_score = sc
		_score_lbl.text = "%dUP  %06d" % [p + 1, sc]

	var lv: int = _session.lives[p]
	if lv != _last_lives:
		_last_lives = lv
		_lives_lbl.text = "LIVES: %d" % lv

	var dv: int = _session.double_visited_counts[p]
	var pct_int := int((float(dv) / float(SwConstants.TOTAL_ROOMS)) * 100.0)
	if pct_int != _last_pct:
		_last_pct = pct_int
		_pct_lbl.text = "MAP: %d%%" % pct_int

	var mask := _session.sabreman.amulet_mask
	if mask != _last_mask:
		_last_mask = mask
		for i in range(4):
			_amulet_slots[i].modulate = Color.WHITE if (mask & (1 << i)) != 0 else Color(0.22, 0.22, 0.25, 0.45)

	var ost := _session.sabreman.orchid_state
	var warn := _session.sabreman.orchid_timer > 0 and _session.sabreman.orchid_timer <= SwConstants.ORCHID_WARNING_TICKS
	var sec := int(ceil(float(_session.sabreman.orchid_timer) / 50.0)) if warn else -1
	if ost != _last_orchid or sec != _last_orchid_sec:
		_last_orchid = ost
		_last_orchid_sec = sec
		var suffix := (" %ds!" % sec) if warn else ""
		match ost:
			SwConstants.OrchidEffectState.CYAN_TURBO_INVULN: _orchid_lbl.text = "[CYAN: TURBO%s]" % suffix
			SwConstants.OrchidEffectState.RED_SLOW_INVULN: _orchid_lbl.text = "[RED: SLOW%s]" % suffix
			SwConstants.OrchidEffectState.PURPLE_INVERT_INVULN: _orchid_lbl.text = "[PURPLE: INVERT%s]" % suffix
			SwConstants.OrchidEffectState.YELLOW_STUN_INVULN: _orchid_lbl.text = "[YELLOW: STUN%s]" % suffix
			_: _orchid_lbl.text = "[M] MAP"
	_orchid_lbl.modulate.a = 0.35 if _session.sabreman.is_orchid_warning_white_phase() else 1.0

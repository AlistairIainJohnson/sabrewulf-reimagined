class_name SwWidescreenPanels
extends CanvasLayer

var _session: SwGameSession = null
var _radar_cells: Array[ColorRect] = []
var _stats_lbl: Label
var _last_room: int = -1
var _last_sec: int = -1

func _init() -> void:
	layer = 4

func setup(session: SwGameSession) -> void:
	_session = session
	_build_left_panel()
	_build_right_panel()

func _build_left_panel() -> void:
	var bg := ColorRect.new()
	bg.position = Vector2(0, 0)
	bg.size = Vector2(240, 1080)
	bg.color = Color(0.03, 0.06, 0.04, 1.0)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.position = Vector2(14, 24)
	panel.size = Vector2(212, 1032)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var r_title := Label.new()
	r_title.text = "LOCAL RADAR"
	r_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_title.add_theme_font_size_override("font_size", 20)
	vbox.add_child(r_title)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	vbox.add_child(grid)

	for _i in range(25):
		var cr := ColorRect.new()
		cr.custom_minimum_size = Vector2(32, 32)
		cr.color = Color(0.1, 0.12, 0.1)
		grid.add_child(cr)
		_radar_cells.append(cr)

	var legend := Label.new()
	legend.text = "CONTROLS\n\nWASD / Arrows\n  Move\nSpace / Enter\n  Fence (L/R)\nM : Full Map\nN : Mute\nEsc/P: Pause"
	legend.add_theme_font_size_override("font_size", 16)
	vbox.add_child(legend)

func _build_right_panel() -> void:
	var bg := ColorRect.new()
	bg.position = Vector2(1680, 0)
	bg.size = Vector2(240, 1080)
	bg.color = Color(0.03, 0.06, 0.04, 1.0)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.position = Vector2(1694, 24)
	panel.size = Vector2(212, 1032)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var o_title := Label.new()
	o_title.text = "ORCHID GUIDE"
	o_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	o_title.add_theme_font_size_override("font_size", 20)
	vbox.add_child(o_title)

	var guide := Label.new()
	guide.text = "WHITE:\n  Clears effects\n\nCYAN:\n  Turbo + Invuln\n\nRED:\n  Slow + Invuln\n\nPURPLE:\n  Invert + Invuln\n\nYELLOW:\n  Sit Stun + Invuln"
	guide.add_theme_font_size_override("font_size", 16)
	vbox.add_child(guide)

	_stats_lbl = Label.new()
	_stats_lbl.text = "ROOMS 2x: 0/256\nTIME: 00:00"
	_stats_lbl.add_theme_font_size_override("font_size", 17)
	vbox.add_child(_stats_lbl)

func _process(_delta: float) -> void:
	if _session == null or not visible:
		return
	var cur := _session.sabreman.actor.room
	var sec := _session.elapsed_ticks / 50
	if cur != _last_room or sec != _last_sec:
		_last_room = cur
		_last_sec = sec
		_refresh_radar(cur)
		var dv: int = _session.double_visited_counts[_session.active_player]
		@warning_ignore("integer_division")
		var mins := sec / 60
		var rem_s := sec % 60
		_stats_lbl.text = "ROOMS 2x: %d/256\nTIME: %02d:%02d" % [dv, mins, rem_s]

func _refresh_radar(cur: int) -> void:
	var vc: PackedInt32Array = _session.visit_counts[_session.active_player]
	var crow := cur >> 4
	var ccol := cur & 0x0F
	var idx := 0
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var rr := (crow + dy + 16) & 0x0F
			var cc := (ccol + dx + 16) & 0x0F
			var r := (rr << 4) | cc
			var cnt := vc[r]
			var col := Color(0.10, 0.12, 0.13)
			if cnt == 1:
				col = Color(0.24, 0.50, 0.26)
			elif cnt >= 2:
				col = Color(0.20, 0.84, 0.38)
			if r == SwConstants.GUARDIAN_ROOM:
				col = Color(0.20, 0.72, 0.85)
			if dx == 0 and dy == 0:
				col = Color(0.98, 0.86, 0.22)
			_radar_cells[idx].color = col
			idx += 1

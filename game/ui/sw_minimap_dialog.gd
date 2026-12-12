class_name SwMinimapDialog
extends CanvasLayer

const CELL_SIZE: float = 38.0
const CELL_GAP: float = 4.0
const GRID_STEP: float = CELL_SIZE + CELL_GAP

var _session: SwGameSession = null
var _panel: PanelContainer
var _map_canvas: Control
var _cell_colors: PackedColorArray = PackedColorArray()
var _info_lbl: Label
var _last_hover_room: int = -1
var reveal_amulets: bool = false

func _init() -> void:
	layer = 25
	_cell_colors.resize(256)

func setup(session: SwGameSession) -> void:
	_session = session
	_panel = PanelContainer.new()
	_panel.position = Vector2(600, 140)
	_panel.size = Vector2(720, 800)
	_panel.visible = false
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_panel.add_child(vbox)

	var title := Label.new()
	title.text = "CARTOGRAPHER'S MAP (16x16)  —  [M] TO CLOSE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title)

	_map_canvas = Control.new()
	_map_canvas.custom_minimum_size = Vector2(16.0 * CELL_SIZE + 15.0 * CELL_GAP, 16.0 * CELL_SIZE + 15.0 * CELL_GAP)
	_map_canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_map_canvas.draw.connect(_on_map_draw)
	_map_canvas.gui_input.connect(_on_map_gui_input)
	vbox.add_child(_map_canvas)

	_info_lbl = Label.new()
	_info_lbl.text = "Hover or click a room to inspect."
	_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info_lbl.add_theme_font_size_override("font_size", 20)
	vbox.add_child(_info_lbl)

func set_reveal_amulets(enabled: bool) -> void:
	reveal_amulets = enabled
	if _panel != null and _panel.visible:
		refresh()

func toggle_map() -> void:
	_panel.visible = not _panel.visible
	if _panel.visible:
		refresh()

func refresh() -> void:
	if _session == null:
		return
	var vc: PackedInt32Array = _session.visit_counts[_session.active_player]
	var cur := _session.sabreman.actor.room
	for r in range(256):
		var count := vc[r]
		var col := Color(0.14, 0.15, 0.18)
		if count == 1:
			col = Color(0.28, 0.56, 0.30)
		elif count >= 2:
			col = Color(0.22, 0.88, 0.42)
		if _is_amulet_visible_in_room(r):
			col = Color(0.95, 0.65, 0.15)
		if r == SwConstants.GUARDIAN_ROOM:
			col = Color(0.22, 0.78, 0.88)
		if r == cur:
			col = Color(1.0, 0.92, 0.25)
		_cell_colors[r] = col
	_map_canvas.queue_redraw()
	_inspect_room(cur)

func _on_map_draw() -> void:
	var border_col := Color(0.05, 0.06, 0.05, 0.7)
	for r in range(256):
		var gx := float(r & 0x0F) * GRID_STEP
		var gy := float(r >> 4) * GRID_STEP
		var rect := Rect2(gx, gy, CELL_SIZE, CELL_SIZE)
		_map_canvas.draw_rect(rect, _cell_colors[r], true)
		_map_canvas.draw_rect(rect, border_col, false, 1.0)

func _on_map_gui_input(event: InputEvent) -> void:
	var pos := Vector2(-1, -1)
	var is_click := false
	if event is InputEventMouseMotion:
		pos = (event as InputEventMouseMotion).position
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			pos = mb.position
			is_click = true
	if pos.x < 0.0 or pos.y < 0.0:
		return
	var col := int(pos.x / GRID_STEP)
	var row := int(pos.y / GRID_STEP)
	if col < 0 or col >= 16 or row < 0 or row >= 16:
		return
	if fmod(pos.x, GRID_STEP) > CELL_SIZE or fmod(pos.y, GRID_STEP) > CELL_SIZE:
		return
	var room_idx := (row << 4) | col
	if is_click or room_idx != _last_hover_room:
		_last_hover_room = room_idx
		_inspect_room(room_idx)

func _inspect_room(r: int) -> void:
	if _session == null:
		return
	var vc: PackedInt32Array = _session.visit_counts[_session.active_player]
	var cnt := vc[r]
	var tags: Array[String] = []
	if r == _session.sabreman.actor.room:
		tags.append("YOU ARE HERE")
	if r == SwConstants.GUARDIAN_ROOM:
		tags.append("GUARDIAN GATE")
	if _is_amulet_visible_in_room(r):
		tags.append("AMULET PIECE")
	if r in _session.discovered_life_rooms:
		tags.append("EXTRA LIFE STATUE")
	var tag_str := "  |  ".join(tags) if not tags.is_empty() else "Jungle"
	_info_lbl.text = "Room 0x%02X (%d,%d)  —  Visited: %d/2  —  %s" % [r, r & 0x0F, r >> 4, mini(2, cnt), tag_str]

func _is_amulet_visible_in_room(r: int) -> bool:
	if _session == null:
		return false
	if r in _session.discovered_amulet_rooms:
		return true
	if reveal_amulets:
		for i in range(_session.amulet_actors.size()):
			var aa := _session.amulet_actors[i]
			if aa.active and aa.room == r and (_session.sabreman.amulet_mask & (1 << i)) == 0:
				return true
	return false

class_name SwWorldData
extends RefCounted

var grid: PackedInt32Array = PackedInt32Array()
var room_templates: Array = []
var flora_blocks: Dictionary = {}
var template_colliders_classic: Array = []
var template_colliders_reimagined: Array = []

var amulet_start_sets: Array = []
var initial_actors: Array = []
var orchid_colours: PackedInt32Array = PackedInt32Array()
var orchid_positions: Array = []
var object_slots: Array = []
var room_objects: Array = []
var poems: Array = []

func load_from_disk(
	world_path: String = "res://data/world_map.json",
	placement_path: String = "res://data/placement_tables.json"
) -> bool:
	var wf := FileAccess.open(world_path, FileAccess.READ)
	if wf == null:
		push_error("SwWorldData: Failed to open " + world_path)
		return false
	var wjson: Variant = JSON.parse_string(wf.get_as_text())
	if typeof(wjson) != TYPE_DICTIONARY:
		push_error("SwWorldData: Invalid JSON in " + world_path)
		return false
	var wdict: Dictionary = wjson

	grid.resize(SwConstants.TOTAL_ROOMS)
	var raw_grid: Array = wdict["grid"]
	for i in range(SwConstants.TOTAL_ROOMS):
		grid[i] = int(raw_grid[i])

	room_templates = wdict["room_templates"]
	flora_blocks = wdict["flora_blocks"]
	_build_colliders()

	var pf := FileAccess.open(placement_path, FileAccess.READ)
	if pf == null:
		push_error("SwWorldData: Failed to open " + placement_path)
		return false
	var pjson: Variant = JSON.parse_string(pf.get_as_text())
	if typeof(pjson) != TYPE_DICTIONARY:
		push_error("SwWorldData: Invalid JSON in " + placement_path)
		return false
	var pdict: Dictionary = pjson

	amulet_start_sets = pdict["amulet_start_sets"]
	initial_actors = pdict["initial_actors"]
	orchid_colours.resize(pdict["orchid_colours"].size())
	for i in range(pdict["orchid_colours"].size()):
		orchid_colours[i] = int(pdict["orchid_colours"][i])
	orchid_positions = pdict["orchid_positions"]
	object_slots = pdict["object_slots"]
	room_objects = pdict["room_objects"]
	poems = pdict["poems"]
	return true

func _build_colliders() -> void:
	template_colliders_classic.clear()
	template_colliders_reimagined.clear()
	for tid in range(room_templates.size()):
		var stamps: Array = room_templates[tid]
		var classic_rects: Array[Rect2i] = []
		var reimagined_rects: Array[Rect2i] = []
		for stamp in stamps:
			var bg_addr: String = str(stamp["bg_addr"])
			var sx: int = int(stamp["x"])
			var sy: int = int(stamp["y"])
			var blk: Dictionary = flora_blocks.get(bg_addr, {})
			var w: int = int(blk.get("width_px", 8))
			var h: int = int(blk.get("height_px", 8))
			classic_rects.append(Rect2i(sx, sy, w, h))
			# Inset outer 2 logical pixels for non-solid leaf overhang in Reimagined mode
			var inset := 2 if (w > 8 and h > 8) else 1
			var rx := sx + inset
			var ry := sy + inset
			var rw := maxi(2, w - inset * 2)
			var rh := maxi(2, h - inset * 2)
			# Preserve border wall depth so Sabreman cannot slip past top/bottom/side walls at screen edges
			if sy <= 16 and sy + h <= 48:
				ry = sy
				rh = h
			if sy + h >= 192:
				rh = (sy + h) - ry
			if sx <= 0 and sx + w <= 32:
				rx = sx
				rw = w
			if sx + w >= 256:
				rw = (sx + w) - rx
			reimagined_rects.append(Rect2i(rx, ry, rw, rh))
		template_colliders_classic.append(classic_rects)
		template_colliders_reimagined.append(reimagined_rects)

func get_template_id(room_id: int) -> int:
	if room_id < 0 or room_id >= grid.size():
		return 0
	return grid[room_id]

func get_room_colliders(room_id: int, mode: int) -> Array[Rect2i]:
	var tid := get_template_id(room_id)
	if mode == SwConstants.GameMode.CLASSIC_1984:
		return template_colliders_classic[tid]
	return template_colliders_reimagined[tid]

static func get_neighbor_room(room_id: int, edge_flag: int) -> int:
	var row := room_id >> 4
	var col := room_id & 0x0F
	match edge_flag:
		SwConstants.EdgeFlag.LEFT:
			col = (col - 1 + 16) & 0x0F
		SwConstants.EdgeFlag.RIGHT:
			col = (col + 1) & 0x0F
		SwConstants.EdgeFlag.TOP:
			row = (row - 1 + 16) & 0x0F
		SwConstants.EdgeFlag.BOTTOM:
			row = (row + 1) & 0x0F
		_:
			return room_id
	return (row << 4) | col

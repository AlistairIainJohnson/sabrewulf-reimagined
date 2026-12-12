class_name SwActor
extends RefCounted

enum Kind {
	NONE = 0,
	SABREMAN = 1,
	RHINO = 2,
	TRIBESMAN = 3,
	FLAME = 4,
	WULF = 5,
	HIPPO = 6,
	GUARDIAN = 7,
	NASTY = 8,
	ORCHID = 9,
	OBJECT = 10,
	AMULET_PART = 11,
}

var kind: int = Kind.NONE
var active: bool = false
var sprite_id: int = 0
var room: int = 0
var sub_x: int = 0
var sub_y: int = 0
var vx_16th: int = 0
var vy_16th: int = 0
var width_px: int = 16
var height_px: int = 16
var facing_right: bool = true
var state_timer: int = 0
var flags: int = 0
var species_id: int = 0
var points_value: int = 0
var alert_flash: bool = false

func set_pos(px: int, py: int) -> void:
	sub_x = px * SwConstants.SUBPIXEL_SCALE
	sub_y = py * SwConstants.SUBPIXEL_SCALE

func get_x() -> int:
	return sub_x >> 4

func get_y() -> int:
	return sub_y >> 4

func get_xf() -> float:
	return float(sub_x) / float(SwConstants.SUBPIXEL_SCALE)

func get_yf() -> float:
	return float(sub_y) / float(SwConstants.SUBPIXEL_SCALE)

## Applies 1/16-px velocity and clamps to canonical 256x192 playfield (A44B).
func step_velocity(max_w: int = -1) -> int:
	var w := width_px if max_w < 0 else max_w
	sub_x += vx_16th
	sub_y += vy_16th

	var edge_flags: int = SwConstants.EdgeFlag.NONE
	var min_sub_x := 0
	var max_sub_x := (SwConstants.LOGICAL_WIDTH - w) * SwConstants.SUBPIXEL_SCALE
	var min_sub_y := SwConstants.HUD_TOP_Y * SwConstants.SUBPIXEL_SCALE
	var max_sub_y := (SwConstants.LOGICAL_HEIGHT - height_px) * SwConstants.SUBPIXEL_SCALE

	if sub_x < min_sub_x:
		sub_x = min_sub_x
		edge_flags |= SwConstants.EdgeFlag.LEFT
	elif sub_x > max_sub_x:
		sub_x = max_sub_x
		edge_flags |= SwConstants.EdgeFlag.RIGHT

	if sub_y < min_sub_y:
		sub_y = min_sub_y
		edge_flags |= SwConstants.EdgeFlag.TOP
	elif sub_y > max_sub_y:
		sub_y = max_sub_y
		edge_flags |= SwConstants.EdgeFlag.BOTTOM

	return edge_flags

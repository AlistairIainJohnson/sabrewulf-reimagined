class_name SwCollision
extends RefCounted

static func rects_overlap(ax: int, ay: int, aw: int, ah: int, bx: int, by: int, bw: int, bh: int) -> bool:
	return ax < bx + bw and ax + aw > bx and ay < by + bh and ay + ah > by

static func hits_any_rect(x: int, y: int, w: int, h: int, rects: Array[Rect2i]) -> bool:
	for r in rects:
		if rects_overlap(x, y, w, h, r.position.x, r.position.y, r.size.x, r.size.y):
			return true
	return false

## Resolves movement against room flora colliders with optional corner-sliding for Reimagined mode.
static func resolve_move(
	old_x: int,
	old_y: int,
	new_x: int,
	new_y: int,
	w: int,
	h: int,
	rects: Array[Rect2i],
	corner_slide: bool
) -> Vector2i:
	var rx := new_x
	var ry := old_y
	if hits_any_rect(rx, ry, w, h, rects):
		if corner_slide and new_x != old_x:
			var slid := false
			for offset in [-1, 1, -2, 2, -3, 3]:
				if not hits_any_rect(rx, ry + offset, w, h, rects):
					ry += offset
					slid = true
					break
			if not slid:
				rx = old_x
		else:
			rx = old_x

	var try_y := new_y if ry == old_y else ry
	if hits_any_rect(rx, try_y, w, h, rects):
		if corner_slide and new_y != old_y:
			var slid_y := false
			for offset in [-1, 1, -2, 2, -3, 3]:
				if not hits_any_rect(rx + offset, try_y, w, h, rects):
					rx += offset
					ry = try_y
					slid_y = true
					break
			if not slid_y:
				ry = old_y
		else:
			ry = old_y
	else:
		ry = try_y

	return Vector2i(rx, ry)

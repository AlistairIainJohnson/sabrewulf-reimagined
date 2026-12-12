class_name SwRng
extends RefCounted

var _state: int = 0x1984ACE1

func _init(seed_val: int = 0x1984ACE1) -> void:
	_state = seed_val if seed_val != 0 else 0x1984ACE1

func next_u32() -> int:
	var x := _state & 0xFFFFFFFF
	x ^= (x << 13) & 0xFFFFFFFF
	x ^= (x >> 17) & 0xFFFFFFFF
	x ^= (x << 5) & 0xFFFFFFFF
	_state = x
	return x

func next_int(max_exclusive: int) -> int:
	if max_exclusive <= 1:
		return 0
	return int(next_u32() % max_exclusive)

func next_range(min_inclusive: int, max_inclusive: int) -> int:
	if max_inclusive <= min_inclusive:
		return min_inclusive
	return min_inclusive + next_int(max_inclusive - min_inclusive + 1)

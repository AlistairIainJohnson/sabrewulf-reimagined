class_name SwGameSession
extends RefCounted

signal sabre_swung(facing_right: bool)
signal orchid_touched(effect_state: int)
signal orchid_warning_flash()
signal amulet_collected(piece_index: int, total_collected: int, poem_lines: Array)
signal amulet_proximity_ping(distance: int)
signal nasty_spawned()
signal nasty_exploded(points: int)
signal beast_knockback()
signal flame_spawned()
signal wulf_entered_room(present: bool)
signal room_changed(old_room: int, new_room: int, edge_flag: int)
signal player_died(lives_remaining: int)
signal game_won(completion_pct: float)
signal game_over(final_score: int)
signal score_changed(player_idx: int, score: int)
signal pickup_collected(is_extra_life: bool, points: int)
signal turn_swapped(active_player: int)

var world: SwWorldData = SwWorldData.new()
var rng: SwRng = SwRng.new()
var mode: int = SwConstants.GameMode.REIMAGINED
var preserve_shared_orchid_state: bool = false
var two_player_mode: bool = false
var invulnerable_mode: bool = false
var infinite_lives_mode: bool = false
var modern_sword_mode: bool = false

var sabreman: SwSabremanSim = SwSabremanSim.new()
var immortals: Array[SwActor] = []
var nasties: Array[SwActor] = []
var orchid_actor: SwActor = SwActor.new()
var amulet_actors: Array[SwActor] = []
var object_actors: Array[SwActor] = []

var active_player: int = 0
var scores: Array[int] = [0, 0]
var lives: Array[int] = [4, 4]
var amulet_masks: Array[int] = [0, 0]
var visit_counts: Array = [] # [player][256]
var double_visited_counts: Array[int] = [0, 0]

var orchid_states_by_template: Array[Dictionary] = []
var orchid_states_by_room: Array[Dictionary] = []
var room_object_tables: Array = [] # [player][256][2] -> { "type": int, "slot": int }
var amulet_rooms: Array[int] = []
var discovered_amulet_rooms: Array[int] = []
var discovered_life_rooms: Array[int] = []
var room_dwell_ticks: int = 0
var glide_freeze_ticks: int = 0
var elapsed_ticks: int = 0
var entry_x: int = 0x78
var entry_y: int = 0x70
var is_victory: bool = false
var is_game_over: bool = false

var hall_of_fame: Array[Dictionary] = []

func initialize(world_data: SwWorldData = null, seed_val: int = 0x1984ACE1) -> bool:
	rng = SwRng.new(seed_val)
	if world_data != null:
		world = world_data
	elif not world.load_from_disk():
		return false
	_init_hall_of_fame()
	return true

func start_new_game(p_mode: int = SwConstants.GameMode.REIMAGINED, p_two_player: bool = false) -> void:
	mode = p_mode
	two_player_mode = p_two_player
	preserve_shared_orchid_state = (mode == SwConstants.GameMode.CLASSIC_1984)
	active_player = 0
	scores = [0, 0]
	lives = [4, 4]
	amulet_masks = [0, 0]
	is_victory = false
	is_game_over = false
	glide_freeze_ticks = 0
	elapsed_ticks = 0
	discovered_amulet_rooms.clear()
	discovered_life_rooms.clear()

	visit_counts.clear()
	double_visited_counts = [0, 0]
	for _p in range(2):
		var arr := PackedInt32Array()
		arr.resize(SwConstants.TOTAL_ROOMS)
		visit_counts.append(arr)

	_init_orchids()
	_init_actors()
	_init_room_objects()
	entry_x = 0x78
	entry_y = 0x70
	_enter_room(SwConstants.START_ROOM, true)

func _init_hall_of_fame() -> void:
	hall_of_fame = [
		{"name": "ACG", "score": 15000, "mode": "84", "pct": 100.0},
		{"name": "TIM", "score": 12000, "mode": "HD", "pct": 82.0},
		{"name": "CHR", "score": 10000, "mode": "HD", "pct": 64.5},
		{"name": "WLF", "score": 7500, "mode": "84", "pct": 48.0},
		{"name": "SAB", "score": 5000, "mode": "HD", "pct": 31.0},
		{"name": "Z80", "score": 2500, "mode": "84", "pct": 12.5},
	]

func _init_orchids() -> void:
	orchid_states_by_template.clear()
	for _i in range(SwConstants.TOTAL_TEMPLATES):
		orchid_states_by_template.append(_random_orchid_state())
	orchid_states_by_room.clear()
	for _i in range(SwConstants.TOTAL_ROOMS):
		orchid_states_by_room.append(_random_orchid_state())

func _random_orchid_state() -> Dictionary:
	var c_idx := rng.next_int(world.orchid_colours.size())
	var col: int = world.orchid_colours[c_idx]
	return {"stage": rng.next_int(8), "growing_up": true, "colour": col, "timer": rng.next_range(20, 80)}

func _init_actors() -> void:
	immortals.clear()
	for i in range(world.initial_actors.size()):
		var def: Dictionary = world.initial_actors[i]
		var a := SwActor.new()
		a.active = (def["name"] != "flame_spare")
		a.room = int(def["room"])
		var start_x := int(def["x"])
		var start_y := int(def["y"])
		# Scale 1984 ~16Hz loop velocities to 50Hz simulation tick (~0.38x)
		a.vx_16th = int(round(float(int(def["vx_16th"])) * 0.38))
		a.vy_16th = int(round(float(int(def["vy_16th"])) * 0.38))
		a.width_px = 16
		a.height_px = 16
		a.facing_right = a.vx_16th >= 0
		match str(def["name"]):
			"sabreman":
				a.kind = SwActor.Kind.SABREMAN
			"rhino_1", "rhino_2", "rhino_3", "rhino_4":
				a.kind = SwActor.Kind.RHINO
				a.width_px = 24
				a.height_px = 22
				start_y = maxi(SwConstants.HUD_TOP_Y + 1, start_y - a.height_px)
			"tribesman_1", "tribesman_2", "tribesman_3":
				a.kind = SwActor.Kind.TRIBESMAN
			"flame_spare":
				a.kind = SwActor.Kind.FLAME
			"wulf":
				a.kind = SwActor.Kind.WULF
				a.width_px = 24
				a.height_px = 20
				start_y = maxi(SwConstants.HUD_TOP_Y + 1, start_y - a.height_px)
			"hippo":
				a.kind = SwActor.Kind.HIPPO
				a.width_px = 24
				a.height_px = 22
				start_y = maxi(SwConstants.HUD_TOP_Y + 1, start_y - a.height_px)
			"guardian":
				a.kind = SwActor.Kind.GUARDIAN
				a.width_px = SwConstants.GUARDIAN_REACH_W
				a.height_px = SwConstants.GUARDIAN_REACH_H
				start_y = maxi(SwConstants.HUD_TOP_Y + 1, start_y - a.height_px)
		a.set_pos(start_x, start_y)
		immortals.append(a)

	sabreman.reset_for_start()
	sabreman.actor = immortals[0]
	sabreman.amulet_mask = amulet_masks[active_player]

	nasties.clear()
	for _i in range(6):
		nasties.append(SwActor.new())

	# Amulet start set (0xA29D)
	var set_idx := rng.next_int(world.amulet_start_sets.size())
	var chosen_set: Array = world.amulet_start_sets[set_idx]
	amulet_rooms.clear()
	amulet_actors.clear()
	for i in range(4):
		var r := int(chosen_set[i])
		amulet_rooms.append(r)
		var aa := SwActor.new()
		aa.kind = SwActor.Kind.AMULET_PART
		aa.active = true
		aa.room = r
		aa.flags = i
		var tid := world.get_template_id(r)
		var slot: Dictionary = world.object_slots[tid][0]
		aa.set_pos(int(slot["x"]), int(slot["y"]))
		aa.width_px = SwConstants.PICKUP_REACH
		aa.height_px = SwConstants.PICKUP_REACH
		amulet_actors.append(aa)

	object_actors.clear()
	for _i in range(2):
		var oa := SwActor.new()
		oa.kind = SwActor.Kind.OBJECT
		oa.width_px = SwConstants.PICKUP_REACH
		oa.height_px = SwConstants.PICKUP_REACH
		object_actors.append(oa)

func _init_room_objects() -> void:
	room_object_tables.clear()
	for _p in range(2):
		var p_table: Array = []
		for r in range(SwConstants.TOTAL_ROOMS):
			var has_amulet := r in amulet_rooms
			var pair: Array = []
			for slot_idx in range(2):
				# ~50% chance per slot (GenerateRoomObjects $A2BD); avoid slot 0 if amulet piece is in room
				if rng.next_int(2) == 0 and not (has_amulet and slot_idx == 0):
					var obj_type := rng.next_int(16)
					var pos_slot := (slot_idx * 2 + rng.next_int(2)) & 3
					if has_amulet and pos_slot == 0:
						pos_slot = 1
					pair.append({"type": obj_type, "slot": pos_slot})
				else:
					pair.append({"type": -1, "slot": 0})
			p_table.append(pair)
		room_object_tables.append(p_table)

func apply_settings(p_invuln: bool, p_inf_lives: bool, p_modern_sword: bool) -> void:
	invulnerable_mode = p_invuln
	infinite_lives_mode = p_inf_lives
	modern_sword_mode = p_modern_sword
	sabreman.invulnerable_cheat = p_invuln
	sabreman.modern_sword_forgiveness = p_modern_sword

func step_tick(input_dir: Vector2i, want_attack: bool) -> void:
	if is_victory or is_game_over:
		return
	elapsed_ticks += 1
	var enemies_frozen := glide_freeze_ticks > 0
	if glide_freeze_ticks > 0:
		glide_freeze_ticks -= 1
	sabreman.invulnerable_cheat = invulnerable_mode
	sabreman.modern_sword_forgiveness = modern_sword_mode

	var prev_attack := sabreman.is_attacking()
	var colliders := world.get_room_colliders(sabreman.actor.room, mode)
	var edge := sabreman.step(input_dir, want_attack, colliders, mode == SwConstants.GameMode.REIMAGINED)
	if not prev_attack and sabreman.is_attacking():
		sabre_swung.emit(sabreman.actor.facing_right)

	if sabreman.orchid_state != SwConstants.OrchidEffectState.NONE and sabreman.orchid_timer > 0 and sabreman.orchid_timer <= SwConstants.ORCHID_WARNING_TICKS:
		if (sabreman.orchid_timer % 16) == 0:
			orchid_warning_flash.emit()

	if edge != SwConstants.EdgeFlag.NONE:
		var next_room := SwWorldData.get_neighbor_room(sabreman.actor.room, edge)
		_handle_room_transition(next_room, edge)
		return

	# Guardian victory exit check: room 0x88, Y < 60 when unlocked
	if sabreman.actor.room == SwConstants.GUARDIAN_ROOM and (sabreman.amulet_mask & 0x0F) == 0x0F:
		if sabreman.actor.get_y() < 60:
			is_victory = true
			game_won.emit(get_completion_percentage(active_player))
			return

	# Orchid growth & pickup
	_step_orchid()

	# Amulet piece & room object pickups
	_step_amulet_pickups()
	_step_object_pickups()

	# Anti-camping Flame timer (40462)
	room_dwell_ticks += 1
	var flame := immortals[8]
	if not flame.active and room_dwell_ticks >= SwConstants.FLAME_SPAWN_TICKS:
		flame.active = true
		flame.room = sabreman.actor.room
		flame.set_pos(16, 48)
		flame.state_timer = 0
		flame_spawned.emit()

	var ai_cb := {
		"on_nasty_spawn": func(_n: SwActor): nasty_spawned.emit(),
		"on_nasty_killed": func(n: SwActor):
			_add_score(n.points_value)
			nasty_exploded.emit(n.points_value),
		"on_beast_knockback": func(_a: SwActor): beast_knockback.emit(),
		"on_amulet_proximity_ping": func(a: SwActor):
			var dist: int = absi(a.get_x() - sabreman.actor.get_x()) + absi(a.get_y() - sabreman.actor.get_y())
			amulet_proximity_ping.emit(dist),
		"on_flame_survived": func(_a: SwActor): _add_score(SwConstants.SCORE_FLAME_SURVIVE),
	}

	if not enemies_frozen:
		SwEnemyAi.step_nasties(nasties, sabreman, colliders, rng, ai_cb)
		SwEnemyAi.step_immortals(immortals, sabreman, amulet_rooms, colliders, ai_cb)

	if sabreman.life_state == SwSabremanSim.LifeState.DEAD:
		_handle_player_death()

func _handle_room_transition(next_room: int, edge_flag: int) -> void:
	var old_room := sabreman.actor.room
	var nx := sabreman.actor.get_x()
	var ny := sabreman.actor.get_y()
	if (edge_flag & SwConstants.EdgeFlag.LEFT) != 0:
		nx = SwConstants.LOGICAL_WIDTH - sabreman.actor.width_px - 4
	elif (edge_flag & SwConstants.EdgeFlag.RIGHT) != 0:
		nx = 4
	elif (edge_flag & SwConstants.EdgeFlag.TOP) != 0:
		ny = SwConstants.LOGICAL_HEIGHT - sabreman.actor.height_px - 2
	elif (edge_flag & SwConstants.EdgeFlag.BOTTOM) != 0:
		ny = SwConstants.HUD_TOP_Y + 2

	var dest_colliders := world.get_room_colliders(next_room, mode)
	if SwCollision.hits_any_rect(nx, ny, sabreman.actor.width_px, sabreman.actor.height_px, dest_colliders):
		var horizontal := (edge_flag & (SwConstants.EdgeFlag.TOP | SwConstants.EdgeFlag.BOTTOM)) != 0
		var found := false
		for d in range(1, 64):
			if horizontal:
				if nx - d >= 0 and not SwCollision.hits_any_rect(nx - d, ny, sabreman.actor.width_px, sabreman.actor.height_px, dest_colliders):
					nx -= d
					found = true
					break
				if nx + d <= SwConstants.LOGICAL_WIDTH - sabreman.actor.width_px and not SwCollision.hits_any_rect(nx + d, ny, sabreman.actor.width_px, sabreman.actor.height_px, dest_colliders):
					nx += d
					found = true
					break
			else:
				if ny - d >= SwConstants.HUD_TOP_Y and not SwCollision.hits_any_rect(nx, ny - d, sabreman.actor.width_px, sabreman.actor.height_px, dest_colliders):
					ny -= d
					found = true
					break
				if ny + d <= SwConstants.LOGICAL_HEIGHT - sabreman.actor.height_px and not SwCollision.hits_any_rect(nx, ny + d, sabreman.actor.width_px, sabreman.actor.height_px, dest_colliders):
					ny += d
					found = true
					break
		if not found:
			for dy in [0, -1, 1, -2, 2, -3, 3, -4, 4]:
				for dx in range(-32, 33, 2):
					var tx := clampi(nx + dx, 0, SwConstants.LOGICAL_WIDTH - sabreman.actor.width_px)
					var ty := clampi(ny + dy, SwConstants.HUD_TOP_Y, SwConstants.LOGICAL_HEIGHT - sabreman.actor.height_px)
					if not SwCollision.hits_any_rect(tx, ty, sabreman.actor.width_px, sabreman.actor.height_px, dest_colliders):
						nx = tx
						ny = ty
						found = true
						break
				if found:
					break

	sabreman.actor.set_pos(nx, ny)
	entry_x = nx
	entry_y = ny
	if mode == SwConstants.GameMode.REIMAGINED:
		glide_freeze_ticks = SwConstants.GLIDE_FREEZE_TICKS
	_enter_room(next_room, false)
	room_changed.emit(old_room, next_room, edge_flag)

func _enter_room(room_id: int, is_respawn: bool) -> void:
	sabreman.actor.room = room_id
	room_dwell_ticks = 0
	immortals[8].active = false # Flame despawns on room exit
	for n in nasties:
		n.active = false
	sabreman.nasty_spawn_cooldown = SwConstants.NASTY_RESPAWN_DELAY_TICKS if is_respawn else SwConstants.NASTY_ROOM_ENTRY_DELAY_TICKS
	if mode == SwConstants.GameMode.REIMAGINED and not is_respawn:
		sabreman.transition_grace_timer = SwConstants.TRANSITION_GRACE_TICKS

	var vc: PackedInt32Array = visit_counts[active_player]
	vc[room_id] = vc[room_id] + 1
	if vc[room_id] == 2:
		double_visited_counts[active_player] += 1

	var tid := world.get_template_id(room_id)
	var opos: Dictionary = world.orchid_positions[tid]
	orchid_actor.kind = SwActor.Kind.ORCHID
	orchid_actor.active = true
	orchid_actor.room = room_id
	orchid_actor.set_pos(int(opos["x"]), int(opos["y"]))
	orchid_actor.width_px = SwConstants.ORCHID_REACH
	orchid_actor.height_px = SwConstants.ORCHID_REACH

	if active_player < room_object_tables.size():
		var pair: Array = room_object_tables[active_player][room_id]
		var slots: Array = world.object_slots[tid]
		for i in range(2):
			var entry: Dictionary = pair[i]
			var oa := object_actors[i]
			var otype := int(entry["type"])
			if otype >= 0:
				var pslot: Dictionary = slots[int(entry["slot"]) & 3]
				oa.active = true
				oa.room = room_id
				oa.flags = otype
				oa.set_pos(int(pslot["x"]), int(pslot["y"]))
				if otype == 5 and not (room_id in discovered_life_rooms):
					discovered_life_rooms.append(room_id)
			else:
				oa.active = false

	for i in range(amulet_actors.size()):
		if amulet_actors[i].room == room_id and (sabreman.amulet_mask & (1 << i)) == 0:
			if not (room_id in discovered_amulet_rooms):
				discovered_amulet_rooms.append(room_id)

	var wulf_here := immortals[9].active and immortals[9].room == room_id
	wulf_entered_room.emit(wulf_here)

func _get_active_orchid_state() -> Dictionary:
	if preserve_shared_orchid_state:
		return orchid_states_by_template[world.get_template_id(sabreman.actor.room)]
	return orchid_states_by_room[sabreman.actor.room]

func _step_orchid() -> void:
	var st := _get_active_orchid_state()
	st["timer"] = int(st["timer"]) - 1
	if int(st["timer"]) <= 0:
		st["timer"] = 25
		if bool(st["growing_up"]):
			st["stage"] = int(st["stage"]) + 1
			if int(st["stage"]) >= 7:
				st["stage"] = 7
				st["growing_up"] = false
		else:
			st["stage"] = int(st["stage"]) - 1
			if int(st["stage"]) <= 0:
				st["stage"] = 0
				st["growing_up"] = true
				st["colour"] = world.orchid_colours[rng.next_int(world.orchid_colours.size())]

	if int(st["stage"]) == 7:
		var hr := sabreman.get_hurtbox_rect()
		if SwCollision.rects_overlap(
			hr.position.x, hr.position.y, hr.size.x, hr.size.y,
			orchid_actor.get_x(), orchid_actor.get_y(), SwConstants.ORCHID_REACH, SwConstants.ORCHID_REACH
		):
			var col := int(st["colour"])
			var eff := _colour_to_orchid_effect(col)
			sabreman.apply_orchid(eff)
			st["stage"] = 0
			st["growing_up"] = true
			st["timer"] = 60
			orchid_touched.emit(eff)

func _colour_to_orchid_effect(col: int) -> int:
	match col:
		0x45: return SwConstants.OrchidEffectState.CYAN_TURBO_INVULN
		0x42: return SwConstants.OrchidEffectState.RED_SLOW_INVULN
		0x43: return SwConstants.OrchidEffectState.PURPLE_INVERT_INVULN
		0x46: return SwConstants.OrchidEffectState.YELLOW_STUN_INVULN
		_: return SwConstants.OrchidEffectState.NONE

func _step_amulet_pickups() -> void:
	var hr := sabreman.get_hurtbox_rect()
	for i in range(amulet_actors.size()):
		var aa := amulet_actors[i]
		if not aa.active or aa.room != sabreman.actor.room:
			continue
		if (sabreman.amulet_mask & (1 << i)) != 0:
			continue
		if SwCollision.rects_overlap(
			hr.position.x, hr.position.y, hr.size.x, hr.size.y,
			aa.get_x(), aa.get_y(), SwConstants.PICKUP_REACH, SwConstants.PICKUP_REACH
		):
			sabreman.amulet_mask |= (1 << i)
			amulet_masks[active_player] = sabreman.amulet_mask
			_add_score(SwConstants.SCORE_AMULET_PIECE)
			var count := _popcount4(sabreman.amulet_mask)
			var poem: Array = world.poems[clampi(count - 1, 0, 3)]
			amulet_collected.emit(i, count, poem)

func _step_object_pickups() -> void:
	var hr := sabreman.get_hurtbox_rect()
	var room_id := sabreman.actor.room
	for i in range(object_actors.size()):
		var oa := object_actors[i]
		if not oa.active or oa.room != room_id:
			continue
		if SwCollision.rects_overlap(
			hr.position.x, hr.position.y, hr.size.x, hr.size.y,
			oa.get_x(), oa.get_y(), SwConstants.PICKUP_REACH, SwConstants.PICKUP_REACH
		):
			oa.active = false
			room_object_tables[active_player][room_id][i]["type"] = -1
			if oa.flags == 5: # Extra Life statue (0x85, max 9 per $A2F8)
				if lives[active_player] < 9:
					lives[active_player] += 1
				pickup_collected.emit(true, 0)
			else:
				_add_score(SwConstants.SCORE_TREASURE)
				pickup_collected.emit(false, SwConstants.SCORE_TREASURE)

func _popcount4(m: int) -> int:
	var c := 0
	for i in range(4):
		if (m & (1 << i)) != 0:
			c += 1
	return c

func _add_score(pts: int) -> void:
	scores[active_player] += pts
	score_changed.emit(active_player, scores[active_player])

func _handle_player_death() -> void:
	if not infinite_lives_mode:
		lives[active_player] -= 1
	player_died.emit(lives[active_player])
	if two_player_mode:
		var other := 1 - active_player
		if lives[other] > 0:
			active_player = other
			turn_swapped.emit(active_player)
	if lives[active_player] <= 0:
		is_game_over = true
		game_over.emit(scores[active_player])
		return
	sabreman.reset_for_start(sabreman.actor.room, entry_x, entry_y)
	sabreman.amulet_mask = amulet_masks[active_player]
	sabreman.invulnerable_cheat = invulnerable_mode
	sabreman.modern_sword_forgiveness = modern_sword_mode
	_enter_room(sabreman.actor.room, true)
	sabreman.transition_grace_timer = SwConstants.RESPAWN_GRACE_TICKS

func get_completion_percentage(player_idx: int = -1) -> float:
	var idx := active_player if player_idx < 0 else player_idx
	if idx < 0 or idx >= visit_counts.size():
		return 0.0
	var vc: PackedInt32Array = visit_counts[idx]
	var double_visited := 0
	for c in vc:
		if c >= 2:
			double_visited += 1
	return (float(double_visited) / float(SwConstants.TOTAL_ROOMS)) * 100.0

func submit_high_score(score: int, player_name: String = "SABREMAN", p_mode: int = -1, pct: float = -1.0) -> void:
	var use_mode := mode if p_mode < 0 else p_mode
	var use_pct := get_completion_percentage(active_player) if pct < 0.0 else pct
	_record_high_score(score, player_name, use_mode, use_pct)

func _record_high_score(score: int, player_name: String = "SABREMAN", p_mode: int = 1, pct: float = 0.0) -> void:
	var clean_name := SwLeaderboardClient.sanitize_name(player_name)
	var mode_str := "84" if p_mode == SwConstants.GameMode.CLASSIC_1984 else "HD"
	hall_of_fame.append({"name": clean_name, "score": score, "mode": mode_str, "pct": snappedf(pct, 0.1)})
	hall_of_fame.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["score"]) > int(b["score"]))
	if hall_of_fame.size() > 10:
		hall_of_fame.resize(10)

func export_save_state() -> Dictionary:
	var vc_arr: Array = []
	for p in range(2):
		var list: Array = []
		for c in visit_counts[p]:
			list.append(int(c))
		vc_arr.append(list)
	return {
		"version": 1,
		"mode": mode,
		"two_player_mode": two_player_mode,
		"preserve_shared_orchid_state": preserve_shared_orchid_state,
		"active_player": active_player,
		"scores": scores.duplicate(),
		"lives": lives.duplicate(),
		"amulet_masks": amulet_masks.duplicate(),
		"amulet_rooms": amulet_rooms.duplicate(),
		"discovered_amulet_rooms": discovered_amulet_rooms.duplicate(),
		"discovered_life_rooms": discovered_life_rooms.duplicate(),
		"visit_counts": vc_arr,
		"room_object_tables": room_object_tables.duplicate(true),
		"room": sabreman.actor.room,
		"x": sabreman.actor.get_x(),
		"y": sabreman.actor.get_y(),
		"elapsed_ticks": elapsed_ticks,
	}

func import_save_state(data: Dictionary) -> bool:
	if int(data.get("version", 0)) != 1:
		return false
	start_new_game(int(data.get("mode", SwConstants.GameMode.REIMAGINED)), bool(data.get("two_player_mode", false)))
	preserve_shared_orchid_state = bool(data.get("preserve_shared_orchid_state", false))
	active_player = int(data.get("active_player", 0))
	var sc: Array = data.get("scores", [0, 0])
	var lv: Array = data.get("lives", [4, 4])
	var am: Array = data.get("amulet_masks", [0, 0])
	scores = [int(sc[0]), int(sc[1])]
	lives = [int(lv[0]), int(lv[1])]
	amulet_masks = [int(am[0]), int(am[1])]
	elapsed_ticks = int(data.get("elapsed_ticks", 0))

	amulet_rooms.clear()
	for r in data.get("amulet_rooms", []):
		amulet_rooms.append(int(r))
	for i in range(mini(4, amulet_rooms.size())):
		amulet_actors[i].room = amulet_rooms[i]

	discovered_amulet_rooms.clear()
	for r in data.get("discovered_amulet_rooms", []):
		discovered_amulet_rooms.append(int(r))
	discovered_life_rooms.clear()
	for r in data.get("discovered_life_rooms", []):
		discovered_life_rooms.append(int(r))

	var vc_in: Array = data.get("visit_counts", [])
	for p in range(mini(2, vc_in.size())):
		var arr: PackedInt32Array = visit_counts[p]
		var dv := 0
		for r in range(mini(SwConstants.TOTAL_ROOMS, vc_in[p].size())):
			var cnt := int(vc_in[p][r])
			arr[r] = cnt
			if cnt >= 2:
				dv += 1
		double_visited_counts[p] = dv

	if data.has("room_object_tables"):
		room_object_tables = data["room_object_tables"].duplicate(true)

	sabreman.amulet_mask = amulet_masks[active_player]
	sabreman.actor.set_pos(int(data.get("x", 0x78)), int(data.get("y", 0x70)))
	_enter_room(int(data.get("room", SwConstants.START_ROOM)), true)
	return true

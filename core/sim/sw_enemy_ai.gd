class_name SwEnemyAi
extends RefCounted

const NASTY_APPEARING: int = 0
const NASTY_ACTIVE: int = 1
const NASTY_EXPLODING: int = 2

static func step_nasties(
	nasties: Array[SwActor],
	sabreman: SwSabremanSim,
	colliders: Array[Rect2i],
	rng: SwRng,
	callbacks: Dictionary
) -> void:
	var room_id := sabreman.actor.room
	var active_in_room := 0
	for n in nasties:
		if n.active:
			active_in_room += 1

	if sabreman.nasty_spawn_cooldown > 0:
		sabreman.nasty_spawn_cooldown -= 1

	# Spawn up to MAX_NASTIES_IN_ROOM (3, matching 1984 $96BE) inside/beside forest edges
	if sabreman.nasty_spawn_cooldown <= 0 and active_in_room < SwConstants.MAX_NASTIES_IN_ROOM and rng.next_int(90) == 0:
		for n in nasties:
			if not n.active:
				var sab_x := sabreman.actor.get_x()
				var sab_y := sabreman.actor.get_y()
				var spawned := false
				for _attempt in range(8):
					var sx := rng.next_range(16, 224)
					var sy := rng.next_range(44, 168)
					if abs(sx - sab_x) + abs(sy - sab_y) < 40:
						continue
					var in_or_by_forest := colliders.is_empty() or SwCollision.hits_any_rect(sx - 4, sy - 4, 24, 24, colliders)
					if in_or_by_forest:
						n.active = true
						n.kind = SwActor.Kind.NASTY
						n.room = room_id
						n.set_pos(sx, sy)
						n.width_px = 16
						n.height_px = 16
						n.flags = NASTY_APPEARING
						n.state_timer = 18 # 6 frames * 3 ticks
						n.species_id = rng.next_int(14)
						n.points_value = rng.next_range(SwConstants.SCORE_NASTY_MIN, SwConstants.SCORE_NASTY_MAX)
						# Emerge from the forest toward the clearing / Sabreman
						var dir_x := clampi(sab_x - sx, -1, 1)
						var dir_y := clampi(sab_y - sy, -1, 1)
						if dir_x == 0 and dir_y == 0:
							dir_x = 1 if sx < 128 else -1
						n.vx_16th = dir_x * rng.next_range(10, 16)
						n.vy_16th = dir_y * rng.next_range(8, 15)
						sabreman.nasty_spawn_cooldown = SwConstants.NASTY_SPAWN_COOLDOWN_TICKS
						if callbacks.has("on_nasty_spawn"):
							callbacks["on_nasty_spawn"].call(n)
						spawned = true
						break
				if spawned:
					break

	var sword_active := sabreman.is_attacking()
	var sword_rect := sabreman.get_sword_rect() if sword_active else Rect2i()
	var hurt_rect := sabreman.get_hurtbox_rect()

	for n in nasties:
		if not n.active:
			continue
		if n.flags == NASTY_APPEARING:
			n.state_timer -= 1
			if n.state_timer <= 0:
				n.flags = NASTY_ACTIVE
			continue
		if n.flags == NASTY_EXPLODING:
			n.state_timer -= 1
			if n.state_timer <= 0:
				n.active = false
			continue

		# Move nasties away from a stunned or newly resurrected Sabreman so he doesn't die immediately upon becoming mobile
		var protect_hero := (sabreman.life_state == SwSabremanSim.LifeState.YELLOW_SITTING) or (sabreman.transition_grace_timer > 0)
		if protect_hero:
			var dx_hero := n.get_x() - sabreman.actor.get_x()
			var dy_hero := n.get_y() - sabreman.actor.get_y()
			if abs(dx_hero) < 48 and abs(dy_hero) < 48:
				var away_x := 1 if dx_hero >= 0 else -1
				var away_y := 1 if dy_hero >= 0 else -1
				n.vx_16th = away_x * 16
				n.vy_16th = away_y * 16
		elif rng.next_int(60) == 0:
			var dx := clampi(sabreman.actor.get_x() - n.get_x(), -1, 1)
			var dy := clampi(sabreman.actor.get_y() - n.get_y(), -1, 1)
			n.vx_16th = dx * rng.next_range(8, 18)
			n.vy_16th = dy * rng.next_range(8, 18)

		var edge := n.step_velocity()
		if (edge & (SwConstants.EdgeFlag.LEFT | SwConstants.EdgeFlag.RIGHT)) != 0:
			n.vx_16th = -n.vx_16th
		if (edge & (SwConstants.EdgeFlag.TOP | SwConstants.EdgeFlag.BOTTOM)) != 0:
			n.vy_16th = -n.vy_16th
		n.facing_right = n.vx_16th >= 0

		# Sword overlap check (A3B7)
		if sword_active and SwCollision.rects_overlap(
			sword_rect.position.x, sword_rect.position.y, sword_rect.size.x, sword_rect.size.y,
			n.get_x(), n.get_y(), n.width_px, n.height_px
		):
			n.flags = NASTY_EXPLODING
			n.state_timer = 18
			if callbacks.has("on_nasty_killed"):
				callbacks["on_nasty_killed"].call(n)
			continue

		# Player contact
		if SwCollision.rects_overlap(
			hurt_rect.position.x, hurt_rect.position.y, hurt_rect.size.x, hurt_rect.size.y,
			n.get_x() + 2, n.get_y() + 2, n.width_px - 4, n.height_px - 4
		):
			sabreman.trigger_hit(n.get_x() > sabreman.actor.get_x())

static func step_immortals(
	immortals: Array[SwActor],
	sabreman: SwSabremanSim,
	amulet_rooms: Array[int],
	colliders: Array[Rect2i],
	callbacks: Dictionary
) -> void:
	var room_id := sabreman.actor.room
	var sword_active := sabreman.is_attacking()
	var sword_rect := sabreman.get_sword_rect() if sword_active else Rect2i()
	var hurt_rect := sabreman.get_hurtbox_rect()

	for idx in range(1, immortals.size()):
		var act := immortals[idx]
		if not act.active:
			continue

		match act.kind:
			SwActor.Kind.GUARDIAN:
				_step_guardian(act, sabreman, hurt_rect, callbacks)
			SwActor.Kind.FLAME:
				if act.room != room_id:
					continue
				_step_flame(act, sabreman, hurt_rect, callbacks)
			SwActor.Kind.WULF:
				if act.room != room_id:
					continue
				_step_wulf(act, sabreman, hurt_rect, callbacks)
			SwActor.Kind.RHINO, SwActor.Kind.HIPPO:
				if act.room != room_id:
					continue
				_step_pachyderm(act, sabreman, sword_active, sword_rect, hurt_rect, colliders, callbacks)
			SwActor.Kind.TRIBESMAN:
				_step_tribesman(act, sabreman, amulet_rooms, sword_active, sword_rect, hurt_rect, callbacks)

static func _step_guardian(act: SwActor, sabreman: SwSabremanSim, hurt_rect: Rect2i, callbacks: Dictionary) -> void:
	if sabreman.actor.room != act.room:
		return
	var has_all_pieces := (sabreman.amulet_mask & 0x0F) == 0x0F
	if has_all_pieces and act.flags == 0:
		# 40726: step aside left (-32/16) if Sabreman.X >= 128, else right (+32/16)
		act.flags = 1
		if sabreman.actor.get_x() >= 128:
			act.vx_16th = -SwConstants.GUARDIAN_STEP_VX
		else:
			act.vx_16th = SwConstants.GUARDIAN_STEP_VX
		if callbacks.has("on_guardian_unlock"):
			callbacks["on_guardian_unlock"].call(act)

	if act.flags == 1:
		act.step_velocity()
		var gx := act.get_x()
		if (act.vx_16th < 0 and gx <= 64) or (act.vx_16th > 0 and gx >= 191):
			act.vx_16th = 0
			act.flags = 2
	elif not has_all_pieces:
		if SwCollision.rects_overlap(
			hurt_rect.position.x, hurt_rect.position.y, hurt_rect.size.x, hurt_rect.size.y,
			act.get_x(), act.get_y(), SwConstants.GUARDIAN_REACH_W, SwConstants.GUARDIAN_REACH_H
		):
			sabreman.trigger_hit(act.get_x() > sabreman.actor.get_x())

static func _step_flame(act: SwActor, sabreman: SwSabremanSim, hurt_rect: Rect2i, callbacks: Dictionary) -> void:
	act.state_timer += 1
	if act.state_timer % SwConstants.FLAME_VEL_INTERVAL == 1:
		var dx := clampi(sabreman.actor.get_x() - act.get_x(), -1, 1)
		var dy := clampi(sabreman.actor.get_y() - act.get_y(), -1, 1)
		act.vx_16th = dx * 16
		act.vy_16th = dy * 16
	act.step_velocity()
	if act.state_timer >= SwConstants.FLAME_SURVIVE_TICKS:
		act.active = false
		if callbacks.has("on_flame_survived"):
			callbacks["on_flame_survived"].call(act)
		return
	if SwCollision.rects_overlap(
		hurt_rect.position.x, hurt_rect.position.y, hurt_rect.size.x, hurt_rect.size.y,
		act.get_x() + 2, act.get_y() + 2, 12, 12
	):
		sabreman.trigger_hit(act.get_x() > sabreman.actor.get_x())

static func _step_wulf(act: SwActor, sabreman: SwSabremanSim, hurt_rect: Rect2i, _callbacks: Dictionary) -> void:
	# A8B2: pounce if moving left and to the right of Sabreman
	if act.vx_16th < 0 and act.get_x() > sabreman.actor.get_x() and absi(act.get_y() - sabreman.actor.get_y()) < 24:
		act.vx_16th = -24
	else:
		act.vx_16th = -12 if not act.facing_right else 12
	var edge := act.step_velocity()
	if (edge & SwConstants.EdgeFlag.LEFT) != 0:
		act.facing_right = true
		act.vx_16th = 12
	elif (edge & SwConstants.EdgeFlag.RIGHT) != 0:
		act.facing_right = false
		act.vx_16th = -12
	if SwCollision.rects_overlap(
		hurt_rect.position.x, hurt_rect.position.y, hurt_rect.size.x, hurt_rect.size.y,
		act.get_x() + 2, act.get_y() + 2, 20, 14
	):
		sabreman.trigger_hit(act.get_x() > sabreman.actor.get_x())

static func _step_pachyderm(
	act: SwActor,
	sabreman: SwSabremanSim,
	sword_active: bool,
	sword_rect: Rect2i,
	hurt_rect: Rect2i,
	colliders: Array[Rect2i],
	callbacks: Dictionary
) -> void:
	# Hippo wakes up when Sabreman passes nearby
	if act.kind == SwActor.Kind.HIPPO and act.flags == 0:
		if absi(act.get_y() - sabreman.actor.get_y()) < 28:
			act.flags = 1
			act.vx_16th = -16 if sabreman.actor.get_x() < act.get_x() else 16
		return

	var old_x := act.get_x()
	var edge := act.step_velocity()
	if (edge & (SwConstants.EdgeFlag.LEFT | SwConstants.EdgeFlag.RIGHT)) != 0 or SwCollision.hits_any_rect(act.get_x(), act.get_y(), act.width_px, act.height_px, colliders):
		act.sub_x = old_x * SwConstants.SUBPIXEL_SCALE
		act.vx_16th = -act.vx_16th
	act.facing_right = act.vx_16th >= 0

	if sword_active and SwCollision.rects_overlap(
		sword_rect.position.x, sword_rect.position.y, sword_rect.size.x, sword_rect.size.y,
		act.get_x(), act.get_y(), act.width_px, act.height_px
	):
		# Nose hit knocks back, rear hit bolts forward
		var sabre_in_front := (sabreman.actor.get_x() < act.get_x() and not act.facing_right) or (sabreman.actor.get_x() > act.get_x() and act.facing_right)
		if sabre_in_front:
			act.vx_16th = -act.vx_16th
		else:
			act.vx_16th = 24 if act.facing_right else -24
		if callbacks.has("on_beast_knockback"):
			callbacks["on_beast_knockback"].call(act)
		return

	if SwCollision.rects_overlap(
		hurt_rect.position.x, hurt_rect.position.y, hurt_rect.size.x, hurt_rect.size.y,
		act.get_x() + 2, act.get_y() + 2, act.width_px - 4, act.height_px - 4
	):
		sabreman.trigger_hit(act.get_x() > sabreman.actor.get_x())

static func _step_tribesman(
	act: SwActor,
	sabreman: SwSabremanSim,
	amulet_rooms: Array[int],
	sword_active: bool,
	sword_rect: Rect2i,
	hurt_rect: Rect2i,
	callbacks: Dictionary
) -> void:
	var edge := act.step_velocity()
	if edge != SwConstants.EdgeFlag.NONE:
		act.room = SwWorldData.get_neighbor_room(act.room, edge)
		if (edge & SwConstants.EdgeFlag.LEFT) != 0:
			act.set_pos(SwConstants.LOGICAL_WIDTH - act.width_px - 2, act.get_y())
		elif (edge & SwConstants.EdgeFlag.RIGHT) != 0:
			act.set_pos(2, act.get_y())
		elif (edge & SwConstants.EdgeFlag.TOP) != 0:
			act.set_pos(act.get_x(), SwConstants.LOGICAL_HEIGHT - act.height_px - 2)
		elif (edge & SwConstants.EdgeFlag.BOTTOM) != 0:
			act.set_pos(act.get_x(), SwConstants.HUD_TOP_Y + 2)

	if act.room != sabreman.actor.room:
		act.alert_flash = false
		return

	# TestAmuletProximity (43892)
	var near_amulet := false
	for ar in amulet_rooms:
		if ar == act.room:
			near_amulet = true
			break
	if near_amulet and not act.alert_flash:
		act.alert_flash = true
		if callbacks.has("on_amulet_proximity_ping"):
			callbacks["on_amulet_proximity_ping"].call(act)
	elif not near_amulet:
		act.alert_flash = false

	if sword_active and SwCollision.rects_overlap(
		sword_rect.position.x, sword_rect.position.y, sword_rect.size.x, sword_rect.size.y,
		act.get_x(), act.get_y(), act.width_px, act.height_px
	):
		act.vx_16th = -act.vx_16th
		act.vy_16th = -act.vy_16th
		if callbacks.has("on_beast_knockback"):
			callbacks["on_beast_knockback"].call(act)
		return

	if SwCollision.rects_overlap(
		hurt_rect.position.x, hurt_rect.position.y, hurt_rect.size.x, hurt_rect.size.y,
		act.get_x() + 2, act.get_y() + 2, act.width_px - 4, act.height_px - 4
	):
		sabreman.trigger_hit(act.get_x() > sabreman.actor.get_x())

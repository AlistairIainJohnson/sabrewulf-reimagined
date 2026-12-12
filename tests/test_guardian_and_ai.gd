extends GutTest

func test_guardian_steps_aside_based_on_sabreman_x() -> void:
	var session := SwGameSession.new()
	assert_true(session.initialize())
	session.start_new_game(SwConstants.GameMode.CLASSIC_1984, false)

	var guardian := session.immortals[11]
	session.sabreman.actor.room = SwConstants.GUARDIAN_ROOM
	session.sabreman.actor.set_pos(140, 140) # >= 128 -> guardian steps left to 64
	session.sabreman.amulet_mask = 0x0F

	for _i in range(40):
		session.step_tick(Vector2i.ZERO, false)
	assert_lt(guardian.get_x(), 112)

	# Now test X < 128 -> steps right to 191
	session.start_new_game(SwConstants.GameMode.REIMAGINED, false)
	guardian = session.immortals[11]
	session.sabreman.actor.room = SwConstants.GUARDIAN_ROOM
	session.sabreman.actor.set_pos(80, 140)
	session.sabreman.amulet_mask = 0x0F
	for _i in range(40):
		session.step_tick(Vector2i.ZERO, false)
	assert_gt(guardian.get_x(), 112)

func test_double_visit_100_percent_and_shared_orchid_toggle() -> void:
	var session := SwGameSession.new()
	assert_true(session.initialize())
	session.start_new_game(SwConstants.GameMode.CLASSIC_1984, false)
	assert_true(session.preserve_shared_orchid_state)
	# Visit 0xA8 twice -> 1/256 double-visited
	session.visit_counts[0][0xA8] = 2
	assert_almost_eq(session.get_completion_percentage(0), (1.0 / 256.0) * 100.0, 0.01)

	session.start_new_game(SwConstants.GameMode.REIMAGINED, true)
	assert_false(session.preserve_shared_orchid_state)
	assert_true(session.two_player_mode)

func test_treasure_and_extra_life_pickups() -> void:
	var session := SwGameSession.new()
	assert_true(session.initialize())
	session.start_new_game(SwConstants.GameMode.REIMAGINED, false)

	var room_id := session.sabreman.actor.room
	var oa_treasure := session.object_actors[0]
	oa_treasure.active = true
	oa_treasure.room = room_id
	oa_treasure.flags = 2 # Treasure
	oa_treasure.set_pos(session.sabreman.actor.get_x(), session.sabreman.actor.get_y())
	session.room_object_tables[0][room_id][0] = {"type": 2, "slot": 0}

	var oa_life := session.object_actors[1]
	oa_life.active = true
	oa_life.room = room_id
	oa_life.flags = 5 # Extra Life statue (0x85)
	oa_life.set_pos(session.sabreman.actor.get_x(), session.sabreman.actor.get_y())
	session.room_object_tables[0][room_id][1] = {"type": 5, "slot": 1}

	session.step_tick(Vector2i.ZERO, false)
	assert_eq(session.scores[0], SwConstants.SCORE_TREASURE)
	assert_eq(session.lives[0], 5)
	assert_false(oa_treasure.active)
	assert_false(oa_life.active)
	assert_eq(int(session.room_object_tables[0][room_id][0]["type"]), -1)
	assert_eq(int(session.room_object_tables[0][room_id][1]["type"]), -1)

	# Verify Extra Life cap at 9
	session.lives[0] = 9
	oa_life.active = true
	oa_life.set_pos(session.sabreman.actor.get_x(), session.sabreman.actor.get_y())
	session.step_tick(Vector2i.ZERO, false)
	assert_eq(session.lives[0], 9)

func test_rhino_in_room_98_patrols_freely_without_doorway_trap() -> void:
	var session := SwGameSession.new()
	assert_true(session.initialize())
	session.start_new_game(SwConstants.GameMode.REIMAGINED, false)
	session.sabreman.actor.room = 0x98
	session.sabreman.actor.set_pos(121, 160)
	var rhino1 := session.immortals[1]
	var start_x := rhino1.get_x()
	for _i in range(60):
		session.step_tick(Vector2i.ZERO, false)
	# Rhino should have moved well clear of the doorway (more than 40px)
	assert_gt(absi(rhino1.get_x() - start_x), 40)

func test_invulnerability_infinite_lives_modern_sword_and_save_load() -> void:
	var session := SwGameSession.new()
	assert_true(session.initialize())
	session.start_new_game(SwConstants.GameMode.REIMAGINED, false)

	session.apply_settings(true, true, true)
	assert_true(session.sabreman.is_invulnerable())
	session.sabreman.trigger_hit(true)
	assert_ne(session.sabreman.life_state, SwSabremanSim.LifeState.HIT_FLYING)
	assert_eq(session.sabreman.get_sword_rect().size.y, SwConstants.MODERN_SWORD_REACH_H)

	# Infinite lives keeps lives unchanged on death
	session.apply_settings(false, true, false)
	session.lives[0] = 1
	session.entry_x = 120
	session.entry_y = 42
	session.sabreman.life_state = SwSabremanSim.LifeState.DEAD
	session.step_tick(Vector2i.ZERO, false)
	assert_eq(session.lives[0], 1)
	assert_false(session.is_game_over)
	assert_eq(session.sabreman.transition_grace_timer, SwConstants.RESPAWN_GRACE_TICKS)
	assert_eq(session.sabreman.actor.get_y(), 42)

	# Save/Load round-trip
	session.scores[0] = 12345
	session.sabreman.actor.room = 0x55
	var saved := session.export_save_state()
	var session2 := SwGameSession.new()
	assert_true(session2.initialize())
	assert_true(session2.import_save_state(saved))
	assert_eq(session2.scores[0], 12345)
	assert_eq(session2.sabreman.actor.room, 0x55)

func test_nasties_spawn_in_or_beside_forest_away_from_sabreman() -> void:
	var session := SwGameSession.new()
	assert_true(session.initialize())
	session.start_new_game(SwConstants.GameMode.REIMAGINED, false)
	var colliders := session.world.get_room_colliders(session.sabreman.actor.room, session.mode)
	var counts := {"spawned": 0}
	var rng := SwRng.new(0x55AA1234)
	for _tick in range(700):
		SwEnemyAi.step_nasties(session.nasties, session.sabreman, colliders, rng, {
			"on_nasty_spawn": func(n: SwActor):
				counts["spawned"] += 1
				var nx := n.get_x()
				var ny := n.get_y()
				assert_true(SwCollision.hits_any_rect(nx - 4, ny - 4, 24, 24, colliders))
				var dist: int = abs(nx - session.sabreman.actor.get_x()) + abs(ny - session.sabreman.actor.get_y())
				assert_gte(dist, 40)
				n.active = false
		})
	assert_gt(counts["spawned"], 0)

func test_nasties_cap_at_three_and_move_away_from_stunned_or_resurrected_hero() -> void:
	var session := SwGameSession.new()
	assert_true(session.initialize())
	session.start_new_game(SwConstants.GameMode.REIMAGINED, false)
	var colliders := session.world.get_room_colliders(session.sabreman.actor.room, session.mode)
	var rng := SwRng.new(0x98765432)

	# Cap at MAX_NASTIES_IN_ROOM (3)
	for _tick in range(1500):
		SwEnemyAi.step_nasties(session.nasties, session.sabreman, colliders, rng, {})
	var active_count := 0
	for n in session.nasties:
		if n.active:
			active_count += 1
	assert_lte(active_count, SwConstants.MAX_NASTIES_IN_ROOM)

	# Stunned hero repels nearby nasty
	var nasty := session.nasties[0]
	nasty.active = true
	nasty.room = session.sabreman.actor.room
	nasty.flags = SwEnemyAi.NASTY_ACTIVE
	nasty.set_pos(session.sabreman.actor.get_x() + 12, session.sabreman.actor.get_y() + 6)
	nasty.vx_16th = -16
	nasty.vy_16th = 0
	session.sabreman.apply_orchid(SwConstants.OrchidEffectState.YELLOW_STUN_INVULN)
	var start_dist: int = abs(nasty.get_x() - session.sabreman.actor.get_x()) + abs(nasty.get_y() - session.sabreman.actor.get_y())
	for _t in range(25):
		SwEnemyAi.step_nasties(session.nasties, session.sabreman, colliders, rng, {})
	var end_dist: int = abs(nasty.get_x() - session.sabreman.actor.get_x()) + abs(nasty.get_y() - session.sabreman.actor.get_y())
	assert_gt(end_dist, start_dist)

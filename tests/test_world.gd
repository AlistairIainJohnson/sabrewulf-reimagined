extends GutTest

func test_world_data_loads_256_rooms_and_48_templates() -> void:
	var wd := SwWorldData.new()
	assert_true(wd.load_from_disk())
	assert_eq(wd.grid.size(), 256)
	assert_eq(wd.room_templates.size(), 48)
	assert_eq(wd.flora_blocks.size(), 41)

func test_all_256_grid_border_transitions() -> void:
	for r in range(256):
		var row := r >> 4
		var col := r & 0x0F
		var n := SwWorldData.get_neighbor_room(r, SwConstants.EdgeFlag.TOP)
		var s := SwWorldData.get_neighbor_room(r, SwConstants.EdgeFlag.BOTTOM)
		var w := SwWorldData.get_neighbor_room(r, SwConstants.EdgeFlag.LEFT)
		var e := SwWorldData.get_neighbor_room(r, SwConstants.EdgeFlag.RIGHT)
		assert_eq(n, (((row - 1 + 16) & 0x0F) << 4) | col)
		assert_eq(s, (((row + 1) & 0x0F) << 4) | col)
		assert_eq(w, (row << 4) | ((col - 1 + 16) & 0x0F))
		assert_eq(e, (row << 4) | ((col + 1) & 0x0F))

func test_blocked_hedge_does_not_transition_and_doorway_lands_clear() -> void:
	var session := SwGameSession.new()
	assert_true(session.initialize())
	session.start_new_game(SwConstants.GameMode.REIMAGINED, false)

	# Pressing UP into the top hedge at X=155 must NOT transition out of 0xA8
	session.sabreman.actor.set_pos(155, 42)
	for _i in range(20):
		session.step_tick(Vector2i(0, -1), false)
	assert_eq(session.sabreman.actor.room, 0xA8)

	# Pressing UP through the actual top doorway (X=121) MUST transition to 0x98 and land clear of hedges
	session.sabreman.actor.set_pos(121, 42)
	for _i in range(20):
		session.step_tick(Vector2i(0, -1), false)
	assert_eq(session.sabreman.actor.room, 0x98)
	var dest_colliders := session.world.get_room_colliders(0x98, SwConstants.GameMode.REIMAGINED)
	assert_false(SwCollision.hits_any_rect(
		session.sabreman.actor.get_x(),
		session.sabreman.actor.get_y(),
		session.sabreman.actor.width_px,
		session.sabreman.actor.height_px,
		dest_colliders
	))

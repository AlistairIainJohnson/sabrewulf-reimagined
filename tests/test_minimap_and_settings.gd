extends GutTest

func test_settings_default_has_reveal_amulets_off() -> void:
	var dlg := SwSettingsDialog.new()
	assert_false(bool(dlg.config.get("reveal_amulets_on_map", true)))
	dlg.free()

func test_minimap_reveal_amulets_cheat() -> void:
	var session := SwGameSession.new()
	assert_true(session.initialize())
	session.start_new_game(SwConstants.GameMode.REIMAGINED, false)

	var minimap := SwMinimapDialog.new()
	minimap.setup(session)

	# Pick an amulet room that is neither the current room nor the guardian room.
	var target_idx := -1
	var target_room := -1
	for i in range(session.amulet_actors.size()):
		var r := session.amulet_actors[i].room
		if r != session.sabreman.actor.room and r != SwConstants.GUARDIAN_ROOM:
			target_idx = i
			target_room = r
			break
	assert_ne(target_idx, -1)
	assert_false(target_room in session.discovered_amulet_rooms)

	# With cheat disabled, the undiscovered amulet room should not be marked.
	minimap.set_reveal_amulets(false)
	minimap.refresh()
	assert_ne(minimap._cell_colors[target_room], Color(0.95, 0.65, 0.15))
	minimap._inspect_room(target_room)
	assert_false("AMULET PIECE" in minimap._info_lbl.text)

	# With cheat enabled, the uncollected amulet room is revealed.
	minimap.set_reveal_amulets(true)
	minimap.refresh()
	assert_eq(minimap._cell_colors[target_room], Color(0.95, 0.65, 0.15))
	minimap._inspect_room(target_room)
	assert_true("AMULET PIECE" in minimap._info_lbl.text)

	# Once collected, it is no longer shown as an uncollected amulet piece.
	session.sabreman.amulet_mask |= (1 << target_idx)
	minimap.refresh()
	assert_ne(minimap._cell_colors[target_room], Color(0.95, 0.65, 0.15))
	minimap._inspect_room(target_room)
	assert_false("AMULET PIECE" in minimap._info_lbl.text)

	minimap.free()

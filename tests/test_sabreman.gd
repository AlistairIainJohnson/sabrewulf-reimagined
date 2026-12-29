extends GutTest

func test_subpixel_clamping_and_bounds() -> void:
	var s := SwSabremanSim.new()
	s.reset_for_start(0xA8, 0, 39)
	var empty: Array[Rect2i] = []
	var edge := s.step(Vector2i(-1, -1), false, empty, false)
	assert_true((edge & SwConstants.EdgeFlag.LEFT) != 0)
	assert_true((edge & SwConstants.EdgeFlag.TOP) != 0)
	assert_eq(s.actor.get_x(), 0)
	assert_eq(s.actor.get_y(), 39)

func test_purple_orchid_inverts_controls_and_grants_invuln() -> void:
	var s := SwSabremanSim.new()
	s.reset_for_start(0xA8, 120, 100)
	s.apply_orchid(SwConstants.OrchidEffectState.PURPLE_INVERT_INVULN)
	assert_true(s.is_invulnerable())
	var empty: Array[Rect2i] = []
	s.step(Vector2i(1, 0), false, empty, false)
	assert_lt(s.actor.vx_16th, 0)
	s.trigger_hit(true)
	assert_ne(s.life_state, SwSabremanSim.LifeState.HIT_FLYING)

func test_yellow_orchid_sits_and_remains_invulnerable() -> void:
	var s := SwSabremanSim.new()
	s.reset_for_start(0xA8, 120, 100)
	s.apply_orchid(SwConstants.OrchidEffectState.YELLOW_STUN_INVULN)
	assert_eq(s.life_state, SwSabremanSim.LifeState.YELLOW_SITTING)
	assert_true(s.is_invulnerable())
	var empty: Array[Rect2i] = []
	s.step(Vector2i(1, 1), true, empty, false)
	assert_eq(s.actor.get_x(), 120)
	assert_false(s.is_attacking())

func test_sword_reach_is_strictly_horizontal() -> void:
	var s := SwSabremanSim.new()
	s.reset_for_start(0xA8, 100, 100)
	s.actor.facing_right = true
	var r := s.get_sword_rect()
	assert_eq(r.position.x, 100 + SwConstants.SABREMAN_WIDTH)
	assert_eq(r.size.x, SwConstants.SWORD_REACH_W)
	assert_eq(r.size.y, SwConstants.SWORD_REACH_H)

func test_orchid_warning_flash_phase() -> void:
	var s := SwSabremanSim.new()
	s.reset_for_start(0xA8, 100, 100)
	s.apply_orchid(SwConstants.OrchidEffectState.CYAN_TURBO_INVULN)
	assert_false(s.is_orchid_warning_white_phase())
	s.orchid_timer = SwConstants.ORCHID_WARNING_TICKS
	# (150 & 8) == 0 -> white flash phase
	assert_true(s.is_orchid_warning_white_phase())
	s.orchid_timer = SwConstants.ORCHID_WARNING_TICKS - 6 # 144 & 8 == 0, 140 & 8 == 8
	s.orchid_timer = 140
	assert_false(s.is_orchid_warning_white_phase())

func test_eight_way_facing_direction() -> void:
	var s := SwSabremanSim.new()
	s.reset_for_start(0xA8, 120, 100)
	var empty_col: Array[Rect2i] = []
	var cases := [
		[Vector2i(1, 0), SwSabremanSim.FacingDir.E],
		[Vector2i(1, -1), SwSabremanSim.FacingDir.NE],
		[Vector2i(0, -1), SwSabremanSim.FacingDir.N],
		[Vector2i(-1, -1), SwSabremanSim.FacingDir.NW],
		[Vector2i(-1, 0), SwSabremanSim.FacingDir.W],
		[Vector2i(-1, 1), SwSabremanSim.FacingDir.SW],
		[Vector2i(0, 1), SwSabremanSim.FacingDir.S],
		[Vector2i(1, 1), SwSabremanSim.FacingDir.SE],
	]
	for c in cases:
		s.step(c[0], false, empty_col, true)
		assert_eq(s.facing_dir, c[1])
		# Releasing input preserves the last facing direction
		s.step(Vector2i.ZERO, false, empty_col, true)
		assert_eq(s.facing_dir, c[1])

	# Purple orchid inversion faces the actual inverted movement direction
	s.apply_orchid(SwConstants.OrchidEffectState.PURPLE_INVERT_INVULN)
	s.step(Vector2i(0, -1), false, empty_col, true)
	assert_eq(s.facing_dir, SwSabremanSim.FacingDir.S)

extends GutTest

func test_leaderboard_sanitization_and_payload() -> void:
	assert_eq(SwLeaderboardClient.sanitize_name("  Alistair!@# "), "ALISTAIR")
	assert_eq(SwLeaderboardClient.sanitize_name("VeryLongExplorerName"), "VERYLONGEXPL")
	assert_eq(SwLeaderboardClient.sanitize_name("!!!"), "SABREMAN")

	var payload := SwLeaderboardClient.build_payload("Alistair", 25400, "HD", 64.55)
	var d: Dictionary = JSON.parse_string(payload)
	assert_eq(d["name"], "ALISTAIR")
	assert_eq(int(d["score"]), 25400)
	assert_eq(d["mode"], "HD")
	assert_almost_eq(float(d["pct"]), 64.6, 0.1)

func test_leaderboard_parse_entries_and_session_12char_score() -> void:
	var raw := '{"entries":[{"name":"TIM_STAMPER","score":32000,"mode":"84","pct":100.0}]}'
	var entries := SwLeaderboardClient.parse_entries(raw)
	assert_eq(entries.size(), 1)
	assert_eq(entries[0]["name"], "TIM_STAMPER")
	assert_eq(int(entries[0]["score"]), 32000)
	assert_eq(entries[0]["mode"], "84")

	var session := SwGameSession.new()
	assert_true(session.initialize())
	session.start_new_game(SwConstants.GameMode.REIMAGINED, false)
	session.submit_high_score(28500, "SabreHero99", SwConstants.GameMode.REIMAGINED, 75.5)
	assert_eq(session.hall_of_fame[0]["name"], "SABREHERO99")
	assert_eq(int(session.hall_of_fame[0]["score"]), 28500)

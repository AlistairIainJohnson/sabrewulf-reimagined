extends Node2D
class_name SabreWulfGame

const HOF_PATH: String = "user://hall_of_fame.json"

var session: SwGameSession = SwGameSession.new()
var playfield_view: PlayfieldView
var audio_manager: SwAudioManager
var leaderboard_client: SwLeaderboardClient

var _hud: SwHud
var _widescreen: SwWidescreenPanels
var _poem_overlay: SwPoemOverlay
var _orchid_toast: SwOrchidToast
var _minimap: SwMinimapDialog
var _menus: SwMenus
var _settings: SwSettingsDialog
var _save_load: SwSaveLoadDialog
var _end_screen: SwEndScreen
var _is_playing: bool = false
var _is_paused: bool = false
var _last_mode: int = SwConstants.GameMode.REIMAGINED
var _last_2p: bool = false

func _ready() -> void:
	SwGameTheme.apply_project_theme()
	if not session.initialize():
		push_error("Failed to initialize SwGameSession")
		return
	_load_hall_of_fame()

	audio_manager = SwAudioManager.new()
	add_child(audio_manager)

	leaderboard_client = SwLeaderboardClient.new()
	add_child(leaderboard_client)
	leaderboard_client.set_fallback_entries(session.hall_of_fame)
	leaderboard_client.leaderboard_loaded.connect(func(entries: Array, is_global: bool):
		_menus.update_leaderboard(entries, is_global)
	)
	leaderboard_client.score_submitted.connect(func(_ok: bool, entries: Array, is_global: bool):
		_menus.update_leaderboard(entries, is_global)
	)

	playfield_view = PlayfieldView.new()
	add_child(playfield_view)
	playfield_view.setup(session)
	var hd_renderer := HdRenderer.new()
	hd_renderer.initialize(session)
	playfield_view.set_hd_renderer(hd_renderer)

	_widescreen = SwWidescreenPanels.new()
	_widescreen.setup(session)
	add_child(_widescreen)

	_hud = SwHud.new()
	_hud.setup(session)
	add_child(_hud)

	_poem_overlay = SwPoemOverlay.new()
	add_child(_poem_overlay)

	_orchid_toast = SwOrchidToast.new()
	add_child(_orchid_toast)

	_minimap = SwMinimapDialog.new()
	_minimap.setup(session)
	add_child(_minimap)

	_settings = SwSettingsDialog.new()
	add_child(_settings)
	_settings.settings_changed.connect(_apply_settings)

	_save_load = SwSaveLoadDialog.new()
	add_child(_save_load)
	_save_load.save_requested.connect(func(slot: int):
		_save_load.write_slot(slot, session.export_save_state())
	)
	_save_load.load_requested.connect(func(slot: int):
		var st := _save_load.read_slot(slot)
		if session.import_save_state(st):
			_save_load._panel.visible = false
			_menus.hide_all()
			_is_playing = true
			_is_paused = false
			_hud.visible = true
			_widescreen.visible = true
			_apply_settings(_settings.config)
			playfield_view.refresh_mode()
	)

	_end_screen = SwEndScreen.new()
	add_child(_end_screen)
	_end_screen.score_submitted.connect(func(player_name: String):
		var sc: int = session.scores[session.active_player]
		var pct: float = session.get_completion_percentage(session.active_player)
		session.submit_high_score(sc, player_name, session.mode, pct)
		_save_hall_of_fame()
		leaderboard_client.set_fallback_entries(session.hall_of_fame)
		var reveal_cheat := _minimap != null and _minimap.reveal_amulets
		if not session.invulnerable_mode and not session.infinite_lives_mode and not reveal_cheat:
			leaderboard_client.submit_score(player_name, sc, "HD", pct)
	)
	_end_screen.retry_requested.connect(func(): start_session(_last_mode, _last_2p))
	_end_screen.title_requested.connect(_return_to_title)

	_menus = SwMenus.new()
	add_child(_menus)
	_menus.start_requested.connect(func(_p_mode: int, _p_2p: bool):
		var use_2p := int(_settings.config.get("players", 1)) == 2
		start_session(SwConstants.GameMode.REIMAGINED, use_2p)
	)
	_menus.resume_requested.connect(func(): _is_paused = false)
	_menus.settings_requested.connect(func(): _settings.open())
	_menus.save_load_requested.connect(func(): _save_load.open())
	_menus.refresh_leaderboard_requested.connect(func(): leaderboard_client.fetch_leaderboard())
	_menus.quit_to_title_requested.connect(_return_to_title)

	_connect_sim_signals()
	_apply_settings(_settings.config)

	var autostart := OS.get_environment("SABREWULF_AUTOSTART") == "1"
	var start_mode := SwConstants.GameMode.REIMAGINED
	if autostart:
		start_session(start_mode, false)
		var room_env := OS.get_environment("SABREWULF_ROOM")
		if not room_env.is_empty():
			session.sabreman.actor.room = clampi(int(room_env), 0, 255)
		var mask_env := OS.get_environment("SABREWULF_AMULET_MASK")
		if not mask_env.is_empty():
			session.sabreman.amulet_mask = int(mask_env) & 0x0F
	else:
		session.start_new_game(start_mode, false)
		playfield_view.refresh_mode()
		_hud.visible = false
		_widescreen.visible = false
		_menus.show_title(session.hall_of_fame, false)
		leaderboard_client.fetch_leaderboard()
		audio_manager.play_music("main_tune")

func _apply_settings(cfg: Dictionary) -> void:
	session.apply_settings(
		bool(cfg.get("invulnerable", false)),
		bool(cfg.get("infinite_lives", false)),
		bool(cfg.get("modern_sword", false))
	)
	session.preserve_shared_orchid_state = bool(cfg.get("shared_orchid", false))
	if _minimap != null:
		_minimap.set_reveal_amulets(bool(cfg.get("reveal_amulets_on_map", false)))
	if _menus != null:
		_menus.update_start_label(session.mode, int(cfg.get("players", 1)) == 2)
	audio_manager.set_volumes(
		float(cfg.get("music_vol", 0.8)),
		float(cfg.get("sfx_vol", 0.9)),
		float(cfg.get("ambience_vol", 0.7))
	)

func _return_to_title() -> void:
	_is_playing = false
	_is_paused = false
	_hud.visible = false
	_widescreen.visible = false
	_menus.show_title(session.hall_of_fame, false)
	leaderboard_client.fetch_leaderboard()
	audio_manager.play_music("main_tune")

func _connect_sim_signals() -> void:
	session.sabre_swung.connect(func(_r: bool): audio_manager.play_sfx("sabre_swing"))
	session.orchid_touched.connect(func(eff: int):
		audio_manager.play_sfx("orchid_touch")
		audio_manager.set_orchid_effect(eff)
		_orchid_toast.show_orchid_effect(eff)
	)
	session.orchid_warning_flash.connect(func(): audio_manager.play_sfx("orchid_warning"))
	session.nasty_spawned.connect(func(): audio_manager.play_sfx("nasty_appear"))
	session.nasty_exploded.connect(func(_p: int): audio_manager.play_sfx("nasty_explode"))
	session.beast_knockback.connect(func(): audio_manager.play_sfx("beast_warble"))
	session.flame_spawned.connect(func():
		audio_manager.play_sfx("flame_crackle")
		audio_manager.set_wulf_present(true)
	)
	session.player_died.connect(func(lives_rem: int):
		audio_manager.set_orchid_effect(SwConstants.OrchidEffectState.NONE)
		if lives_rem > 0:
			audio_manager.play_sfx("hit_stinger")
	)
	session.amulet_proximity_ping.connect(func(dist: int):
		var pitch := clampf(1.4 - float(dist) / 300.0, 0.7, 1.5)
		audio_manager.play_sfx("amulet_chime", pitch)
	)
	session.wulf_entered_room.connect(func(present: bool): audio_manager.set_wulf_present(present))
	session.pickup_collected.connect(func(_is_life: bool, _pts: int): audio_manager.play_sfx("pickup_chime"))
	session.amulet_collected.connect(func(_idx: int, _total: int, poem: Array):
		audio_manager.play_sfx("pickup_chime")
		audio_manager.play_music("poem_tune")
		_poem_overlay.show_poem(poem)
	)
	session.game_over.connect(func(score: int):
		audio_manager.play_music("game_over_tune")
		_is_playing = false
		_hud.visible = false
		_end_screen.show_summary(false, score, session.get_completion_percentage(session.active_player), session.elapsed_ticks)
	)
	session.game_won.connect(func(pct: float):
		audio_manager.play_music("main_tune")
		_is_playing = false
		_hud.visible = false
		_end_screen.show_summary(true, session.scores[session.active_player], pct, session.elapsed_ticks)
	)

func start_session(p_mode: int, p_two_player: bool) -> void:
	_last_mode = p_mode
	_last_2p = p_two_player
	session.start_new_game(p_mode, p_two_player)
	_apply_settings(_settings.config)
	_is_playing = true
	_is_paused = false
	_hud.visible = true
	_widescreen.visible = true
	playfield_view.refresh_mode()
	audio_manager.set_gameplay_active(true)
	audio_manager.play_music("start_up_tune")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_M and _is_playing:
			_minimap.toggle_map()
		elif kev.keycode == KEY_N:
			audio_manager.set_muted(not audio_manager.muted)
		elif kev.keycode == KEY_ESCAPE or kev.keycode == KEY_P:
			if _is_playing:
				_is_paused = _menus.toggle_pause()

func _physics_process(_delta: float) -> void:
	if not _is_playing or _is_paused:
		return
	var dx := 0
	var dy := 0
	if Input.is_action_pressed(&"move_left"):
		dx -= 1
	if Input.is_action_pressed(&"move_right"):
		dx += 1
	if Input.is_action_pressed(&"move_up"):
		dy -= 1
	if Input.is_action_pressed(&"move_down"):
		dy += 1
	var want_attack := Input.is_action_pressed(&"attack")
	session.step_tick(Vector2i(dx, dy), want_attack)
	if session.sabreman.orchid_state == SwConstants.OrchidEffectState.NONE:
		audio_manager.set_orchid_effect(SwConstants.OrchidEffectState.NONE)
	if session.sabreman.has_moved_this_tick and (session.sabreman.walk_step_counter % 12) == 0:
		audio_manager.play_sfx("footstep")

func _load_hall_of_fame() -> void:
	if not FileAccess.file_exists(HOF_PATH):
		return
	var f := FileAccess.open(HOF_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_ARRAY:
		session.hall_of_fame.clear()
		for item in parsed:
			if typeof(item) == TYPE_DICTIONARY:
				session.hall_of_fame.append(item)

func _save_hall_of_fame() -> void:
	var f := FileAccess.open(HOF_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(session.hall_of_fame, "\t"))

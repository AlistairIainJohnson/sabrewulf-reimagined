class_name SwAudioManager
extends Node

var _music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _wulf_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_streams: Dictionary = {}
var _music_streams: Dictionary = {}

var muted: bool = false
var music_volume_db: float = 0.0
var sfx_volume_db: float = -2.0
var ambience_volume_db: float = -18.0
var _ambience_enabled: bool = true

func set_volumes(music_pct: float, sfx_pct: float, ambience_pct: float) -> void:
	music_volume_db = -80.0 if music_pct <= 0.01 else linear_to_db(music_pct)
	sfx_volume_db = -80.0 if sfx_pct <= 0.01 else linear_to_db(sfx_pct)
	_ambience_enabled = ambience_pct > 0.01
	ambience_volume_db = -80.0 if not _ambience_enabled else (linear_to_db(ambience_pct) - 14.0)
	if not muted:
		_music_player.volume_db = music_volume_db
		_wulf_player.volume_db = music_volume_db if _wulf_present else -80.0
		if not _ambience_enabled:
			_ambience_player.stop()
		else:
			_ambience_player.volume_db = (ambience_volume_db - 8.0) if _wulf_present else ambience_volume_db
			if not _ambience_player.playing:
				start_ambience()
var _wulf_present: bool = false
var _footstep_toggle: bool = false
var _in_gameplay: bool = false
var _current_cue: String = ""
var _last_orchid_effect: int = -1

func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.finished.connect(_on_music_finished)
	_ambience_player = AudioStreamPlayer.new()
	_wulf_player = AudioStreamPlayer.new()
	add_child(_music_player)
	add_child(_ambience_player)
	add_child(_wulf_player)

	for _i in range(4):
		var sp := AudioStreamPlayer.new()
		add_child(sp)
		_sfx_players.append(sp)

	_preload_assets()

func _preload_assets() -> void:
	for stem in ["main_tune", "start_up_tune", "poem_tune", "game_over_tune", "explore_theme", "jungle_ambience", "wulf_tension"]:
		var st := load("res://assets/audio/music/%s.ogg" % stem) as AudioStreamOggVorbis
		if st != null:
			if stem in ["jungle_ambience", "wulf_tension", "main_tune", "explore_theme"]:
				st.loop = true
			_music_streams[stem] = st

	for sfx in ["footstep_1", "footstep_2", "sabre_swing", "orchid_touch", "nasty_appear", "nasty_explode", "beast_warble", "flame_crackle", "amulet_chime", "pickup_chime", "hit_stinger"]:
		var wav := load("res://assets/audio/sfx/%s.wav" % sfx) as AudioStream
		if wav != null:
			_sfx_streams[sfx] = wav

func set_gameplay_active(active: bool) -> void:
	_in_gameplay = active
	if active:
		start_ambience()
	elif not active:
		_wulf_present = false
		_wulf_player.stop()
		_music_player.pitch_scale = 1.0

func set_orchid_effect(effect_state: int) -> void:
	if effect_state == _last_orchid_effect:
		return
	_last_orchid_effect = effect_state
	var target_pitch := 1.0
	match effect_state:
		SwConstants.OrchidEffectState.CYAN_TURBO_INVULN: target_pitch = 1.14
		SwConstants.OrchidEffectState.RED_SLOW_INVULN: target_pitch = 0.86
		SwConstants.OrchidEffectState.PURPLE_INVERT_INVULN: target_pitch = 0.94
		SwConstants.OrchidEffectState.YELLOW_STUN_INVULN: target_pitch = 0.78
	_music_player.pitch_scale = target_pitch

func _on_music_finished() -> void:
	if _in_gameplay and _current_cue in ["start_up_tune", "poem_tune"]:
		play_music("explore_theme")

func set_muted(p_muted: bool) -> void:
	muted = p_muted
	_music_player.volume_db = -80.0 if muted else music_volume_db
	_ambience_player.volume_db = -80.0 if (muted or not _ambience_enabled) else ambience_volume_db
	_wulf_player.volume_db = -80.0 if muted else (music_volume_db if _wulf_present else -80.0)

func start_ambience() -> void:
	if muted:
		return
	if _ambience_enabled and _music_streams.has("jungle_ambience") and not _ambience_player.playing:
		_ambience_player.stream = _music_streams["jungle_ambience"]
		_ambience_player.volume_db = ambience_volume_db
		_ambience_player.play()

func set_wulf_present(present: bool) -> void:
	_wulf_present = present
	if muted:
		if not present and _wulf_player.playing:
			_wulf_player.stop()
		return
	if present:
		if _music_streams.has("wulf_tension") and not _wulf_player.playing:
			_wulf_player.stream = _music_streams["wulf_tension"]
			_wulf_player.volume_db = music_volume_db
			_wulf_player.play()
		else:
			_wulf_player.volume_db = music_volume_db
	else:
		_wulf_player.stop()
	if _ambience_enabled:
		_ambience_player.volume_db = (ambience_volume_db - 8.0) if present else ambience_volume_db

func play_music(cue: String) -> void:
	_current_cue = cue
	if muted:
		return
	if _music_streams.has(cue):
		_music_player.stream = _music_streams[cue]
		_music_player.volume_db = music_volume_db
		_music_player.play()

func play_sfx(cue: String, pitch_scale: float = 1.0) -> void:
	if muted:
		return

	var key := cue
	var vol_offset := 0.0
	if cue == "orchid_warning":
		key = "orchid_touch"
		pitch_scale = 1.45
	if cue == "footstep":
		_footstep_toggle = not _footstep_toggle
		key = "footstep_1" if _footstep_toggle else "footstep_2"
		vol_offset = -9.0
	if not _sfx_streams.has(key):
		return
	for p in _sfx_players:
		if not p.playing:
			p.stream = _sfx_streams[key]
			p.volume_db = sfx_volume_db + vol_offset
			p.pitch_scale = pitch_scale
			p.play()
			return

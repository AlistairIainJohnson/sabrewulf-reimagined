class_name SwLeaderboardClient
extends Node

signal leaderboard_loaded(entries: Array, is_global: bool)
signal score_submitted(success: bool, entries: Array, is_global: bool)

const DEFAULT_ENDPOINT_URL: String = "https://sabrewulf-leaderboard.reimagined-games.workers.dev/leaderboard"

var endpoint_url: String = DEFAULT_ENDPOINT_URL
var _get_req: HTTPRequest
var _post_req: HTTPRequest
var _fallback_entries: Array[Dictionary] = []

func _ready() -> void:
	var env_url := OS.get_environment("SABREWULF_LEADERBOARD_URL")
	if not env_url.is_empty():
		endpoint_url = env_url

	_get_req = HTTPRequest.new()
	_get_req.timeout = 5.0
	_get_req.request_completed.connect(_on_get_completed)
	add_child(_get_req)

	_post_req = HTTPRequest.new()
	_post_req.timeout = 5.0
	_post_req.request_completed.connect(_on_post_completed)
	add_child(_post_req)

func set_fallback_entries(entries: Array[Dictionary]) -> void:
	_fallback_entries = entries.duplicate(true)

func is_configured() -> bool:
	return not endpoint_url.strip_edges().is_empty()

func fetch_leaderboard(limit: int = 10) -> void:
	if not is_configured():
		leaderboard_loaded.emit(_fallback_entries, false)
		return
	var url := "%s?limit=%d" % [endpoint_url.strip_edges(), clampi(limit, 1, 50)]
	var err := _get_req.request(url, PackedStringArray(["Accept: application/json"]), HTTPClient.METHOD_GET)
	if err != OK:
		leaderboard_loaded.emit(_fallback_entries, false)

func submit_score(player_name: String, score: int, mode_str: String, pct: float) -> void:
	if not is_configured():
		score_submitted.emit(false, _fallback_entries, false)
		return
	var body := build_payload(player_name, score, mode_str, pct)
	var headers := PackedStringArray(["Content-Type: application/json", "Accept: application/json"])
	var err := _post_req.request(endpoint_url.strip_edges(), headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		score_submitted.emit(false, _fallback_entries, false)

static func sanitize_name(raw: String) -> String:
	var cleaned := ""
	var up := raw.strip_edges().to_upper()
	for i in range(up.length()):
		var ch := up.unicode_at(i)
		var is_az := ch >= 65 and ch <= 90
		var is_09 := ch >= 48 and ch <= 57
		if is_az or is_09 or ch == 32 or ch == 45 or ch == 95:
			cleaned += up[i]
		if cleaned.length() >= 12:
			break
	return cleaned if not cleaned.is_empty() else "SABREMAN"

static func build_payload(player_name: String, score: int, mode_str: String, pct: float) -> String:
	return JSON.stringify({
		"name": sanitize_name(player_name),
		"score": maxi(0, score),
		"mode": "84" if mode_str == "84" else "HD",
		"pct": clampf(snappedf(pct, 0.1), 0.0, 100.0),
	})

static func parse_entries(json_text: String) -> Array[Dictionary]:
	var parsed: Variant = JSON.parse_string(json_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return []
	var d: Dictionary = parsed
	var raw_entries: Variant = d.get("entries", [])
	if typeof(raw_entries) != TYPE_ARRAY:
		return []
	var out: Array[Dictionary] = []
	for item in raw_entries:
		if typeof(item) == TYPE_DICTIONARY:
			var ed: Dictionary = item
			out.append({
				"name": sanitize_name(str(ed.get("name", ed.get("initials", "SABREMAN")))),
				"score": int(ed.get("score", 0)),
				"mode": str(ed.get("mode", "HD")),
				"pct": float(ed.get("pct", 0.0)),
			})
	return out

func _on_get_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		leaderboard_loaded.emit(_fallback_entries, false)
		return
	var entries := parse_entries(body.get_string_from_utf8())
	if entries.is_empty() and not _fallback_entries.is_empty():
		leaderboard_loaded.emit(_fallback_entries, false)
		return
	leaderboard_loaded.emit(entries, true)

func _on_post_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		score_submitted.emit(false, _fallback_entries, false)
		return
	var entries := parse_entries(body.get_string_from_utf8())
	if entries.is_empty():
		entries = _fallback_entries
	score_submitted.emit(true, entries, true)

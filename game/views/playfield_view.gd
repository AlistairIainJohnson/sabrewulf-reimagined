class_name PlayfieldView
extends Node2D

var hd_renderer: Node2D = null
var _session: SwGameSession = null

func setup(session: SwGameSession) -> void:
	_session = session

func set_hd_renderer(node: Node2D) -> void:
	hd_renderer = node
	if hd_renderer != null:
		add_child(hd_renderer)
	refresh_mode()

func refresh_mode() -> void:
	if _session == null:
		return
	if hd_renderer != null:
		hd_renderer.visible = true

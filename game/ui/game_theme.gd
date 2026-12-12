class_name SwGameTheme
extends RefCounted

const BRASS_GOLD: Color = Color(0.86, 0.70, 0.30, 1.0)
const PARCHMENT_BG: Color = Color(0.09, 0.08, 0.06, 0.92)
const IVORY_TEXT: Color = Color(0.95, 0.91, 0.80, 1.0)

static func apply_project_theme() -> void:
	var theme := ThemeDB.get_project_theme()
	if theme == null:
		return
	var panel := StyleBoxFlat.new()
	panel.bg_color = PARCHMENT_BG
	panel.border_color = BRASS_GOLD
	panel.set_border_width_all(3)
	panel.set_corner_radius_all(8)
	panel.set_content_margin_all(14)
	theme.set_stylebox("panel", "PanelContainer", panel)

	var btn_norm := StyleBoxFlat.new()
	btn_norm.bg_color = Color(0.14, 0.12, 0.09, 0.95)
	btn_norm.border_color = BRASS_GOLD
	btn_norm.set_border_width_all(2)
	btn_norm.set_corner_radius_all(6)
	btn_norm.set_content_margin_all(10)
	theme.set_stylebox("normal", "Button", btn_norm)

	var btn_hover := btn_norm.duplicate()
	btn_hover.bg_color = Color(0.24, 0.20, 0.13, 1.0)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_color("font_color", "Label", IVORY_TEXT)
	theme.set_color("font_color", "Button", IVORY_TEXT)

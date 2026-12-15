class_name NightwireUITheme
extends RefCounted
## Shared visual primitives for NIGHTWIRE UI.
## Keep screen layouts separate from reusable styling and controls.

const WHITE := Color("#FFFFFF")
const MUTED := Color("#9AA0B0")
const FIELD := Color("#E9EAF0")
const NAVY := Color("#141A2A")
const CARD := Color("#1A2133")
const PINK := Color("#E85CC0")
const PURPLE := Color("#7B4DD6")

static func panel_style(color: Color, radius: int = 14) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.shadow_color = Color(0, 0, 0, 0.30)
	style.shadow_size = 4
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

static func make_label(value: String, size: int, color: Color, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_selected_color", color)
	if bold:
		label.add_theme_color_override("font_outline_color", Color.TRANSPARENT)
		label.add_theme_constant_override("outline_size", 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

static func make_button(value: String, color: Color, action: Callable, text_color: Color = WHITE) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 44
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", text_color)
	button.add_theme_color_override("font_pressed_color", text_color)
	button.add_theme_stylebox_override("normal", panel_style(color, 24))
	button.add_theme_stylebox_override("hover", panel_style(color.lightened(0.08), 24))
	button.add_theme_stylebox_override("pressed", panel_style(color.darkened(0.12), 24))
	button.pressed.connect(action)
	return button

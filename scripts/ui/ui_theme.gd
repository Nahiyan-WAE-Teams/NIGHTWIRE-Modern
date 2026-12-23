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
	style_button(button, color, text_color)
	button.pressed.connect(action)
	return button


static func build_theme() -> Theme:
	var theme := Theme.new()
	theme.set_stylebox("normal", "Button", panel_style(CARD, 999))
	theme.set_stylebox("hover", "Button", panel_style(CARD.lightened(0.07), 999))
	theme.set_stylebox("pressed", "Button", panel_style(CARD.darkened(0.10), 999))
	theme.set_stylebox("disabled", "Button", panel_style(Color("#252B38"), 999))
	theme.set_stylebox("focus", "Button", panel_style(CARD.lightened(0.10), 999))
	theme.set_color("font_color", "Button", WHITE)
	theme.set_color("font_hover_color", "Button", WHITE)
	theme.set_color("font_pressed_color", "Button", WHITE)
	theme.set_color("font_disabled_color", "Button", MUTED)
	theme.set_font_size("font_size", "Button", 13)
	return theme


static func style_button(button: Button, color: Color, text_color: Color = WHITE, min_height: float = 44.0, animate: bool = true) -> void:
	button.flat = false
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, min_height)
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", text_color)
	button.add_theme_color_override("font_pressed_color", text_color)
	button.add_theme_color_override("font_disabled_color", Color("#737987"))
	button.add_theme_stylebox_override("normal", panel_style(color, 999))
	button.add_theme_stylebox_override("hover", panel_style(color.lightened(0.07), 999))
	button.add_theme_stylebox_override("pressed", panel_style(color.darkened(0.10), 999))
	button.add_theme_stylebox_override("disabled", panel_style(Color("#252B38"), 999))
	button.add_theme_stylebox_override("focus", panel_style(color.lightened(0.10), 999))
	if animate and not button.has_meta("liquid_motion_bound"):
		button.clip_contents = true
		button.set_meta("liquid_motion_bound", true)
		button.button_down.connect(func(): _animate_button_press(button, color))
		button.button_up.connect(func(): _animate_button_release(button))


static func _animate_button_press(button: Button, tint: Color) -> void:
	if not is_instance_valid(button):
		return
	button.pivot_offset = button.size * 0.5
	var press_tween := button.create_tween()
	press_tween.set_trans(Tween.TRANS_BACK)
	press_tween.set_ease(Tween.EASE_OUT)
	press_tween.tween_property(button, "scale", Vector2(0.975, 0.975), 0.10)
	var ripple := Panel.new()
	ripple.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ripple.z_index = -1
	ripple.position = button.size * 0.5 - Vector2(6, 6)
	ripple.size = Vector2(12, 12)
	ripple.modulate = Color(1, 1, 1, 0.28)
	ripple.add_theme_stylebox_override("panel", panel_style(tint.lightened(0.34), 999))
	button.add_child(ripple)
	var diameter := maxf(button.size.x, button.size.y) * 2.2
	var end_size := Vector2(diameter, diameter)
	var ripple_tween := button.create_tween()
	ripple_tween.set_parallel(true)
	ripple_tween.set_trans(Tween.TRANS_CUBIC)
	ripple_tween.set_ease(Tween.EASE_OUT)
	ripple_tween.tween_property(ripple, "size", end_size, 0.34)
	ripple_tween.tween_property(ripple, "position", button.size * 0.5 - end_size * 0.5, 0.34)
	ripple_tween.tween_property(ripple, "modulate:a", 0.0, 0.34)
	ripple_tween.chain().tween_callback(ripple.queue_free)


static func _animate_button_release(button: Button) -> void:
	if not is_instance_valid(button):
		return
	var release_tween := button.create_tween()
	release_tween.set_trans(Tween.TRANS_BACK)
	release_tween.set_ease(Tween.EASE_OUT)
	release_tween.tween_property(button, "scale", Vector2.ONE, 0.18)

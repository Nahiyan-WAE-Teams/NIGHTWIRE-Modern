class_name NightwireUIComponents
extends RefCounted
## Reusable shared UI components. Screen scripts provide state and navigation callbacks.

static func currency_pill(symbol: String, amount: String, tint: Color) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", NightwireUITheme.panel_style(Color("#293247"), 18))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 3)
	margin.add_theme_constant_override("margin_bottom", 3)
	panel.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	margin.add_child(row)
	var icon_label := NightwireUITheme.make_label(symbol, 22, tint, true)
	icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(icon_label)
	var amount_label := NightwireUITheme.make_label(amount, 14, Color("#FFFFFF"), true)
	amount_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(amount_label)
	return panel

static func bottom_navigation(current_screen: String, navigate: Callable) -> PanelContainer:
	var nav := PanelContainer.new()
	nav.custom_minimum_size.y = 96
	var style := NightwireUITheme.panel_style(Color("#FFFFFF"), 0)
	style.shadow_size = 0
	style.border_width_top = 1
	style.border_color = Color("#E3E5EA")
	nav.add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	nav.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	margin.add_child(row)

	var tabs := [
		{"id": "home", "icon": "▤", "name": "Chat"},
		{"id": "profile", "icon": "●", "name": "Profile"},
		{"id": "apps", "icon": "▦", "name": "Apps"},
		{"id": "shop", "icon": "▣", "name": "Shop"}
	]
	for tab in tabs:
		var target := str(tab["id"])
		var active := current_screen == target or (current_screen == "call" and target == "apps")
		var button := Button.new()
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.flat = true
		button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		button.pressed.connect(func(): navigate.call(target))

		var content := VBoxContainer.new()
		content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.alignment = BoxContainer.ALIGNMENT_CENTER
		content.add_theme_constant_override("separation", 1)
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon_label := NightwireUITheme.make_label(str(tab["icon"]), 26, Color("#151721") if active else Color("#8B909B"), active)
		icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		icon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(icon_label)
		var name_label := NightwireUITheme.make_label(str(tab["name"]), 11, Color("#151721") if active else Color("#8B909B"), active)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(name_label)
		button.add_child(content)
		row.add_child(button)
	return nav

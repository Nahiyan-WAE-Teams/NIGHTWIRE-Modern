class_name NightwireUIComponents
extends RefCounted
## Reusable shared UI components. Screen scripts provide state and navigation callbacks.

static func currency_pill(symbol: String, amount: String, tint: Color) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", NightwireUITheme.panel_style(Color("#293247"), 22))
	panel.custom_minimum_size = Vector2(74, 42)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 11)
	margin.add_theme_constant_override("margin_right", 11)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_bottom", 5)
	panel.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	margin.add_child(row)
	var icon_label := NightwireUITheme.make_label(symbol, 26, tint, true)
	icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(icon_label)
	var amount_label := NightwireUITheme.make_label(amount, 16, Color("#FFFFFF"), true)
	amount_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(amount_label)
	return panel

static func bottom_navigation(current_screen: String, navigate: Callable, feature_state: NightwireUIFeatureState = null) -> PanelContainer:
	var nav := PanelContainer.new()
	nav.custom_minimum_size.y = 96
	var style := NightwireUITheme.panel_style(Color("#141A2A"), 0)
	style.shadow_size = 0
	style.border_width_top = 1
	style.border_color = Color("#283149")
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
		{"id": "puzzle", "feature": "puzzle", "icon": "▷", "name": "Puzzle"},
		{"id": "profile", "icon": "●", "name": "Profile"},
		{"id": "apps", "icon": "▦", "name": "Apps"},
		{"id": "shop", "icon": "◆", "name": "Shop"}
	]
	for tab in tabs:
		var feature_id := str(tab.get("feature", ""))
		if not feature_id.is_empty():
			if feature_state == null or not feature_state.is_feature_visible(feature_id):
				continue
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
		var icon_label := NightwireUITheme.make_label(str(tab["icon"]), 26, Color("#FFFFFF"), active)
		icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		icon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(icon_label)
		var name_label := NightwireUITheme.make_label(str(tab["name"]), 11, Color("#FFFFFF"), true)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(name_label)
		button.add_child(content)

		var badge_text := ""
		var badge_color := Color("#FF2E63")
		if target == "home":
			badge_text = "●"
		elif target == "profile":
			badge_text = "◆"
			badge_color = Color("#B58BFF")
		elif target == "apps" and feature_state != null and feature_state.is_feature_visible("webfox"):
			badge_text = "●"
			badge_color = Color("#FFFFFF")
		if not badge_text.is_empty():
			var indicator := NightwireUITheme.make_label(badge_text, 10, badge_color, true)
			indicator.anchor_left = 0.60
			indicator.anchor_top = 0.12
			indicator.anchor_right = 0.86
			indicator.anchor_bottom = 0.40
			indicator.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(indicator)
		row.add_child(button)
	return nav

static func show_toast(layer: CanvasLayer, message: String) -> void:
	if layer.has_meta("toast_tween"):
		var previous_tween := layer.get_meta("toast_tween") as Tween
		if previous_tween != null and previous_tween.is_running():
			previous_tween.kill()
		layer.remove_meta("toast_tween")
	for child in layer.get_children():
		child.queue_free()
	var panel := PanelContainer.new()
	panel.anchor_left = 0.04
	panel.anchor_right = 0.96
	panel.offset_top = 18
	panel.offset_bottom = 82
	panel.custom_minimum_size.y = 64
	panel.add_theme_stylebox_override("panel", NightwireUITheme.panel_style(Color("#2A2A2E"), 24))
	layer.add_child(panel)
	var label := NightwireUITheme.make_label(message, 12, Color("#FFFFFF"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(label)
	panel.modulate.a = 0.0
	var tween := layer.create_tween()
	layer.set_meta("toast_tween", tween)
	tween.tween_property(panel, "modulate:a", 1.0, 0.3)
	tween.tween_interval(3.0)
	tween.tween_property(panel, "modulate:a", 0.0, 0.3)
	tween.tween_callback(panel.queue_free)
	tween.finished.connect(func():
		if is_instance_valid(layer) and layer.has_meta("toast_tween") and layer.get_meta("toast_tween") == tween:
			layer.remove_meta("toast_tween")
	)

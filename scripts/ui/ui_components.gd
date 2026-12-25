class_name NightwireUIComponents
extends RefCounted
## Reusable shared UI components. Screen scripts provide state and navigation callbacks.

static func currency_pill(symbol: String, amount: String, tint: Color, ui_scale: float = 1.0) -> Control:
	var scale_factor := clampf(ui_scale, 0.70, 1.0)
	var panel := PanelContainer.new()
	var pill_style := NightwireUITheme.panel_style(Color("#293247"), 22)
	# Currency HUD is informational, not a touch target. Keep its content
	# compact so two balances fit beside the title on narrow portrait devices.
	pill_style.content_margin_left = 4.0 * scale_factor
	pill_style.content_margin_right = 4.0 * scale_factor
	pill_style.content_margin_top = 3.0 * scale_factor
	pill_style.content_margin_bottom = 3.0 * scale_factor
	panel.add_theme_stylebox_override("panel", pill_style)
	panel.custom_minimum_size = Vector2(72.0 * scale_factor, 36.0 * scale_factor)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", int(round(5.0 * scale_factor)))
	margin.add_theme_constant_override("margin_right", int(round(5.0 * scale_factor)))
	margin.add_theme_constant_override("margin_top", int(round(3.0 * scale_factor)))
	margin.add_theme_constant_override("margin_bottom", int(round(3.0 * scale_factor)))
	panel.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(round(3.0 * scale_factor)))
	margin.add_child(row)
	var icon_label := NightwireUITheme.make_label(symbol, int(round(20.0 * scale_factor)), tint, true)
	icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(icon_label)
	var amount_label := NightwireUITheme.make_label(amount, int(round(12.0 * scale_factor)), Color("#FFFFFF"), true)
	amount_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	amount_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	row.add_child(amount_label)
	return panel

static func bottom_navigation(current_screen: String, navigate: Callable, feature_state: NightwireUIFeatureState = null, viewport_size: Vector2 = Vector2(480, 1066)) -> PanelContainer:
	var nav := PanelContainer.new()
	nav.custom_minimum_size.y = clampf(viewport_size.y * 0.09, 68.0, 96.0)
	var style := NightwireUITheme.panel_style(Color("#141A2A"), 0)
	style.shadow_size = 0
	style.border_width_top = 1
	style.border_color = Color("#283149")
	nav.add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	var nav_scale := clampf(viewport_size.x / 480.0, 0.80, 1.12)
	margin.add_theme_constant_override("margin_left", int(round(6.0 * nav_scale)))
	margin.add_theme_constant_override("margin_right", int(round(6.0 * nav_scale)))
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
		NightwireUITheme.style_button(button, Color("#293247") if active else Color(0, 0, 0, 0), Color("#FFFFFF"), 44.0)
		button.pressed.connect(func(): navigate.call(target))

		var content := VBoxContainer.new()
		content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.alignment = BoxContainer.ALIGNMENT_CENTER
		content.add_theme_constant_override("separation", 1)
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon_label := NightwireUITheme.make_label(str(tab["icon"]), int(round(26.0 * nav_scale)), Color("#FFFFFF"), active)
		icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		icon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(icon_label)
		var name_label := NightwireUITheme.make_label(str(tab["name"]), int(round(11.0 * nav_scale)), Color("#FFFFFF"), true)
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

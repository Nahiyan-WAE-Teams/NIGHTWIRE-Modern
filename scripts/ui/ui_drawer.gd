class_name NightwireUIDrawer
extends RefCounted
## Settings drawer overlay, kept independent from screen construction.

static func open(layer: CanvasLayer, viewport_width: float, close_action: Callable, toast_action: Callable, player_identifier: String = "") -> void:
	for child in layer.get_children():
		child.queue_free()

	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.58)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.modulate.a = 0.0
	layer.add_child(shade)

	var outside := Button.new()
	outside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outside.flat = true
	outside.mouse_default_cursor_shape = Control.CURSOR_ARROW
	outside.pressed.connect(close_action)
	shade.add_child(outside)

	var drawer := PanelContainer.new()
	drawer.anchor_right = 0.88
	drawer.anchor_bottom = 1.0
	drawer.offset_left = -viewport_width * 0.88
	drawer.add_theme_stylebox_override("panel", NightwireUITheme.panel_style(Color("#0F1424"), 0))
	layer.add_child(drawer)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	drawer.add_child(scroll)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 18)
	scroll.add_child(margin)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 9)
	margin.add_child(body)

	var identity := HBoxContainer.new()
	identity.add_theme_constant_override("separation", 10)
	body.add_child(identity)
	var avatar := PanelContainer.new()
	avatar.custom_minimum_size = Vector2(62, 62)
	avatar.add_theme_stylebox_override("panel", NightwireUITheme.panel_style(Color("#343B4D"), 40))
	identity.add_child(avatar)
	var avatar_label := NightwireUITheme.make_label("◉", 34, Color("#D6D9E2"))
	avatar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avatar_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.add_child(avatar_label)
	var identifier_text := player_identifier.strip_edges() if not player_identifier.strip_edges().is_empty() else "NOT SET"
	var player_id := NightwireUITheme.make_label("ID: " + identifier_text, 11, Color("#FFFFFF"))
	player_id.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	player_id.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	identity.add_child(player_id)
	var close := NightwireUITheme.make_button("‹", Color("#20283B"), close_action)
	close.custom_minimum_size = Vector2(42, 42)
	identity.add_child(close)

	_add_action(body, "SAVE / LOAD GAME PROGRESS", "RECOMMENDED", Color("#A94ED0"), toast_action)
	_add_action(body, "RESET EPISODE", "", Color("#1A2133"), toast_action)
	_add_action(body, "RESTART STORY", "", Color("#1A2133"), toast_action)
	_add_action(body, "DELETE ACCOUNT", "", Color("#1A2133"), toast_action)

	var quick_row := HBoxContainer.new()
	quick_row.alignment = BoxContainer.ALIGNMENT_CENTER
	quick_row.add_theme_constant_override("separation", 10)
	for glyph in ["♧", "◖", "☎", "ⓘ"]:
		var quick := NightwireUITheme.make_button(glyph, Color("#7ED6F2"), func(): toast_action.call("Quick setting selected."))
		quick.add_theme_color_override("font_color", Color("#172235"))
		quick.custom_minimum_size = Vector2(48, 48)
		quick_row.add_child(quick)
	body.add_child(quick_row)

	_add_action(body, "Language: English", "›", Color("#1A2133"), toast_action)
	_add_action(body, "Subtitles: Off", "›", Color("#1A2133"), toast_action)
	_add_action(body, "OPEN HELP CENTER", "", Color("#8C4BC4"), toast_action)
	for entry in ["Subscribe to our newsletter", "Privacy Policy", "Data analysis and opt-out", "Personalized offerings"]:
		_add_action(body, entry, "›", Color("#1A2133"), toast_action)

	var socials := NightwireUITheme.make_label("Instagram       TikTok       X       Facebook", 12, Color("#FFFFFF"))
	socials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(socials)
	var version := NightwireUITheme.make_label("NIGHTWIRE  •  WAE STUDIO", 11, Color("#9AA0B0"))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(version)

	var tween := layer.create_tween()
	tween.set_parallel(true)
	tween.tween_property(shade, "modulate:a", 1.0, 0.3)
	tween.tween_property(drawer, "offset_left", 0.0, 0.3)

static func _add_action(parent: VBoxContainer, title: String, trailing: String, color: Color, toast_action: Callable) -> void:
	var button := Button.new()
	button.custom_minimum_size.y = 52
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.text = title + ("     " + trailing if not trailing.is_empty() else "")
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", Color("#FFFFFF"))
	button.add_theme_stylebox_override("normal", NightwireUITheme.panel_style(color, 9))
	button.add_theme_stylebox_override("hover", NightwireUITheme.panel_style(color.lightened(0.08), 9))
	button.add_theme_stylebox_override("pressed", NightwireUITheme.panel_style(color.darkened(0.1), 9))
	button.pressed.connect(func(): toast_action.call(title + " selected."))
	parent.add_child(button)

static func close(layer: CanvasLayer, viewport_width: float) -> void:
	var children := layer.get_children()
	if children.size() < 2:
		return
	var shade := children[0] as Control
	var drawer := children[1] as Control
	var tween := layer.create_tween()
	tween.set_parallel(true)
	tween.tween_property(shade, "modulate:a", 0.0, 0.3)
	tween.tween_property(drawer, "offset_left", -viewport_width * 0.88, 0.3)
	tween.chain().tween_callback(func():
		for child in layer.get_children():
			child.queue_free()
	)

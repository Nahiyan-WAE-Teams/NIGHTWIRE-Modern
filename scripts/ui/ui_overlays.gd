class_name NightwireUIOverlays
extends RefCounted
## Shared overlay patterns. All overlay content is presentation-only and receives actions from the caller.

static func _responsive_sheet_height(layer: CanvasLayer) -> float:
	var viewport_height := layer.get_viewport().get_visible_rect().size.y
	var maximum_height := maxf(160.0, viewport_height - 24.0)
	var minimum_height := minf(220.0, maximum_height)
	return clampf(viewport_height * 0.58, minimum_height, maximum_height)

static func show_push_notification(layer: CanvasLayer, title: String, message: String, action: Callable) -> void:
	for child in layer.get_children():
		child.queue_free()
	var card := PanelContainer.new()
	card.anchor_left = 0.04
	card.anchor_right = 0.96
	card.offset_top = -130
	card.offset_bottom = -42
	card.add_theme_stylebox_override("panel", NightwireUITheme.panel_style(Color("#F7F7FA"), 16))
	layer.add_child(card)
	var button := Button.new()
	button.flat = true
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.pressed.connect(action)
	card.add_child(button)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 3)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(content)
	var heading := NightwireUITheme.make_label(title, 13, Color("#171923"), true)
	content.add_child(heading)
	var body := NightwireUITheme.make_label(message, 12, Color("#555B68"))
	content.add_child(body)
	var tween := layer.create_tween()
	tween.tween_property(card, "offset_top", 18.0, 0.3)
	tween.parallel().tween_property(card, "offset_bottom", 106.0, 0.3)
	tween.tween_interval(6.0)
	tween.tween_property(card, "offset_top", -130.0, 0.3)
	tween.parallel().tween_property(card, "offset_bottom", -42.0, 0.3)
	tween.tween_callback(card.queue_free)

static func show_choice_sheet(layer: CanvasLayer, choices: Array, choose_action: Callable) -> void:
	for child in layer.get_children():
		child.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	var dismiss := Button.new()
	dismiss.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dismiss.flat = true
	dismiss.pressed.connect(func(): close(layer))
	shade.add_child(dismiss)
	var sheet := PanelContainer.new()
	sheet.anchor_left = 0.04
	sheet.anchor_right = 0.96
	sheet.anchor_top = 1.0
	sheet.anchor_bottom = 1.0
	sheet.offset_top = 0
	sheet.offset_bottom = 0
	sheet.add_theme_stylebox_override("panel", NightwireUITheme.panel_style(Color("#111827"), 20))
	layer.add_child(sheet)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	sheet.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	margin.add_child(body)
	body.add_child(NightwireUITheme.make_label("CHOOSE YOUR RESPONSE", 12, Color("#B8A0E8"), true))
	for option_value in choices:
		if option_value is Dictionary and str(option_value.get("cost_type", "invalid")) == "premium":
			var currency_id := str(option_value.get("currency_id", "gems")).to_lower()
			var currency_label := "DIAMONDS" if currency_id in ["gems", "diamonds"] else currency_id.to_upper()
			var balance := int(option_value.get("available_balance", 0))
			body.add_child(NightwireUITheme.make_label(currency_label + " AVAILABLE: " + str(balance), 11, Color("#FFC93C"), true))
			break
	var sheet_height := _responsive_sheet_height(layer)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = maxf(48.0, sheet_height - 104.0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	var options := VBoxContainer.new()
	options.add_theme_constant_override("separation", 10)
	scroll.add_child(options)
	for choice in choices:
		var choice_text := str(choice)
		var option := NightwireUITheme.make_button(choice_text, Color("#252D40"), func():
			choose_action.call(choice_text)
			close(layer)
		)
		option.custom_minimum_size.y = 52
		options.add_child(option)
	var tween := layer.create_tween()
	tween.set_parallel(true)
	tween.tween_property(shade, "color:a", 0.55, 0.3)
	tween.tween_property(sheet, "offset_top", -sheet_height, 0.3)


static func show_episode_choice_sheet(layer: CanvasLayer, choices: Array, choose_action: Callable) -> void:
	for child in layer.get_children():
		child.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	var dismiss := Button.new()
	dismiss.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dismiss.flat = true
	dismiss.pressed.connect(func(): close(layer))
	shade.add_child(dismiss)
	var sheet := PanelContainer.new()
	sheet.anchor_left = 0.04
	sheet.anchor_right = 0.96
	sheet.anchor_top = 1.0
	sheet.anchor_bottom = 1.0
	sheet.add_theme_stylebox_override("panel", NightwireUITheme.panel_style(Color("#111827"), 20))
	layer.add_child(sheet)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	sheet.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	margin.add_child(body)
	body.add_child(NightwireUITheme.make_label("CHOOSE YOUR RESPONSE", 12, Color("#B8A0E8"), true))
	for balance_choice_value in choices:
		if not balance_choice_value is Dictionary:
			continue
		var balance_choice: Dictionary = balance_choice_value
		if str(balance_choice.get("cost_type", "")) != "premium":
			continue
		var currency_id := str(balance_choice.get("currency_id", balance_choice.get("currency", "gems"))).to_lower()
		var currency_label := "DIAMONDS" if currency_id in ["gem", "gems", "diamond", "diamonds"] else currency_id.to_upper()
		var available_balance := int(balance_choice.get("available_balance", 0))
		body.add_child(NightwireUITheme.make_label(currency_label + " AVAILABLE: " + str(available_balance), 11, Color("#C9B9E8"), true))
		break
	var sheet_height := _responsive_sheet_height(layer)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = maxf(48.0, sheet_height - 104.0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	var options := VBoxContainer.new()
	options.add_theme_constant_override("separation", 10)
	scroll.add_child(options)
	for option_value in choices:
		if not option_value is Dictionary:
			continue
		var option_data: Dictionary = option_value.duplicate(true)
		if not bool(option_data.get("condition_met", true)):
			continue
		var label_text := str(option_data.get("text", ""))
		var cost_type := str(option_data.get("cost_type", "invalid"))
		if label_text.is_empty() or cost_type not in ["free", "premium"]:
			continue
		var can_select := true
		if cost_type == "premium":
			var price := int(option_data.get("price", 0))
			if price <= 0:
				continue
			var balance := int(option_data.get("available_balance", 0))
			# Never trust a presentation flag alone: enforce the live balance at the UI boundary too.
			can_select = bool(option_data.get("affordable", true)) and balance >= price
			label_text += "     💎 " + str(price)
			if not can_select:
				label_text += "  • NEED " + str(price - balance) + " MORE"
		else:
			label_text += "     FREE"
		var option_button := NightwireUITheme.make_button(label_text, Color("#252D40"), func():
			var accepted: Variant = choose_action.call(option_data)
			if accepted is bool and not accepted:
				return
			close(layer)
		)
		option_button.disabled = not can_select
		option_button.custom_minimum_size.y = 52
		options.add_child(option_button)
	var tween := layer.create_tween()
	tween.set_parallel(true)
	tween.tween_property(shade, "color:a", 0.55, 0.3)
	tween.tween_property(sheet, "offset_top", -sheet_height, 0.3)

static func close(layer: CanvasLayer) -> void:
	if layer.get_child_count() == 0:
		return
	var shade := layer.get_child(0) as Control
	var sheet: Control = layer.get_child(1) as Control if layer.get_child_count() > 1 else null
	var tween := layer.create_tween()
	tween.set_parallel(true)
	tween.tween_property(shade, "color:a", 0.0, 0.3)
	if is_instance_valid(sheet):
		tween.tween_property(sheet, "offset_top", 0.0, 0.3)
	tween.chain().tween_callback(func():
		for child in layer.get_children():
			child.queue_free()
	)

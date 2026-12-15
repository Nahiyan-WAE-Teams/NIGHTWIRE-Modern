extends Control
## NIGHTWIRE UI foundation
## Copyright (c) WAE STUDIO - We Are Everything

const BG := Color("#0B0F1A")
const NAVY := Color("#141A2A")
const PANEL := Color("#1A2133")
const CHAT_BG := Color("#1B2233")
const MUTED := Color("#9AA0B0")
const WHITE := Color("#FFFFFF")
const PINK := Color("#E85CC0")
const PURPLE := Color("#7B4DD6")
const ACCENT := Color("#FF2E63")
const GOLD := Color("#FFC93C")
const CREAM := Color("#F2E8D5")
const INCOMING := Color("#2A2F3E")

var current_screen := "home"
var screen_root: Control
var content_root: VBoxContainer
var toast_layer: CanvasLayer
var coins := 250
var gems := 30
var messages: Array[Dictionary] = [
	{"text": "You made it. I was beginning to think you wouldn't.", "incoming": true},
	{"text": "I said I'd be here.", "incoming": false},
	{"text": "Then let's not waste another second.", "incoming": true}
]

func _ready() -> void:
	_build_shell()
	show_screen("splash")

func _build_shell() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	screen_root = Control.new()
	screen_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screen_root)

	toast_layer = CanvasLayer.new()
	toast_layer.layer = 10
	add_child(toast_layer)

func show_screen(screen_name: String) -> void:
	current_screen = screen_name
	for child in screen_root.get_children():
		child.queue_free()
	var page := VBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 0)
	screen_root.add_child(page)

	if screen_name in ["splash", "title", "consent"]:
		_build_entry_screen(page, screen_name)
		return

	_build_header(page, screen_name)
	content_root = VBoxContainer.new()
	content_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_root.add_theme_constant_override("separation", 12)
	content_root.add_theme_constant_override("margin_left", 18)
	content_root.add_theme_constant_override("margin_right", 18)
	page.add_child(content_root)

	match screen_name:
		"home": _build_home()
		"chat": _build_chat()
		"profile": _build_profile()
		"customize": _build_customize()
		"apps": _build_apps()
		"call": _build_call()
		"shop": _build_shop()
		"settings": _build_settings()
		_: _build_home()

	_build_bottom_nav(page)

func _build_header(page: VBoxContainer, screen_name: String) -> void:
	var header := HBoxContainer.new()
	header.custom_minimum_size.y = 76
	header.add_theme_constant_override("separation", 8)
	header.add_theme_constant_override("margin_left", 18)
	header.add_theme_constant_override("margin_right", 18)
	header.add_theme_constant_override("margin_top", 12)
	header.add_theme_constant_override("margin_bottom", 8)
	page.add_child(header)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 1)
	header.add_child(title_box)
	var title := _label(_screen_title(screen_name), 25, WHITE, true)
	title_box.add_child(title)
	title_box.add_child(_label(_screen_subtitle(screen_name), 11, MUTED))

	if screen_name not in ["shop"]:
		var currency := HBoxContainer.new()
		currency.add_theme_constant_override("separation", 7)
		header.add_child(currency)
		currency.add_child(_currency_pill("●", str(coins), GOLD))
		currency.add_child(_currency_pill("◆", str(gems), Color("#8BD5FF")))

func _currency_pill(symbol: String, amount: String, tint: Color) -> Control:
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", _style(Color("#252C3D"), 16, Color("#41495C"), 1))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.add_theme_constant_override("margin_left", 9)
	row.add_theme_constant_override("margin_right", 9)
	row.add_theme_constant_override("margin_top", 6)
	row.add_theme_constant_override("margin_bottom", 6)
	pill.add_child(row)
	row.add_child(_label(symbol, 17, tint, true))
	row.add_child(_label(amount, 14, WHITE, true))
	return pill

func _screen_title(id: String) -> String:
	var titles := {"home":"Messenger", "chat":"Messages", "profile":"Profile", "customize":"Customize", "apps":"Apps", "call":"Phone", "shop":"The Shop", "settings":"Settings"}
	return titles.get(id, "NIGHTWIRE")

func _screen_subtitle(id: String) -> String:
	var subtitles := {"home":"Your story continues here", "chat":"A private conversation", "profile":"Your identity", "customize":"Make it yours", "apps":"Tools at your fingertips", "call":"Stay connected", "shop":"A little something extra", "settings":"Your experience"}
	return subtitles.get(id, "WAE STUDIO")

func _build_home() -> void:
	_section_label("YOUR MESSAGES")
	_card_action("MAYA", "You made it. I was beginning to worry.", "Now", func(): show_screen("chat"), ACCENT)
	_card_action("UNKNOWN", "We need to talk. Not over text.", "12 min", func(): show_screen("chat"), PURPLE)
	_card_action("SYSTEM", "A new chapter is available.", "Yesterday", func(): show_screen("chat"), GOLD)
	_section_label("QUICK ACCESS")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	content_root.add_child(row)
	_small_action(row, "☎", "Call", "call")
	_small_action(row, "▦", "Apps", "apps")
	_small_action(row, "◈", "Profile", "profile")

func _build_chat() -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_root.add_child(scroll)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 12)
	scroll.add_child(stack)
	for item in messages:
		var line := HBoxContainer.new()
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.alignment = BoxContainer.ALIGNMENT_END if not item.incoming else BoxContainer.ALIGNMENT_BEGIN
		stack.add_child(line)
		var bubble := PanelContainer.new()
		bubble.custom_minimum_size.x = 230
		bubble.add_theme_stylebox_override("panel", _style(CREAM if not item.incoming else INCOMING, 17))
		var txt := _label(item.text, 15, Color("#25232A") if not item.incoming else WHITE)
		txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		txt.custom_minimum_size = Vector2(210, 0)
		bubble.add_child(txt)
		line.add_child(bubble)
	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 8)
	content_root.add_child(input_row)
	var input := LineEdit.new()
	input.placeholder_text = "Write a message..."
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.custom_minimum_size.y = 48
	input_row.add_child(input)
	var send := _button("SEND", ACCENT, func():
		if input.text.strip_edges() != "":
			messages.append({"text": input.text.strip_edges(), "incoming": false})
			input.clear()
			show_screen("chat")
	)
	input_row.add_child(send)

func _build_profile() -> void:
	_profile_card()
	_section_label("YOUR JOURNEY")
	_card_action("AWARDS", "Achievements and milestones", "›", func(): _toast("Achievements are coming soon."), GOLD)
	_card_action("MEDIA", "Your collected memories", "›", func(): _toast("Your gallery is being prepared."), PURPLE)
	_card_action("CUSTOMIZE", "Change your look", "›", func(): show_screen("customize"), PINK)
	_card_action("SETTINGS", "Manage your experience", "›", func(): show_screen("settings"), MUTED)

func _profile_card() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color("#F1F1F5"), 20))
	content_root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.add_theme_constant_override("margin_left", 18)
	box.add_theme_constant_override("margin_right", 18)
	box.add_theme_constant_override("margin_top", 18)
	box.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(box)
	var avatar := _label("NW", 30, PURPLE, true)
	avatar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(avatar)
	var name := _label("Player", 22, Color("#171923"), true)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name)
	var id := _label("PLAYER ID  •  NW-000001", 10, Color("#666B79"))
	id.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(id)
	var edit := _button("EDIT PROFILE", PURPLE, func(): show_screen("customize"))
	box.add_child(edit)

func _build_customize() -> void:
	_section_label("PROFILE EDITOR")
	for tab in ["BIO", "AVATAR", "FRAME", "BACKGROUND"]:
		_card_action(tab, "Tap to customize this section", "›", func(): _toast(tab + " editor selected."), PINK)
	_section_label("AVAILABLE ITEMS")
	_card_action("MIDNIGHT FRAME", "A clean, quiet look", "250 coins", func(): _toast("Item preview selected."), GOLD)
	_card_action("DEFAULT AVATAR", "Your current avatar", "OWNED", func(): _toast("Already equipped."), PURPLE)

func _build_apps() -> void:
	_section_label("YOUR APPS")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	content_root.add_child(grid)
	for app in ["Messages", "Phone", "Gallery", "Notes", "Settings", "Browser"]:
		var b := _button("▣  " + app, PANEL, func(): _toast(app + " opened."))
		b.custom_minimum_size.y = 76
		grid.add_child(b)
	_section_label("RECOMMENDED")
	_card_action("STAY CONNECTED", "Your conversations are waiting.", "OPEN", func(): show_screen("chat"), ACCENT)

func _build_call() -> void:
	_section_label("ENTER A NUMBER")
	var number := LineEdit.new()
	number.placeholder_text = "Enter phone number"
	number.custom_minimum_size.y = 54
	number.add_theme_font_size_override("font_size", 22)
	content_root.add_child(number)
	var keypad := GridContainer.new()
	keypad.columns = 3
	keypad.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	keypad.add_theme_constant_override("h_separation", 12)
	keypad.add_theme_constant_override("v_separation", 12)
	content_root.add_child(keypad)
	for key in ["1","2","3","4","5","6","7","8","9","*","0","#"]:
		var b := _button(key, PANEL, func(): number.text += key)
		b.custom_minimum_size = Vector2(72, 58)
		keypad.add_child(b)
	var call_button := _button("CALL", Color("#2DBD78"), func(): _toast("Calling " + number.text if number.text != "" else "Enter a number first."))
	call_button.custom_minimum_size.y = 54
	content_root.add_child(call_button)

func _build_shop() -> void:
	_section_label("SPECIAL OFFERS")
	_card_action("STARTER PACK", "A small boost for your journey", "৳ 99", func(): _toast("Purchases will be enabled in a later build."), GOLD)
	_card_action("GEM BUNDLE", "A handful of premium gems", "৳ 199", func(): _toast("Purchases will be enabled in a later build."), PURPLE)
	_card_action("COIN VAULT", "Keep your story moving", "৳ 49", func(): _toast("Purchases will be enabled in a later build."), PINK)
	_button("RESTORE PURCHASES", PANEL, func(): _toast("No purchases to restore."))

func _build_settings() -> void:
	_section_label("GAME")
	_card_action("SAVE PROGRESS", "Keep your story safe", "›", func(): _toast("Save system will be connected to story data."), PURPLE)
	_card_action("LOAD GAME", "Continue a saved story", "›", func(): _toast("No save slot selected."), PURPLE)
	_section_label("PREFERENCES")
	_card_action("LANGUAGE", "English", "›", func(): _toast("Language settings coming soon."), PINK)
	_card_action("SUBTITLES", "Enabled", "›", func(): _toast("Subtitles are enabled."), GOLD)
	_card_action("PRIVACY", "Your data and permissions", "›", func(): _toast("Privacy information."), MUTED)
	_card_action("RESTART STORY", "Start the story again", "›", func(): _toast("Restart requires confirmation."), ACCENT)

func _build_entry_screen(page: VBoxContainer, screen_name: String) -> void:
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(center)
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = 330
	stack.add_theme_constant_override("separation", 18)
	center.add_child(stack)
	var brand := _label("WAE  STUDIO", 15, MUTED, true)
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(brand)
	var heading := _label("NIGHTWIRE", 38, WHITE, true)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(heading)
	var subtitle := _label("A story is waiting in the dark.", 14, MUTED)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(subtitle)
	if screen_name == "consent":
		stack.add_child(_label("Help us improve your experience by allowing anonymous analytics.", 14, WHITE))
		stack.add_child(_button("ALLOW", PURPLE, func(): show_screen("title")))
		stack.add_child(_button("DO NOT ALLOW", PANEL, func(): show_screen("title")))
	elif screen_name == "splash":
		stack.add_child(_label("WAE STUDIO PRESENTS", 11, MUTED))
		stack.add_child(_button("CONTINUE", ACCENT, func(): show_screen("title")))
	else:
		stack.add_child(_label("Your choices shape what happens next.", 13, MUTED))
		stack.add_child(_button("START STORY", ACCENT, func(): show_screen("consent")))

func _build_bottom_nav(page: VBoxContainer) -> void:
	var nav := HBoxContainer.new()
	nav.custom_minimum_size.y = 70
	nav.add_theme_constant_override("separation", 0)
	nav.add_theme_constant_override("margin_left", 8)
	nav.add_theme_constant_override("margin_right", 8)
	nav.add_theme_constant_override("margin_top", 7)
	nav.add_theme_constant_override("margin_bottom", 7)
	page.add_child(nav)
	for item in [{"id":"home","icon":"▤","name":"Chat"},{"id":"profile","icon":"●","name":"Profile"},{"id":"apps","icon":"▦","name":"Apps"},{"id":"shop","icon":"◆","name":"Shop"}]:
		var b := Button.new()
		b.text = item.icon + "\n" + item.name
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.flat = true
		b.add_theme_font_size_override("font_size", 12)
		b.add_theme_color_override("font_color", WHITE if current_screen == item.id else MUTED)
		b.pressed.connect(func(): show_screen(item.id))
		nav.add_child(b)

func _section_label(value: String) -> void:
	var label := _label(value, 11, MUTED, true)
	content_root.add_child(label)

func _card_action(title: String, detail: String, trailing: String, action: Callable, tint: Color) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(PANEL, 15))
	content_root.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_theme_constant_override("margin_left", 14)
	row.add_theme_constant_override("margin_right", 14)
	row.add_theme_constant_override("margin_top", 12)
	row.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(row)
	var marker := ColorRect.new()
	marker.color = tint
	marker.custom_minimum_size = Vector2(3, 34)
	row.add_child(marker)
	var text_box := VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.add_child(_label(title, 13, WHITE, true))
	var sub := _label(detail, 11, MUTED)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_box.add_child(sub)
	row.add_child(text_box)
	var button := Button.new()
	button.text = trailing
	button.flat = true
	button.add_theme_color_override("font_color", WHITE)
	button.pressed.connect(action)
	row.add_child(button)

func _small_action(parent: HBoxContainer, icon_text: String, caption: String, target: String) -> void:
	var b := _button(icon_text + "\n" + caption, PANEL, func(): show_screen(target))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 72
	parent.add_child(b)

func _button(text_value: String, color: Color, action: Callable) -> Button:
	var b := Button.new()
	b.text = text_value
	b.custom_minimum_size.y = 46
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", WHITE)
	b.add_theme_stylebox_override("normal", _style(color, 13))
	b.add_theme_stylebox_override("hover", _style(color.lightened(0.08), 13))
	b.add_theme_stylebox_override("pressed", _style(color.darkened(0.12), 13))
	b.pressed.connect(action)
	return b

func _label(value: String, font_size: int, color: Color, bold := false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if bold:
		label.add_theme_font_size_override("font_size", font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _style(color: Color, radius := 12, border_color := Color.TRANSPARENT, border_width := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func _toast(message: String) -> void:
	for child in toast_layer.get_children():
		child.queue_free()
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 16)
	panel.size = Vector2(444, 48)
	panel.add_theme_stylebox_override("panel", _style(Color("#30384B"), 18))
	toast_layer.add_child(panel)
	var label := _label(message, 12, WHITE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(label)
	var tween := create_tween()
	panel.modulate.a = 0.0
	tween.tween_property(panel, "modulate:a", 1.0, 0.25)
	tween.tween_interval(2.5)
	tween.tween_property(panel, "modulate:a", 0.0, 0.3)
	tween.tween_callback(panel.queue_free)

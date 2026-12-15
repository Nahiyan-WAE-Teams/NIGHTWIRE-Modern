extends Control
## NIGHTWIRE responsive UI prototype
## Temporary artwork is procedural and replaceable. WAE STUDIO.

const BG := Color("#0B0F1A")
const NAVY := Color("#141A2A")
const CHAT_BG := Color("#1B2233")
const CARD := Color("#1A2133")
const DRAWER := Color("#0F1424")
const MUTED := Color("#9AA0B0")
const WHITE := Color("#FFFFFF")
const FIELD := Color("#E9EAF0")
const PINK := Color("#E85CC0")
const PURPLE := Color("#7B4DD6")
const ACCENT := Color("#FF2E63")
const GOLD := Color("#FFC93C")
const CREAM := Color("#F2E8D5")
const INCOMING := Color("#2A2F3E")
const GREEN := Color("#2DBD78")

var coins := 250
var gems := 30
var current_screen := "splash"
var root_layer: Control
var toast_layer: CanvasLayer
var drawer_layer: CanvasLayer
var message_input: LineEdit
var chat_scroll: ScrollContainer
var chat_messages: Array[Dictionary] = []
var customize_tab := "BIO"
var profile_scroll: ScrollContainer
var consent_decided := false
var consent_config := ConfigFile.new()

	# Load the player's analytics choice so the consent screen is not shown every launch.
	var consent_error := consent_config.load("user://nightwire_settings.cfg")
	if consent_error == OK:
		consent_decided = consent_config.get_value("privacy", "analytics_decided", false)
	get_window().content_scale_size = Vector2i(480, 1066)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	_build_layers()
	show_screen("splash")
	await get_tree().create_timer(2.0).timeout
	if current_screen == "splash":
		show_screen("title")

	# Persist the decision, including a distinct allowed/declined value.
func _save_consent(allowed: bool) -> void:
	consent_decided = true
	consent_config.set_value("privacy", "analytics_decided", true)
	consent_config.set_value("privacy", "analytics_allowed", allowed)
	var save_error := consent_config.save("user://nightwire_settings.cfg")
	if save_error != OK:
		push_warning("NIGHTWIRE: Could not persist analytics consent. Error: %s" % save_error)

func _screen_background(screen_name: String) -> Color:
	match screen_name:
		"home", "call":
			return Color("#F2F3F6")
		"chat":
			return CHAT_BG
		"splash", "title":
			return Color.BLACK
		"shop":
			return Color("#21113A")
		_:
			return BG

func _build_layers() -> void:
	root_layer = Control.new()
	root_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root_layer)
	toast_layer = CanvasLayer.new()
	toast_layer.layer = 20
	add_child(toast_layer)
	drawer_layer = CanvasLayer.new()
	drawer_layer.layer = 15
	add_child(drawer_layer)

func _clear_root() -> void:
	for child in root_layer.get_children():
		child.queue_free()

	# Clear references to controls that are about to be freed with the previous screen.
	message_input = null
	chat_scroll = null
	current_screen = screen_name
	_clear_root()
	var background := ColorRect.new()
	background.color = _screen_background(screen_name)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_layer.add_child(background)
	var page := VBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 0)
	root_layer.add_child(page)
	if screen_name == "splash":
		_build_splash(page)
		return
	if screen_name == "title":
		_build_title(page)
		return
	if screen_name == "consent":
		_build_consent(page)
		return
	if screen_name == "chat":
		_build_chat_screen(page)
		return
	if screen_name == "call":
		_build_call_screen(page)
		return
	if screen_name == "shop":
		_build_shop_screen(page)
		return
	_build_header(page, screen_name)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 19)
	margin.add_theme_constant_override("margin_right", 19)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 14)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(body)
	match screen_name:
		"home": _build_home(body)
		"profile": _build_profile(body)
		"customize": _build_customize(body)
		"apps": _build_apps(body)
		"settings": _build_settings(body)
		_: _build_home(body)
	_build_bottom_nav(page)

func _build_splash(page: VBoxContainer) -> void:
	page.add_theme_constant_override("separation", 0)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(spacer)
	var flame := _label("✦", 56, Color("#FF8B32"), true)
	flame.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(flame)
	var logo := _label("WAE STUDIO", 30, WHITE, true)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(logo)
	var studio_line := _label("WE ARE EVERYTHING", 10, MUTED, true)
	studio_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(studio_line)
	var lower := Control.new()
	lower.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(lower)
	var disclaimer := _label("This is a work of fiction. Names, characters, places and incidents are products of the author's imagination or are used fictitiously. Any resemblance to actual events or persons is coincidental.", 10, Color("#A7A7A7"))
	disclaimer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(disclaimer)
	var version := _label("loading...                                           v1.3.10", 10, MUTED)
	page.add_child(version)

func _build_title(page: VBoxContainer) -> void:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(spacer)
	var title := _label("NIGHTWIRE", 42, WHITE, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(title)
	var subtitle := _label("A STORY IN THE DARK", 14, ACCENT, true)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(subtitle)
	var image_placeholder := _panel(Color("#18243A"), 0)
	image_placeholder.custom_minimum_size.y = 240
	page.add_child(image_placeholder)
	var bottom := Control.new()
	bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(bottom)
	var start := _button("START STORY", ACCENT, func():
		if consent_decided:
			show_screen("home")
		else:
			show_screen("consent")
	)
	start.custom_minimum_size = Vector2(154, 48)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	page.add_child(start)
	var ver := _label("WAE STUDIO  •  VERSION 1.0", 10, MUTED)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(ver)

func _build_consent(page: VBoxContainer) -> void:
	page.add_theme_constant_override("separation", 0)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(spacer)
	var card := _panel(Color("#151A2E"), 18)
	var box := _padded_box(card, 24, 20, 24, 20)
	box.add_child(_label("💡", 46, Color("#C98BFF"), true))
	box.add_child(_label("Help us and share analytics data with us", 22, Color("#C86DD7"), true))
	box.add_child(_label("Sharing anonymous analytics helps us understand the player experience and improve the game. 👍", 14, WHITE))
	box.add_child(_label("Your choice is optional. ❤️", 14, WHITE, true))
	var policy := _label("By continuing, you confirm that you have read our Privacy Policy.", 11, MUTED)
	policy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(policy)
	box.add_child(_button("ALLOW", PURPLE, func():
		_save_consent(true)
		show_screen("home")
	))
	box.add_child(_button("DO NOT ALLOW", CARD, func():
		_save_consent(false)
		show_screen("home")
	))
	page.add_child(card)
	var end_space := Control.new()
	end_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(end_space)

func _build_header(page: VBoxContainer, screen_name: String) -> void:
	var header := PanelContainer.new()
	header.custom_minimum_size.y = 94
	header.add_theme_stylebox_override("panel", _flat(NAVY, 0))
	page.add_child(header)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	var pad := _padded_box(header, 14, 8, 14, 8)
	pad.add_child(row)
	var menu_action: Callable = func(): _open_drawer()
	var menu_text := "☰"
	if screen_name == "customize":
		menu_text = "‹"
		menu_action = func(): show_screen("profile")
	var menu := _button(menu_text, NAVY, menu_action)
	menu.custom_minimum_size.x = 42
	row.add_child(menu)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(_label(_screen_title(screen_name), 22, WHITE, true))
	titles.add_child(_label(_screen_subtitle(screen_name), 11, MUTED))
	row.add_child(titles)
	if screen_name == "home":
		var add_contact := _button("+", NAVY, func(): _toast("Contact requests are not connected yet."))
		add_contact.custom_minimum_size.x = 36
		row.add_child(add_contact)
	row.add_child(_currency_pill("●", str(coins), GOLD))
	row.add_child(_currency_pill("◆", str(gems), Color("#B58BFF")))

func _screen_title(id: String) -> String:
	return {"home":"Messenger", "profile":"Profile", "customize":"Customize", "apps":"Apps", "settings":"Settings"}.get(id, "NIGHTWIRE")

func _screen_subtitle(id: String) -> String:
	return {"home":"Your Chats and Stories", "profile":"Your profile", "customize":"Make it yours", "apps":"Your apps and tools", "settings":"Your experience"}.get(id, "WAE STUDIO")

func _currency_pill(symbol: String, amount: String, tint: Color) -> Control:
	var panel := _panel(Color("#293247"), 18)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var margin := _padded_box(panel, 8, 5, 8, 5)
	margin.add_child(row)
	row.add_child(_label(symbol, 24, tint, true))
	row.add_child(_label(amount, 14, WHITE, true))
	return panel

func _build_home(body: VBoxContainer) -> void:
	body.add_child(_section("MESSAGES", Color("#171923")))
	var notification := _panel(WHITE, 14)
	var nb := _padded_box(notification, 12, 10, 12, 10)
	nb.add_child(_label("●   +1 327 017", 15, Color("#171923"), true))
	nb.add_child(_label("     New chat request", 12, Color("#555B68")))
	body.add_child(notification)
	var row := _panel(WHITE, 0)
	var rb := _padded_box(row, 10, 16, 10, 16)
	var button := Button.new()
	button.text = "◉     +1 327 017\n        New chat request                                      ●"
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 74
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color("#171923"))
	button.add_theme_stylebox_override("normal", _flat(WHITE, 0))
	button.pressed.connect(func(): show_screen("chat"))
	rb.add_child(button)
	body.add_child(row)
	var empty := Control.new()
	empty.custom_minimum_size.y = 260
	body.add_child(empty)

func _build_profile(body: VBoxContainer) -> void:
	var card := _panel(Color("#F5F5F7"), 22)
	var box := _padded_box(card, 18, 20, 18, 20)
	box.add_child(_label("◉", 72, Color("#9298A5"), true))
	var name := _label("+1 204 966", 16, Color("#171923"), true)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name)
	var edit := _button("✎  CUSTOMIZE", Color("#E5E6EB"), func(): show_screen("customize"))
	edit.add_theme_color_override("font_color", Color("#242633"))
	box.add_child(edit)
	body.add_child(card)
	for entry in ["Say something about yourself", "Relationship ...", "Meet me here ...", "Social media ...", "Zodiac sign ..."]:
		_card_row(body, entry, "›", func(): _toast("Profile field selected."), false)
	_card_row(body, "AWARDS", "★  LEVEL 1", func(): _toast("No achievements yet."), false)
	body.add_child(_section("MEDIA", Color("#171923")))
	body.add_child(_label("☆  Bookmark your favorite media content for it to show up here.", 12, MUTED))
	body.add_child(_section("ACHIEVEMENTS", Color("#171923")))
	body.add_child(_label("Your progress will appear here as you play.", 12, MUTED))
	for label in ["Episode 1", "General"]:
		_card_row(body, label, "0%", func(): pass, false)
	body.add_child(_section("NOTIFICATIONS", Color("#171923")))
	_card_row(body, "Notifications for achievements", "OFF", func(): _toast("Notification preference."), false)
	body.add_child(_section("SHARE 🔥", ACCENT))

func _build_customize(body: VBoxContainer) -> void:
	var customize_actions := HBoxContainer.new()
	customize_actions.add_theme_constant_override("separation", 8)
	var chest := _button("♜  OPEN NOW", Color("#3A2A52"), func(): _toast("Reward chest is not connected yet."))
	chest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	customize_actions.add_child(chest)
	var done := _button("DONE", ACCENT, func(): show_screen("profile"))
	done.custom_minimum_size.x = 88
	customize_actions.add_child(done)
	body.add_child(customize_actions)
	var tabs := HBoxContainer.new()
	for tab in ["BIO", "AVATAR", "FRAME", "BACKGROUND"]:
		var selected := tab == customize_tab
		var tab_name := tab
		var b := _button(tab, WHITE if selected else FIELD, func(): customize_tab = tab_name; show_screen("customize"))
		b.add_theme_color_override("font_color", Color("#171923"))
		b.custom_minimum_size.x = 94
		tabs.add_child(b)
	body.add_child(tabs)
	if customize_tab == "BIO":
		for item in ["Enter your status here...", "Relationship ...", "Meet me here ...", "Social media ...", "Zodiac sign ...", "Own panel"]:
			_card_row(body, item, "✎", func(): _toast("Editor placeholder."), false)
		body.add_child(_label("Customize your profile information.", 12, MUTED))
	else:
		var grid := GridContainer.new()
		grid.columns = 2 if customize_tab != "AVATAR" else 3
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		for i in range(8):
			var tile := _panel([Color("#29364A"), Color("#3D2B51"), Color("#243E48"), Color("#51402F")][i % 4], 16)
			tile.custom_minimum_size = Vector2(0, 132 if customize_tab == "AVATAR" else 180)
			var tbox := _padded_box(tile, 8, 8, 8, 8)
			tbox.add_child(_label("◉" if customize_tab == "AVATAR" else "✧", 38, WHITE, true))
			tbox.add_child(_label("PLACEHOLDER %02d" % (i + 1), 10, WHITE))
			grid.add_child(tile)
		body.add_child(grid)

func _build_apps(body: VBoxContainer) -> void:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for app in ["☎", "▣", "◆", "＋", "▧", "◇", "＋", "＋"]:
		var app_name := app
		var b := _button(app_name, FIELD, func():
			if app_name == "☎": show_screen("call")
			else: _toast("This app slot is a placeholder.")
		)
		b.custom_minimum_size = Vector2(0, 76)
		b.add_theme_color_override("font_color", Color("#343847"))
		grid.add_child(b)
	body.add_child(grid)
	var desc := _label("Apps and tools currently available. More can be unlocked as your experience grows.", 12, MUTED)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(desc)
	body.add_child(_section("RECOMMENDED ACTIONS", MUTED))
	_card_row(body, "Fill the bar", "🎁", func(): _toast("Rewards are not connected yet."), true)
	body.add_child(_label("YOUR PROGRESS", 12, MUTED, true))
	var progress_slots := HBoxContainer.new()
	progress_slots.add_theme_constant_override("separation", 5)
	for i in range(8):
		var slot := _panel(GOLD if i < 3 else Color("#30394B"), 8)
		slot.custom_minimum_size = Vector2(0, 24)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		progress_slots.add_child(slot)
	body.add_child(progress_slots)
	var fill_bar := _button("FILL THE BAR", PURPLE, func(): _toast("Reward progression is not connected yet."))
	body.add_child(fill_bar)

func _build_settings(body: VBoxContainer) -> void:
	for entry in ["SAVE / LOAD GAME PROGRESS", "RESET EPISODE", "RESTART STORY", "DELETE ACCOUNT", "Language: English", "Subtitles: Off", "Open help center", "Subscribe to our newsletter", "Privacy Policy", "Data analysis and opt-out", "Personalized offerings"]:
		var value := entry
		_card_row(body, value, "›", func(): _toast(value + " selected."), true)

	# Rebuild chat from its local timeline, then scroll to the newest message.
func _build_chat_screen(page: VBoxContainer) -> void:
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", _flat(NAVY, 0))
	var hb := _padded_box(header, 14, 12, 14, 12)
	var chat_header_row := HBoxContainer.new()
	chat_header_row.add_theme_constant_override("separation", 10)
	hb.add_child(chat_header_row)
	var back := _button("‹", NAVY, func(): show_screen("home"))
	back.custom_minimum_size.x = 38
	chat_header_row.add_child(back)
	var chat_identity := VBoxContainer.new()
	chat_identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_identity.add_child(_label("+1 327 017", 17, WHITE, true))
	chat_identity.add_child(_label("online", 11, MUTED))
	chat_header_row.add_child(chat_identity)
	chat_header_row.add_child(_button("◉", NAVY, func(): show_screen("profile")))
	page.add_child(header)
	chat_scroll = ScrollContainer.new()
	chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(chat_scroll)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 12)
	var pad := _padded_box(chat_scroll, 14, 14, 14, 14)
	pad.add_child(stack)
	for msg in chat_messages:
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_END if not msg["incoming"] else BoxContainer.ALIGNMENT_BEGIN
		var bubble := _panel(CREAM if not msg["incoming"] else INCOMING, 16)
		bubble.custom_maximum_size.x = 330
		var bb := _padded_box(bubble, 12, 9, 12, 9)
		bb.add_child(_label(str(msg["text"]), 14, Color("#24232A") if not msg["incoming"] else WHITE))
		bb.add_child(_label(str(msg.get("timestamp", "")), 10, Color("#77727A") if not msg["incoming"] else MUTED))
		line.add_child(bubble)
		stack.add_child(line)
	var input_bar := PanelContainer.new()
	input_bar.add_theme_stylebox_override("panel", _flat(WHITE, 0))
	var ir := HBoxContainer.new()
	var im := _padded_box(input_bar, 10, 10, 10, 10)
	im.add_child(ir)
	message_input = LineEdit.new()
	message_input.placeholder_text = "Write message..."
	message_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_input.text_submitted.connect(func(_submitted: String): _send_message())
	ir.add_child(message_input)
	var send := _button("➤", NAVY, func(): _send_message())
	send.custom_minimum_size.x = 48
	ir.add_child(send)
	page.add_child(input_bar)
	chat_scroll.call_deferred("ensure_control_visible", stack.get_child(stack.get_child_count() - 1)) if stack.get_child_count() > 0 else null

	# Local prototype enqueue: preserve the message in memory before rebuilding the timeline.
func _send_message() -> void:
	if not is_instance_valid(message_input) or message_input.text.strip_edges().is_empty():
		return
	chat_messages.append({"text": message_input.text.strip_edges(), "incoming": false, "timestamp": Time.get_time_string_from_system().substr(0, 5)})
	show_screen("chat")

func _build_call_screen(page: VBoxContainer) -> void:
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", _flat(NAVY, 0))
	var hb := _padded_box(header, 16, 14, 16, 14)
	var call_head_row := HBoxContainer.new()
	hb.add_child(call_head_row)
	var call_back := _button("‹", NAVY, func(): show_screen("apps"))
	call_back.custom_minimum_size.x = 40
	call_head_row.add_child(call_back)
	call_head_row.add_child(_label("Apps / Call", 17, WHITE, true))
	page.add_child(header)
	var number := LineEdit.new()
	number.placeholder_text = "Enter phone number"
	number.alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.add_theme_font_size_override("font_size", 22)
	number.custom_minimum_size.y = 64
	page.add_child(number)
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(center)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 12)
	center.add_child(grid)
	var keys := ["1","2","3","4","5","6","7","8","9","*","0","+","#"]
	var letters := ["","ABC","DEF","GHI","JKL","MNO","PQRS","TUV","WXYZ","","+","",""]
	for i in range(keys.size()):
		var key := keys[i]
		var b := _button(key + "\n" + letters[i], FIELD, func(): number.text += key)
		b.custom_minimum_size = Vector2(92, 68)
		b.add_theme_color_override("font_color", Color("#353846"))
		grid.add_child(b)
	var call_btn := _button("☎", GREEN, func(): _toast("Call preview: " + number.text))
	call_btn.custom_minimum_size = Vector2(76, 76)
	call_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	page.add_child(call_btn)
	_build_bottom_nav(page)

func _build_shop_screen(page: VBoxContainer) -> void:
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", _flat(Color("#21113A"), 0))
	var hb := _padded_box(header, 16, 14, 16, 14)
	var row := HBoxContainer.new()
	hb.add_child(row)
	var shop_back := _button("‹", Color("#21113A"), func(): show_screen("home"))
	shop_back.custom_minimum_size.x = 40
	row.add_child(shop_back)
	row.add_child(_label("THE SHOP", 18, WHITE, true))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)
	row.add_child(_currency_pill("●", str(coins), GOLD))
	row.add_child(_currency_pill("◆", str(gems), Color("#B58BFF")))
	page.add_child(header)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_child(body)
	scroll.add_child(margin)
	_card_row(body, "BEGINNERS PACKAGE", "125 gems  +  250 coins     ৳1300", func(): _toast("Purchase flow will be connected later."), true)
	_card_row(body, "BEST OFFER", "1500 gems  +  2000 coins     ৳13000", func(): _toast("Purchase flow will be connected later."), true)
	for offer in ["10 gems + 20 coins     ৳120", "22 gems + 40 coins     ৳250", "60 gems + 100 coins     ৳650", "125 gems + 200 coins     ৳1300", "260 gems + 400 coins     ৳2500", "675 gems + 1000 coins     ৳6400", "1500 gems + 2000 coins     ৳13000"]:
		var offer_text := offer
		_card_row(body, offer_text, "BUY", func(): _toast("Temporary purchase placeholder."), true)
	var restore := _button("RESTORE PURCHASES", Color("#392451"), func(): _toast("Purchases are not connected yet."))
	body.add_child(restore)
	_build_bottom_nav(page)

func _build_bottom_nav(page: VBoxContainer) -> void:
	var nav := PanelContainer.new()
	nav.custom_minimum_size.y = 78
	nav.add_theme_stylebox_override("panel", _flat(WHITE, 0))
	page.add_child(nav)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var pad := _padded_box(nav, 6, 5, 6, 5)
	pad.add_child(row)
	for item in [{"id":"home","icon":"▤","name":"Chat"},{"id":"profile","icon":"●","name":"Profile"},{"id":"apps","icon":"▦","name":"Apps"},{"id":"shop","icon":"▣","name":"Shop"}]:
		var target := str(item["id"])
		var active := current_screen == target or (current_screen == "call" and target == "apps")
		var b := Button.new()
		b.text = str(item["icon"]) + "\n" + str(item["name"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.flat = true
		b.add_theme_font_size_override("font_size", 12)
		b.add_theme_color_override("font_color", Color("#151721") if active else Color("#8B909B"))
		b.pressed.connect(func(): show_screen(target))
		row.add_child(b)

func _open_drawer() -> void:
	for child in drawer_layer.get_children():
		child.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.58)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	drawer_layer.add_child(shade)
	shade.modulate.a = 0.0
	var close := Button.new()
	close.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	close.flat = true
	close.pressed.connect(func(): _close_drawer())
	shade.add_child(close)
	var drawer := PanelContainer.new()
	drawer.anchor_right = 0.88
	drawer.anchor_bottom = 1.0
	drawer.offset_left = -get_viewport_rect().size.x * 0.88
	drawer.add_theme_stylebox_override("panel", _flat(DRAWER, 0))
	drawer_layer.add_child(drawer)
	var open_tween := create_tween()
	open_tween.set_parallel(true)
	open_tween.tween_property(shade, "modulate:a", 1.0, 0.3)
	open_tween.tween_property(drawer, "offset_left", 0.0, 0.3)
	var scroll := ScrollContainer.new()
	drawer.add_child(scroll)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 16)
	margin.add_child(body)
	scroll.add_child(margin)
	var drawer_top := HBoxContainer.new()
	var drawer_close := _button("‹  CLOSE", DRAWER, func(): _close_drawer())
	drawer_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drawer_top.add_child(drawer_close)
	body.add_child(drawer_top)
	body.add_child(_label("◉   ID: NW_PLAYER_000001", 12, WHITE))
	for item in ["SAVE / LOAD GAME PROGRESS", "RESET EPISODE", "RESTART STORY", "DELETE ACCOUNT", "◉     ◖     ☎     ⓘ", "Language: English", "Subtitles: Off", "OPEN HELP CENTER", "Subscribe to our newsletter", "Privacy Policy", "Data analysis and opt-out", "Personalized offerings", "Instagram     TikTok     X     Facebook", "NIGHTWIRE  •  WAE STUDIO"]:
		var value := item
		body.add_child(_button(value, CARD, func(): _toast(value + " selected.")))

func _close_drawer() -> void:
	var children := drawer_layer.get_children()
	if children.is_empty():
		return
	var shade := children[0] as Control
	var drawer: Control = children[1] as Control if children.size() > 1 else null
	var close_tween := create_tween()
	close_tween.set_parallel(true)
	if shade != null:
		close_tween.tween_property(shade, "modulate:a", 0.0, 0.3)
	if drawer != null:
		close_tween.tween_property(drawer, "offset_left", -get_viewport_rect().size.x * 0.88, 0.3)
	close_tween.chain().tween_callback(func():
		for child in drawer_layer.get_children():
			child.queue_free()
	)

func _card_row(parent: VBoxContainer, title: String, trailing: String, action: Callable, dark: bool) -> void:
	var panel := _panel(CARD if dark else WHITE, 13)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var pad := _padded_box(panel, 13, 12, 13, 12)
	pad.add_child(row)
	var label := _label(title, 13, WHITE if dark else Color("#20232C"), true)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var b := Button.new()
	b.text = trailing
	b.flat = true
	b.add_theme_color_override("font_color", WHITE if dark else Color("#737987"))
	b.pressed.connect(action)
	row.add_child(b)
	parent.add_child(panel)

func _section(value: String, color: Color) -> Label:
	return _label(value, 12, color, true)

func _panel(color: Color, radius: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _flat(color, radius))
	return p

func _flat(color: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.shadow_color = Color(0, 0, 0, 0.20)
	s.shadow_size = 4
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _padded_box(parent: Control, left: int, top: int, right: int, bottom: int) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", left)
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_right", right)
	margin.add_theme_constant_override("margin_bottom", bottom)
	parent.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	margin.add_child(box)
	return box

func _label(value: String, size: int, color: Color, bold := false) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _button(value: String, color: Color, action: Callable) -> Button:
	var b := Button.new()
	b.text = value
	b.custom_minimum_size.y = 44
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", WHITE)
	b.add_theme_stylebox_override("normal", _flat(color, 24))
	b.add_theme_stylebox_override("hover", _flat(color.lightened(0.08), 24))
	b.add_theme_stylebox_override("pressed", _flat(color.darkened(0.12), 24))
	b.pressed.connect(action)
	return b

func _toast(message: String) -> void:
	for child in toast_layer.get_children():
		child.queue_free()
	var panel := _panel(Color("#2A2A2E"), 24)
	panel.anchor_left = 0.04
	panel.anchor_right = 0.96
	panel.offset_top = 18
	panel.offset_bottom = 82
	panel.custom_minimum_size.y = 64
	toast_layer.add_child(panel)
	var label := _label(message, 12, WHITE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(label)
	panel.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.3)
	tween.tween_interval(3.0)
	tween.tween_property(panel, "modulate:a", 0.0, 0.3)
	tween.tween_callback(panel.queue_free)

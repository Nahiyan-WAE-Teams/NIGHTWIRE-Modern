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
var selected_avatar := 0
var selected_frame := 0
var selected_background := 0
var achievement_notifications_enabled := false
var profile_bio := {
	"status": "",
	"relationship": "",
	"meet_me": "",
	"social": "",
	"zodiac": ""
}
var profile_scroll: ScrollContainer
var consent_decided := false
var consent_config := ConfigFile.new()

func _ready() -> void:
	# Restore the player's analytics decision across launches.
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

func show_screen(screen_name: String) -> void:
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
	return NightwireUIComponents.currency_pill(symbol, amount, tint)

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
	var avatar := _label("◉", 72, Color("#9298A5"), true)
	avatar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(avatar)
	var name := _label("+1 204 966", 16, Color("#171923"), true)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name)
	var edit := _button("✎  CUSTOMIZE", Color("#E5E6EB"), func(): show_screen("customize"))
	edit.add_theme_color_override("font_color", Color("#242633"))
	edit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(edit)
	body.add_child(card)

	for entry in ["Say something about yourself", "Relationship ...", "Meet me here ...", "Social media ...", "Zodiac sign ..."]:
		_card_row(body, entry, "›", func(): show_screen("customize"), false)

	_card_row(body, "AWARDS", "★  LEVEL 1", func(): _toast("No achievements yet."), false)
	var media_heading := HBoxContainer.new()
	media_heading.add_child(_label("MEDIA", 13, Color("#171923"), true))
	var media_spacer := Control.new()
	media_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	media_heading.add_child(media_spacer)
	media_heading.add_child(_button("VIEW ALL  ›", WHITE, func(): _toast("Media collection is empty.")))
	body.add_child(media_heading)
	body.add_child(_label("☆  Bookmark your favorite media content for it to show up here.", 12, MUTED))

	var achievements_heading := HBoxContainer.new()
	achievements_heading.add_child(_label("ACHIEVEMENTS", 13, Color("#171923"), true))
	var achievements_spacer := Control.new()
	achievements_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	achievements_heading.add_child(achievements_spacer)
	achievements_heading.add_child(_button("VIEW ALL  ›", WHITE, func(): _toast("No achievements unlocked yet.")))
	body.add_child(achievements_heading)
	body.add_child(_label("Track your progress and see what you have accomplished.", 12, MUTED))
	_profile_progress_row(body, "Episode 1", 0)
	_profile_progress_row(body, "General", 0)

	var notification_row := HBoxContainer.new()
	notification_row.add_child(_label("Notifications", 13, Color("#171923"), true))
	var notification_spacer := Control.new()
	notification_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notification_row.add_child(notification_spacer)
	var toggle := _button("ON" if achievement_notifications_enabled else "OFF", GREEN if achievement_notifications_enabled else FIELD, func():
		achievement_notifications_enabled = not achievement_notifications_enabled
		show_screen("profile")
	)
	toggle.add_theme_color_override("font_color", Color("#20232C"))
	toggle.custom_minimum_size = Vector2(62, 32)
	notification_row.add_child(toggle)
	body.add_child(notification_row)
	body.add_child(_label("Notifications for achievements", 11, MUTED))
	body.add_child(_section("SHARE 🔥", ACCENT))
	body.add_child(_label("Let others know who you are and what you've achieved so far.", 12, MUTED))

func _profile_progress_row(parent: VBoxContainer, title: String, value: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_label(title, 12, Color("#20232C")))
	var progress := ProgressBar.new()
	progress.min_value = 0
	progress.max_value = 100
	progress.value = value
	progress.show_percentage = false
	progress.custom_minimum_size = Vector2(0, 8)
	progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(progress)
	var percent := _label("%d%%" % int(value), 11, MUTED)
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(percent)
	parent.add_child(row)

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
	tabs.add_theme_constant_override("separation", 5)
	for tab in ["BIO", "AVATAR", "FRAME", "BACKGROUND"]:
		var selected := tab == customize_tab
		var tab_name := tab
		var tab_button := _button(tab, WHITE if selected else FIELD, func():
			customize_tab = tab_name
			show_screen("customize")
		)
		tab_button.add_theme_font_size_override("font_size", 11)
		tab_button.add_theme_color_override("font_color", Color("#171923"))
		tab_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_button.custom_minimum_size.x = 0
		tabs.add_child(tab_button)
	body.add_child(tabs)

	if customize_tab == "BIO":
		_add_bio_editor_row(body, "status", "Enter your status here...")
		_add_bio_editor_row(body, "relationship", "Relationship ...")
		_add_bio_editor_row(body, "meet_me", "Meet me here ...")
		_add_bio_editor_row(body, "social", "Social media ...")
		_add_bio_editor_row(body, "zodiac", "Zodiac sign ...")
		var own := _panel(Color("#F5F5F7"), 13)
		var own_box := _padded_box(own, 14, 12, 14, 12)
		own_box.add_child(_label("OWN PANEL", 13, Color("#20232C"), true))
		own_box.add_child(_label("Add a personal touch to your profile. Your own panel content will appear here.", 12, MUTED))
		body.add_child(own)
	else:
		var grid := GridContainer.new()
		grid.columns = 3 if customize_tab == "AVATAR" else 2
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		var item_count := 9 if customize_tab == "AVATAR" else 6
		for i in range(item_count):
			var index := i
			var selected_index := selected_avatar if customize_tab == "AVATAR" else selected_frame if customize_tab == "FRAME" else selected_background
			var is_selected := index == selected_index
			var tile_color := Color("#4B3A68") if is_selected else [Color("#29364A"), Color("#3D2B51"), Color("#243E48"), Color("#51402F")][i % 4]
			var tile := _button("", tile_color, func():
				if customize_tab == "AVATAR":
					selected_avatar = index
				elif customize_tab == "FRAME":
					selected_frame = index
				else:
					selected_background = index
				show_screen("customize")
			)
			tile.custom_minimum_size = Vector2(0, 132 if customize_tab == "AVATAR" else 180)
			var caption := "AVATAR" if customize_tab == "AVATAR" else "FRAME" if customize_tab == "FRAME" else "BACKGROUND"
			tile.text = ("✓ " if is_selected else "") + caption + " %02d" % (index + 1)
			tile.add_theme_font_size_override("font_size", 11)
			grid.add_child(tile)
		body.add_child(grid)

func _add_bio_editor_row(parent: VBoxContainer, key: String, placeholder: String) -> void:
	var current_value := str(profile_bio.get(key, ""))
	var display_value := current_value if not current_value.is_empty() else placeholder
	_card_row(parent, display_value, "✎", func(): _edit_bio_field(key, placeholder), false)

func _edit_bio_field(key: String, placeholder: String) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Edit profile"
	dialog.dialog_text = placeholder
	dialog.ok_button_text = "SAVE"
	dialog.cancel_button_text = "CANCEL"
	var editor := LineEdit.new()
	editor.placeholder_text = placeholder
	editor.text = str(profile_bio.get(key, ""))
	editor.custom_minimum_size.x = 280
	dialog.add_child(editor)
	dialog.confirmed.connect(func():
		profile_bio[key] = editor.text.strip_edges()
		show_screen("customize")
		dialog.queue_free()
	)
	dialog.canceled.connect(func(): dialog.queue_free())
	add_child(dialog)
	dialog.popup_centered(Vector2i(340, 180))

func _build_apps(body: VBoxContainer) -> void:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var app_icons := ["☎", "▣", "◆", "＋", "＋", "＋", "＋", "＋"]
	for i in range(app_icons.size()):
		var index := i
		var icon_text := app_icons[i]
		var app_button := _button(icon_text, FIELD, func():
			if index == 0:
				show_screen("call")
			elif index == 1:
				_toast("New app content is not available yet.")
			elif index == 2:
				show_screen("shop")
			else:
				_toast("This app slot is locked.")
		)
		app_button.custom_minimum_size = Vector2(0, 78)
		app_button.add_theme_color_override("font_color", GREEN if index == 0 else Color("#7654C9") if index == 2 else Color("#9AA0B0"))
		app_button.add_theme_font_size_override("font_size", 28)
		grid.add_child(app_button)
	body.add_child(grid)

	var desc := _label("Apps and tools currently available. Unlock more as your experience grows.", 12, MUTED)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(desc)
	var recommended := _section("RECOMMENDED ACTIONS", MUTED)
	recommended.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(recommended)

	var progress_card := _panel(Color("#171D2C"), 13)
	var progress_margin := _padded_box(progress_card, 10, 10, 10, 10)
	var progress_row := HBoxContainer.new()
	progress_row.add_theme_constant_override("separation", 5)
	progress_margin.add_child(progress_row)
	for i in range(8):
		var slot_color := GOLD if i < 3 else Color("#30394B")
		var slot := _panel(slot_color, 6)
		slot.custom_minimum_size = Vector2(0, 34)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		progress_row.add_child(slot)
	var fill_button := _button("🎁  FILL THE BAR", Color("#E58B32"), func(): _toast("Reward progression is not connected yet."))
	fill_button.custom_minimum_size = Vector2(112, 44)
	progress_row.add_child(fill_button)
	body.add_child(progress_card)

func _build_settings(body: VBoxContainer) -> void:
	for entry in ["SAVE / LOAD GAME PROGRESS", "RESET EPISODE", "RESTART STORY", "DELETE ACCOUNT", "Language: English", "Subtitles: Off", "Open help center", "Subscribe to our newsletter", "Privacy Policy", "Data analysis and opt-out", "Personalized offerings"]:
		var value := entry
		_card_row(body, value, "›", func(): _toast(value + " selected."), true)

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
	chat_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(chat_scroll)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 12)
	var pad := _padded_box(chat_scroll, 12, 14, 12, 14)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(stack)

	for msg in chat_messages:
		var incoming: bool = bool(msg.get("incoming", false))
		var message_line := HBoxContainer.new()
		message_line.add_theme_constant_override("separation", 7)
		if incoming:
			var avatar := _label("◉", 25, Color("#A6ACB9"), true)
			avatar.custom_minimum_size = Vector2(34, 34)
			avatar.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			message_line.add_child(avatar)
		else:
			var left_space := Control.new()
			left_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			message_line.add_child(left_space)

		var message_column := VBoxContainer.new()
		message_column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		message_column.custom_maximum_size.x = 330
		var bubble := _panel(INCOMING if incoming else CREAM, 16)
		var bubble_box := _padded_box(bubble, 12, 9, 12, 9)
		var message_label := _label(str(msg.get("text", "")), 14, WHITE if incoming else Color("#24232A"))
		message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bubble_box.add_child(message_label)
		message_column.add_child(bubble)
		var timestamp := _label(str(msg.get("timestamp", "")), 10, MUTED if incoming else Color("#77727A"))
		timestamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if not incoming else HORIZONTAL_ALIGNMENT_LEFT
		message_column.add_child(timestamp)
		message_line.add_child(message_column)
		if incoming:
			var right_space := Control.new()
			right_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			message_line.add_child(right_space)
		stack.add_child(message_line)

	var bottom_space := Control.new()
	bottom_space.custom_minimum_size.y = 8
	stack.add_child(bottom_space)

	var input_bar := PanelContainer.new()
	input_bar.add_theme_stylebox_override("panel", _flat(WHITE, 0))
	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 8)
	var input_margin := _padded_box(input_bar, 10, 9, 10, 9)
	input_margin.add_child(input_row)
	message_input = LineEdit.new()
	message_input.placeholder_text = "Write message..."
	message_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_input.custom_minimum_size.y = 42
	message_input.add_theme_stylebox_override("normal", _flat(FIELD, 22))
	message_input.text_submitted.connect(func(_submitted: String): _send_message())
	input_row.add_child(message_input)
	var send := _button("➤", NAVY, func(): _send_message())
	send.custom_minimum_size = Vector2(44, 42)
	input_row.add_child(send)
	page.add_child(input_bar)
	if stack.get_child_count() > 1:
		chat_scroll.call_deferred("ensure_control_visible", stack.get_child(stack.get_child_count() - 2))

func _send_message() -> void:
	if not is_instance_valid(message_input) or message_input.text.strip_edges().is_empty():
		return
	var raw_time := Time.get_time_string_from_system()
	var time_parts := raw_time.split(":")
	var hour := int(time_parts[0])
	var minute := time_parts[1] if time_parts.size() > 1 else "00"
	var suffix := "AM" if hour < 12 else "PM"
	var display_hour := hour % 12
	if display_hour == 0:
		display_hour = 12
	var stamp := "%02d:%s %s" % [display_hour, minute, suffix]
	chat_messages.append({"text": message_input.text.strip_edges(), "incoming": false, "timestamp": stamp})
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
	var header_box := _padded_box(header, 14, 10, 14, 10)
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 7)
	header_box.add_child(header_row)
	var shop_back := _button("‹", Color("#21113A"), func(): show_screen("home"))
	shop_back.custom_minimum_size.x = 38
	header_row.add_child(shop_back)
	header_row.add_child(_label("THE SHOP", 18, WHITE, true))
	var header_spacer := Control.new()
	header_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(header_spacer)
	header_row.add_child(_currency_pill("●", str(coins), GOLD))
	header_row.add_child(_currency_pill("◆", str(gems), Color("#B58BFF")))
	page.add_child(header)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 14)
	scroll.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(body)

	# Featured packages are deliberately presentation-only until a real store is integrated.
	var featured := [
		{"title":"BEGINNERS PACKAGE", "gems":"125 GEMS", "coins":"+ 250 COINS", "price":"৳ 1,300", "extra":"35% EXTRA", "gift":"🎁", "ribbon":"STARTER DEAL"},
		{"title":"BEST OFFER", "gems":"1,500 GEMS", "coins":"+ 2,000 COINS", "price":"৳ 13,000", "extra":"50% EXTRA", "gift":"🧰", "ribbon":"BEST VALUE"}
	]
	for item in featured:
		var card := _panel(Color("#392052"), 16)
		var card_box := _padded_box(card, 12, 10, 12, 10)
		var ribbon_row := HBoxContainer.new()
		ribbon_row.add_child(_label(str(item["ribbon"]), 10, GOLD, true))
		var ribbon_spacer := Control.new()
		ribbon_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ribbon_row.add_child(ribbon_spacer)
		var extra_tag := _label(str(item["extra"]), 10, Color("#FF9C9C"), true)
		ribbon_row.add_child(extra_tag)
		card_box.add_child(ribbon_row)
		var content_row := HBoxContainer.new()
		content_row.add_theme_constant_override("separation", 10)
		var gift := _label(str(item["gift"]), 46, Color("#D6B4FF"), true)
		gift.custom_minimum_size.x = 72
		gift.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gift.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		content_row.add_child(gift)
		var package_info := VBoxContainer.new()
		package_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		package_info.add_child(_label(str(item["title"]), 13, WHITE, true))
		package_info.add_child(_label(str(item["gems"]), 15, Color("#D7C5FF"), true))
		package_info.add_child(_label(str(item["coins"]), 12, GOLD, true))
		content_row.add_child(package_info)
		var price_button := _button(str(item["price"]), GOLD, func(): _toast("Purchase flow will be connected later."))
		price_button.add_theme_color_override("font_color", Color("#21152A"))
		price_button.custom_minimum_size = Vector2(104, 42)
		content_row.add_child(price_button)
		card_box.add_child(content_row)
		body.add_child(card)

	var offers := [
		{"gems":"10", "coins":"+ 20 coins", "price":"৳120", "extra":""},
		{"gems":"22", "coins":"+ 40 coins", "price":"৳250", "extra":""},
		{"gems":"60", "coins":"+ 100 coins", "price":"৳650", "extra":"20% EXTRA"},
		{"gems":"125", "coins":"+ 200 coins", "price":"৳1,300", "extra":"25% EXTRA"},
		{"gems":"260", "coins":"+ 400 coins", "price":"৳2,500", "extra":""},
		{"gems":"675", "coins":"+ 1,000 coins", "price":"৳6,400", "extra":"35% EXTRA"},
		{"gems":"1,500", "coins":"+ 2,000 coins", "price":"৳13,000", "extra":"50% EXTRA"}
	]
	for offer in offers:
		var offer_card := _panel(Color("#2E1A45"), 12)
		var offer_box := _padded_box(offer_card, 10, 7, 10, 7)
		var offer_row := HBoxContainer.new()
		offer_row.add_theme_constant_override("separation", 8)
		offer_box.add_child(offer_row)
		var gem_icon := _label("◆", 25, Color("#B58BFF"), true)
		offer_row.add_child(gem_icon)
		var offer_info := VBoxContainer.new()
		offer_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		offer_info.add_child(_label(str(offer["gems"]) + " GEMS", 13, WHITE, true))
		offer_info.add_child(_label(str(offer["coins"]), 11, MUTED))
		offer_row.add_child(offer_info)
		if str(offer["extra"]) != "":
			var offer_tag := _label(str(offer["extra"]), 9, Color("#FF9C9C"), true)
			offer_row.add_child(offer_tag)
		var buy := _button(str(offer["price"]), Color("#E9B94B"), func(): _toast("Purchase flow will be connected later."))
		buy.add_theme_color_override("font_color", Color("#25172F"))
		buy.custom_minimum_size = Vector2(82, 40)
		offer_row.add_child(buy)
		body.add_child(offer_card)

	var more := _button("＋  MORE OFFERS", Color("#58327A"), func(): _toast("No additional offers are available yet."))
	body.add_child(more)
	var restore := _button("RESTORE PURCHASES", Color("#21113A"), func(): _toast("Purchases are not connected yet."))
	restore.add_theme_color_override("font_color", MUTED)
	body.add_child(restore)
	_build_bottom_nav(page)

func _build_bottom_nav(page: VBoxContainer) -> void:
	page.add_child(NightwireUIComponents.bottom_navigation(current_screen, func(target: String): show_screen(target)))

func _open_drawer() -> void:
	NightwireUIDrawer.open(drawer_layer, get_viewport_rect().size.x, func(): _close_drawer(), func(message: String): _toast(message))

func _close_drawer() -> void:
	NightwireUIDrawer.close(drawer_layer, get_viewport_rect().size.x)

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
	return NightwireUITheme.panel_style(color, radius)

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
	return NightwireUITheme.make_label(value, size, color, bold)

func _button(value: String, color: Color, action: Callable) -> Button:
	return NightwireUITheme.make_button(value, color, action)

func _toast(message: String) -> void:
	NightwireUIComponents.show_toast(toast_layer, message)

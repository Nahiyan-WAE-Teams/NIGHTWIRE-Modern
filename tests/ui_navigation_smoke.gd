extends SceneTree
## Headless navigation smoke test. Every failure exits immediately instead of hanging CI.

var watchdog: Timer

func _initialize() -> void:
	watchdog = Timer.new()
	watchdog.one_shot = true
	watchdog.wait_time = 90.0
	root.add_child(watchdog)
	watchdog.timeout.connect(func():
		push_error("UI smoke test watchdog expired")
		quit(2)
	)
	call_deferred("_start_watchdog")
	call_deferred("_run")

func _start_watchdog() -> void:
	if is_instance_valid(watchdog):
		watchdog.start()

func _fail(message: String) -> void:
	push_error(message)
	quit(1)

func _contains_text(node: Node, needle: String) -> bool:
	if node is Label and (node as Label).text.contains(needle):
		return true
	if node is Button and (node as Button).text.contains(needle):
		return true
	for child in node.get_children():
		if _contains_text(child, needle):
			return true
	return false

func _find_button(node: Node, needle: String) -> Button:
	if node is Button and (node as Button).text.contains(needle):
		return node as Button
	for child in node.get_children():
		var found := _find_button(child, needle)
		if is_instance_valid(found):
			return found
	return null

func _find_option_button(node: Node) -> OptionButton:
	if node is OptionButton:
		return node as OptionButton
	for child in node.get_children():
		var found := _find_option_button(child)
		if is_instance_valid(found):
			return found
	return null

func _find_named_line_edit(node: Node, target_name: String) -> LineEdit:
	if node is LineEdit and node.name == target_name:
		return node as LineEdit
	for child in node.get_children():
		var found := _find_named_line_edit(child, target_name)
		if is_instance_valid(found):
			return found
	return null

func _find_named_button(node: Node, target_name: String) -> Button:
	if node is Button and node.name == target_name:
		return node as Button
	for child in node.get_children():
		var found := _find_named_button(child, target_name)
		if is_instance_valid(found):
			return found
	return null

func _run() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		_fail("Main scene must load")
		return
	var app: Node = packed.instantiate()
	root.add_child(app)
	await process_frame

	# An active episode alone must never unlock a daily reset. The episode
	# must explicitly mark the reset eligible; runtime validation remains authoritative.
	app.call("_show_reward_reset_confirmation", {"eligible": false, "description": "Not eligible in this test."})
	var reset_dialog: ConfirmationDialog
	for child in app.get_children():
		if child is ConfirmationDialog:
			reset_dialog = child as ConfirmationDialog
	if not is_instance_valid(reset_dialog) or not reset_dialog.get_ok_button().disabled:
		_fail("Daily reward reset must remain disabled when the episode does not mark it eligible")
		return
	reset_dialog.queue_free()
	await process_frame
	app.call("_show_reward_reset_confirmation", {"eligible": true, "description": "Eligible test reset."})
	reset_dialog = null
	for child in app.get_children():
		if child is ConfirmationDialog:
			reset_dialog = child as ConfirmationDialog
	if not is_instance_valid(reset_dialog) or reset_dialog.get_ok_button().disabled:
		_fail("Daily reward reset should be enabled when episode data explicitly marks it eligible")
		return
	reset_dialog.queue_free()
	await process_frame
	print("DAILY_REWARD_RESET_UI_ELIGIBILITY_OK")
	var malformed_bio: Dictionary = app.call("_normalize_profile_bio", "not-a-dictionary")
	if not malformed_bio.is_empty():
		_fail("Malformed saved profile bio must normalize to an empty dictionary")
		return
	var normalized_bio: Dictionary = app.call("_normalize_profile_bio", {
		"status": "  Online  ",
		"invalid_number": 42,
		"": "ignored",
		"long_value": "x".repeat(200),
		"own_panel_title": "T".repeat(50),
		"own_panel_content": "P".repeat(240)
	})
	if str(normalized_bio.get("status", "")) != "Online" or normalized_bio.has("invalid_number") or normalized_bio.has("") or str(normalized_bio.get("long_value", "")).length() != 160 or str(normalized_bio.get("own_panel_title", "")).length() != 32 or str(normalized_bio.get("own_panel_content", "")).length() != 240:
		_fail("Saved profile bio normalization did not apply per-field limits or preserve the 280-character own panel")
		return
	print("PLAYER_BIO_PREFERENCE_SANITIZATION_OK")

	# Exercise responsive spacing against representative Android logical viewports.
	var viewport_cases: Array[Vector2] = [
		Vector2(320, 568),
		Vector2(360, 640),
		Vector2(360, 800),
		Vector2(393, 873),
		Vector2(432, 960),
		Vector2(480, 1066),
		Vector2(720, 1280),
		Vector2(1080, 2400)
	]
	for viewport_case in viewport_cases:
		var scale := float(app.call("_responsive_scale_for", viewport_case))
		if scale < 0.80 or scale > 1.15 or is_nan(scale) or is_inf(scale):
			_fail("Responsive UI scale is outside safe bounds for viewport %s: %s" % [viewport_case, scale])
			return
	if not is_equal_approx(float(app.call("_responsive_scale_for", Vector2(480, 1066))), 1.0):
		_fail("Reference viewport must retain a 1.0 UI scale")
		return
	print("ANDROID_RESPONSIVE_VIEWPORT_SCALE_OK")

	app.call("configure_episode_features", {
		"puzzle": "included_locked",
		"evidence": "unlocked",
		"webfox": "unlocked",
		"map": "excluded",
		"gallery": "temporarily_unavailable",
		"character_profiles": "unlocked",
		"media_folders": "unlocked",
		"calls": "unlocked",
		"achievements": "unlocked",
		"stories": "unlocked"
	})
	if bool(app.call("is_ui_feature_visible", "puzzle")):
		_fail("Included-but-locked feature must be hidden by default")
		return
	if not bool(app.call("is_ui_feature_visible", "puzzle", true)):
		_fail("Explicit locked-tile presentation should be supported")
		return
	if not bool(app.call("is_ui_feature_visible", "webfox")):
		_fail("Unlocked feature should be visible")
		return
	if bool(app.call("is_ui_feature_visible", "map")):
		_fail("Episode-excluded feature must remain hidden")
		return
	if not bool(app.call("is_ui_feature_visible", "gallery")):
		_fail("Temporarily unavailable included feature should retain its entry point")
		return
	app.get("feature_state").call("set_feature_state", "puzzle", "unlocked")
	app.get("feature_state").call("set_feature_state", "map", "unlocked")
	app.get("feature_state").call("set_feature_state", "gallery", "unlocked")
	print("UI_FEATURE_VISIBILITY_OK")

	app.call("configure_ui_feature_content", {
		"map_attribution": "Episode map data",
		"progression_summary": "LEVEL 4  •  RANK 1",
		"puzzle_subtitle": "Rewards configured by this episode.",
		"apps_progress": {"section_title": "RECOMMENDED ACTIONS", "segments": 6, "filled_segments": 2, "button_label": "FILL SIGNAL BAR", "dialog_title": "SIGNAL PROGRESS", "description": "Two of six signal fragments have been collected."},
		"map_locations": [
			{"id": "old_station", "name": "Old Station", "description": "A disused railway station.", "hours": "Open until 10 PM", "rating": 4.7, "review_count": 128, "rating_distribution": [{"stars": 5, "percent": 75}, {"stars": 4, "percent": 18}], "reviews": [{"name": "Alex", "rating": 5, "text": "A quiet place."}], "photos": ["res://missing_station_photo.png"]},
			{"id": "city_archive", "name": "City Archive", "description": "Records from the old district.", "hours": "Open until 6 PM", "rating": 4.2, "review_count": 42}
		]
	})
	app.call("show_screen", "map")
	await process_frame
	if not _contains_text(app.get("root_layer"), "Old Station") or not _contains_text(app.get("root_layer"), "Open until 10 PM") or not _contains_text(app.get("root_layer"), "A quiet place."):
		_fail("Episode map did not render configured place details, hours and reviews")
		return
	var map_save_button := _find_button(app.get("root_layer"), "SAVE")
	if not is_instance_valid(map_save_button):
		_fail("Map place save action was not rendered")
		return
	map_save_button.pressed.emit()
	await process_frame
	if not (app.get("map_saved_places") as Array).has("old_station") or not _contains_text(app.get("root_layer"), "SAVED"):
		_fail("Map place save state did not persist after screen refresh")
		return
	var map_picker := _find_option_button(app.get("root_layer"))
	if not is_instance_valid(map_picker) or map_picker.item_count < 3:
		_fail("Map place selector did not render configured locations")
		return
	map_picker.select(2)
	map_picker.item_selected.emit(2)
	await process_frame
	if str(app.get("selected_map_location_id")) != "city_archive" or not _contains_text(app.get("root_layer"), "City Archive"):
		_fail("Selecting a map location did not update its details")
		return

	var rating_button := _find_button(app.get("root_layer"), "☆")
	if not is_instance_valid(rating_button):
		_fail("Map rating controls are missing")
		return
	rating_button.pressed.emit()
	await process_frame
	if int((app.get("map_user_ratings") as Dictionary).get("city_archive", 0)) != 1:
		_fail("Selecting a map rating did not update player rating state")
		return
	var map_share_button := _find_button(app.get("root_layer"), "SHARE")
	if not is_instance_valid(map_share_button):
		_fail("Map place share action is missing")
		return
	map_share_button.pressed.emit()
	await process_frame
	if not str(app.get("last_map_share_payload")).contains("City Archive"):
		_fail("Map place share action did not prepare the selected place details")
		return
	print("MAP_PLACE_SHARE_PREVIEW_OK")
	print("EPISODE_MAP_PLACE_SELECTION_AND_ACTIONS_OK")

	app.call("configure_ui_feature_content", {
		"progression_summary": "LEVEL 4  •  RANK 1",
		"puzzle_subtitle": "Rewards configured by this episode.",
		"apps_progress": {"section_title": "RECOMMENDED ACTIONS", "segments": 6, "filled_segments": 2, "button_label": "FILL SIGNAL BAR", "dialog_title": "SIGNAL PROGRESS", "description": "Two of six signal fragments have been collected."},
		"map_locations": [
			{"id": "old_station", "name": "Old Station", "description": "A disused railway station.", "hours": "Open until 10 PM", "rating": 4.7, "review_count": 128, "rating_distribution": [{"stars": 5, "percent": 75}, {"stars": 4, "percent": 18}], "reviews": [{"name": "Alex", "rating": 5, "text": "A quiet place."}], "photos": ["res://missing_station_photo.png"]},
			{"id": "city_archive", "name": "City Archive", "description": "Records from the old district.", "hours": "Open until 6 PM", "rating": 4.2, "review_count": 42}
		],
		"daily_rewards": [{"id": "daily_01", "title": "First Signal", "description": "+5 XP", "progress": 50, "claimable": true}],
		"reward_reset": {"eligible": false, "description": "Next reset in 12 hours."},
		"achievements": [{"id": "first_clue", "title": "First Clue", "description": "Find the first lead.", "completed": true}, {"id": "night_owl", "title": "Night Owl", "description": "Stay up late.", "completed": false, "progress": 35}],
		"gallery_items": [{"title": "Station Photo", "type": "image", "asset": "res://missing_gallery_photo.png"}, {"title": "Clue Screenshot", "type": "image", "asset": "res://assets/placeholders/avatar_placeholder.svg"}],
		"shop_offers": [
			{"gems": 10, "coins": "100 coins", "extra": "", "price": "$0.99"},
			{"gems": 20, "coins": "200 coins", "extra": "BONUS", "price": "$1.99"},
			{"gems": 30, "coins": "300 coins", "extra": "", "price": "$2.99"},
			{"gems": 40, "coins": "400 coins", "extra": "BONUS", "price": "$3.99"}
		],
		"featured_shop_offers": [{"ribbon": "BEST VALUE", "extra": "LIMITED", "gift": "✦", "title": "Investigator Pack", "gems": "50 Diamonds", "coins": "500 Coins", "price": "$4.99"}]
	})
	app.call("show_screen", "puzzle")
	await process_frame
	if not _contains_text(app.get("root_layer"), "First Signal") or not _contains_text(app.get("root_layer"), "CLAIM REWARD"):
		_fail("Episode-configured daily reward card did not render")
		return
	var reset_button := _find_button(app.get("root_layer"), "RESET OPTIONS")
	if not is_instance_valid(reset_button):
		_fail("Daily reward reset options are missing")
		return
	reset_button.pressed.emit()
	await process_frame
	var reset_dialog_found := false
	for child in app.get_children():
		if child is ConfirmationDialog and (child as ConfirmationDialog).title == "RESET DAILY REWARDS":
			reset_dialog_found = true
			if not str((child as ConfirmationDialog).dialog_text).contains("Next reset in 12 hours.") or not (child as ConfirmationDialog).get_ok_button().disabled:
				_fail("Reward reset dialog must show episode eligibility and disable an ineligible reset")
				return
			child.queue_free()
	if not reset_dialog_found:
		_fail("Reward reset confirmation dialog was not created")
		return
	app.call("show_screen", "achievements")
	await process_frame
	if not _contains_text(app.get("root_layer"), "First Clue") or not _contains_text(app.get("root_layer"), "Night Owl"):
		_fail("Episode achievement states did not render")
		return
	app.call("show_screen", "gallery")
	await process_frame
	if not _contains_text(app.get("root_layer"), "Station Photo"):
		_fail("Episode gallery media did not render")
		return
	var gallery_tile := _find_button(app.get("root_layer"), "Station Photo")
	if is_instance_valid(gallery_tile):
		gallery_tile.pressed.emit()
		await process_frame
		if str(app.get("current_screen")) != "gallery":
			_fail("Unavailable gallery media must not open a broken viewer")
			return

	var valid_gallery_tile := _find_button(app.get("root_layer"), "Clue Screenshot")
	if not is_instance_valid(valid_gallery_tile):
		_fail("Valid episode gallery media tile is missing")
		return
	valid_gallery_tile.pressed.emit()
	await process_frame
	if str(app.get("current_screen")) != "attachment_viewer":
		_fail("Valid gallery media did not open the shared media viewer")
		return
	var gallery_viewer_back := _find_button(app.get("root_layer"), "‹")
	gallery_viewer_back.pressed.emit()
	await process_frame
	if str(app.get("current_screen")) != "gallery":
		_fail("Gallery media viewer did not return to the gallery")
		return
	app.call("show_screen", "shop")
	await process_frame
	if not _contains_text(app.get("root_layer"), "Investigator Pack") or not _contains_text(app.get("root_layer"), "10 GEMS"):
		_fail("Episode shop offers did not render")
		return
	var more_offers_button := _find_button(app.get("root_layer"), "MORE OFFERS")
	if not is_instance_valid(more_offers_button):
		_fail("Shop expansion control is missing")
		return
	more_offers_button.pressed.emit()
	await process_frame
	if not _contains_text(app.get("root_layer"), "HIDE OFFER DETAILS") or not _contains_text(app.get("root_layer"), "40 GEMS"):
		_fail("Shop expansion did not reveal the complete configured offer list")
		return
	app.call("show_screen", "webfox")
	await process_frame
	if not _contains_text(app.get("root_layer"), "Secure search") or not _contains_text(app.get("root_layer"), "SEARCH"):
		_fail("WebFox search interface did not render")
		return
	var webfox_input := _find_named_line_edit(app.get("root_layer"), "WebFoxSearchInput")
	var webfox_search_button := _find_button(app.get("root_layer"), "SEARCH")
	if not is_instance_valid(webfox_input) or not is_instance_valid(webfox_search_button):
		_fail("WebFox search input or action is missing")
		return
	webfox_search_button.pressed.emit()
	await process_frame
	if str(app.get("webfox_search_status")) != "invalid":
		_fail("WebFox must reject an empty search query")
		return
	webfox_input.text = "NIGHTWIRE"
	webfox_search_button.pressed.emit()
	await process_frame
	if str(app.get("webfox_last_query")) != "NIGHTWIRE" or str(app.get("webfox_search_status")) != "unavailable":
		_fail("WebFox must record the query without fabricating search results while its service is disconnected")
		return
	print("WEBFOX_SEARCH_VALIDATION_OK")
	print("DAILY_REWARDS_ACHIEVEMENTS_GALLERY_SHOP_WEBFOX_OK")

	# Story entry points must be absent until episode story data is supplied.
	app.call("show_screen", "home")
	await process_frame
	if _contains_text(app.get("root_layer"), "Eric") or _contains_text(app.get("root_layer"), "Jessy"):
		_fail("Story rail should not render without configured episode stories")
		return
	app.call("configure_messenger_content", {
		"text": "The signal is coming from the old station.",
		"title": "EPISODE CLUE",
		"description": "A new lead has been added to your investigation."
	}, [
		{"id": "story_eric_01", "name": "Eric", "subtitle": "2 hours ago", "caption": "Did you see this?", "asset": "res://missing_story_asset.png", "comments": ["Interesting clue."]}
	], [
		{"id": "conversation_eric", "name": "Eric", "preview": "We need to talk.", "timestamp": "1:18 AM", "unread": true, "type": "SECRET CHAT", "messages": []},
		{"id": "conversation_group", "name": "Investigation Group", "preview": "Jessy: Any updates?", "timestamp": "12:52 AM", "unread": false, "type": "GROUP CHAT", "group": true}
	])
	app.call("show_screen", "home")
	await process_frame
	if not _contains_text(app.get("root_layer"), "The signal is coming from the old station.") or not _contains_text(app.get("root_layer"), "Eric") or not _contains_text(app.get("root_layer"), "SECRET CHAT") or not _contains_text(app.get("root_layer"), "Investigation Group"):
		_fail("Configured episode banner, stories, or Messenger conversation list did not render")
		return
	var story_entry_button := _find_button(app.get("root_layer"), "◉")
	if not is_instance_valid(story_entry_button):
		_fail("Configured story entry point was not rendered")
		return
	story_entry_button.pressed.emit()
	await process_frame
	if str(app.get("current_screen")) != "story":
		_fail("Selecting a story did not open its viewer")
		return
	if not _contains_text(app.get("root_layer"), "STORY MEDIA UNAVAILABLE"):
		_fail("Missing story media must show a clear fallback")
		return

	var like_story_button := _find_button(app.get("root_layer"), "♡  LIKE")
	if not is_instance_valid(like_story_button):
		_fail("Story like action is missing")
		return
	like_story_button.pressed.emit()
	await process_frame
	if not _contains_text(app.get("root_layer"), "♥  LIKED"):
		_fail("Story like action did not update its local state")
		return
	var comments_button := _find_button(app.get("root_layer"), "COMMENTS")
	if not is_instance_valid(comments_button):
		_fail("Story comments action is missing")
		return
	comments_button.pressed.emit()
	await process_frame
	var comments_layer := app.get("modal_layer") as CanvasLayer
	if not _contains_text(comments_layer, "COMMENTS") or not _contains_text(comments_layer, "Interesting clue."):
		_fail("Story comments action did not show the episode-authored comments modal")
		return
	app.call("_close_custom_modal")
	await process_frame

	app.call("show_screen", "home")
	await process_frame
	var reopened_story_button := _find_button(app.get("root_layer"), "Eric")
	if not is_instance_valid(reopened_story_button):
		_fail("Story entry point disappeared after returning to Messenger")
		return
	reopened_story_button.pressed.emit()
	await process_frame
	if not _contains_text(app.get("root_layer"), "♥  LIKED"):
		_fail("Story like state did not persist when reopening the same story")
		return
	print("EPISODE_BANNER_AND_STORIES_OK")
	app.call("configure_conversation", {
		"name": "Investigation Group",
		"status": "3 participants",
		"group": true,
		"participant_summary": "Dan, Cleo and Jessy",
		"messages": [
			{"type": "system", "text": "Dan is offline"},
			{"text": "Any updates?", "incoming": true, "participant_name": "Jessy", "timestamp": "1:20 AM"}
		]
	})
	app.call("show_screen", "chat")
	await process_frame
	if not _contains_text(app.get("root_layer"), "Dan is offline") or not _contains_text(app.get("root_layer"), "Jessy"):
		_fail("Group chat participant and system messages did not use the shared chat renderer")
		return
	print("GROUP_CHAT_RENDERER_OK")
	app.call("configure_conversation", {
		"name": "Signal Zero sender alignment",
		"messages": [
			{"sender_id": "maya", "text": "Incoming episode message"},
			{"sender_id": "player", "text": "Outgoing episode choice"}
		]
	})
	var sender_messages: Array = app.get("chat_messages")
	if sender_messages.size() != 2 or not bool(sender_messages[0].get("incoming", false)) or bool(sender_messages[1].get("incoming", true)):
		_fail("Episode chat bubbles must align from sender_id rather than defaulting every message to outgoing.")
		return
	print("EPISODE_CHAT_SENDER_ALIGNMENT_OK")
	app.call("configure_world_state", [
		{"id": "unknown_hacker", "name": "UNKNOWN", "contact_visible": false, "conversation_id": "hacker_chat", "status": "online"}
	], [
		{"id": "dynamic_group", "name": "Private Group", "members": ["player", "mara"], "visible_in_messenger": true}
	])
	app.call("present_hacker_intelligence", {"actor_id": "unknown_hacker", "delivery_conversation_id": "hacker_chat"})
	app.call("show_screen", "home")
	await process_frame
	if not _contains_text(app.get("root_layer"), "UNKNOWN") or not _contains_text(app.get("root_layer"), "New intelligence received") or not _contains_text(app.get("root_layer"), "Private Group"):
		_fail("Episode-created group or hidden hacker contact did not appear in Messenger at the correct time.")
		return
	print("HACKER_CONTACT_REVEAL_UI_OK")

	app.call("configure_character_profile", {
		"name": "Test Character",
		"identifier": "TEST-001",
		"verified": true,
		"subtitle": "Offline",
		"fields": [{"label": "ABOUT", "value": "Fixture profile"}],
		"media_enabled": true,
		"media_count": 2,
		"media_preview": ["PHOTO 01", "VIDEO 01"]
	})
	# The player's saved identity is authoritative; episode data supplies only
	# the profile structure and must not overwrite the player's chosen name.
	app.get("episode_runtime").get("player_state").call("set_display_name", "Test Player")
	app.call("configure_player_profile", {
		"name": "Episode Default Name",
		"identifier": "PLAYER-01",
		"awards": "LEVEL 4",
		"fields": [{"key": "status", "placeholder": "About me"}],
		"progress": [{"title": "Episode 1", "progress": 64.0}]
	})
	app.call("show_screen", "profile")
	await process_frame
	if not _contains_text(app.get("root_layer"), "Test Player") or not _contains_text(app.get("root_layer"), "PLAYER-01") or not _contains_text(app.get("root_layer"), "Episode 1"):
		_fail("Player profile data did not populate its reusable UI")
		return
	print("PLAYER_PROFILE_DATA_OK")

	# The player's own panel is editable and persists independently of episode defaults.
	app.call("_save_own_profile_panel", "FIELD NOTES", "I keep the important clues here.")
	var saved_profile_snapshot: Dictionary = app.get("episode_runtime").get("player_state").call("snapshot")
	var saved_profile_section: Dictionary = saved_profile_snapshot.get("profile", {})
	var saved_profile_bio: Dictionary = saved_profile_section.get("bio", {})
	if str(saved_profile_bio.get("own_panel_title", "")) != "FIELD NOTES" or str(saved_profile_bio.get("own_panel_content", "")) != "I keep the important clues here.":
		_fail("Own profile panel was not persisted in durable player state")
		return
	app.call("show_screen", "profile")
	await process_frame
	if not _contains_text(app.get("root_layer"), "FIELD NOTES") or not _contains_text(app.get("root_layer"), "I keep the important clues here."):
		_fail("Saved own profile panel was not rendered on the player profile")
		return
	print("PLAYER_OWN_PANEL_EDIT_AND_PERSISTENCE_OK")

	# Player identity is editable independently from episode-authored profile fields.
	app.set("customize_tab", "BIO")
	app.call("show_screen", "customize")
	await process_frame
	var display_name_input := _find_named_line_edit(app.get("root_layer"), "PlayerDisplayNameInput")
	if not is_instance_valid(display_name_input):
		_fail("Profile customization must expose a player display-name input")
		return
	display_name_input.text = "Test Player Updated"
	var save_display_name_button := _find_button(app.get("root_layer"), "SAVE")
	if not is_instance_valid(save_display_name_button):
		_fail("Profile customization must expose a display-name save action")
		return
	save_display_name_button.pressed.emit()
	await process_frame
	var saved_player_profile: Dictionary = app.get("player_profile_data")
	if str(saved_player_profile.get("name", "")) != "Test Player Updated":
		_fail("Saving the display name did not update player profile state")
		return
	if str(app.get("consent_config").get_value("profile", "display_name", "")) != "Test Player Updated":
		_fail("Player display name was not persisted to local profile preferences")
		return
	var keyboard_name_input := _find_named_line_edit(app.get("root_layer"), "PlayerDisplayNameInput")
	if not is_instance_valid(keyboard_name_input):
		_fail("Profile name input disappeared after saving")
		return
	keyboard_name_input.text_submitted.emit("Keyboard Saved Name")
	await process_frame
	if str((app.get("player_profile_data") as Dictionary).get("name", "")) != "Keyboard Saved Name":
		_fail("Submitting the Android keyboard action did not save the player display name")
		return
	app.call("configure_player_profile", {
		"name": "Episode Default Name",
		"identifier": "PLAYER-01",
		"fields": [{"key": "status", "placeholder": "About me"}]
	})
	if str((app.get("player_profile_data") as Dictionary).get("name", "")) != "Keyboard Saved Name":
		_fail("Episode profile configuration overwrote the player's saved display name")
		return
	app.call("show_screen", "profile")
	await process_frame
	if not _contains_text(app.get("root_layer"), "Keyboard Saved Name"):
		_fail("Latest saved player display name was not rendered on the profile screen")
		return
	print("PLAYER_DISPLAY_NAME_EDIT_AND_PERSISTENCE_OK")

	app.call("configure_character_media_folder", {
		"title": "Test Character • Media",
		"items": [
			{"title": "PHOTO 01", "type": "image", "favorite": true, "asset": "res://assets/placeholders/avatar_placeholder.svg"},
			{"title": "VIDEO 01", "type": "video"}
		]
	})
	app.call("configure_conversation", {
		"name": "Test Character",
		"identifier": "TEST-001",
		"status": "offline",
		"group": false,
		"messages": [
			{"text": "Sorry, I meant your contact 😊", "incoming": true, "timestamp": "1:16 AM"},
			{"text": "I see", "incoming": false, "timestamp": "1:16 AM"},
			{"text": "Hm", "incoming": true, "timestamp": "1:16 AM"},
			{"text": "Great 😌", "incoming": true, "timestamp": "1:17 AM"},
			{"text": "You know what I think?", "incoming": false, "timestamp": "1:17 AM"},
			{"text": "This is just a misunderstanding", "incoming": false, "timestamp": "1:17 AM"}
		],
		"post_call_messages": [
			{"text": "Well, guess I had better get going then", "incoming": true, "timestamp": "1:18 AM"},
			{"text": "I am sure Adam will turn up sooner or later", "incoming": true, "timestamp": "1:18 AM"},
			{"text": "And sorry for disturbing you 😊", "incoming": true, "timestamp": "1:18 AM"}
		]
	})

	var screens := ["splash", "title", "consent", "home", "profile", "customize", "apps", "call", "shop", "chat", "character_profile", "media_folder", "settings", "puzzle", "webfox", "map", "achievements", "story", "gallery", "evidence", "episode_complete"]
	for screen in screens:
		app.call("show_screen", screen)
		await process_frame
		if str(app.get("current_screen")) != screen:
			_fail("Screen navigation failed: " + screen)
			return
		var root_layer := app.get("root_layer") as Control
		if root_layer.get_child_count() < 2:
			_fail("Screen did not create its root UI: " + screen)
			return
		if screen == "apps" and not _contains_text(root_layer, "FILL SIGNAL BAR"):
			_fail("Apps progress card must use episode-configured progress data")
			return
		if screen == "puzzle" and not _contains_text(root_layer, "Rewards configured by this episode."):
			_fail("Daily reward subtitle must come from episode data")
			return
		if screen == "achievements" and not _contains_text(root_layer, "LEVEL 4  •  RANK 1"):
			_fail("Progression summary must come from episode/player data")
			return
		if screen == "evidence" and not _contains_text(root_layer, "NO RECOVERED EVIDENCE"):
			_fail("Evidence board must render its empty state before any evidence is recovered")
			return
		print("UI_SCREEN_OK: ", screen)


	var finale_runtime = app.get("episode_runtime")
	var finale_episode: Dictionary = finale_runtime.get("active_episode")
	finale_episode["completion"] = {
		"unresolved_title": "STILL UNRESOLVED",
		"unresolved": "The central mystery remains open.",
		"studio": "WAE STUDIO",
		"endings": {
			"evidence_preserved": {"title": "THE EVIDENCE IS PRESERVED", "description": "The evidence is secured."},
			"signal_followed": {"title": "THE SIGNAL WAS FOLLOWED", "description": "The signal has been followed."}
		}
	}
	var finale_state: Dictionary = finale_runtime.get("runtime_state")
	var finale_flags: Dictionary = finale_state.get("flags", {})
	var finale_variables: Dictionary = finale_state.get("variables", {})
	finale_flags["episode_complete"] = true
	finale_variables["episode_ending"] = "evidence_preserved"
	finale_state["flags"] = finale_flags
	finale_state["variables"] = finale_variables
	app.call("show_screen", "home")
	await process_frame
	var expected_finale_home_title := "%s  •  EPISODE COMPLETE" % str(finale_episode.get("title", "EPISODE")).to_upper()
	if not _contains_text(app.get("root_layer"), expected_finale_home_title) or not _contains_text(app.get("root_layer"), "VIEW FINALE"):
		_fail("Completed episode did not expose its finale entry point on the home screen.")
		return
	app.call("show_screen", "episode_complete")
	await process_frame
	if not _contains_text(app.get("root_layer"), "THE EVIDENCE IS PRESERVED") or not _contains_text(app.get("root_layer"), "STILL UNRESOLVED") or not _contains_text(app.get("root_layer"), "A WAE STUDIO STORY"):
		_fail("Episode finale screen did not render the selected ending, unresolved mystery and credits.")
		return
	finale_variables["episode_ending"] = "signal_followed"
	finale_state["variables"] = finale_variables
	app.call("show_screen", "episode_complete")
	await process_frame
	if not _contains_text(app.get("root_layer"), "THE SIGNAL WAS FOLLOWED"):
		_fail("Alternate episode ending did not render its own finale text.")
		return
	finale_flags["episode_complete"] = false
	finale_state["flags"] = finale_flags
	print("EPISODE_FINALE_HOME_AND_ENDING_UI_OK")

	# Render recovered intelligence through the same world snapshot consumed in-game.
	var evidence_director = app.get("episode_runtime").get("world_director")
	var board_evidence := {"id": "board_test_evidence", "title": "Recovered station note", "description": "A note links Ethan's last stop to the old station.", "source_conversation_id": "ethan_chat"}
	evidence_director.call("configure_episode", {"npc_profiles": []}, {"hacker_intelligence": [{"actor_id": "unknown_hacker", "evidence": [board_evidence]}]})
	app.call("show_screen", "evidence")
	await process_frame
	if not _contains_text(app.get("root_layer"), "Recovered station note") or not _contains_text(app.get("root_layer"), "A note links Ethan's last stop to the old station.") or not _contains_text(app.get("root_layer"), "SOURCE  •  ETHAN CHAT"):
		_fail("Evidence board did not render recovered evidence title, description and source.")
		return
	var evidence_back := _find_button(app.get("root_layer"), "‹")
	if not is_instance_valid(evidence_back):
		_fail("Evidence board is missing its back navigation.")
		return
	evidence_back.pressed.emit()
	await process_frame
	if str(app.get("current_screen")) != "apps":
		_fail("Evidence board back navigation did not return to Apps.")
		return
	print("RECOVERED_EVIDENCE_BOARD_RENDER_AND_NAVIGATION_OK")

	# Episode permissions must block direct navigation to a still-locked feature.
	app.call("configure_episode_features", {"evidence": "included_locked"})
	app.call("show_screen", "evidence")
	await process_frame
	if str(app.get("current_screen")) != "home":
		_fail("Direct navigation must not bypass the episode evidence unlock gate.")
		return
	app.call("configure_episode_features", {"evidence": "unlocked"})
	print("EVIDENCE_FEATURE_LOCK_GATE_OK")

	app.call("_handle_drawer_action", "Subtitles: Off")
	await process_frame
	var subtitles_dialog: ConfirmationDialog
	for child in app.get_children():
		if child is ConfirmationDialog and (child as ConfirmationDialog).title == "SUBTITLES":
			subtitles_dialog = child as ConfirmationDialog
			break
	if not is_instance_valid(subtitles_dialog):
		_fail("Subtitle preference dialog did not open")
		return
	subtitles_dialog.get_ok_button().pressed.emit()
	await process_frame
	if not bool(app.get("subtitles_enabled")) or not _contains_text(app.get("root_layer"), "Subtitles: On") or not bool(app.get("consent_config").get_value("profile", "subtitles_enabled", false)):
		_fail("Enabling subtitles must update the settings UI and persist the preference")
		return
	app.call("_handle_drawer_action", "Subtitles: On")
	await process_frame
	var disable_dialog: ConfirmationDialog
	for child in app.get_children():
		if child is ConfirmationDialog and (child as ConfirmationDialog).title == "SUBTITLES":
			disable_dialog = child as ConfirmationDialog
			break
	if not is_instance_valid(disable_dialog):
		_fail("Subtitle disable dialog did not open")
		return
	disable_dialog.get_ok_button().pressed.emit()
	await process_frame
	if bool(app.get("subtitles_enabled")) or not _contains_text(app.get("root_layer"), "Subtitles: Off"):
		_fail("Disabling subtitles must update the settings UI")
		return

	app.call("_handle_drawer_action", "Notifications: Off")
	await process_frame
	var notification_dialog: ConfirmationDialog
	for child in app.get_children():
		if child is ConfirmationDialog and (child as ConfirmationDialog).title == "ACHIEVEMENT NOTIFICATIONS":
			notification_dialog = child as ConfirmationDialog
			break
	if not is_instance_valid(notification_dialog) or not str(notification_dialog.dialog_text).contains("Android system notification permission"):
		_fail("Notification preferences must explain the separate Android system permission")
		return
	notification_dialog.get_ok_button().pressed.emit()
	await process_frame
	if not bool(app.get("achievement_notifications_enabled")) or not bool(app.get("consent_config").get_value("profile", "achievement_notifications", false)):
		_fail("Enabling achievement notifications must persist the player preference")
		return
	app.call("_handle_drawer_action", "Notifications: On")
	await process_frame
	var disable_notification_dialog: ConfirmationDialog
	for child in app.get_children():
		if child is ConfirmationDialog and (child as ConfirmationDialog).title == "ACHIEVEMENT NOTIFICATIONS":
			disable_notification_dialog = child as ConfirmationDialog
			break
	if not is_instance_valid(disable_notification_dialog):
		_fail("Notification preference disable dialog did not open")
		return
	disable_notification_dialog.get_ok_button().pressed.emit()
	await process_frame
	if bool(app.get("achievement_notifications_enabled")):
		_fail("Disabling achievement notifications did not update player state")
		return
	print("NOTIFICATION_PREFERENCE_DIALOG_OK")

	var hidden_features := ["evidence", "calls", "character_profiles", "media_folders", "achievements", "stories", "webfox", "map", "gallery", "puzzle"]
	for feature_id in hidden_features:
		app.get("feature_state").call("set_feature_state", feature_id, "excluded")
	app.call("show_screen", "chat")
	await process_frame
	if _contains_text(app.get("root_layer"), "◉"):
		_fail("Excluded character profile must not leave a chat entry point")
		return
	app.call("show_screen", "profile")
	await process_frame
	if _contains_text(app.get("root_layer"), "ACHIEVEMENTS") or _contains_text(app.get("root_layer"), "MEDIA"):
		_fail("Excluded achievements or media must not leave profile entry points")
		return
	app.call("show_screen", "apps")
	await process_frame
	for hidden_label in ["Evidence", "Call", "WebFox", "Map", "Gallery"]:
		if _contains_text(app.get("root_layer"), hidden_label):
			_fail("Excluded app entry point remained visible: " + hidden_label)
			return
	app.call("show_screen", "home")
	await process_frame
	if _contains_text(app.get("root_layer"), "◉\\nEric"):
		_fail("Excluded stories must not leave a story rail entry point")
		return
	app.call("show_screen", "character_profile")
	if str(app.get("current_screen")) != "chat":
		_fail("Excluded character profile route must redirect safely")
		return
	app.call("show_screen", "call")
	if str(app.get("current_screen")) != "apps":
		_fail("Excluded calls route must redirect safely")
		return
	for feature_id in hidden_features:
		app.get("feature_state").call("set_feature_state", feature_id, "unlocked")
	print("EXCLUDED_FEATURE_ENTRY_POINTS_OK")

	app.call("show_screen", "media_folder")
	await process_frame
	var media_tile := _find_button(app.get("root_layer"), "PHOTO 01")
	if not is_instance_valid(media_tile):
		_fail("Character media folder item is missing")
		return
	media_tile.pressed.emit()
	await process_frame
	if str(app.get("current_screen")) != "attachment_viewer":
		_fail("Character media item did not open the shared media viewer")
		return
	var media_viewer_back := _find_button(app.get("root_layer"), "‹")
	media_viewer_back.pressed.emit()
	await process_frame
	if str(app.get("current_screen")) != "media_folder":
		_fail("Character media viewer did not return to its media folder")
		return

	var back_route_cases := [
		{"screen": "chat", "expected": "home"},
		{"screen": "call", "expected": "apps"},
		{"screen": "shop", "expected": "home"},
		{"screen": "customize", "expected": "profile"},
		{"screen": "profile", "expected": "home"},
		{"screen": "apps", "expected": "home"},
		{"screen": "settings", "expected": "home"},
		{"screen": "puzzle", "expected": "home"},
		{"screen": "achievements", "expected": "home"},
		{"screen": "story", "expected": "home"},
		{"screen": "webfox", "expected": "apps"},
		{"screen": "map", "expected": "apps"},
		{"screen": "gallery", "expected": "apps"},
		{"screen": "evidence", "expected": "apps"},
		{"screen": "character_profile", "expected": "chat"},
		{"screen": "media_folder", "expected": "character_profile"},
		{"screen": "consent", "expected": "title"}
	]
	for route_value in back_route_cases:
		app.call("show_screen", str(route_value["screen"]))
		await process_frame
		app.call("_handle_back")
		await process_frame
		if str(app.get("current_screen")) != str(route_value["expected"]):
			_fail("Android back route failed for %s" % str(route_value["screen"]))
			return
	print("ANDROID_BACK_ROUTE_MATRIX_OK")

	for tab in ["AVATAR", "FRAME", "BACKGROUND", "BIO"]:
		app.set("customize_tab", tab)
		app.call("show_screen", "customize")
		await process_frame
		if str(app.get("current_screen")) != "customize":
			_fail("Customization tab failed: " + tab)
			return
	app.set("customize_tab", "AVATAR")
	app.call("show_screen", "customize")
	await process_frame
	var locked_avatar_tile := _find_named_button(app.get("root_layer"), "CosmeticTile_avatar_03")
	if not is_instance_valid(locked_avatar_tile):
		_fail("Locked avatar catalogue item is missing")
		return
	locked_avatar_tile.pressed.emit()
	await process_frame
	var cosmetic_dialog_found := false
	for child in app.get_children():
		if child is AcceptDialog and (child as AcceptDialog).title == "LOCKED AVATAR":
			cosmetic_dialog_found = true
			if not str((child as AcceptDialog).dialog_text).contains("10 gems") or not str((child as AcceptDialog).dialog_text).contains("No gems have been deducted"):
				_fail("Locked cosmetic dialog must show its price and avoid claiming a purchase")
				return
			child.queue_free()
	if not cosmetic_dialog_found:
		_fail("Selecting a locked cosmetic must show its honest unlock dialog")
		return
	print("LOCKED_COSMETIC_DIALOG_OK")

	app.call("show_screen", "chat")
	await process_frame
	app.call("configure_call_system", {}, [])
	app.call("present_incoming_call", "+1 431 893", 40)
	await process_frame
	if str(app.get("current_screen")) != "chat":
		_fail("Incoming call must be rejected when the episode has not granted character-to-player call permission")
		return
	app.call("configure_call_system", {"character_to_player": true, "player_to_character": true, "character_to_character": true}, [])
	app.call("present_incoming_call", "+1 431 893", 40)
	await process_frame
	if str(app.get("current_screen")) != "chat":
		_fail("Incoming call must be rejected without an episode-configured caller contact")
		return
	app.call("configure_call_system", {"character_to_player": true, "player_to_character": true, "character_to_character": true}, [
		{"id": "eric_incoming", "character_id": "eric", "direction": "character_to_player", "number": "+1 431 893", "enabled": true, "condition_met": true, "available": true, "duration_seconds": 40}
	])
	app.call("present_incoming_call", "+1 431 893", 40, "", "eric")
	await process_frame
	if str(app.get("current_screen")) != "incoming_call":
		_fail("Episode-configured caller contact did not open the incoming call screen")
		return
	app.call("_accept_episode_call")
	await process_frame
	if str(app.get("current_screen")) != "active_call":
		_fail("Accept did not cut to active call")
		return
	app.call("_finish_episode_call")
	await process_frame
	if str(app.get("current_screen")) != "chat":
		_fail("Call end did not return to chat")
		return
	var call_messages: Array = app.get("chat_messages")
	if call_messages.size() < 9 or int(app.get("chat_new_messages_start")) < 1:
		_fail("Post-call messages or new-message divider state missing")
		return
	print("EPISODE_CALL_FLOW_OK")

	app.call("configure_conversation", {
		"id": "call_back_test", "name": "Eric", "messages": [],
		"post_call_messages": [{"text": "Call ended through Android back.", "incoming": true, "timestamp": "1:19 AM"}]
	})
	app.call("configure_call_system", {"character_to_player": true}, [
		{"id": "eric_back_call", "character_id": "eric", "direction": "character_to_player", "number": "+1 431 893", "enabled": true, "condition_met": true, "available": true, "duration_seconds": 40}
	])
	app.call("present_incoming_call", "+1 431 893", 40, "", "eric")
	app.call("_handle_back")
	await process_frame
	if str(app.get("current_screen")) != "chat":
		_fail("Android back must decline an incoming call and return to chat")
		return
	app.call("present_incoming_call", "+1 431 893", 40, "", "eric")
	app.call("_accept_episode_call")
	app.call("_handle_back")
	await process_frame
	if str(app.get("current_screen")) != "chat" or not _contains_text(app.get("root_layer"), "Call ended through Android back."):
		_fail("Android back during an active call must end the call and append its episode post-call messages")
		return
	app.call("configure_call_system", {"player_to_character": true}, [
		{"id": "player_call_eric", "direction": "player_to_character", "number": "+1 327 017", "conversation_id": "conversation_eric", "enabled": true, "condition_met": true, "available": true, "response_mode": "unavailable", "ring_duration_seconds": 1}
	])
	app.call("present_player_call", "+1 327 017", "unavailable", 1, "", "", "")
	await process_frame
	if str(app.get("current_screen")) != "outgoing_call":
		_fail("Player call did not open outgoing Calling state")
		return
	await create_timer(1.2).timeout
	if str(app.get("current_screen")) != "outgoing_call":
		_fail("Unavailable character call timed out automatically")
		return
	app.call("_hang_up_outgoing_call")
	await process_frame
	app.call("configure_call_system", {"player_to_character": true}, [
		{"id": "player_call_eric", "direction": "player_to_character", "number": "+1 327 017", "enabled": true, "condition_met": true, "available": true, "response_mode": "voicemail", "ring_duration_seconds": 1, "announcement": "This person is not available at the moment. Please leave a voicemail."}
	])
	app.call("present_player_call", "+1 327 017", "voicemail", 1, "", "", "This person is not available at the moment. Please leave a voicemail.")
	await create_timer(1.2).timeout
	if str(app.get("current_screen")) != "voicemail":
		_fail("Configured voicemail response did not open")
		return
	app.call("_hang_up_outgoing_call")
	await process_frame
	app.call("configure_call_system", {"player_to_character": true}, [
		{"id": "player_call_eric", "direction": "player_to_character", "number": "+1 327 017", "enabled": true, "condition_met": true, "available": true, "response_mode": "scripted_answer", "ring_duration_seconds": 1, "scripted_audio_asset": "res://missing_scripted_answer.ogg"}
	])
	app.call("present_player_call", "+1 327 017", "scripted_answer", 1, "", "res://missing_scripted_answer.ogg", "")
	await process_frame
	if str(app.get("current_screen")) != "outgoing_call":
		_fail("Missing scripted voice asset must not show a false connected call")
		return
	app.call("_hang_up_outgoing_call")
	await process_frame
	app.call("configure_call_system", {"player_to_character": true}, [
		{"id": "player_call_eric", "direction": "player_to_character", "number": "+1 327 017", "enabled": true, "condition_met": true, "available": true, "response_mode": "unavailable"}
	])
	var previous_audio := AudioStreamPlayer.new()
	app.add_child(previous_audio)
	app.set("voicemail_player", previous_audio)
	app.call("present_player_call", "+1 327 017", "unavailable", 1, "", "", "")
	await process_frame
	if is_instance_valid(previous_audio):
		_fail("Starting a replacement call must stop and release previous call audio")
		return
	app.call("_hang_up_outgoing_call")
	await process_frame
	print("PLAYER_CALL_AND_VOICEMAIL_OK")

	app.call("configure_conversation", {"id": "call_contact_chat", "name": "Eric", "messages": []})
	app.call("configure_call_system", {"player_to_character": true}, [
		{"id": "eric_call", "number": "+1 555 010", "conversation_id": "call_contact_chat", "enabled": true, "condition_met": true, "available": true, "response_mode": "unavailable"}
	])
	var resolved_call_contact: Dictionary = app.call("_find_episode_call_contact", "", "call_contact_chat")
	if resolved_call_contact.is_empty():
		_fail("Episode-enabled, available chat call contact was not resolved")
		return
	app.call("configure_call_system", {"player_to_character": true}, [
		{"id": "eric_call", "number": "+1 555 010", "conversation_id": "call_contact_chat", "enabled": true, "condition_met": false, "available": true}
	])
	var unavailable_call_contact: Dictionary = app.call("_find_episode_call_contact", "", "call_contact_chat")
	if not unavailable_call_contact.is_empty():
		_fail("Call contact must remain hidden when its episode condition is not met")
		return
	app.call("configure_call_system", {"character_to_character": true}, [])
	app.call("present_character_to_character_call", {"condition_met": true, "visible_to_player": false, "summary": "Hidden call"})
	if _contains_text(app.get("notification_layer"), "Hidden call"):
		_fail("Character-to-character call must not be surfaced when episode visibility is false")
		return
	app.call("present_character_to_character_call", {"condition_met": true, "visible_to_player": true, "summary": "Eric called Dan"})
	if not _contains_text(app.get("notification_layer"), "Eric called Dan"):
		_fail("Visible character-to-character call event was not surfaced")
		return
	print("EPISODE_CALL_CONTACTS_AND_CHARACTER_CALL_VISIBILITY_OK")


	# Build the chat controls, then isolate the message-send assertion from fixtures.
	app.call("show_screen", "chat")
	await process_frame
	app.call("configure_conversation", {"name": "Test Character", "messages": []})
	var message_input := app.get("message_input") as LineEdit
	if not is_instance_valid(message_input):
		_fail("Chat input was not created")
		return
	message_input.text = "UI smoke test"
	app.call("_send_message")
	await process_frame
	var messages: Array = app.get("chat_messages")
	if messages.size() != 1 or str(messages[0].get("text", "")) != "UI smoke test":
		_fail("Chat send interaction failed")
		return

	if bool(app.get("typing_preview_active")):
		_fail("Sending a player message must not automatically trigger character typing")
		return

	app.call("configure_conversation", {"id": "typing_test_chat", "name": "Eric", "messages": []})
	app.call("configure_typing_capabilities", {})
	app.call("present_episode_typing_event", {
		"participant_id": "eric",
		"participant_name": "Eric",
		"conversation_id": "typing_test_chat",
		"active": true,
		"delay_seconds": 0.0,
		"duration_seconds": 0.0
	})
	await create_timer(0.05).timeout
	if not (app.get("active_typing_participants") as Dictionary).is_empty():
		_fail("Typing event must be rejected when the episode has not granted participant permission")
		return
	app.call("configure_typing_capabilities", {"eric": true, "dan": true})
	app.call("present_episode_typing_event", {
		"participant_id": "eric",
		"participant_name": "Eric",
		"conversation_id": "typing_test_chat",
		"active": true,
		"delay_seconds": 0.0,
		"duration_seconds": 0.0
	})
	app.call("present_episode_typing_event", {
		"participant_id": "dan",
		"participant_name": "Dan",
		"conversation_id": "typing_test_chat",
		"active": true,
		"delay_seconds": 0.0,
		"duration_seconds": 0.0
	})
	await create_timer(0.05).timeout
	if (app.get("active_typing_participants") as Dictionary).size() != 2:
		_fail("Episode-authorized group typing events must support multiple independent participants")
		return
	app.call("show_screen", "chat")
	await process_frame
	if not _contains_text(app.get("root_layer"), "Several people are typing"):
		_fail("Group typing indicator did not render participant-aware state")
		return
	app.call("stop_episode_typing_event", "eric")
	if (app.get("active_typing_participants") as Dictionary).size() != 1:
		_fail("Stopping one participant typing event must preserve the other active participant")
		return
	app.call("stop_episode_typing_event", "dan")
	app.call("configure_typing_capabilities", {
		"eric": {"typing_test_chat": true},
		"dan": {"another_chat": true}
	})
	app.call("present_episode_typing_event", {
		"participant_id": "eric",
		"participant_name": "Eric",
		"conversation_id": "typing_test_chat",
		"active": true,
		"delay_seconds": 0.0,
		"duration_seconds": 0.0
	})
	app.call("present_episode_typing_event", {
		"participant_id": "dan",
		"participant_name": "Dan",
		"conversation_id": "typing_test_chat",
		"active": true,
		"delay_seconds": 0.0,
		"duration_seconds": 0.0
	})
	await create_timer(0.05).timeout
	var scoped_typing: Dictionary = app.get("active_typing_participants")
	if scoped_typing.size() != 1 or not scoped_typing.has("eric"):
		_fail("Conversation-scoped typing permissions must allow Eric here and deny Dan here.")
		return
	app.call("stop_episode_typing_event", "eric")
	print("EPISODE_TYPING_EVENTS_OK")

	# Attachment rendering is driven by an episode file catalogue + an eligible transfer event.
	app.call("configure_file_sharing", {
		"character_to_player": true
	}, [
		{"id": "file_evidence_01", "filename": "evidence_photo.jpg", "category": "image", "size_bytes": 2516582, "asset": "res://missing_evidence_photo.jpg"}
	], [
		{"id": "transfer_evidence_01", "file_id": "file_evidence_01", "direction": "character_to_player", "conversation_id": "conversation_eric", "sender_id": "eric", "recipient_id": "player", "sender_name": "Eric", "condition_met": true, "visible_to_player": true, "status": "delivered"}
	])
	app.call("configure_conversation", {
		"id": "conversation_eric",
		"name": "Eric",
		"group": false,
		"messages": [
			{"type": "attachment", "transfer_event_id": "transfer_evidence_01", "file_id": "file_evidence_01", "sender_id": "eric", "recipient_id": "player", "incoming": true, "timestamp": "1:24 AM"}
		]
	})
	app.call("show_screen", "chat")
	await process_frame
	if not _contains_text(app.get("root_layer"), "evidence_photo.jpg") or not _contains_text(app.get("root_layer"), "FILE UNAVAILABLE"):
		_fail("Authorized episode attachment did not render its metadata and missing-asset fallback")
		return

	# Missing assets never open, and all supported/unknown categories retain safe metadata cards.
	var missing_attachment: Dictionary = app.call("_resolve_episode_attachment", {
		"type": "attachment",
		"transfer_event_id": "transfer_evidence_01",
		"file_id": "file_evidence_01",
		"sender_id": "eric",
		"recipient_id": "player",
		"incoming": true
	})
	app.call("_open_episode_attachment", missing_attachment)
	if str(app.get("current_screen")) != "chat":
		_fail("An attachment with a missing asset must not open the viewer")
		return
	app.call("configure_file_sharing", {}, [
		{"id": "file_evidence_01", "filename": "evidence_photo.jpg", "category": "image", "size_bytes": 2516582, "asset": "res://missing_evidence_photo.jpg"}
	], [
		{"id": "transfer_evidence_01", "file_id": "file_evidence_01", "direction": "character_to_player", "conversation_id": "conversation_eric", "sender_id": "eric", "recipient_id": "player", "condition_met": true, "visible_to_player": true, "status": "delivered"}
	])
	app.call("_open_episode_attachment", missing_attachment)
	await process_frame
	if not _contains_text(app.get("toast_layer"), "no longer available"):
		_fail("Opening a previously rendered attachment must revalidate revoked episode permission")
		return
	var attachment_categories := ["video", "audio", "document", "archive", "unknown"]
	var category_statuses := ["delivered", "failed", "unavailable", "completed", "pending"]
	var category_preview_asset := "res://assets/placeholders/avatar_placeholder.svg"
	var category_catalogue: Array = []
	var category_events: Array = []
	var category_messages: Array = []
	for category_index in range(attachment_categories.size()):
		var category_id := "category_file_%d" % category_index
		var transfer_id := "category_transfer_%d" % category_index
		var category_file: Dictionary = {
			"id": category_id,
			"filename": "sample_%s.bin" % attachment_categories[category_index],
			"category": attachment_categories[category_index],
			"size_bytes": 2048,
			"asset": "res://missing_category_asset_%d" % category_index
		}
		if attachment_categories[category_index] == "video":
			category_file["preview_asset"] = category_preview_asset
		if attachment_categories[category_index] == "audio":
			category_file["duration_seconds"] = 12
		category_catalogue.append(category_file)
		category_events.append({
			"id": transfer_id,
			"file_id": category_id,
			"direction": "character_to_player",
			"conversation_id": "conversation_eric",
			"sender_id": "eric",
			"recipient_id": "player",
			"condition_met": true,
			"visible_to_player": true,
			"status": category_statuses[category_index]
		})
		category_messages.append({
			"type": "attachment",
			"transfer_event_id": transfer_id,
			"file_id": category_id,
			"sender_id": "eric",
			"recipient_id": "player",
			"incoming": true
		})
	app.call("configure_file_sharing", {"character_to_player": true}, category_catalogue, category_events)
	app.call("configure_conversation", {"id": "conversation_eric", "name": "Eric", "group": false, "messages": category_messages})
	app.call("show_screen", "chat")
	await process_frame
	for category_index in range(attachment_categories.size()):
		if not _contains_text(app.get("root_layer"), "sample_%s.bin" % attachment_categories[category_index]):
			_fail("Attachment category metadata missing for %s" % attachment_categories[category_index])
			return
	if not _contains_text(app.get("root_layer"), "FILE UNAVAILABLE"):
		_fail("Invalid attachment assets must show a safe unavailable state")
		return
	if not _contains_text(app.get("root_layer"), "TRANSFER FAILED") or not _contains_text(app.get("root_layer"), "TRANSFER REQUESTED"):
		_fail("Failed and pending transfer states must render explicitly")
		return
	if not _contains_text(app.get("root_layer"), "00:12"):
		_fail("Audio attachment duration metadata was not rendered")
		return
	print("ATTACHMENT_CATEGORY_METADATA_AND_SAFE_OPEN_OK")

	var valid_image_asset := "res://assets/placeholders/avatar_placeholder.svg"
	app.call("configure_file_sharing", {"character_to_player": true}, [
		{"id": "viewer_image", "filename": "viewer_image.svg", "category": "image", "asset": valid_image_asset}
	], [
		{"id": "viewer_image_transfer", "file_id": "viewer_image", "direction": "character_to_player", "conversation_id": "conversation_eric", "sender_id": "eric", "recipient_id": "player", "condition_met": true, "visible_to_player": true, "status": "delivered"}
	])
	var valid_image_data: Dictionary = app.call("_resolve_episode_attachment", {
		"transfer_event_id": "viewer_image_transfer", "file_id": "viewer_image", "sender_id": "eric", "recipient_id": "player"
	})
	app.call("_open_episode_attachment", valid_image_data)
	await process_frame
	if str(app.get("current_screen")) != "attachment_viewer" or not _contains_text(app.get("root_layer"), "viewer_image.svg"):
		_fail("Valid image attachment did not open its dedicated viewer")
		return
	app.call("_handle_back")
	await process_frame
	if str(app.get("current_screen")) != "chat":
		_fail("Attachment viewer did not return to its originating chat")
		return
	app.call("configure_file_sharing", {"character_to_player": true}, [
		{"id": "viewer_document", "filename": "field_notes.pdf", "category": "document", "size_bytes": 2048, "asset": valid_image_asset}
	], [
		{"id": "viewer_document_transfer", "file_id": "viewer_document", "direction": "character_to_player", "conversation_id": "conversation_eric", "sender_id": "eric", "recipient_id": "player", "condition_met": true, "visible_to_player": true, "status": "completed"}
	])
	var valid_document_data: Dictionary = app.call("_resolve_episode_attachment", {
		"transfer_event_id": "viewer_document_transfer", "file_id": "viewer_document", "sender_id": "eric", "recipient_id": "player"
	})
	app.call("_open_episode_attachment", valid_document_data)
	await process_frame
	if str(app.get("current_screen")) != "attachment_viewer" or not _contains_text(app.get("root_layer"), "will not execute or install it"):
		_fail("Document attachment must open as a safe metadata-only viewer")
		return
	app.call("_handle_back")
	await process_frame

	app.call("configure_file_sharing", {"character_to_player": true}, [
		{"id": "file_evidence_01", "filename": "evidence_photo.jpg", "category": "image", "size_bytes": 2516582, "asset": "res://missing_evidence_photo.jpg"}
	], [
		{"id": "transfer_evidence_01", "file_id": "file_evidence_01", "direction": "character_to_player", "conversation_id": "different_conversation", "sender_id": "eric", "recipient_id": "player", "condition_met": true, "visible_to_player": true, "status": "delivered"}
	])
	app.call("show_screen", "chat")
	await process_frame
	if _contains_text(app.get("root_layer"), "evidence_photo.jpg"):
		_fail("Attachment must not render outside its episode-assigned conversation")
		return
	app.call("configure_file_sharing", {"character_to_player": true}, [
		{"id": "file_evidence_01", "filename": "evidence_photo.jpg", "category": "image", "size_bytes": 2516582, "asset": "res://missing_evidence_photo.jpg"}
	], [
		{"id": "transfer_evidence_01", "file_id": "file_evidence_01", "direction": "character_to_player", "conversation_id": "conversation_eric", "sender_id": "eric", "recipient_id": "player", "condition_met": true, "visible_to_player": true, "status": "delivered"}
	])
	app.call("configure_conversation", {
		"id": "conversation_eric", "name": "Eric", "group": true,
		"messages": [{"type": "attachment", "transfer_event_id": "transfer_evidence_01", "file_id": "file_evidence_01", "sender_id": "eric", "recipient_id": "player", "incoming": true}]
	})
	app.call("show_screen", "chat")
	await process_frame
	if _contains_text(app.get("root_layer"), "evidence_photo.jpg"):
		_fail("Direct-character transfer must not render inside a group conversation")
		return
	app.call("configure_conversation", {
		"id": "conversation_eric", "name": "Eric", "group": false,
		"messages": [{"type": "attachment", "transfer_event_id": "transfer_evidence_01", "file_id": "file_evidence_01", "sender_id": "eric", "recipient_id": "player", "incoming": true}]
	})
	app.call("configure_file_sharing", {}, [
		{"id": "file_evidence_01", "filename": "evidence_photo.jpg", "category": "image", "size_bytes": 2516582, "asset": "res://missing_evidence_photo.jpg"}
	], [
		{"id": "transfer_evidence_01", "file_id": "file_evidence_01", "direction": "character_to_player", "sender_id": "eric", "recipient_id": "player", "condition_met": true, "visible_to_player": true, "status": "delivered"}
	])
	app.call("show_screen", "chat")
	await process_frame
	if _contains_text(app.get("root_layer"), "evidence_photo.jpg"):
		_fail("Attachment must remain hidden when its direction permission is denied")
		return
	app.call("configure_file_sharing", {
		"character_to_player": true
	}, [
		{"id": "file_evidence_01", "filename": "evidence_photo.jpg", "category": "image", "size_bytes": 2516582, "asset": "res://missing_evidence_photo.jpg"}
	], [
		{"id": "transfer_evidence_01", "file_id": "file_evidence_01", "direction": "character_to_player", "sender_id": "eric", "recipient_id": "player", "condition_met": false, "visible_to_player": true, "status": "delivered"}
	])
	app.call("show_screen", "chat")
	await process_frame
	if _contains_text(app.get("root_layer"), "evidence_photo.jpg"):
		_fail("Attachment must remain hidden when its episode condition is not met")
		return
	print("EPISODE_ATTACHMENT_RENDERING_AND_PERMISSION_OK")

	app.call("configure_conversation", {"id": "outgoing_file_chat", "name": "Eric", "group": false, "messages": []})
	app.call("configure_file_sharing", {
		"player_to_character": true
	}, [
		{"id": "file_report_01", "filename": "field_report.pdf", "category": "document", "size_bytes": 4096, "asset": "res://missing_field_report.pdf"}
	], [
		{"id": "player_transfer_01", "file_id": "file_report_01", "direction": "player_to_character", "conversation_id": "outgoing_file_chat", "trigger": "player_select", "status": "available", "sender_id": "player", "recipient_id": "eric", "condition_met": true, "visible_to_player": true}
	])
	var available_player_files: Array = app.call("_available_player_file_events")
	if available_player_files.size() != 1:
		_fail("Episode-authorized player file event was not offered for the matching conversation")
		return
	app.call("_request_episode_file_transfer", "player_transfer_01")
	await process_frame
	var outgoing_messages: Array = app.get("chat_messages")
	if outgoing_messages.is_empty() or str(outgoing_messages.back().get("type", "")) != "attachment" or not _contains_text(app.get("root_layer"), "TRANSFER REQUESTED"):
		_fail("Player file selection did not create a truthful pending attachment state")
		return

	app.call("_cancel_episode_file_transfer", "player_transfer_01")
	await process_frame
	var cancelled_events: Array = app.get("file_transfer_events")
	if str(cancelled_events[0].get("status", "")) != "cancelled" or not _contains_text(app.get("root_layer"), "TRANSFER CANCELLED"):
		_fail("Pending player transfer cancellation did not produce an explicit cancelled state")
		return

	# Exercise the complete UI-to-runtime retry path, including the runtime update signal.
	var retry_runtime: Node = app.get("episode_runtime")
	var retry_state: Variant = retry_runtime.get("player_state")
	var seeded_transfer: Variant = retry_state.call("set_file_transfer", "retry_operation_01", {
		"sender_id": "player",
		"recipient_id": "eric",
		"conversation_id": "outgoing_file_chat",
		"status": "failed",
		"attempt_count": 1,
		"file_id": "file_report_01"
	})
	if str(seeded_transfer.get("status", "")) != "accepted":
		_fail("Retry UI fixture could not seed a failed player transfer in engine state")
		return
	var retry_events: Array[Dictionary] = [{
		"id": "retry_event_01",
		"operation_id": "retry_operation_01",
		"file_id": "file_report_01",
		"direction": "player_to_character",
		"conversation_id": "outgoing_file_chat",
		"sender_id": "player",
		"recipient_id": "eric",
		"status": "failed",
		"attempt_count": 1
	}]
	var retry_messages: Array[Dictionary] = [{
		"type": "attachment",
		"transfer_event_id": "retry_event_01",
		"transfer_operation_id": "retry_operation_01",
		"file_id": "file_report_01",
		"sender_id": "player",
		"recipient_id": "eric",
		"incoming": false,
		"transfer_status": "failed"
	}]
	app.set("file_transfer_events", retry_events)
	app.set("chat_messages", retry_messages)
	app.call("_retry_episode_file_transfer", "retry_event_01")
	await process_frame
	var retried_events: Array = app.get("file_transfer_events")
	var retried_messages: Array = app.get("chat_messages")
	var retried_state: Dictionary = retry_state.call("get_file_transfer", "retry_operation_01")
	if str(retried_events[0].get("status", "")) != "pending" or int(retried_events[0].get("attempt_count", 0)) != 2 or str(retried_messages[0].get("transfer_status", "")) != "pending" or str(retried_state.get("status", "")) != "pending" or int(retried_state.get("attempt_count", 0)) != 2:
		_fail("Retry state mismatch: event=" + str(retried_events[0]) + " message=" + str(retried_messages[0]) + " engine=" + str(retried_state) + " command=" + str(app.call("request_engine_command", "file.transfer.retry", {"transfer_id": "retry_operation_01"})))
		return
	print("PLAYER_FILE_TRANSFER_RETRY_UI_RUNTIME_INTEGRATION_OK")

	app.set("active_attachment", {"filename": "viewer_test.bin", "category": "unknown", "asset": "res://missing_viewer_test.bin", "transfer_event": {"status": "delivered"}})
	app.call("show_screen", "attachment_viewer")
	await process_frame
	if str(app.get("current_screen")) != "attachment_viewer":
		_fail("Attachment viewer route did not open with a selected attachment")
		return
	app.call("_handle_back")
	await process_frame
	if str(app.get("current_screen")) != "chat" or not (app.get("active_attachment") as Dictionary).is_empty():
		_fail("Android back must close the attachment viewer and clear its selection")
		return
	print("ATTACHMENT_CANCEL_AND_BACK_NAVIGATION_OK")
	app.call("configure_file_sharing", {}, [
		{"id": "file_report_01", "filename": "field_report.pdf", "category": "document", "size_bytes": 4096, "asset": "res://missing_field_report.pdf"}
	], [
		{"id": "player_transfer_02", "file_id": "file_report_01", "direction": "player_to_character", "conversation_id": "outgoing_file_chat", "trigger": "player_select", "status": "available", "sender_id": "player", "recipient_id": "eric", "condition_met": true, "visible_to_player": true}
	])
	var denied_player_files: Array = app.call("_available_player_file_events")
	if not denied_player_files.is_empty():
		_fail("Player file picker must disappear when episode permission is denied")
		return
	print("PLAYER_FILE_PICKER_AND_PENDING_STATE_OK")
	app.call("configure_conversation", {
		"id": "choice_test_conversation",
		"choice_prompt_id": "choice_prompt_01",
		"name": "Test Character",
		"messages": [],
		"choices": [
			{"id": "free_reply", "text": "I don't know", "cost_type": "free"},
			{"id": "premium_silence", "text": "Say nothing", "cost_type": "premium", "currency": "diamonds", "price": 10},
			{"id": "locked_reply", "text": "Not yet available", "cost_type": "free", "condition_met": false}
		]
	})
	app.call("_open_response_choices")
	await process_frame
	if not _contains_text(app.get("choice_layer"), "I don't know") or not _contains_text(app.get("choice_layer"), "Say nothing") or not _contains_text(app.get("choice_layer"), "10") or _contains_text(app.get("choice_layer"), "Not yet available"):
		_fail("Episode choices must render eligible free/premium options and hide unmet conditions")
		return
	var premium_gems_before := int(app.get("gems"))
	var premium_button := _find_button(app.get("choice_layer"), "Say nothing")
	if not is_instance_valid(premium_button):
		_fail("Premium choice button was not found")
		return
	if not premium_button.disabled or not _contains_text(app.get("choice_layer"), "NEED") or not _contains_text(app.get("choice_layer"), "DIAMONDS AVAILABLE:"):
		_fail("Unaffordable premium choices must show the balance shortfall and remain disabled before selection")
		return
	if app.get("choice_layer").get_child_count() == 0 or int(app.get("gems")) != premium_gems_before:
		_fail("Insufficient premium balance must preserve the choice sheet and never deduct diamonds")
		return
	var free_choice_button := _find_button(app.get("choice_layer"), "I don't know")
	if not is_instance_valid(free_choice_button):
		_fail("Eligible free choice button was not found")
		return
	var messages_before_choice := (app.get("chat_messages") as Array).size()
	free_choice_button.pressed.emit()
	await process_frame
	if (app.get("chat_messages") as Array).size() != messages_before_choice + 1:
		_fail("Selecting a free episode choice must append exactly one player message")
		return
	app.call("_open_response_choices")
	await process_frame
	if _contains_text(app.get("choice_layer"), "I don't know"):
		_fail("A previously submitted stable choice ID must not be offered again")
		return
	NightwireUIOverlays.close(app.get("choice_layer"))
	await create_timer(0.35).timeout

	# Exercise the premium-choice sheet against the real episode runtime, not
	# only the disconnected UI preview path.
	var fixture_file := FileAccess.open("res://tests/fixtures/episodes/episode_smoke/episode.json", FileAccess.READ)
	if fixture_file == null:
		_fail("Premium-choice UI integration fixture could not be opened.")
		return
	var fixture_parse := JSON.new()
	if fixture_parse.parse(fixture_file.get_as_text()) != OK or not fixture_parse.data is Dictionary:
		_fail("Premium-choice UI integration fixture is invalid JSON.")
		return
	fixture_file.close()
	var premium_episode: Dictionary = fixture_parse.data
	var premium_episode_conversations: Array = premium_episode.get("conversations", [])
	if premium_episode_conversations.is_empty():
		_fail("Premium-choice UI integration fixture has no conversation.")
		return
	premium_episode_conversations[0]["choice_prompts"] = [{
		"id": "ui_premium_prompt",
		"choices": [{
			"id": "ui_premium_choice",
			"text": "Reveal the hidden record",
			"cost_type": "premium",
			"currency_id": "gems",
			"price": 10,
			"condition": true
		}]
	}]
	premium_episode["conversations"] = premium_episode_conversations
	var premium_activation: Dictionary = app.get("episode_runtime").call("activate_episode", premium_episode)
	if str(premium_activation.get("status", "")) != "accepted":
		_fail("UI premium-choice fixture could not activate in the episode runtime.")
		return
	app.get("episode_runtime").get("player_state").call("add_currency", "gems", 12)
	app.get("episode_runtime").call("open_conversation", "intro_chat")
	await process_frame
	app.call("_open_response_choices")
	await process_frame
	var affordable_premium_button := _find_button(app.get("choice_layer"), "Reveal the hidden record")
	if not is_instance_valid(affordable_premium_button) or affordable_premium_button.disabled:
		_fail("An affordable episode premium choice must be selectable in the live UI.")
		return
	if not _contains_text(app.get("choice_layer"), "DIAMONDS AVAILABLE: 12"):
		_fail("Premium choice sheet did not display the live runtime diamond balance.")
		return
	affordable_premium_button.pressed.emit()
	await process_frame
	if app.get("episode_runtime").get("player_state").call("get_currency", "gems") != 2:
		_fail("Selecting an affordable premium choice did not deduct its configured diamond price.")
		return
	if not app.get("episode_runtime").get("player_state").call("has_episode_choice", "episode_smoke", "intro_chat", "ui_premium_prompt", "ui_premium_choice"):
		_fail("Premium choice UI did not commit the selected episode branch.")
		return
	var premium_ui_messages: Array = app.get("episode_runtime").get("runtime_state").get("conversation_overrides", {}).get("intro_chat", {}).get("messages", [])
	if premium_ui_messages.is_empty() or str(premium_ui_messages.back().get("choice_id", "")) != "ui_premium_choice":
		_fail("Premium choice UI did not append the selected response to the live conversation.")
		return
	# Let the choice-sheet close animation finish before opening the next
	# fixture. This prevents overlapping overlay tweens in headless CI.
	await create_timer(0.35).timeout
	app.get("episode_runtime").call("deactivate_episode")

	# Re-open the same fixture with a distinct premium branch and only nine gems.
	# The UI must block the purchase before any runtime transaction is attempted.
	premium_episode_conversations[0]["choice_prompts"] = [{
		"id": "ui_premium_insufficient_prompt",
		"choices": [{
			"id": "ui_premium_insufficient_choice",
			"text": "Unlock the sealed archive",
			"cost_type": "premium",
			"currency_id": "gems",
			"price": 10,
			"condition": true
		}]
	}]
	premium_episode["conversations"] = premium_episode_conversations
	var premium_player_state = app.get("episode_runtime").get("player_state")
	var current_gem_balance: int = int(premium_player_state.call("get_currency", "gems"))
	if current_gem_balance < 9:
		premium_player_state.call("add_currency", "gems", 9 - current_gem_balance)
	elif current_gem_balance > 9:
		premium_player_state.call("try_spend_currency", "gems", current_gem_balance - 9)
	if premium_player_state.call("get_currency", "gems") != 9:
		_fail("Insufficient-balance test could not establish an exact nine-diamond balance.")
		return
	var insufficient_activation: Dictionary = app.get("episode_runtime").call("activate_episode", premium_episode)
	if str(insufficient_activation.get("status", "")) != "accepted":
		_fail("Insufficient-balance premium fixture could not activate.")
		return
	app.get("episode_runtime").call("open_conversation", "intro_chat")
	await process_frame
	app.call("_open_response_choices")
	await process_frame
	var unaffordable_premium_button := _find_button(app.get("choice_layer"), "Unlock the sealed archive")
	if not is_instance_valid(unaffordable_premium_button) or not unaffordable_premium_button.disabled:
		_fail("A premium choice costing more than the live balance must be disabled.")
		return
	if not _contains_text(app.get("choice_layer"), "DIAMONDS AVAILABLE: 9"):
		_fail("Insufficient-balance premium sheet did not display the exact live balance.")
		return
	if app.get("episode_runtime").get("player_state").call("get_currency", "gems") != 9:
		_fail("Rendering an unaffordable premium choice changed the diamond balance.")
		return
	if app.get("episode_runtime").get("player_state").call("has_episode_choice", "episode_smoke", "intro_chat", "ui_premium_insufficient_prompt", "ui_premium_insufficient_choice"):
		_fail("An unaffordable premium choice must not commit its episode branch.")
		return
	app.get("episode_runtime").call("deactivate_episode")
	print("PREMIUM_CHOICE_LIVE_UI_TRANSACTION_OK")
	print("PREMIUM_CHOICE_INSUFFICIENT_BALANCE_GUARD_OK")

	# The achievements screen must expose a condition-ready reward and commit it
	# through the runtime, then render the durable claimed state after refresh.
	var achievement_runtime: NightwireEpisodeRuntime = app.get("episode_runtime")
	achievement_runtime.player_save_path = "user://ui_smoke/achievement_claims.json"
	var signal_zero_package: Dictionary = achievement_runtime.package_store.load_installed_episode("ep01_signal_zero")
	if str(signal_zero_package.get("status", "")) != "accepted":
		_fail("Signal Zero package could not be loaded for the achievement UI test.")
		return
	achievement_runtime.player_state.record_episode_event("ep01_signal_zero", "player_asks_evidence")
	var achievement_activation := achievement_runtime.activate_episode(signal_zero_package.get("episode", {}))
	if str(achievement_activation.get("status", "")) != "accepted":
		_fail("Signal Zero could not be activated for the achievement UI test.")
		return
	app.call("show_screen", "achievements")
	await process_frame
	var first_contact_status: Dictionary = achievement_runtime.get_achievement_status("first_contact")
	var first_contact_button := _find_button(app.get("root_layer"), "CLAIM REWARD")
	if not bool(first_contact_status.get("can_claim", false)) or not is_instance_valid(first_contact_button) or first_contact_button.disabled:
		_fail("A condition-complete achievement did not expose an enabled claim button.")
		return
	first_contact_button.pressed.emit()
	await process_frame
	if achievement_runtime.player_state.get_currency("coins") != 10 or not achievement_runtime.player_state.has_episode_event("ep01_signal_zero", "achievement:first_contact") or not _contains_text(app.get("root_layer"), "REWARD CLAIMED"):
		_fail("Achievement UI claim did not grant the reward and refresh to the claimed state.")
		return
	print("ACHIEVEMENT_UI_CLAIM_AND_REFRESH_OK")
	achievement_runtime.deactivate_episode()

	app.call("_open_drawer")
	await process_frame
	var drawer_layer := app.get("drawer_layer") as CanvasLayer
	if drawer_layer.get_child_count() != 2:
		_fail("Settings drawer did not open")
		return
	app.call("_close_drawer")
	await create_timer(0.35).timeout

	# Exercise compact, reference and tall portrait logical sizes, including the dialer.
	var window := app.get_window()
	var original_scale_size := window.content_scale_size
	var original_window_size := window.size
	app.call("configure_episode_features", {
		"puzzle": "unlocked", "webfox": "unlocked", "map": "unlocked",
		"gallery": "unlocked", "evidence": "unlocked", "character_profiles": "unlocked",
		"media_folders": "unlocked", "calls": "unlocked",
		"achievements": "unlocked", "stories": "unlocked"
	})
	app.set("active_attachment", {"filename": "responsive_test.bin", "category": "unknown", "asset": "", "transfer_event": {"status": "delivered"}})
	for layout_size in [Vector2i(320, 568), Vector2i(360, 640), Vector2i(360, 800), Vector2i(480, 1066), Vector2i(432, 960)]:
		window.size = layout_size
		window.content_scale_size = layout_size
		await process_frame
		await process_frame
		var expected_key_size: Vector2 = app.call("_responsive_dialer_key_size", Vector2(layout_size))
		if expected_key_size.x * 3.0 + 2.0 * 8.0 > float(layout_size.x) - 32.0 or expected_key_size.y < 40.0 or expected_key_size.y > 68.0:
			_fail("Responsive dialer key dimensions exceed compact viewport constraints at %s" % str(layout_size))
			return
		if layout_size == Vector2i(320, 568):
			var long_choice_list: Array[Dictionary] = []
			for choice_index in range(10):
				long_choice_list.append({"id": "choice_%d" % choice_index, "text": "Response option %d" % choice_index, "cost_type": "free"})
			NightwireUIOverlays.show_episode_choice_sheet(app.get("choice_layer"), long_choice_list, func(_choice: Dictionary): return true)
			await create_timer(0.35).timeout
			await process_frame
			var choice_layer := app.get("choice_layer") as CanvasLayer
			var choice_sheet := choice_layer.get_child(1) as Control
			var choice_margin := choice_sheet.get_child(0) as MarginContainer
			var choice_body := choice_margin.get_child(0) as VBoxContainer
			var choice_scroll := choice_body.get_child(1) as ScrollContainer
			var choice_viewport := app.get_viewport().get_visible_rect().size
			var sheet_rect := choice_sheet.get_global_rect()
			if choice_scroll.size.y <= 0.0 or sheet_rect.position.y < -2.0 or sheet_rect.end.y > choice_viewport.y + 2.0:
				_fail("Long episode choice sheet bounds invalid: scroll=%s sheet=%s viewport=%s" % [str(choice_scroll.size), str(sheet_rect), str(choice_viewport)])
				return
			if (choice_scroll.get_child(0) as VBoxContainer).get_child_count() != 10:
				_fail("Responsive choice sheet lost episode-authored options")
				return
			NightwireUIOverlays.close(choice_layer)
			await create_timer(0.35).timeout
		for layout_screen in ["splash", "title", "consent", "home", "chat", "profile", "customize", "apps", "settings", "shop", "call", "puzzle", "webfox", "map", "achievements", "story", "gallery", "character_profile", "media_folder", "attachment_viewer", "incoming_call", "active_call", "outgoing_call", "scripted_call", "voicemail"]:
			app.call("show_screen", layout_screen)
			await process_frame
			var viewport_size := app.get_viewport().get_visible_rect().size
			var layout_root := app.get("root_layer") as Control
			var page := layout_root.get_child(1) as Control
			if viewport_size.x <= 0.0 or viewport_size.y <= 0.0 or page.size.x <= 0.0 or page.size.y <= 0.0:
				_fail("Responsive layout produced an empty viewport or page at %s on %s" % [str(layout_size), layout_screen])
				return
			if page.size.x > viewport_size.x + 2.0 or page.size.y > viewport_size.y + 2.0:
				var child_metrics := PackedStringArray()
				for page_child in page.get_children():
					child_metrics.append("%s min=%s size=%s" % [page_child.name, str(page_child.get_combined_minimum_size()), str(page_child.size)])
				_fail("Screen root exceeded its viewport at %s on %s: page=%s viewport=%s min=%s children=%s" % [str(layout_size), layout_screen, str(page.size), str(viewport_size), str(page.get_combined_minimum_size()), "; ".join(child_metrics)])
				return
			if layout_screen == "call":
				var dialer_center := page.get_child(2) as CenterContainer
				var dialer_grid := dialer_center.get_child(0) as GridContainer
				for key_button in dialer_grid.get_children():
					var key_rect := (key_button as Control).get_global_rect()
					if key_rect.position.x < -2.0 or key_rect.end.x > viewport_size.x + 2.0:
						_fail("Dialer key extends beyond the viewport at %s" % str(layout_size))
						return
	window.content_scale_size = original_scale_size
	window.size = original_window_size
	await process_frame
	print("RESPONSIVE_PORTRAIT_LAYOUT_SMOKE_OK")

	# Stop test-owned timers and tweens before releasing the scene. SceneTreeTimer
	# instances cannot be cancelled, so the watchdog is a normal owned Timer node.
	watchdog.stop()
	watchdog.queue_free()
	for tween in get_processed_tweens():
		tween.kill()
	# The test owns this instance and can free it immediately.
	app.free()
	app = null
	packed = null
	await process_frame
	print("NIGHTWIRE_UI_SMOKE_TEST: PASS")
	quit(0)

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

var coins := 0
var gems := 0
var current_screen := "splash"
var root_layer: Control
var active_page: Control
var toast_layer: CanvasLayer
var drawer_layer: CanvasLayer
var modal_layer: CanvasLayer
var notification_layer: CanvasLayer
var choice_layer: CanvasLayer
var notification_shown := false
var typing_preview_active := false
var transition_busy := false
var spinner_tween: Tween
var splash_timer: Timer
var shop_more_expanded := false
var map_zoom_level := 1.0
var map_saved_places: Array[String] = []
var selected_map_location_id := ""
var map_user_ratings: Dictionary = {}
var last_map_share_payload := ""
var webfox_last_query := ""
var webfox_search_status := "idle"
var call_number: LineEdit
var call_status := "READY"
var active_call_number := ""
var active_call_avatar_path := ""
var active_call_seconds := 0
var active_call_duration := 40
var outgoing_call_mode := "unavailable"
var outgoing_call_ring_duration := 18
var voicemail_audio_path := ""
var scripted_call_audio_path := ""
var scripted_call_transcript := ""
var voicemail_message := "This person is not available at the moment. Please leave a voicemail."
var outgoing_call_token := 0
var voicemail_player: AudioStreamPlayer
var chat_new_messages_start := -1
var message_input: LineEdit
var chat_scroll: ScrollContainer
var chat_messages: Array[Dictionary] = []
var active_conversation: Dictionary = {}
var submitted_choice_ids: Dictionary = {}
var choice_submission_pending := false
var customize_tab := "BIO"
var selected_avatar := 0
var selected_frame := 0
var selected_background := 0
var achievement_notifications_enabled := false
var subtitles_enabled := false
var profile_bio := {
	"status": "",
	"relationship": "",
	"meet_me": "",
	"social": "",
	"zodiac": ""
}
var player_profile_data: Dictionary = {
	"name": "Player",
	"identifier": "",
	"awards": "",
	"fields": [],
	"progress": []
}
var profile_scroll: ScrollContainer
var player_name_input: LineEdit
var consent_decided := false
var consent_config := ConfigFile.new()
var feature_state: NightwireUIFeatureState
var episode_runtime: NightwireEpisodeRuntime
var analytics_allowed := false
var active_character_profile: Dictionary = {
	"name": "",
	"identifier": "",
	"verified": false,
	"subtitle": "",
	"fields": [],
	"media_enabled": false,
	"media_count": 0,
	"media_preview": []
}
var active_media_folder: Dictionary = {"title": "Shared media", "items": []}
var active_attachment: Dictionary = {}
var attachment_return_screen: String = "chat"
var attachment_audio_player: AudioStreamPlayer
var attachment_video_player: VideoStreamPlayer
var episode_banner_data: Dictionary = {}
var episode_stories: Array[Dictionary] = []
var messenger_conversations: Array[Dictionary] = []
var episode_messenger_conversations: Array[Dictionary] = []
var world_characters: Array[Dictionary] = []
var world_groups: Array[Dictionary] = []
var world_generated_conversation_ids: Array[String] = []
var revealed_hacker_conversations: Array[Dictionary] = []
var active_story: Dictionary = {}
var ui_feature_content: Dictionary = {}
var file_sharing_capabilities: Dictionary = {}
var episode_file_catalogue: Array[Dictionary] = []
var file_transfer_events: Array[Dictionary] = []
var typing_capabilities: Dictionary = {}
var active_typing_participants: Dictionary = {}
var typing_event_tokens: Dictionary = {}
var call_capabilities: Dictionary = {}
var episode_call_contacts: Array[Dictionary] = []

func _ready() -> void:
	get_tree().root.theme = NightwireUITheme.build_theme()
	feature_state = NightwireUIFeatureState.new()
	feature_state.configure_episode({})
	# Restore player preferences and identity across launches.
	var consent_error := consent_config.load("user://nightwire_settings.cfg")
	if consent_error == OK:
		consent_decided = consent_config.get_value("privacy", "analytics_decided", false)
		analytics_allowed = consent_config.get_value("privacy", "analytics_allowed", false)
		profile_bio = _normalize_profile_bio(consent_config.get_value("profile", "bio", profile_bio))
		player_profile_data["name"] = str(consent_config.get_value("profile", "display_name", player_profile_data.get("name", "Player")))
		selected_avatar = int(consent_config.get_value("profile", "avatar", 0))
		selected_frame = int(consent_config.get_value("profile", "frame", 0))
		selected_background = int(consent_config.get_value("profile", "background", 0))
		achievement_notifications_enabled = bool(consent_config.get_value("profile", "achievement_notifications", false))
		subtitles_enabled = bool(consent_config.get_value("profile", "subtitles_enabled", false))
	episode_runtime = NightwireEpisodeRuntime.new()
	episode_runtime.name = "EpisodeRuntime"
	add_child(episode_runtime)
	episode_runtime.attach_ui(self)
	episode_runtime.notification_requested.connect(_on_runtime_notification_requested)
	episode_runtime.player_state_committed.connect(_on_runtime_player_state_committed)
	episode_runtime.call_state_changed.connect(_on_runtime_call_state_changed)
	episode_runtime.file_transfer_updated.connect(_on_runtime_file_transfer_updated)
	episode_runtime.file_transfer_created.connect(_on_runtime_file_transfer_created)
	var saved_player_state := episode_runtime.load_player()
	if str(saved_player_state.get("status", "")) == "accepted":
		var saved_data: Dictionary = episode_runtime.player_state.snapshot()
		player_profile_data["name"] = str(saved_data.get("display_name", "Player"))
		var saved_profile: Dictionary = saved_data.get("profile", {})
		_sync_player_state_snapshot(saved_data, false)
		profile_bio = saved_profile.get("bio", profile_bio)
		selected_avatar = int(saved_profile.get("avatar_id", selected_avatar))
		selected_frame = int(saved_profile.get("frame_id", selected_frame))
		selected_background = int(saved_profile.get("background_id", selected_background))
		var saved_preferences: Dictionary = saved_data.get("preferences", {})
		subtitles_enabled = bool(saved_preferences.get("subtitles", subtitles_enabled))
		achievement_notifications_enabled = bool(saved_preferences.get("notifications", achievement_notifications_enabled))
		consent_decided = bool(saved_preferences.get("analytics_consent_decided", consent_decided))
		analytics_allowed = bool(saved_preferences.get("analytics_allowed", analytics_allowed))
	else:
		_seed_engine_player_state()
	get_window().content_scale_size = Vector2i(480, 1066)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	_build_layers()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	splash_timer = Timer.new()
	splash_timer.name = "SplashTimer"
	splash_timer.one_shot = true
	add_child(splash_timer)
	splash_timer.timeout.connect(_on_splash_timer_timeout)
	show_screen("splash")
	splash_timer.start(2.0)

func _on_splash_timer_timeout() -> void:
	if current_screen == "splash":
		show_screen("title")

func _seed_engine_player_state() -> void:
	if not is_instance_valid(episode_runtime):
		return
	var state := episode_runtime.player_state
	state.set_display_name(str(player_profile_data.get("name", "Player")))
	state.set_profile_value("bio", profile_bio)
	state.set_profile_value("avatar_id", selected_avatar)
	state.set_profile_value("frame_id", selected_frame)
	state.set_profile_value("background_id", selected_background)
	state.set_preference("subtitles", subtitles_enabled)
	state.set_preference("notifications", achievement_notifications_enabled)
	state.set_preference("analytics_consent_decided", consent_decided)
	state.set_preference("analytics_allowed", analytics_allowed)
	episode_runtime.save_player()
	_sync_player_state_snapshot(state.snapshot(), false)

func _on_runtime_player_state_committed(player_data: Dictionary) -> void:
	_sync_player_state_snapshot(player_data, true)

func _sync_player_state_snapshot(player_data: Dictionary, refresh_visible_hud: bool) -> void:
	var currencies: Dictionary = player_data.get("currencies", {})
	coins = int(currencies.get("coins", 0))
	gems = int(currencies.get("gems", 0))
	player_profile_data["name"] = str(player_data.get("display_name", "Player"))
	var profile: Dictionary = player_data.get("profile", {})
	player_profile_data["identifier"] = str(profile.get("identifier", ""))
	profile_bio = _normalize_profile_bio(profile.get("bio", profile_bio))
	if refresh_visible_hud and current_screen in ["home", "character_profile", "puzzle", "achievements", "shop", "profile", "customize"]:
		show_screen(current_screen)

func request_engine_command(command_type: String, payload: Dictionary = {}) -> Dictionary:
	if not is_instance_valid(episode_runtime):
		return {"status": "rejected", "code": "runtime_unavailable", "message": "Episode runtime is unavailable."}
	return episode_runtime.submit_command(episode_runtime.make_command(command_type, payload))

func activate_installed_episode(episode_id: String) -> Dictionary:
	if not is_instance_valid(episode_runtime):
		return {"status": "rejected", "code": "runtime_unavailable", "message": "Episode runtime is unavailable."}
	return episode_runtime.activate_installed_episode(episode_id)

## The title-screen entry point loads the bundled first episode, then enters its messenger.
func _begin_signal_zero() -> void:
	if not is_instance_valid(episode_runtime):
		_show_info_dialog("EPISODE UNAVAILABLE", "The episode runtime could not be started.")
		return
	if episode_runtime.active_episode_id == "ep01_signal_zero":
		_transition_to("home")
		return
	var package_result := episode_runtime.package_store.load_installed_episode("ep01_signal_zero")
	if str(package_result.get("status", "")) != "accepted":
		_show_info_dialog("EPISODE UNAVAILABLE", "Signal Zero could not be loaded. Please restart the game and try again.")
		return
	var activation := episode_runtime.activate_episode(package_result.get("episode", {}))
	if str(activation.get("status", "")) != "accepted":
		_show_info_dialog("EPISODE UNAVAILABLE", "Signal Zero failed validation and could not be started.")
		return
	_transition_to("home")

func _on_runtime_notification_requested(data: Dictionary) -> void:
	var notification := data.duplicate(true)
	NightwireUIOverlays.show_push_notification(
		notification_layer,
		str(notification.get("title", "NIGHTWIRE")),
		str(notification.get("body", notification.get("text", ""))),
		func(): _open_episode_notification(notification)
	)

func _open_episode_notification(notification: Dictionary) -> void:
	for child in notification_layer.get_children():
		child.queue_free()
	var conversation_id := str(notification.get("conversation_id", "")).strip_edges()
	if conversation_id.is_empty() or not is_instance_valid(episode_runtime):
		return
	var result := episode_runtime.open_conversation(conversation_id)
	if str(result.get("status", "")) != "accepted":
		push_warning("Episode notification could not open conversation " + conversation_id + ": " + str(result.get("message", result.get("code", "unknown error"))))

func _on_runtime_file_transfer_created(transfer_data: Dictionary) -> void:
	if not bool(transfer_data.get("visible_to_player", false)):
		return
	var event_id := str(transfer_data.get("event_id", ""))
	var operation_id := str(transfer_data.get("operation_id", ""))
	var file_id := str(transfer_data.get("file_id", ""))
	var conversation_id := str(transfer_data.get("conversation_id", ""))
	for index in range(file_transfer_events.size()):
		var event_data: Dictionary = file_transfer_events[index]
		if str(event_data.get("id", "")) == event_id:
			event_data["status"] = "pending"
			event_data["operation_id"] = operation_id
			file_transfer_events[index] = event_data
	var file_title := file_id
	for file_value in episode_file_catalogue:
		if str(file_value.get("id", "")) == file_id:
			file_title = str(file_value.get("name", file_value.get("title", file_id)))
			break
	if str(active_conversation.get("id", "")) == conversation_id:
		chat_messages.append({
			"type": "attachment",
			"transfer_event_id": event_id,
			"transfer_operation_id": operation_id,
			"file_id": file_id,
			"sender_id": str(transfer_data.get("sender_id", "")),
			"recipient_id": str(transfer_data.get("recipient_id", "")),
			"incoming": true,
			"transfer_status": "pending",
			"timestamp": _current_timestamp()
		})
		show_screen("chat")
	else:
		NightwireUIOverlays.show_push_notification(notification_layer, "FILE RECEIVED", file_title, func():
			_toast("Open the relevant conversation to view the attachment.")
		)

func _on_runtime_file_transfer_updated(transfer_id: String, status: String, details: Dictionary) -> void:
	for index in range(file_transfer_events.size()):
		var event_data: Dictionary = file_transfer_events[index]
		if str(event_data.get("operation_id", "")) == transfer_id:
			event_data["status"] = status
			for key in details.keys():
				event_data[key] = details[key]
			file_transfer_events[index] = event_data
	for index in range(chat_messages.size()):
		var message: Dictionary = chat_messages[index]
		if str(message.get("transfer_operation_id", "")) == transfer_id:
			message["transfer_status"] = status
			chat_messages[index] = message
	if current_screen == "chat":
		show_screen("chat")

func _on_runtime_call_state_changed(state: String, call_data: Dictionary) -> void:
	match state:
		"outgoing_ringing":
			present_player_call(
				str(call_data.get("number", "")),
				str(call_data.get("response_mode", "unavailable")),
				int(call_data.get("ring_duration_seconds", 18)),
				str(call_data.get("avatar_asset", "")),
				str(call_data.get("voicemail_asset", "")),
				str(call_data.get("announcement", "")),
				str(call_data.get("transcript", "")),
				str(call_data.get("scripted_audio_asset", ""))
			)
		"incoming_ringing":
			present_incoming_call(
				str(call_data.get("number", "")),
				int(call_data.get("duration_seconds", 40)),
				str(call_data.get("avatar_asset", "")),
				str(call_data.get("character_id", ""))
			)
		"voicemail":
			show_screen("voicemail")
			_play_voicemail_audio()
		"scripted_answer":
			var scripted_stream: AudioStream = null
			if not scripted_call_audio_path.is_empty() and ResourceLoader.exists(scripted_call_audio_path):
				scripted_stream = load(scripted_call_audio_path) as AudioStream
			if scripted_stream == null:
				push_warning("Scripted call answer has no valid voice asset; keeping the call in the non-connected Calling state.")
				return
			show_screen("scripted_call")
			_play_scripted_call_audio(scripted_stream, outgoing_call_token)
		"connected":
			active_call_seconds = 0
			show_screen("active_call")
		"declined", "missed", "ended", "interrupted", "no_answer":
			if str(call_data.get("previous_state", "")) == "connected":
				_finish_episode_call_ui()
			else:
				_hang_up_outgoing_call_ui()
		"character_to_character_activity":
			present_character_to_character_call(call_data)

## Episode data configures feature states; screens query this before rendering entry points.
func configure_episode_features(feature_states: Dictionary) -> void:
	if feature_state == null:
		feature_state = NightwireUIFeatureState.new()
	feature_state.configure_episode(feature_states)

func is_ui_feature_visible(feature_id: String, show_locked_tile: bool = false) -> bool:
	if feature_state == null:
		return false
	return feature_state.is_feature_visible(feature_id, show_locked_tile)

## Episode data can replace every character field and media item without changing the renderer.
func configure_episode_map_state(map_state: Dictionary) -> void:
	map_saved_places.clear()
	for place_id in map_state.get("saved_places", []):
		map_saved_places.append(str(place_id))
	map_user_ratings = map_state.get("ratings", {}).duplicate(true)

func configure_player_profile(profile_data: Dictionary) -> void:
	player_profile_data = profile_data.duplicate(true)
	# Durable player state always wins over episode defaults.
	if is_instance_valid(episode_runtime):
		player_profile_data["name"] = str(episode_runtime.player_state.get_value("display_name", "Player"))
	elif consent_config.has_section_key("profile", "display_name"):
		player_profile_data["name"] = str(consent_config.get_value("profile", "display_name", "Player"))
	elif str(player_profile_data.get("name", "")).strip_edges().is_empty():
		player_profile_data["name"] = "Player"

func configure_conversation(conversation_data: Dictionary) -> void:
	_clear_all_episode_typing_events()
	choice_submission_pending = false
	active_conversation = conversation_data.duplicate(true)
	chat_messages.clear()
	for message_value in active_conversation.get("messages", []):
		if not message_value is Dictionary:
			continue
		var normalized_message: Dictionary = message_value.duplicate(true)
		# Episode-authored messages use sender IDs; legacy/local messages may only
		# carry the explicit incoming flag. Normalize once for every renderer.
		if normalized_message.has("sender_id"):
			normalized_message["incoming"] = str(normalized_message.get("sender_id", "")) != "player"
		chat_messages.append(normalized_message)
	chat_new_messages_start = int(active_conversation.get("new_messages_start", -1))

func configure_character_profile(profile_data: Dictionary) -> void:
	active_character_profile = profile_data.duplicate(true)

func configure_character_media_folder(folder_data: Dictionary) -> void:
	active_media_folder = folder_data.duplicate(true)

## Optional episode banner and story rail. Empty data means no UI entry point.
func configure_messenger_content(banner_data: Dictionary, stories_data: Array, conversations_data: Array = []) -> void:
	episode_banner_data = banner_data.duplicate(true)
	episode_stories.clear()
	messenger_conversations.clear()
	episode_messenger_conversations.clear()
	revealed_hacker_conversations.clear()
	for story_value in stories_data:
		if story_value is Dictionary:
			episode_stories.append(story_value.duplicate(true))
	for conversation_value in conversations_data:
		if conversation_value is Dictionary:
			var conversation_copy: Dictionary = conversation_value.duplicate(true)
			messenger_conversations.append(conversation_copy)
			episode_messenger_conversations.append(conversation_copy.duplicate(true))


## Episode-authored characters and groups become reusable messenger entries.
func configure_world_state(characters_data: Array, groups_data: Array) -> void:
	messenger_conversations.clear()
	for base_conversation in episode_messenger_conversations:
		messenger_conversations.append(base_conversation.duplicate(true))
	world_characters.clear()
	world_groups.clear()
	world_generated_conversation_ids.clear()
	for character_value in characters_data:
		if character_value is Dictionary:
			world_characters.append(character_value.duplicate(true))
	for group_value in groups_data:
		if group_value is Dictionary:
			world_groups.append(group_value.duplicate(true))
	for character in world_characters:
		if not bool(character.get("contact_visible", false)):
			continue
		var conversation_id := str(character.get("conversation_id", "dm_" + str(character.get("id", ""))))
		if conversation_id.is_empty():
			continue
		_add_world_messenger_entry({
			"id": conversation_id,
			"type": "direct",
			"name": str(character.get("name", "Unknown contact")),
			"identifier": str(character.get("identifier", "")),
			"status": str(character.get("status", "offline")),
			"avatar_asset": str(character.get("avatar_asset", "")),
			"participants": ["player", str(character.get("id", ""))],
			"messages": [],
			"preview": str(character.get("last_message_preview", ""))
		})
	for group in world_groups:
		if not bool(group.get("visible_in_messenger", true)):
			continue
		var group_conversation_id := str(group.get("conversation_id", "group_" + str(group.get("id", ""))))
		if group_conversation_id.is_empty():
			continue
		var members: Array = group.get("members", []).duplicate(true)
		_add_world_messenger_entry({
			"id": group_conversation_id,
			"type": "group",
			"group": true,
			"name": str(group.get("name", "Group chat")),
			"participants": members,
			"participant_summary": str(group.get("participant_summary", "%d members" % members.size())),
			"messages": [],
			"preview": str(group.get("last_message_preview", ""))
		})
	for revealed_conversation in revealed_hacker_conversations:
		_add_world_messenger_entry(revealed_conversation)
	if current_screen == "home":
		show_screen("home")

func _add_world_messenger_entry(conversation: Dictionary) -> void:
	var conversation_id := str(conversation.get("id", ""))
	for index in range(messenger_conversations.size()):
		if str(messenger_conversations[index].get("id", "")) == conversation_id:
			messenger_conversations[index] = conversation.duplicate(true)
			return
	messenger_conversations.append(conversation.duplicate(true))
	world_generated_conversation_ids.append(conversation_id)

func on_world_changed(_change_type: String, _entity_id: String, _data: Dictionary) -> void:
	if is_instance_valid(episode_runtime):
		configure_world_state(episode_runtime.world_director.get_characters(), episode_runtime.world_director.get_groups())

func present_hacker_intelligence(data: Dictionary) -> void:
	var conversation_id := str(data.get("delivery_conversation_id", ""))
	if conversation_id.is_empty():
		return
	var hacker_name := "UNKNOWN"
	for character in world_characters:
		if str(character.get("id", "")) == str(data.get("actor_id", "")):
			hacker_name = str(character.get("name", "UNKNOWN"))
			break
	var found := false
	for index in range(messenger_conversations.size()):
		if str(messenger_conversations[index].get("id", "")) == conversation_id:
			messenger_conversations[index]["preview"] = "New intelligence received"
			messenger_conversations[index]["unread"] = true
			found = true
			break
	if not found:
		var revealed_contact := {
			"id": conversation_id,
			"type": "direct",
			"name": hacker_name,
			"status": "online",
			"participants": ["player", str(data.get("actor_id", ""))],
			"messages": [],
			"preview": "New intelligence received",
			"unread": true
		}
		revealed_hacker_conversations.append(revealed_contact.duplicate(true))
		_add_world_messenger_entry(revealed_contact)
	if current_screen == "chat" and str(active_conversation.get("id", "")) == conversation_id and is_instance_valid(episode_runtime):
		episode_runtime.open_conversation(conversation_id)
	else:
		_toast(hacker_name + " sent you new intelligence.")
		if current_screen == "home":
			show_screen("home")

## Typing is event-driven. A player message never starts typing by itself.
func configure_typing_capabilities(capabilities: Dictionary) -> void:
	typing_capabilities = capabilities.duplicate(true)
	_clear_all_episode_typing_events()

func _typing_is_allowed(participant_id: String, conversation_id: String) -> bool:
	var capability: Variant = typing_capabilities.get(participant_id, false)
	if capability is Dictionary:
		return bool(capability.get(conversation_id, false))
	return bool(capability)

func present_episode_typing_event(event_data: Dictionary) -> void:
	var participant_id := str(event_data.get("participant_id", ""))
	var conversation_id := str(event_data.get("conversation_id", ""))
	if participant_id.is_empty() or conversation_id.is_empty():
		return
	if conversation_id != str(active_conversation.get("id", "")):
		return
	if not _typing_is_allowed(participant_id, conversation_id) or not bool(event_data.get("active", false)):
		return
	var token := int(typing_event_tokens.get(participant_id, 0)) + 1
	typing_event_tokens[participant_id] = token
	var delay_seconds := maxf(0.0, float(event_data.get("delay_seconds", 0.0)))
	if delay_seconds > 0.0:
		await get_tree().create_timer(delay_seconds).timeout
	if int(typing_event_tokens.get(participant_id, -1)) != token:
		return
	if conversation_id != str(active_conversation.get("id", "")):
		return
	active_typing_participants[participant_id] = str(event_data.get("participant_name", participant_id))
	if current_screen == "chat":
		show_screen("chat")
	var duration_seconds := maxf(0.0, float(event_data.get("duration_seconds", 0.0)))
	if duration_seconds > 0.0:
		await get_tree().create_timer(duration_seconds).timeout
		if int(typing_event_tokens.get(participant_id, -1)) == token:
			active_typing_participants.erase(participant_id)
			if current_screen == "chat":
				show_screen("chat")

func stop_episode_typing_event(participant_id: String) -> void:
	typing_event_tokens[participant_id] = int(typing_event_tokens.get(participant_id, 0)) + 1
	active_typing_participants.erase(participant_id)
	if current_screen == "chat":
		show_screen("chat")

func _clear_all_episode_typing_events() -> void:
	for participant_id in typing_event_tokens.keys():
		typing_event_tokens[participant_id] = int(typing_event_tokens.get(participant_id, 0)) + 1
	active_typing_participants.clear()
	typing_preview_active = false

## Episode-authored call permissions and contact directory. Missing permissions deny calls.
func configure_call_system(capabilities: Dictionary, contacts: Array) -> void:
	call_capabilities = capabilities.duplicate(true)
	episode_call_contacts.clear()
	for contact_value in contacts:
		if contact_value is Dictionary:
			episode_call_contacts.append(contact_value.duplicate(true))

func _find_episode_call_contact(number: String = "", conversation_id: String = "") -> Dictionary:
	if not bool(call_capabilities.get("player_to_character", false)):
		return {}
	for contact in episode_call_contacts:
		if not bool(contact.get("enabled", false)) or not bool(contact.get("condition_met", false)):
			continue
		if not bool(contact.get("available", false)):
			continue
		if str(contact.get("direction", "player_to_character")) != "player_to_character":
			continue
		if not number.is_empty() and str(contact.get("number", "")) != number:
			continue
		if not conversation_id.is_empty() and str(contact.get("conversation_id", "")) != conversation_id:
			continue
		return contact.duplicate(true)
	return {}

func _start_configured_player_call(contact: Dictionary) -> void:
	if contact.is_empty():
		_toast("This contact is not available for calls.")
		return
	if is_instance_valid(episode_runtime) and not episode_runtime.active_episode_id.is_empty():
		var result := request_engine_command("call.request", {"contact_id": str(contact.get("id", ""))})
		if str(result.get("status", "")) == "rejected":
			_toast(str(result.get("message", "Call request was rejected.")))
		return
	present_player_call(
		str(contact.get("number", "")),
		str(contact.get("response_mode", "unavailable")),
		int(contact.get("ring_duration_seconds", 18)),
		str(contact.get("avatar_asset", "")),
		str(contact.get("voicemail_asset", "")),
		str(contact.get("announcement", "")),
		str(contact.get("transcript", "")),
		str(contact.get("scripted_audio_asset", ""))
	)

## A character-to-character call can be recorded independently of the open conversation.
## It is only surfaced to the player when the episode explicitly marks it visible.
func present_character_to_character_call(event_data: Dictionary) -> void:
	if not bool(call_capabilities.get("character_to_character", false)):
		return
	if not bool(event_data.get("condition_met", false)) or not bool(event_data.get("visible_to_player", false)):
		return
	var summary := str(event_data.get("summary", "A character-to-character call took place."))
	NightwireUIOverlays.show_push_notification(notification_layer, "NIGHTWIRE  •  CALL ACTIVITY", summary, func():
		var target_conversation_id := str(event_data.get("conversation_id", ""))
		for conversation in messenger_conversations:
			if str(conversation.get("id", "")) == target_conversation_id:
				configure_conversation(conversation)
				show_screen("chat")
				return
		_toast("Call activity recorded.")
	)

## Episode-authored file catalogue, transfer events and directional permissions.
## All permissions default to denied. Events must explicitly be eligible and visible.
func configure_file_sharing(capabilities: Dictionary, catalogue: Array, transfer_events: Array) -> void:
	file_sharing_capabilities = capabilities.duplicate(true)
	episode_file_catalogue.clear()
	file_transfer_events.clear()
	for file_value in catalogue:
		if file_value is Dictionary:
			episode_file_catalogue.append(file_value.duplicate(true))
	for event_value in transfer_events:
		if event_value is Dictionary:
			file_transfer_events.append(event_value.duplicate(true))

## Feature screen fixtures/data can be swapped without changing screen layouts.
func configure_ui_feature_content(content: Dictionary) -> void:
	ui_feature_content = content.duplicate(true)

func _add_episode_banner(parent: VBoxContainer) -> void:
	if episode_banner_data.is_empty():
		return
	var banner_text := str(episode_banner_data.get("text", "")).strip_edges()
	if banner_text.is_empty():
		return
	var banner := _panel(CREAM, 16)
	banner.custom_minimum_size.y = 64
	var banner_box := _padded_box(banner, 12, 8, 12, 8)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	banner_box.add_child(row)
	var message := _label(banner_text, 14, Color("#6E4C2A"), true)
	message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(message)
	var help := _button("?", Color("#3975A5"), func():
		_show_info_dialog(str(episode_banner_data.get("title", "EPISODE")), str(episode_banner_data.get("description", "Episode information.")))
	)
	help.custom_minimum_size = Vector2(44, 44)
	row.add_child(help)
	parent.add_child(banner)

func _save_profile_preferences() -> bool:
	if not is_instance_valid(episode_runtime):
		return false
	var result := request_engine_command("profile.customize", {
		"bio": profile_bio.duplicate(true),
		"avatar_id": selected_avatar,
		"frame_id": selected_frame,
		"background_id": selected_background,
		"preferences": {
			"notifications": achievement_notifications_enabled,
			"subtitles": subtitles_enabled,
			"analytics_consent_decided": consent_decided,
			"analytics_allowed": analytics_allowed
		}
	})
	if str(result.get("status", "")) != "accepted":
		_restore_profile_preferences_from_player_state()
		push_warning("NIGHTWIRE: Profile preferences were not committed: %s" % str(result.get("message", "Save failed.")))
		return false
	# ConfigFile is a compatibility mirror only. PlayerState remains authoritative.
	consent_config.set_value("profile", "display_name", str(player_profile_data.get("name", "Player")))
	consent_config.set_value("profile", "bio", profile_bio)
	consent_config.set_value("profile", "avatar", selected_avatar)
	consent_config.set_value("profile", "frame", selected_frame)
	consent_config.set_value("profile", "background", selected_background)
	consent_config.set_value("profile", "achievement_notifications", achievement_notifications_enabled)
	consent_config.set_value("profile", "subtitles_enabled", subtitles_enabled)
	var save_error := consent_config.save("user://nightwire_settings.cfg")
	if save_error != OK:
		push_warning("NIGHTWIRE: Could not update the compatibility preferences mirror. Error: %s" % save_error)
	return true

func _restore_profile_preferences_from_player_state() -> void:
	if not is_instance_valid(episode_runtime):
		return
	var saved_data: Dictionary = episode_runtime.player_state.snapshot()
	_sync_player_state_snapshot(saved_data, false)
	var saved_profile: Dictionary = saved_data.get("profile", {})
	selected_avatar = int(saved_profile.get("avatar_id", 0))
	selected_frame = int(saved_profile.get("frame_id", 0))
	selected_background = int(saved_profile.get("background_id", 0))
	var saved_preferences: Dictionary = saved_data.get("preferences", {})
	achievement_notifications_enabled = bool(saved_preferences.get("notifications", false))
	subtitles_enabled = bool(saved_preferences.get("subtitles", false))
	consent_decided = bool(saved_preferences.get("analytics_consent_decided", consent_decided))
	analytics_allowed = bool(saved_preferences.get("analytics_allowed", analytics_allowed))

func _normalize_profile_bio(raw_value: Variant) -> Dictionary:
	var normalized: Dictionary = {}
	if not raw_value is Dictionary:
		return normalized
	for raw_key in raw_value:
		if not raw_key is String:
			continue
		var key := str(raw_key).strip_edges()
		if key.is_empty() or key.length() > 48:
			continue
		var raw_entry: Variant = raw_value[raw_key]
		if not raw_entry is String:
			continue
		var value := str(raw_entry).strip_edges()
		var max_length := 160
		if key == "own_panel_title":
			max_length = 32
		elif key == "own_panel_content":
			max_length = 280
		normalized[key] = value.substr(0, max_length)
	return normalized

func _transition_to(screen_name: String) -> void:
	if transition_busy:
		return
	transition_busy = true
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	root_layer.add_child(fade)
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.25)
	await tween.finished
	show_screen(screen_name)
	var reveal := ColorRect.new()
	reveal.color = Color(0, 0, 0, 1)
	reveal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reveal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_layer.add_child(reveal)
	var reveal_tween := create_tween()
	reveal_tween.tween_property(reveal, "color:a", 0.0, 0.35)
	await reveal_tween.finished
	transition_busy = false
	reveal.queue_free()

func _save_consent(allowed: bool) -> void:
	consent_decided = true
	analytics_allowed = allowed
	if not _save_profile_preferences():
		push_warning("NIGHTWIRE: Analytics consent was not committed to player state.")
		return
	consent_config.set_value("privacy", "analytics_decided", true)
	consent_config.set_value("privacy", "analytics_allowed", allowed)
	var save_error := consent_config.save("user://nightwire_settings.cfg")
	if save_error != OK:
		push_warning("NIGHTWIRE: Could not update the analytics consent compatibility mirror. Error: %s" % save_error)

func _add_fullscreen_asset(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var texture := load(path) as Texture2D
	if texture == null:
		return
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_layer.add_child(image)
	root_layer.move_child(image, 1)

func _avatar_art(size: float = 56.0) -> TextureRect:
	var avatar := TextureRect.new()
	avatar.texture = load(str(NightwireUICatalog.BRAND_ASSETS["avatar_fallback"])) as Texture2D
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	avatar.custom_minimum_size = Vector2(size, size)
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return avatar

func _player_avatar_art(size: float = 56.0) -> TextureRect:
	var avatar := _avatar_art(size)
	var items := NightwireUICatalog.get_items("AVATAR")
	if selected_avatar >= 0 and selected_avatar < items.size():
		var asset_path := str(items[selected_avatar].get("asset", ""))
		if not asset_path.is_empty() and ResourceLoader.exists(asset_path):
			avatar.texture = load(asset_path) as Texture2D
	return avatar

func _selected_profile_background_path() -> String:
	var items := NightwireUICatalog.get_items("BACKGROUND")
	if selected_background >= 0 and selected_background < items.size():
		var asset_path := str(items[selected_background].get("asset", ""))
		if not asset_path.is_empty() and ResourceLoader.exists(asset_path):
			return asset_path
	return str(NightwireUICatalog.BRAND_ASSETS["profile_background"])

func _screen_background(screen_name: String) -> Color:
	match screen_name:
		"home", "call":
			return Color("#F2F3F6")
		"incoming_call", "active_call", "outgoing_call", "scripted_call", "voicemail":
			return Color("#1A1E2E")
		"chat":
			return CHAT_BG
		"splash", "title":
			return Color.BLACK
		"shop":
			return Color("#21113A")
		_:
			return BG

func _stop_call_audio() -> void:
	if is_instance_valid(voicemail_player):
		voicemail_player.stop()
		voicemail_player.queue_free()
		voicemail_player = null

func _build_layers() -> void:
	root_layer = Control.new()
	root_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root_layer)
	drawer_layer = CanvasLayer.new()
	drawer_layer.layer = 15
	add_child(drawer_layer)
	notification_layer = CanvasLayer.new()
	notification_layer.layer = 18
	add_child(notification_layer)
	choice_layer = CanvasLayer.new()
	choice_layer.layer = 19
	add_child(choice_layer)
	toast_layer = CanvasLayer.new()
	toast_layer.layer = 20
	add_child(toast_layer)
	modal_layer = CanvasLayer.new()
	modal_layer.layer = 21
	add_child(modal_layer)


func _responsive_scale() -> float:
	return _responsive_scale_for(get_viewport_rect().size)


func _responsive_scale_for(viewport_size: Vector2) -> float:
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return 1.0
	# Scale shared spacing against the tighter axis so compact devices
	# never enlarge controls beyond the available design space.
	var width_scale := viewport_size.x / 480.0
	var height_scale := viewport_size.y / 1066.0
	return clampf(minf(width_scale, height_scale), 0.80, 1.15)


func _responsive_dialer_key_size(viewport_size: Vector2) -> Vector2:
	# Reserve horizontal room for the page safe area and keypad gaps. On
	# short phones, shrink key height before the keypad pushes the nav off-screen.
	var key_width := clampf((viewport_size.x - 64.0) / 3.0, 56.0, 92.0)
	var key_height := clampf((viewport_size.y - 392.0) / 4.0, 40.0, 68.0)
	return Vector2(key_width, key_height)


func _apply_safe_area(target: Control) -> void:
	if not is_instance_valid(target):
		return
	var viewport_size := get_viewport_rect().size
	var display_size := DisplayServer.screen_get_size()
	var safe_area := DisplayServer.get_display_safe_area()
	if display_size.x <= 0 or display_size.y <= 0 or safe_area.size.x <= 0 or safe_area.size.y <= 0:
		target.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return
	var safe_end := safe_area.position + safe_area.size
	var left_ratio := clampf(float(safe_area.position.x) / float(display_size.x), 0.0, 0.20)
	var top_ratio := clampf(float(safe_area.position.y) / float(display_size.y), 0.0, 0.20)
	var right_ratio := clampf(float(display_size.x - safe_end.x) / float(display_size.x), 0.0, 0.20)
	var bottom_ratio := clampf(float(display_size.y - safe_end.y) / float(display_size.y), 0.0, 0.20)
	target.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	target.offset_left = viewport_size.x * left_ratio
	target.offset_top = viewport_size.y * top_ratio
	target.offset_right = -viewport_size.x * right_ratio
	target.offset_bottom = -viewport_size.y * bottom_ratio


func _on_viewport_size_changed() -> void:
	if is_instance_valid(active_page):
		_apply_safe_area(active_page)


func _popup_dialog_responsive(dialog: AcceptDialog, preferred_size: Vector2i) -> void:
	# Godot popup sizes are logical viewport units. Clamp them so fixed design
	# dimensions cannot push dialogs beyond compact Android screens.
	var available := get_viewport_rect().size - Vector2(32.0, 48.0)
	var safe_width := maxf(1.0, available.x)
	var safe_height := maxf(1.0, available.y)
	var popup_size := Vector2i(
		int(round(minf(float(preferred_size.x), safe_width))),
		int(round(minf(float(preferred_size.y), safe_height)))
	)
	dialog.popup_centered(popup_size)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_BACK:
			_handle_back()
			get_viewport().set_input_as_handled()

func _handle_back() -> void:
	if current_screen == "attachment_viewer":
		var return_screen := attachment_return_screen
		active_attachment.clear()
		show_screen(return_screen)
		return
	if choice_layer.get_child_count() > 0:
		NightwireUIOverlays.close(choice_layer)
		return
	if drawer_layer.get_child_count() > 0:
		_close_drawer()
		return
	match current_screen:
		"chat", "puzzle", "achievements", "story", "shop": show_screen("home")
		"call", "webfox", "map", "gallery", "evidence": show_screen("apps")
		"incoming_call": show_screen("chat")
		"active_call": _finish_episode_call()
		"outgoing_call", "scripted_call", "voicemail": _hang_up_outgoing_call()
		"customize": show_screen("profile")
		"character_profile": show_screen("chat")
		"media_folder": show_screen("character_profile" if is_ui_feature_visible("character_profiles") else "chat")
		"profile", "apps", "settings": show_screen("home")
		"consent": show_screen("title")
		"title": return
		_: show_screen("title")

func _maybe_show_home_notification() -> void:
	if notification_shown or current_screen != "home":
		return
	var notification_conversation: Dictionary = {}
	for conversation_value in messenger_conversations:
		var conversation: Dictionary = conversation_value
		if bool(conversation.get("unread", false)):
			notification_conversation = conversation.duplicate(true)
			break
	if notification_conversation.is_empty():
		return
	notification_shown = true
	await get_tree().create_timer(1.2).timeout
	if current_screen == "home":
		var sender := str(notification_conversation.get("name", "A contact"))
		var preview := str(notification_conversation.get("preview", "sent you a message."))
		NightwireUIOverlays.show_push_notification(notification_layer, "NIGHTWIRE  •  NEW MESSAGE", sender + ": " + preview, func():
			configure_conversation(notification_conversation)
			show_screen("chat")
		)

func _clear_root() -> void:
	if spinner_tween != null and spinner_tween.is_running():
		spinner_tween.kill()
	for child in root_layer.get_children():
		child.queue_free()

func show_screen(screen_name: String) -> void:
	if current_screen in ["scripted_call", "voicemail"] and screen_name != current_screen:
		_stop_call_audio()
	if current_screen == "attachment_viewer" and screen_name != "attachment_viewer":
		_stop_attachment_media()
	var screen_feature: String = str({"puzzle":"puzzle", "webfox":"webfox", "map":"map", "achievements":"achievements", "story":"stories", "gallery":"gallery", "evidence":"evidence"}.get(screen_name, ""))
	if not str(screen_feature).is_empty() and not is_ui_feature_visible(str(screen_feature)):
		screen_name = "home"
	if screen_name in ["call", "incoming_call", "active_call", "outgoing_call", "scripted_call", "voicemail"] and not is_ui_feature_visible("calls"):
		screen_name = "apps"
	if screen_name == "character_profile" and not is_ui_feature_visible("character_profiles"):
		screen_name = "chat"
	if screen_name == "media_folder" and not is_ui_feature_visible("media_folders"):
		screen_name = "character_profile" if is_ui_feature_visible("character_profiles") else "chat"
	if screen_name == "attachment_viewer" and active_attachment.is_empty():
		screen_name = "chat"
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
	active_page = page
	_apply_safe_area(page)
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
	if screen_name == "episode_complete":
		_build_episode_complete(page)
		return
	if screen_name == "character_profile":
		_build_character_profile_screen(page)
		return
	if screen_name == "media_folder":
		_build_media_folder_screen(page)
		return
	if screen_name == "attachment_viewer":
		_build_attachment_viewer(page)
		return
	if screen_name in ["puzzle", "webfox", "map", "achievements", "story", "gallery", "evidence"]:
		_build_dedicated_feature_screen(page, screen_name)
		return
	if screen_name == "call":
		_build_dialer_screen(page)
		return
	if screen_name == "incoming_call" or screen_name == "active_call":
		_build_episode_call_screen(page, screen_name == "active_call")
		return
	if screen_name == "outgoing_call":
		_build_outgoing_call_screen(page)
		return
	if screen_name == "scripted_call":
		_build_scripted_call_screen(page)
		return
	if screen_name == "voicemail":
		_build_voicemail_screen(page)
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
	var ui_scale := _responsive_scale()
	margin.add_theme_constant_override("margin_left", int(round(19.0 * ui_scale)))
	margin.add_theme_constant_override("margin_right", int(round(19.0 * ui_scale)))
	margin.add_theme_constant_override("margin_top", int(round(16.0 * ui_scale)))
	margin.add_theme_constant_override("margin_bottom", int(round(14.0 * ui_scale)))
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
	if screen_name == "home":
		call_deferred("_maybe_show_home_notification")


func _build_episode_complete(page: VBoxContainer) -> void:
	var state: Dictionary = episode_runtime.runtime_state if is_instance_valid(episode_runtime) else {}
	var episode: Dictionary = episode_runtime.active_episode if is_instance_valid(episode_runtime) else {}
	var completion: Dictionary = episode.get("completion", {})
	var endings: Dictionary = completion.get("endings", {})
	var ending_id := str(state.get("variables", {}).get("episode_ending", ""))
	var ending: Dictionary = endings.get(ending_id, {})
	var episode_title := str(episode.get("title", "EPISODE"))
	var ending_title := str(ending.get("title", "THE STORY CONTINUES"))
	var ending_copy := str(ending.get("description", "This episode has reached its current conclusion."))
	var unresolved_title := str(completion.get("unresolved_title", "STILL UNRESOLVED"))
	var unresolved_copy := str(completion.get("unresolved", "Some questions remain unanswered."))
	var studio_name := str(completion.get("studio", "WAE STUDIO"))
	var header := _panel(Color("#141A2A"), 0)
	var header_box := _padded_box(header, 18, 14, 18, 14)
	var header_row := HBoxContainer.new()
	header_box.add_child(header_row)
	var back := _button("‹", Color("#141A2A"), func(): show_screen("home"))
	back.custom_minimum_size.x = 42
	header_row.add_child(back)
	var heading := _label("NIGHTWIRE", 17, WHITE, true)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header_row.add_child(heading)
	page.add_child(header)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 28
	page.add_child(spacer)
	var title := _label(episode_title.to_upper(), 28, WHITE, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(title)
	var complete := _label("EPISODE COMPLETE", 12, Color("#FFC93C"), true)
	complete.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(complete)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	scroll.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	margin.add_child(content)
	var finale_card := _panel(Color("#1B2233"), 18)
	var finale_box := _padded_box(finale_card, 18, 18, 18, 18)
	finale_box.add_child(_label(ending_title, 16, Color("#E85CC0"), true))
	var description := _label(ending_copy, 13, Color("#F2E8D5"))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	finale_box.add_child(description)
	content.add_child(finale_card)
	var unresolved := _panel(Color("#0F1424"), 16)
	var unresolved_box := _padded_box(unresolved, 16, 14, 16, 14)
	unresolved_box.add_child(_label(unresolved_title, 12, Color("#FFC93C"), true))
	var cliffhanger := _label(unresolved_copy, 12, WHITE)
	cliffhanger.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	unresolved_box.add_child(cliffhanger)
	content.add_child(unresolved)
	var credits := _label("%s  •  %s\nA %s STORY" % ["NIGHTWIRE", episode_title.to_upper(), studio_name], 10, MUTED, true)
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(credits)
	var footer := _button("RETURN TO MESSAGES", ACCENT, func(): show_screen("chat"))
	footer.custom_minimum_size.y = 50
	page.add_child(footer)

func _build_splash(page: VBoxContainer) -> void:
	page.add_theme_constant_override("separation", 0)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(spacer)
	var logo_texture := load(str(NightwireUICatalog.BRAND_ASSETS["studio_logo"])) as Texture2D
	if logo_texture != null:
		var logo := TextureRect.new()
		logo.texture = logo_texture
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.custom_minimum_size = Vector2(310, 126)
		logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		page.add_child(logo)
	else:
		var logo := _label("WAE STUDIO", 30, WHITE, true)
		logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		page.add_child(logo)
	var studio_line := _label("WE ARE EVERYTHING", 10, MUTED, true)
	studio_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(studio_line)
	_add_spinner(page)
	var lower := Control.new()
	lower.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(lower)
	var disclaimer := _label("This is a work of fiction. Names, characters, places and incidents are products of the author's imagination or are used fictitiously. Any resemblance to actual events or persons is coincidental.", 10, Color("#A7A7A7"))
	disclaimer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(disclaimer)
	var version := _label("loading...                                           v1.3.10", 10, MUTED)
	page.add_child(version)

func _build_title(page: VBoxContainer) -> void:
	_add_fullscreen_asset(str(NightwireUICatalog.BRAND_ASSETS["title_background"]))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(spacer)
	var title := _label("NIGHTWIRE", 42, WHITE, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(title)
	var subtitle := _label("A STORY IN THE DARK", 14, ACCENT, true)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(subtitle)
	_add_spinner(page)
	var title_art_space := Control.new()
	title_art_space.custom_minimum_size.y = clampf(get_viewport_rect().size.y * 0.22, 110.0, 240.0)
	page.add_child(title_art_space)
	var bottom := Control.new()
	bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(bottom)
	var start := _button("START STORY", ACCENT, func():
		if consent_decided:
			_begin_signal_zero()
		else:
			_transition_to("consent")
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
	var privacy_link := _button("READ PRIVACY POLICY", Color("#20283B"), func():
		_show_info_dialog("PRIVACY POLICY", "The final privacy policy destination will be configured before release.")
	)
	privacy_link.custom_minimum_size.y = 44
	box.add_child(privacy_link)
	box.add_child(_button("ALLOW", PURPLE, func():
		_save_consent(true)
		_begin_signal_zero()
	))
	box.add_child(_button("DO NOT ALLOW", CARD, func():
		_save_consent(false)
		_begin_signal_zero()
	))
	page.add_child(card)
	var end_space := Control.new()
	end_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(end_space)

func _add_spinner(parent: Control) -> void:
	var spinner := HBoxContainer.new()
	spinner.alignment = BoxContainer.ALIGNMENT_CENTER
	spinner.add_theme_constant_override("separation", 4)
	for index in range(8):
		var dot := _label("●", 7, WHITE, true)
		dot.modulate.a = 0.25 + (float(index) / 8.0) * 0.65
		spinner.add_child(dot)
	parent.add_child(spinner)
	spinner_tween = create_tween()
	spinner_tween.set_loops()
	for index in range(8):
		var dot := spinner.get_child(index)
		spinner_tween.tween_property(dot, "modulate:a", 1.0, 0.12)
		spinner_tween.tween_property(dot, "modulate:a", 0.25, 0.12)

func _build_header(page: VBoxContainer, screen_name: String) -> void:
	var header := PanelContainer.new()
	var ui_scale := _responsive_scale()
	header.custom_minimum_size.y = 94.0 * ui_scale
	header.add_theme_stylebox_override("panel", _flat(NAVY, 0))
	page.add_child(header)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(round(8.0 * ui_scale)))
	var header_pad := int(round(14.0 * ui_scale))
	var pad := _padded_box(header, header_pad, 8, header_pad, 8)
	pad.add_child(row)
	var menu_action: Callable = func(): _open_drawer()
	var menu_text := "☰"
	if screen_name == "customize":
		menu_text = "‹"
		menu_action = func(): show_screen("profile")
	var menu := _button(menu_text, NAVY, menu_action)
	menu.custom_minimum_size.x = 42.0 * ui_scale
	row.add_child(menu)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(_label(_screen_title(screen_name), 22, WHITE, true))
	titles.add_child(_label(_screen_subtitle(screen_name), 11, MUTED))
	row.add_child(titles)
	if screen_name == "home":
		var add_contact := _button("+", NAVY, func(): _show_add_contact_dialog())
		add_contact.custom_minimum_size.x = 36.0 * ui_scale
		row.add_child(add_contact)
	row.add_child(_currency_pill("●", str(coins), GOLD))
	row.add_child(_currency_pill("◆", str(gems), Color("#B58BFF")))

func _screen_title(id: String) -> String:
	return {"home":"Messenger", "profile":"Profile", "customize":"Customize", "apps":"Apps", "settings":"Settings", "character_profile":"Profile"}.get(id, "NIGHTWIRE")

func _screen_subtitle(id: String) -> String:
	return {"home":"Your Chats and Stories", "profile":"Your profile", "customize":"Make it yours", "apps":"Your apps and tools", "settings":"Your experience", "character_profile":"Contact information"}.get(id, "WAE STUDIO")

func _currency_pill(symbol: String, amount: String, tint: Color) -> Control:
	return NightwireUIComponents.currency_pill(symbol, amount, tint, _responsive_scale())

func _build_home(body: VBoxContainer) -> void:
	_add_episode_banner(body)
	if is_instance_valid(episode_runtime) and bool(episode_runtime.runtime_state.get("flags", {}).get("episode_complete", false)):
		var ending_id := str(episode_runtime.runtime_state.get("variables", {}).get("episode_ending", ""))
		var ending_card := _panel(Color("#1B2233"), 16)
		var ending_box := _padded_box(ending_card, 14, 12, 14, 12)
		var active_episode_title := str(episode_runtime.active_episode.get("title", "EPISODE")).to_upper()
		ending_box.add_child(_label("%s  •  EPISODE COMPLETE" % active_episode_title, 12, Color("#FFC93C"), true))
		ending_box.add_child(_label("Your choices have shaped the final lead. The next signal is waiting.", 11, WHITE))
		ending_box.add_child(_button("VIEW FINALE  ›", ACCENT, func(): show_screen("episode_complete")))
		body.add_child(ending_card)
	if is_ui_feature_visible("stories") and not episode_stories.is_empty():
		var stories_row := HBoxContainer.new()
		stories_row.add_theme_constant_override("separation", 12)
		for story_value in episode_stories:
			var story: Dictionary = story_value
			var story_button := Button.new()
			story_button.custom_minimum_size = Vector2(76, 82)
			NightwireUITheme.style_button(story_button, Color("#F2E8D5"), Color("#303545"), 76.0)
			story_button.text = "◉\n" + str(story.get("name", "Story"))
			story_button.add_theme_color_override("font_color", Color("#303545"))
			story_button.pressed.connect(func():
				active_story = story.duplicate(true)
				show_screen("story")
			)
			stories_row.add_child(story_button)
		body.add_child(stories_row)
	body.add_child(_section("MESSAGES", Color("#171923")))
	var unread_count := 0
	for conversation_value in messenger_conversations:
		var conversation: Dictionary = conversation_value
		if bool(conversation.get("unread", false)):
			unread_count += 1
	if unread_count > 0:
		body.add_child(_label("%d NEW REQUEST%s" % [unread_count, "" if unread_count == 1 else "S"], 10, ACCENT, true))
	elif messenger_conversations.is_empty():
		body.add_child(_label("No conversations are available in this episode yet.", 12, MUTED))
	for conversation_value in messenger_conversations:
		var conversation: Dictionary = conversation_value
		var conversation_copy := conversation.duplicate(true)
		var row := _panel(WHITE, 16)
		var row_button := Button.new()
		row_button.custom_minimum_size.y = 88
		row_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		NightwireUITheme.style_button(row_button, Color("#FFFFFF"), Color("#242633"), 16.0)
		row_button.pressed.connect(func():
			var conversation_id := str(conversation_copy.get("id", ""))
			if is_instance_valid(episode_runtime) and not episode_runtime.active_episode_id.is_empty():
				episode_runtime.open_conversation(conversation_id)
			else:
				configure_conversation(conversation_copy)
				show_screen("chat")
		)
		var row_content := HBoxContainer.new()
		row_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row_content.add_theme_constant_override("separation", 12)
		row_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_button.add_child(row_content)
		var avatar := _avatar_art(54)
		var avatar_path := str(conversation.get("avatar_asset", ""))
		if not avatar_path.is_empty() and ResourceLoader.exists(avatar_path):
			avatar.texture = load(avatar_path) as Texture2D
		row_content.add_child(avatar)
		var contact_info := VBoxContainer.new()
		contact_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		contact_info.alignment = BoxContainer.ALIGNMENT_CENTER
		contact_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var contact_name := _label(str(conversation.get("name", "Unknown contact")), 15, Color("#171923"), true)
		contact_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		contact_info.add_child(contact_name)
		var last_message := _label(str(conversation.get("preview", "")), 12, Color("#555B68"))
		last_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
		contact_info.add_child(last_message)
		var conversation_type := str(conversation.get("type", "")).to_upper()
		if conversation_type in ["SECRET CHAT", "GROUP CHAT"]:
			var type_label := _label(conversation_type, 9, PURPLE, true)
			type_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			contact_info.add_child(type_label)
		row_content.add_child(contact_info)
		var trailing := VBoxContainer.new()
		trailing.alignment = BoxContainer.ALIGNMENT_CENTER
		trailing.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var timestamp := _label(str(conversation.get("timestamp", "")), 10, MUTED)
		timestamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		trailing.add_child(timestamp)
		if bool(conversation.get("unread", false)):
			var unread := _label("●", 12, ACCENT, true)
			unread.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			trailing.add_child(unread)
		row_content.add_child(trailing)
		var row_margin := MarginContainer.new()
		row_margin.add_theme_constant_override("margin_left", 12)
		row_margin.add_theme_constant_override("margin_right", 12)
		row_margin.add_theme_constant_override("margin_top", 8)
		row_margin.add_theme_constant_override("margin_bottom", 8)
		row_margin.add_child(row_button)
		row.add_child(row_margin)
		body.add_child(row)
	var empty := Control.new()
	empty.custom_minimum_size.y = 220
	body.add_child(empty)

func _build_character_profile_screen(page: VBoxContainer) -> void:
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", _flat(NAVY, 0))
	var header_box := _padded_box(header, 14, 10, 14, 10)
	var header_row := HBoxContainer.new()
	header_box.add_child(header_row)
	var back := _button("‹", NAVY, func(): show_screen("chat"))
	back.custom_minimum_size.x = 40
	header_row.add_child(back)
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_child(_label(str(active_character_profile.get("name", "Character")), 18, WHITE, true))
	identity.add_child(_label(str(active_character_profile.get("identifier", "")), 11, MUTED))
	header_row.add_child(identity)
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
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 20)
	scroll.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 13)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(body)

	var hero := _panel(Color("#F5F5F7"), 20)
	var hero_box := _padded_box(hero, 18, 18, 18, 18)
	var avatar := _avatar_art(112)
	avatar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hero_box.add_child(avatar)
	var name_row := HBoxContainer.new()
	name_row.alignment = BoxContainer.ALIGNMENT_CENTER
	name_row.add_child(_label(str(active_character_profile.get("name", "Character")), 20, Color("#20232C"), true))
	if bool(active_character_profile.get("verified", false)):
		name_row.add_child(_label("✓", 16, Color("#3989D8"), true))
	hero_box.add_child(name_row)
	var identifier := _label(str(active_character_profile.get("identifier", "")), 12, MUTED)
	identifier.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero_box.add_child(identifier)
	var presence := _label(str(active_character_profile.get("subtitle", "")), 11, GREEN, true)
	presence.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero_box.add_child(presence)
	body.add_child(hero)

	var fields: Array = active_character_profile.get("fields", [])
	for field_value in fields:
		var field: Dictionary = field_value
		var field_card := _panel(Color("#F5F5F7"), 12)
		var field_box := _padded_box(field_card, 14, 10, 14, 10)
		field_box.add_child(_label(str(field.get("label", "")).to_upper(), 10, MUTED, true))
		field_box.add_child(_label(str(field.get("value", "")), 13, Color("#20232C")))
		body.add_child(field_card)

	if bool(active_character_profile.get("media_enabled", false)) and is_ui_feature_visible("media_folders"):
		var media_card := _panel(Color("#F5F5F7"), 16)
		var media_box := _padded_box(media_card, 14, 12, 14, 12)
		var media_row := HBoxContainer.new()
		media_row.add_child(_label("MEDIA", 13, Color("#20232C"), true))
		var media_spacer := Control.new()
		media_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		media_row.add_child(media_spacer)
		media_row.add_child(_button("VIEW ALL  ›", Color("#E5E6EB"), func():
			active_media_folder = {"title": str(active_character_profile.get("name", "Character")) + " • Media", "items": active_character_profile.get("media_preview", [])}
			show_screen("media_folder")
		))
		media_box.add_child(media_row)
		media_box.add_child(_label("%d saved items" % int(active_character_profile.get("media_count", 0)), 11, MUTED))
		var preview_row := HBoxContainer.new()
		preview_row.add_theme_constant_override("separation", 8)
		for preview_item in active_character_profile.get("media_preview", []):
			var preview := _panel(Color("#DDE0E8"), 10)
			preview.custom_minimum_size = Vector2(0, 82)
			preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var preview_label := _label(str(preview_item), 9, Color("#596071"), true)
			preview_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			preview_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			preview.add_child(preview_label)
			preview_row.add_child(preview)
		media_box.add_child(preview_row)
		body.add_child(media_card)

	_build_bottom_nav(page)

func _build_media_folder_screen(page: VBoxContainer) -> void:
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", _flat(Color("#101625"), 0))
	var header_box := _padded_box(header, 14, 10, 14, 10)
	var header_row := HBoxContainer.new()
	header_box.add_child(header_row)
	var back := _button("‹", Color("#101625"), func(): show_screen("character_profile"))
	back.custom_minimum_size.x = 40
	header_row.add_child(back)
	var title := _label(str(active_media_folder.get("title", "Media")), 18, WHITE, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(title)
	page.add_child(header)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	var items: Array = active_media_folder.get("items", [])
	for index in range(items.size()):
		var item_data: Dictionary = {}
		if items[index] is Dictionary:
			item_data = (items[index] as Dictionary).duplicate(true)
		else:
			item_data = {"title": str(items[index]), "type": "video" if str(items[index]).to_upper().contains("VIDEO") else "image"}
		var item_title := str(item_data.get("title", "Media"))
		var is_video := str(item_data.get("type", "image")).to_lower() == "video"
		var tile := _button(item_title + ("\n▶" if is_video else ""), Color("#252D40"), func():
			_open_ui_media_item(item_data, "media_folder")
		)
		tile.custom_minimum_size = Vector2(0, 142)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var asset_path := str(item_data.get("asset", ""))
		if not asset_path.is_empty() and ResourceLoader.exists(asset_path):
			var media_texture := TextureRect.new()
			media_texture.texture = load(asset_path) as Texture2D
			media_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			media_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			media_texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			media_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.add_child(media_texture)
			tile.move_child(media_texture, 0)
		if bool(item_data.get("favorite", false)):
			var favorite := _label("♥", 15, ACCENT, true)
			favorite.anchor_left = 0.78
			favorite.anchor_top = 0.03
			favorite.anchor_right = 0.98
			favorite.anchor_bottom = 0.22
			favorite.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			favorite.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.add_child(favorite)
		grid.add_child(tile)
	if items.is_empty():
		var empty := _label("No media has been shared yet.", 13, MUTED)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(empty)

func _build_profile(body: VBoxContainer) -> void:
	_add_fullscreen_asset(_selected_profile_background_path())
	var profile_top_space := Control.new()
	profile_top_space.custom_minimum_size.y = 170
	body.add_child(profile_top_space)
	var card := _panel(Color("#F5F5F7"), 22)
	var box := _padded_box(card, 18, 20, 18, 20)
	var avatar := _player_avatar_art(92)
	avatar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(avatar)
	var name := _label(str(player_profile_data.get("name", "Player")), 16, Color("#171923"), true)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name)
	var identifier := _label(str(player_profile_data.get("identifier", "")), 11, MUTED)
	identifier.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(identifier)
	var edit := _button("✎  CUSTOMIZE", Color("#E5E6EB"), func(): show_screen("customize"))
	edit.add_theme_color_override("font_color", Color("#242633"))
	edit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(edit)
	body.add_child(card)

	var player_fields: Array = player_profile_data.get("fields", [])
	for field_value in player_fields:
		var field_data: Dictionary = field_value if field_value is Dictionary else {"placeholder": str(field_value)}
		var field_key := str(field_data.get("key", ""))
		var field_text := str(profile_bio.get(field_key, ""))
		if field_text.is_empty():
			field_text = str(field_data.get("value", ""))
		if field_text.is_empty():
			field_text = str(field_data.get("placeholder", field_data.get("label", "Profile detail")))
		var edit_field_action: Callable = func():
			customize_tab = "BIO"
			show_screen("customize")
		_card_row(body, field_text, "›", edit_field_action, false)

	var own_panel_content := str(profile_bio.get("own_panel_content", "")).strip_edges()
	if not own_panel_content.is_empty():
		var own_panel := _panel(Color("#F5F5F7"), 16)
		var own_panel_box := _padded_box(own_panel, 14, 12, 14, 12)
		own_panel_box.add_child(_label(str(profile_bio.get("own_panel_title", "MY SPACE")), 13, Color("#20232C"), true))
		var own_panel_text := _label(own_panel_content, 12, Color("#343846"))
		own_panel_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		own_panel_box.add_child(own_panel_text)
		own_panel_box.add_child(_button("EDIT PANEL", Color("#E5E6EB"), func():
			customize_tab = "BIO"
			show_screen("customize")
		))
		body.add_child(own_panel)

	var awards_text := str(player_profile_data.get("awards", ""))
	if is_ui_feature_visible("achievements") and not awards_text.is_empty():
		_card_row(body, "AWARDS", awards_text, func(): show_screen("achievements"), false)
	if is_ui_feature_visible("media_folders"):
		var media_heading := HBoxContainer.new()
		media_heading.add_child(_label("MEDIA", 13, Color("#171923"), true))
		var media_spacer := Control.new()
		media_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		media_heading.add_child(media_spacer)
		media_heading.add_child(_button("VIEW ALL  ›", WHITE, func(): _toast("Media collection is empty.")))
		body.add_child(media_heading)
		body.add_child(_label("☆  Bookmark your favorite media content for it to show up here.", 12, MUTED))

	if is_ui_feature_visible("achievements"):
		var achievements_heading := HBoxContainer.new()
		achievements_heading.add_child(_label("ACHIEVEMENTS", 13, Color("#171923"), true))
		var achievements_spacer := Control.new()
		achievements_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		achievements_heading.add_child(achievements_spacer)
		achievements_heading.add_child(_button("VIEW ALL  ›", WHITE, func(): show_screen("achievements")))
		body.add_child(achievements_heading)
		body.add_child(_label("Track your progress and see what you have accomplished.", 12, MUTED))
		var progress_items: Array = player_profile_data.get("progress", ui_feature_content.get("profile_progress", []))
		for progress_value in progress_items:
			var progress_item: Dictionary = progress_value if progress_value is Dictionary else {"title": str(progress_value)}
			_profile_progress_row(body, str(progress_item.get("title", "Progress")), float(progress_item.get("progress", 0.0)))
	if is_ui_feature_visible("achievements"):
		var notification_row := HBoxContainer.new()
		notification_row.add_child(_label("Notifications", 13, Color("#171923"), true))
		var notification_spacer := Control.new()
		notification_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		notification_row.add_child(notification_spacer)
		var toggle := _button("ON" if achievement_notifications_enabled else "OFF", GREEN if achievement_notifications_enabled else FIELD, func():
			_show_notification_permission_dialog()
		)
		toggle.add_theme_color_override("font_color", Color("#20232C"))
		toggle.custom_minimum_size = Vector2(62, 44)
		notification_row.add_child(toggle)
		body.add_child(notification_row)
		body.add_child(_label("Notifications for achievements", 11, MUTED))
	body.add_child(_section("SHARE 🔥", ACCENT))
	body.add_child(_label("Let others know who you are and what you've achieved so far.", 12, MUTED))
	var share_button := _button("SHARE PROFILE", Color("#293247"), func(): _toast("Profile sharing will use the Android share sheet in the final integration."))
	body.add_child(share_button)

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
	var chest := _button("♜  OPEN NOW", Color("#3A2A52"), func(): _show_reward_chest_dialog())
	chest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	customize_actions.add_child(chest)
	var done := _button("DONE", ACCENT, func(): show_screen("profile"))
	done.custom_minimum_size.x = 88
	customize_actions.add_child(done)
	body.add_child(customize_actions)

	var preview := _panel(Color("#F5F5F7"), 18)
	var preview_box := _padded_box(preview, 14, 12, 14, 12)
	var preview_avatar := _player_avatar_art(76)
	preview_avatar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	preview_box.add_child(preview_avatar)
	var preview_name := _label(str(player_profile_data.get("name", "YOUR PROFILE")) + "  •  " + str(player_profile_data.get("identifier", "")), 13, Color("#20232C"), true)
	preview_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_box.add_child(preview_name)
	var preview_hint := _label("Preview updates as you customize", 11, MUTED)
	preview_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_box.add_child(preview_hint)
	body.add_child(preview)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 5)
	for tab in ["BIO", "AVATAR", "FRAME", "BACKGROUND"]:
		var selected: bool = tab == customize_tab
		var tab_name: String = str(tab)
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
		body.add_child(_section("DISPLAY NAME", Color("#20232C")))
		var name_row := HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 8)
		player_name_input = LineEdit.new()
		player_name_input.name = "PlayerDisplayNameInput"
		player_name_input.placeholder_text = "Enter your display name"
		player_name_input.text = str(player_profile_data.get("name", "Player"))
		player_name_input.max_length = 24
		player_name_input.custom_minimum_size.y = 46
		player_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		player_name_input.text_submitted.connect(func(value: String):
			_save_player_display_name(value)
		)
		name_row.add_child(player_name_input)
		var save_name_button := _button("SAVE", ACCENT, func():
			_save_player_display_name(player_name_input.text)
		)
		save_name_button.custom_minimum_size = Vector2(82, 46)
		name_row.add_child(save_name_button)
		body.add_child(name_row)
		player_name_input.text_changed.connect(func(value: String):
			var preview_value := value.strip_edges()
			preview_name.text = (preview_value if not preview_value.is_empty() else "YOUR PROFILE") + "  •  " + str(player_profile_data.get("identifier", ""))
		)
		var editable_fields: Array = player_profile_data.get("fields", [])
		for field_value in editable_fields:
			var field_data: Dictionary = field_value if field_value is Dictionary else {}
			var field_key := str(field_data.get("key", ""))
			if field_key.is_empty():
				continue
			var field_placeholder := str(field_data.get("placeholder", field_data.get("label", "Profile detail")))
			_add_bio_editor_row(body, field_key, field_placeholder)
		var own := _panel(Color("#F5F5F7"), 13)
		var own_box := _padded_box(own, 14, 12, 14, 12)
		own_box.add_child(_label("YOUR OWN PANEL", 13, Color("#20232C"), true))
		var own_title_input := LineEdit.new()
		own_title_input.name = "OwnPanelTitleInput"
		own_title_input.placeholder_text = "Panel title"
		own_title_input.max_length = 32
		own_title_input.text = str(profile_bio.get("own_panel_title", "MY SPACE"))
		own_title_input.custom_minimum_size.y = 44
		own_box.add_child(own_title_input)
		var own_content_input := TextEdit.new()
		own_content_input.name = "OwnPanelContentInput"
		own_content_input.placeholder_text = "Write something you want on your profile..."
		own_content_input.text = str(profile_bio.get("own_panel_content", ""))
		own_content_input.custom_minimum_size.y = 104
		own_content_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		own_box.add_child(own_content_input)
		own_box.add_child(_button("SAVE PANEL", ACCENT, func():
			_save_own_profile_panel(own_title_input.text, own_content_input.text)
		))
		body.add_child(own)
	else:
		var grid := GridContainer.new()
		grid.columns = 3 if customize_tab == "AVATAR" else 2
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		var items := NightwireUICatalog.get_items(customize_tab)
		for i in range(items.size()):
			var index := i
			var item: Dictionary = items[i]
			var selected_index := selected_avatar if customize_tab == "AVATAR" else selected_frame if customize_tab == "FRAME" else selected_background
			var is_selected := index == selected_index
			var owned := bool(item.get("owned", false))
			var tile_color := Color("#4B3A68") if is_selected else Color("#29364A") if owned else Color("#20283A")
			var tile := _button("", tile_color, func():
				if not owned:
					_show_cosmetic_unlock_dialog(item, customize_tab)
					return
				if customize_tab == "AVATAR":
					selected_avatar = index
				elif customize_tab == "FRAME":
					selected_frame = index
				else:
					selected_background = index
				if not _save_profile_preferences():
					show_screen("customize")
					return
				show_screen("customize")
			)
			tile.custom_minimum_size = Vector2(0, 132 if customize_tab == "AVATAR" else 180)
			tile.name = "CosmeticTile_" + str(item.get("id", index))
			var asset_path := str(item.get("asset", ""))
			if ResourceLoader.exists(asset_path):
				var artwork := TextureRect.new()
				artwork.texture = load(asset_path) as Texture2D
				artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				artwork.anchor_left = 0.08
				artwork.anchor_top = 0.06
				artwork.anchor_right = 0.92
				artwork.anchor_bottom = 0.72
				artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
				tile.add_child(artwork)
			var status := "✓ SELECTED" if is_selected else "OWNED" if owned else "◆ " + str(item["price"])
			if bool(item.get("is_new", false)):
				status = "NEW  •  " + status
			var tile_caption := _label(str(item["name"]).to_upper() + "\n" + status, 10, WHITE, true)
			tile_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tile_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			tile_caption.anchor_left = 0.02
			tile_caption.anchor_top = 0.72
			tile_caption.anchor_right = 0.98
			tile_caption.anchor_bottom = 0.98
			tile_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.add_child(tile_caption)
			grid.add_child(tile)
		body.add_child(grid)

func _save_player_display_name(raw_name: String) -> void:
	var clean_name := raw_name.strip_edges()
	if clean_name.is_empty():
		_toast("Your display name cannot be empty.")
		return
	if clean_name.length() > 24:
		clean_name = clean_name.substr(0, 24)
	var result := request_engine_command("profile.name.set", {"display_name": clean_name})
	if str(result.get("status", "")) != "accepted":
		_toast(str(result.get("message", "Display name could not be saved.")))
		return
	player_profile_data["name"] = clean_name
	if not _save_profile_preferences():
		_toast("Profile preferences could not be saved.")
		return
	show_screen("customize")
	_toast("Display name saved.")

func _save_own_profile_panel(raw_title: String, raw_content: String) -> void:
	var clean_title := raw_title.strip_edges()
	var clean_content := raw_content.strip_edges()
	if clean_title.is_empty():
		clean_title = "MY SPACE"
	if clean_content.length() > 280:
		clean_content = clean_content.substr(0, 280)
	profile_bio["own_panel_title"] = clean_title.substr(0, 32)
	profile_bio["own_panel_content"] = clean_content
	if not _save_profile_preferences():
		_toast("Your profile panel could not be saved.")
		return
	show_screen("customize")
	_toast("Your profile panel was saved.")

func _show_cosmetic_unlock_dialog(item: Dictionary, category: String) -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "LOCKED " + category
	dialog.dialog_text = str(item.get("name", "This item")) + " costs " + str(item.get("price", 0)) + " gems.\n\nStore purchases are not connected yet. No gems have been deducted."
	add_child(dialog)
	dialog.confirmed.connect(func(): dialog.queue_free())
	dialog.canceled.connect(func(): dialog.queue_free())
	_popup_dialog_responsive(dialog, Vector2i(340, 190))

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
		var saved := _save_profile_preferences()
		dialog.queue_free()
		if not saved:
			_toast("Profile field could not be saved.")
			return
		show_screen("customize")
	)
	dialog.canceled.connect(func(): dialog.queue_free())
	add_child(dialog)
	_popup_dialog_responsive(dialog, Vector2i(340, 180))

func _build_apps(body: VBoxContainer) -> void:
	_add_episode_banner(body)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var app_items := NightwireUICatalog.get_items("APPS")
	var visible_count := 0
	for app_value in app_items:
		var app: Dictionary = app_value
		var feature_id := str(app.get("feature_id", ""))
		if not feature_id.is_empty() and not is_ui_feature_visible(feature_id):
			continue
		visible_count += 1
		var app_id := str(app.get("id", ""))
		var is_unlocked := feature_id.is_empty() or (feature_state != null and feature_state.is_feature_unlocked(feature_id))
		var is_temporarily_unavailable := feature_id != "" and feature_state != null and feature_state.get_feature_state(feature_id) == NightwireUIFeatureState.TEMPORARILY_UNAVAILABLE
		var app_title := str(app.get("name", "App"))
		var app_text := str(app.get("icon", "□")) + "\n" + app_title
		if is_temporarily_unavailable:
			app_text += "\nUNAVAILABLE"
		var app_button := _button(app_text, FIELD if is_unlocked else Color("#D8DAE1"), func():
			match app_id:
				"phone":
					if is_ui_feature_visible("calls"):
						show_screen("call")
				"shop":
					show_screen("shop")
				"gallery":
					if is_ui_feature_visible("gallery"):
						show_screen("gallery")
				"evidence":
					if is_ui_feature_visible("evidence"):
						show_screen("evidence")
				"map":
					if is_ui_feature_visible("map"):
						show_screen("map")
				"browser":
					if is_ui_feature_visible("webfox"):
						show_screen("webfox")
		)
		app_button.custom_minimum_size = Vector2(0, 88)
		app_button.add_theme_color_override("font_color", GREEN if app_id == "phone" else Color("#7654C9") if app_id == "shop" else Color("#687080"))
		app_button.add_theme_font_size_override("font_size", 16)
		if bool(app.get("is_new", false)):
			app_button.text += "\nNEW"
		grid.add_child(app_button)
	if visible_count > 0:
		body.add_child(grid)
	var desc := _label("Only tools included in this episode are shown here.", 12, MUTED)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(desc)
	var progress_data_value = ui_feature_content.get("apps_progress", {})
	var progress_data: Dictionary = progress_data_value if progress_data_value is Dictionary else {}
	if not progress_data.is_empty():
		var recommended := _section(str(progress_data.get("section_title", "RECOMMENDED ACTIONS")), MUTED)
		recommended.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(recommended)
		var progress_card := _panel(Color("#171D2C"), 13)
		var progress_margin := _padded_box(progress_card, 10, 10, 10, 10)
		var progress_row := HBoxContainer.new()
		progress_row.add_theme_constant_override("separation", 5)
		progress_margin.add_child(progress_row)
		var segment_count := clampi(int(progress_data.get("segments", 8)), 1, 16)
		var filled_segments := clampi(int(progress_data.get("filled_segments", 0)), 0, segment_count)
		for segment_index in range(segment_count):
			var slot_color := GOLD if segment_index < filled_segments else Color("#30394B")
			var slot := _panel(slot_color, 6)
			slot.custom_minimum_size = Vector2(0, 34)
			slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			progress_row.add_child(slot)
		var fill_label := str(progress_data.get("button_label", "VIEW PROGRESS"))
		var fill_button := _button("🎁  " + fill_label, Color("#E58B32"), func(): _show_progress_dialog(progress_data))
		fill_button.custom_minimum_size.y = 44
		progress_margin.add_child(fill_button)
		body.add_child(progress_card)

func _build_settings(body: VBoxContainer) -> void:
	body.add_child(_section("GAME PROGRESS", Color("#B8A0E8")))
	for entry in ["SAVE / LOAD GAME PROGRESS", "RESET EPISODE", "RESTART STORY", "DELETE ACCOUNT"]:
		var value: String = str(entry)
		_card_row(body, value, "›", func(): _handle_drawer_action(value), true)
	body.add_child(_section("PREFERENCES", Color("#B8A0E8")))
	for entry in ["Language: English", "Subtitles: " + ("On" if subtitles_enabled else "Off"), "Notifications: " + ("On" if achievement_notifications_enabled else "Off")]:
		var value: String = str(entry)
		_card_row(body, value, "›", func(): _handle_drawer_action(value), true)
	body.add_child(_section("SUPPORT & PRIVACY", Color("#B8A0E8")))
	for entry in ["OPEN HELP CENTER", "Subscribe to our newsletter", "Privacy Policy", "Data analysis and opt-out", "Personalized offerings"]:
		var value: String = str(entry)
		_card_row(body, value, "›", func(): _handle_drawer_action(value), true)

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
	chat_identity.add_child(_label(str(active_conversation.get("name", active_conversation.get("identifier", "Conversation"))), 17, WHITE, true))
	chat_identity.add_child(_label(str(active_conversation.get("status", "offline")), 11, MUTED))
	chat_header_row.add_child(chat_identity)
	var is_group_chat := bool(active_conversation.get("group", false))
	if not is_group_chat and is_ui_feature_visible("character_profiles"):
		chat_header_row.add_child(_button("◉", NAVY, func(): show_screen("character_profile")))
	if not is_group_chat:
		var configured_call_contact := _find_episode_call_contact("", str(active_conversation.get("id", "")))
		if not configured_call_contact.is_empty() and is_ui_feature_visible("calls"):
			chat_header_row.add_child(_button("☎", NAVY, func(): _start_configured_player_call(configured_call_contact)))
	elif is_group_chat:
		chat_header_row.add_child(_button("👥", NAVY, func():
			_show_info_dialog("GROUP", str(active_conversation.get("participant_summary", "Group conversation")))
		))
	var menu_choices := ["Conversation information", "Clear conversation"]
	if not is_group_chat and is_ui_feature_visible("character_profiles"):
		menu_choices.insert(0, "View contact profile")
	chat_header_row.add_child(_button("⋮", NAVY, func():
		NightwireUIOverlays.show_choice_sheet(choice_layer, menu_choices, func(choice: String):
			match choice:
				"View contact profile":
					show_screen("character_profile")
				"Conversation information": _show_info_dialog("CONVERSATION", str(active_conversation.get("description", "Conversation details are supplied by the episode.")))
				"Clear conversation":
					chat_messages.clear()
					show_screen("chat")
		)
	))
	page.add_child(header)

	chat_scroll = ScrollContainer.new()
	chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(chat_scroll)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 18)
	var pad := _padded_box(chat_scroll, 12, 14, 12, 14)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(stack)

	if chat_messages.is_empty():
		var empty_state := _label("No messages yet.", 13, MUTED)
		empty_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(empty_state)
	for message_index in range(chat_messages.size()):
		if message_index == chat_new_messages_start:
			stack.add_child(_new_messages_divider())
		var msg: Dictionary = chat_messages[message_index]
		if str(msg.get("type", "message")) == "attachment":
			var attachment_data := _resolve_episode_attachment(msg)
			if not attachment_data.is_empty():
				stack.add_child(_build_attachment_message(msg, attachment_data, is_group_chat))
			continue
		if str(msg.get("type", "message")) == "system":
			var system_panel := _panel(INCOMING, 18)
			system_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			var system_box := _padded_box(system_panel, 12, 6, 12, 6)
			var system_text := _label(str(msg.get("text", "")), 11, Color("#E2E4EA"), true)
			system_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			system_box.add_child(system_text)
			stack.add_child(system_panel)
			continue
		var incoming: bool = bool(msg.get("incoming", false))
		var message_line := HBoxContainer.new()
		message_line.add_theme_constant_override("separation", 7)
		if incoming:
			var avatar := _avatar_art(43)
			var avatar_path := str(msg.get("avatar_asset", ""))
			if not avatar_path.is_empty() and ResourceLoader.exists(avatar_path):
				avatar.texture = load(avatar_path) as Texture2D
			avatar.size_flags_vertical = Control.SIZE_SHRINK_END
			message_line.add_child(avatar)
		else:
			var left_space := Control.new()
			left_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			message_line.add_child(left_space)

		var message_column := VBoxContainer.new()
		message_column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		message_column.custom_minimum_size.x = minf(330.0, get_viewport_rect().size.x * 0.72)
		var bubble := _panel(INCOMING if incoming else CREAM, 16)
		var bubble_box := _padded_box(bubble, 12, 9, 12, 9)
		if incoming and is_group_chat:
			var participant_name := str(msg.get("participant_name", ""))
			if not participant_name.is_empty():
				bubble_box.add_child(_label(participant_name, 10, Color("#BFC7D8"), true))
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

	if not active_typing_participants.is_empty():
		var typing_row := HBoxContainer.new()
		var typing_bubble := _panel(INCOMING, 14)
		var typing_box := _padded_box(typing_bubble, 10, 7, 10, 7)
		var typing_names: Array[String] = []
		for participant_name in active_typing_participants.values():
			typing_names.append(str(participant_name))
		var typing_text := typing_names[0] + " is typing" if typing_names.size() == 1 else "Several people are typing"
		typing_box.add_child(_label(typing_text, 10, Color("#D7D9E1")))
		var typing_label := _label("●   ●   ●", 12, Color("#D7D9E1"), true)
		typing_box.add_child(typing_label)
		var typing_pulse := typing_label.create_tween()
		typing_pulse.set_loops(2)
		typing_pulse.tween_property(typing_label, "modulate:a", 0.35, 0.4)
		typing_pulse.tween_property(typing_label, "modulate:a", 1.0, 0.4)
		typing_row.add_child(typing_bubble)
		stack.add_child(typing_row)
	var bottom_space := Control.new()
	bottom_space.custom_minimum_size.y = 8
	stack.add_child(bottom_space)

	var input_bar := PanelContainer.new()
	input_bar.custom_minimum_size.y = clampf(get_viewport_rect().size.y * 0.075, 62.0, 75.0)
	input_bar.add_theme_stylebox_override("panel", _flat(WHITE, 0))
	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 8)
	var input_margin := _padded_box(input_bar, 10, 9, 10, 9)
	input_margin.add_child(input_row)
	var available_file_events := _available_player_file_events()
	if not available_file_events.is_empty():
		var attach_button := _button("＋", NAVY, func(): _open_episode_file_picker())
		attach_button.custom_minimum_size = Vector2(44, 44)
		input_row.add_child(attach_button)
	message_input = LineEdit.new()
	message_input.placeholder_text = "Write message..."
	message_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_input.custom_minimum_size.y = 44
	message_input.add_theme_stylebox_override("normal", _flat(FIELD, 22))
	message_input.text_submitted.connect(func(_submitted: String): _send_message())
	input_row.add_child(message_input)
	var send := _button("➤", NAVY, func(): _send_message())
	send.custom_minimum_size = Vector2(44, 44)
	input_row.add_child(send)
	page.add_child(input_bar)
	if stack.get_child_count() > 1:
		chat_scroll.call_deferred("ensure_control_visible", stack.get_child(stack.get_child_count() - 2))



func _available_player_file_events() -> Array[Dictionary]:
	var available: Array[Dictionary] = []
	var conversation_id := str(active_conversation.get("id", ""))
	if conversation_id.is_empty():
		return available
	for event_value in file_transfer_events:
		var event_data: Dictionary = event_value
		var direction := str(event_data.get("direction", ""))
		if direction not in ["player_to_character", "player_to_group"]:
			continue
		if not bool(file_sharing_capabilities.get(direction, false)):
			continue
		if str(event_data.get("conversation_id", "")) != conversation_id:
			continue
		if str(event_data.get("trigger", "")) != "player_select" or str(event_data.get("status", "")) != "available":
			continue
		if not bool(event_data.get("condition_met", false)) or not bool(event_data.get("visible_to_player", false)):
			continue
		if direction == "player_to_group" and not bool(active_conversation.get("group", false)):
			continue
		if direction == "player_to_character" and bool(active_conversation.get("group", false)):
			continue
		var file_id := str(event_data.get("file_id", ""))
		var found := false
		for file_data in episode_file_catalogue:
			if str(file_data.get("id", "")) == file_id:
				found = true
				break
		if found:
			available.append(event_data.duplicate(true))
	return available

func _open_episode_file_picker() -> void:
	var available_events := _available_player_file_events()
	if available_events.is_empty():
		_toast("No episode files are available to send.")
		return
	var choices: Array[String] = []
	var event_by_label: Dictionary = {}
	for event_data in available_events:
		var file_id := str(event_data.get("file_id", ""))
		for file_data in episode_file_catalogue:
			if str(file_data.get("id", "")) != file_id:
				continue
			var label_text := str(file_data.get("filename", "Unnamed file"))
			var size_text := _format_attachment_size(int(file_data.get("size_bytes", 0)))
			if not size_text.is_empty():
				label_text += "  •  " + size_text
			if event_by_label.has(label_text):
				label_text += "  •  " + str(event_data.get("id", ""))
			choices.append(label_text)
			event_by_label[label_text] = str(event_data.get("id", ""))
			break
	NightwireUIOverlays.show_choice_sheet(choice_layer, choices, func(selected_label: String):
		_request_episode_file_transfer(str(event_by_label.get(selected_label, "")))
	)

func _cancel_episode_file_transfer(transfer_event_id: String) -> void:
	for index in range(file_transfer_events.size()):
		var event_data: Dictionary = file_transfer_events[index]
		if str(event_data.get("id", "")) != transfer_event_id:
			continue
		if is_instance_valid(episode_runtime) and not episode_runtime.active_episode_id.is_empty():
			var operation_id := str(event_data.get("operation_id", ""))
			if operation_id.is_empty():
				_toast("This transfer has no active engine operation.")
				return
			var cancel_result := request_engine_command("file.transfer.cancel", {"transfer_id": operation_id})
			if str(cancel_result.get("status", "")) != "accepted":
				_toast(str(cancel_result.get("message", "This transfer could not be cancelled.")))
				return
			event_data["status"] = "cancelled"
			file_transfer_events[index] = event_data
			show_screen("chat")
			return
		if str(event_data.get("status", "")) != "pending":
			_toast("This transfer can no longer be cancelled.")
			return
		if str(event_data.get("direction", "")) not in ["player_to_character", "player_to_group"]:
			_toast("Only your pending transfers can be cancelled here.")
			return
		if str(event_data.get("conversation_id", "")) != str(active_conversation.get("id", "")):
			_toast("This transfer belongs to another conversation.")
			return
		event_data["status"] = "cancelled"
		file_transfer_events[index] = event_data
		show_screen("chat")
		return
	_toast("This transfer is unavailable.")

func _retry_episode_file_transfer(transfer_event_id: String) -> void:
	for index in range(file_transfer_events.size()):
		var event_data: Dictionary = file_transfer_events[index]
		if str(event_data.get("id", "")) != transfer_event_id:
			continue
		if str(event_data.get("direction", "")) not in ["player_to_character", "player_to_group"]:
			_toast("Only your own failed transfers can be retried.")
			return
		if str(event_data.get("status", "")) not in ["failed", "unavailable"]:
			_toast("This transfer is not eligible for retry.")
			return
		var attempt_count := int(event_data.get("attempt_count", 1))
		if attempt_count >= 3:
			_toast("This transfer has reached its retry limit.")
			return
		var operation_id := str(event_data.get("operation_id", ""))
		if operation_id.is_empty() or not is_instance_valid(episode_runtime):
			_toast("This transfer cannot be retried right now.")
			return
		var retry_result := request_engine_command("file.transfer.retry", {"transfer_id": operation_id})
		if str(retry_result.get("status", "")) != "accepted":
			_toast(str(retry_result.get("message", "The file transfer could not be retried.")))
			return
		var retry_data: Dictionary = retry_result.get("data", {})
		var next_attempt := int(retry_data.get("attempt_count", attempt_count + 1))
		event_data["status"] = "pending"
		event_data["attempt_count"] = next_attempt
		file_transfer_events[index] = event_data
		for message_index in range(chat_messages.size()):
			var message_data: Dictionary = chat_messages[message_index]
			if str(message_data.get("transfer_event_id", "")) == transfer_event_id or str(message_data.get("transfer_operation_id", "")) == operation_id:
				message_data["transfer_status"] = "pending"
				message_data["attempt_count"] = next_attempt
				chat_messages[message_index] = message_data
		show_screen("chat")
		_toast("File transfer retry started.")
		return
	_toast("This file transfer is unavailable.")

func _request_episode_file_transfer(transfer_event_id: String) -> void:
	if is_instance_valid(episode_runtime) and not episode_runtime.active_episode_id.is_empty():
		var result := request_engine_command("file.transfer.request", {"event_id": transfer_event_id, "conversation_id": str(active_conversation.get("id", ""))})
		if str(result.get("status", "")) != "pending":
			_toast(str(result.get("message", "This file transfer is unavailable.")))
			return
		var operation_id := str(result.get("operation_id", ""))
		for index in range(file_transfer_events.size()):
			var engine_event: Dictionary = file_transfer_events[index]
			if str(engine_event.get("id", "")) == transfer_event_id:
				engine_event["status"] = "pending"
				engine_event["operation_id"] = operation_id
				file_transfer_events[index] = engine_event
				chat_messages.append({"type": "attachment", "transfer_event_id": transfer_event_id, "transfer_operation_id": operation_id, "file_id": str(engine_event.get("file_id", "")), "sender_id": "player", "recipient_id": str(engine_event.get("recipient_id", "")), "incoming": false, "timestamp": _current_timestamp()})
				show_screen("chat")
				return
		_toast("This file transfer is unavailable.")
		return
	var available_events := _available_player_file_events()
	for index in range(file_transfer_events.size()):
		var event_data: Dictionary = file_transfer_events[index]
		if str(event_data.get("id", "")) != transfer_event_id:
			continue
		var still_available := false
		for available_event in available_events:
			if str(available_event.get("id", "")) == transfer_event_id:
				still_available = true
				break
		if not still_available:
			_toast("This file transfer is no longer available.")
			return
		var file_id := str(event_data.get("file_id", ""))
		var file_exists := false
		for file_data in episode_file_catalogue:
			if str(file_data.get("id", "")) == file_id:
				file_exists = true
				break
		if not file_exists:
			_toast("This episode file is unavailable.")
			return
		event_data["status"] = "pending"
		file_transfer_events[index] = event_data
		chat_messages.append({
			"type": "attachment",
			"transfer_event_id": transfer_event_id,
			"file_id": file_id,
			"sender_id": str(event_data.get("sender_id", "player")),
			"recipient_id": str(event_data.get("recipient_id", "")),
			"incoming": false,
			"timestamp": _current_timestamp()
		})
		show_screen("chat")
		return
	_toast("This file transfer is unavailable.")

func _resolve_episode_attachment(message: Dictionary) -> Dictionary:
	var transfer_id := str(message.get("transfer_event_id", ""))
	var event_data: Dictionary = {}
	for event_value in file_transfer_events:
		if str(event_value.get("id", "")) == transfer_id:
			event_data = event_value
			break
	if event_data.is_empty():
		return {}
	var event_conversation_id := str(event_data.get("conversation_id", ""))
	var active_conversation_id := str(active_conversation.get("id", ""))
	if event_conversation_id.is_empty() or active_conversation_id.is_empty() or event_conversation_id != active_conversation_id:
		return {}
	var direction := str(event_data.get("direction", ""))
	if direction not in ["player_to_character", "character_to_player", "character_to_character", "player_to_group", "character_to_group"]:
		return {}
	if not bool(file_sharing_capabilities.get(direction, false)):
		return {}
	var is_group_chat := bool(active_conversation.get("group", false))
	if direction in ["player_to_group", "character_to_group"] and not is_group_chat:
		return {}
	if direction in ["player_to_character", "character_to_player"] and is_group_chat:
		return {}
	if not bool(event_data.get("condition_met", false)) or not bool(event_data.get("visible_to_player", false)):
		return {}
	if str(event_data.get("status", "")) not in ["delivered", "completed", "pending", "failed", "unavailable", "cancelled"]:
		return {}
	var file_id := str(event_data.get("file_id", ""))
	if file_id.is_empty() or str(message.get("file_id", file_id)) != file_id:
		return {}
	var file_data: Dictionary = {}
	for file_value in episode_file_catalogue:
		if str(file_value.get("id", "")) == file_id:
			file_data = file_value
			break
	if file_data.is_empty():
		return {}
	for participant_key in ["sender_id", "recipient_id"]:
		var event_participant := str(event_data.get(participant_key, ""))
		var message_participant := str(message.get(participant_key, event_participant))
		if event_participant.is_empty() or message_participant != event_participant:
			return {}
	var resolved := file_data.duplicate(true)
	resolved["transfer_event"] = event_data.duplicate(true)
	return resolved

func _build_attachment_message(message: Dictionary, file_data: Dictionary, is_group_chat: bool) -> Control:
	var incoming := bool(message.get("incoming", false))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	if incoming:
		var avatar := _avatar_art(43)
		var avatar_path := str(message.get("avatar_asset", ""))
		if not avatar_path.is_empty() and ResourceLoader.exists(avatar_path):
			avatar.texture = load(avatar_path) as Texture2D
		avatar.size_flags_vertical = Control.SIZE_SHRINK_END
		row.add_child(avatar)
	else:
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.custom_minimum_size.x = minf(330.0, get_viewport_rect().size.x * 0.72)
	var card := _panel(INCOMING if incoming else FIELD, 14)
	var card_box := _padded_box(card, 10, 9, 10, 9)
	var transfer: Dictionary = file_data.get("transfer_event", {})
	if incoming and is_group_chat:
		var sender_name := str(transfer.get("sender_name", message.get("participant_name", "")))
		if not sender_name.is_empty():
			card_box.add_child(_label(sender_name, 10, Color("#BFC7D8"), true))
	var category := str(file_data.get("category", "unknown")).to_lower()
	if category == "docs":
		category = "document"
	elif category == "archives":
		category = "archive"
	var icon_text := "FILE"
	match category:
		"image": icon_text = "▧"
		"video": icon_text = "▶"
		"audio": icon_text = "♫"
		"document": icon_text = "▤"
		"archive": icon_text = "▣"
	var content_row := HBoxContainer.new()
	content_row.add_theme_constant_override("separation", 10)
	var asset_path := str(file_data.get("asset", ""))
	var asset_valid := _is_attachment_asset_available(file_data)
	var preview_path := str(file_data.get("preview_asset", file_data.get("thumbnail_asset", "")))
	if category == "image" and asset_valid:
		preview_path = asset_path
	if category in ["image", "video"] and not preview_path.is_empty() and ResourceLoader.exists(preview_path):
		var preview_texture := load(preview_path) as Texture2D
		if preview_texture != null:
			var preview := TextureRect.new()
			preview.texture = preview_texture
			preview.custom_minimum_size = Vector2(86, 76)
			preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			content_row.add_child(preview)
	else:
		var type_icon := _label(icon_text, 25, WHITE if incoming else Color("#343846"), true)
		type_icon.custom_minimum_size = Vector2(48, 48)
		type_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		type_icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		content_row.add_child(type_icon)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var filename := str(file_data.get("filename", "Unnamed file"))
	var name_label := _label(filename, 12, WHITE if incoming else Color("#252833"), true)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(name_label)
	var size_bytes := int(file_data.get("size_bytes", 0))
	var size_text := _format_attachment_size(size_bytes)
	var type_text := category.to_upper()
	if category == "audio" and int(file_data.get("duration_seconds", 0)) > 0:
		var duration := int(file_data.get("duration_seconds", 0))
		type_text += "  •  %02d:%02d" % [int(duration / 60), duration % 60]
	var transfer_status := str(transfer.get("status", "delivered"))
	if asset_valid:
		details.add_child(_label(type_text + (("  •  " + size_text) if not size_text.is_empty() else ""), 10, MUTED))
		if transfer_status == "pending":
			details.add_child(_label("TRANSFER REQUESTED", 9, Color("#B38A36"), true))
		elif transfer_status == "failed":
			details.add_child(_label("TRANSFER FAILED", 9, Color("#A33A45"), true))
		elif transfer_status == "unavailable":
			details.add_child(_label("FILE UNAVAILABLE", 9, Color("#A33A45"), true))
		elif transfer_status == "cancelled":
			details.add_child(_label("TRANSFER CANCELLED", 9, MUTED, true))
	else:
		details.add_child(_label(type_text + (("  •  " + size_text) if not size_text.is_empty() else ""), 10, MUTED))
		details.add_child(_label("FILE UNAVAILABLE", 10, Color("#A33A45"), true))
		if transfer_status == "pending":
			details.add_child(_label("TRANSFER REQUESTED", 9, Color("#B38A36"), true))
		elif transfer_status == "failed":
			details.add_child(_label("TRANSFER FAILED", 9, Color("#A33A45"), true))
		elif transfer_status == "cancelled":
			details.add_child(_label("TRANSFER CANCELLED", 9, MUTED, true))
		details.add_child(_label("This episode file cannot be opened.", 9, MUTED))
	content_row.add_child(details)
	if asset_valid and transfer_status in ["delivered", "completed"]:
		var open_button := _button("OPEN FILE", NAVY, func(): _open_episode_attachment(file_data))
		open_button.custom_minimum_size.y = 44
		card_box.add_child(open_button)
	elif transfer_status == "pending" and not incoming:
		var cancel_button := _button("CANCEL TRANSFER", NAVY, func(): _cancel_episode_file_transfer(str(transfer.get("id", ""))))
		cancel_button.custom_minimum_size.y = 44
		card_box.add_child(cancel_button)
	elif transfer_status in ["failed", "unavailable"] and not incoming:
		var retry_count := int(transfer.get("attempt_count", 1))
		if retry_count < 3:
			var retry_button := _button("RETRY TRANSFER", NAVY, func(): _retry_episode_file_transfer(str(transfer.get("id", ""))))
			retry_button.custom_minimum_size.y = 44
			card_box.add_child(retry_button)
		else:
			card_box.add_child(_label("RETRY LIMIT REACHED", 9, MUTED, true))
	card_box.add_child(content_row)
	column.add_child(card)
	var timestamp := _label(str(message.get("timestamp", "")), 10, MUTED if incoming else Color("#77727A"))
	timestamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if not incoming else HORIZONTAL_ALIGNMENT_LEFT
	column.add_child(timestamp)
	row.add_child(column)
	if incoming:
		var right_space := Control.new()
		right_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(right_space)
	return row


func _stop_attachment_media() -> void:
	if is_instance_valid(attachment_audio_player):
		attachment_audio_player.stop()
		attachment_audio_player.queue_free()
	if is_instance_valid(attachment_video_player):
		attachment_video_player.stop()
		attachment_video_player.queue_free()
	attachment_audio_player = null
	attachment_video_player = null

func _open_episode_attachment(file_data: Dictionary) -> void:
	var transfer: Dictionary = file_data.get("transfer_event", {})
	if str(transfer.get("status", "")) not in ["delivered", "completed"]:
		_toast("This file is not ready to open.")
		return
	# Re-resolve against current episode permissions and conversation state at click time.
	var validated := _resolve_episode_attachment({
		"transfer_event_id": str(transfer.get("id", "")),
		"file_id": str(file_data.get("id", "")),
		"sender_id": str(transfer.get("sender_id", "")),
		"recipient_id": str(transfer.get("recipient_id", ""))
	})
	if validated.is_empty():
		_toast("This episode file is no longer available in this conversation.")
		return
	if not _is_attachment_asset_available(validated):
		_toast("This episode file is unavailable.")
		return
	active_attachment = validated
	attachment_return_screen = "chat"
	show_screen("attachment_viewer")

func _open_ui_media_item(item_data: Dictionary, return_screen: String) -> void:
	var asset_path := str(item_data.get("asset", ""))
	if asset_path.is_empty() or not ResourceLoader.exists(asset_path):
		_toast("This media item has no available episode asset yet.")
		return
	active_attachment = item_data.duplicate(true)
	active_attachment["transfer_event"] = {"status": "delivered"}
	attachment_return_screen = return_screen
	show_screen("attachment_viewer")

func _build_attachment_viewer(page: VBoxContainer) -> void:
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", _flat(NAVY, 0))
	var header_box := _padded_box(header, 14, 10, 14, 10)
	var header_row := HBoxContainer.new()
	header_box.add_child(header_row)
	header_row.add_child(_button("‹", NAVY, func():
		var return_screen := attachment_return_screen
		active_attachment.clear()
		show_screen(return_screen)
	))
	var title := _label(str(active_attachment.get("filename", "Attachment")), 15, WHITE, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header_row.add_child(title)
	page.add_child(header)
	var body := VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var asset_path := str(active_attachment.get("asset", ""))
	var category := str(active_attachment.get("category", "unknown")).to_lower()
	if category == "docs":
		category = "document"
	elif category == "archives":
		category = "archive"
	var asset_resource: Resource = load(asset_path) if not asset_path.is_empty() and ResourceLoader.exists(asset_path) else null
	if category in ["document", "archive", "unknown"] and _is_attachment_asset_available(active_attachment):
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 10)
		var glyph := "▤" if category == "document" else ("▣" if category == "archive" else "FILE")
		info.add_child(_label(glyph, 58, PURPLE, true))
		info.add_child(_label(category.to_upper() + " ATTACHMENT", 13, WHITE, true))
		info.add_child(_label("This file is available to the episode, but NIGHTWIRE will not execute or install it.", 11, MUTED))
		center.add_child(info)
	elif asset_resource == null:
		center.add_child(_label("FILE UNAVAILABLE", 14, MUTED, true))
	elif category == "image" and asset_resource is Texture2D:
		var preview := TextureRect.new()
		preview.texture = asset_resource as Texture2D
		preview.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.custom_minimum_size = Vector2(260, 300)
		preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		center.add_child(preview)
	elif category == "audio" and asset_resource is AudioStream:
		var audio_box := VBoxContainer.new()
		audio_box.add_theme_constant_override("separation", 12)
		audio_box.add_child(_label("♫", 58, PURPLE, true))
		audio_box.add_child(_label("AUDIO ATTACHMENT", 13, WHITE, true))
		var play_button := _button("▶  PLAY AUDIO", PURPLE, func():
			if not is_instance_valid(attachment_audio_player):
				attachment_audio_player = AudioStreamPlayer.new()
				add_child(attachment_audio_player)
			if attachment_audio_player.playing:
				attachment_audio_player.stop()
			else:
				attachment_audio_player.stream = asset_resource as AudioStream
				attachment_audio_player.play()
		)
		audio_box.add_child(play_button)
		center.add_child(audio_box)
	elif category == "video" and asset_resource is VideoStream:
		attachment_video_player = VideoStreamPlayer.new()
		attachment_video_player.stream = asset_resource as VideoStream
		attachment_video_player.custom_minimum_size = Vector2(300, 220)
		attachment_video_player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		attachment_video_player.expand = true
		center.add_child(attachment_video_player)
		attachment_video_player.play()
	else:
		center.add_child(_label("This attachment type cannot be previewed.", 11, MUTED))
	body.add_child(center)
	var metadata := _panel(Color("#1A2133"), 12)
	var metadata_box := _padded_box(metadata, 14, 12, 14, 12)
	metadata_box.add_child(_label(str(active_attachment.get("filename", "Unnamed file")), 13, WHITE, true))
	var size_text := _format_attachment_size(int(active_attachment.get("size_bytes", 0)))
	metadata_box.add_child(_label(category.to_upper() + (("  •  " + size_text) if not size_text.is_empty() else ""), 10, MUTED))
	body.add_child(metadata)
	page.add_child(body)

func _is_attachment_asset_available(file_data: Dictionary) -> bool:
	var asset_path := str(file_data.get("asset", ""))
	if asset_path.is_empty():
		return false
	var category := str(file_data.get("category", "unknown")).to_lower()
	if category in ["document", "docs", "archive", "archives", "unknown"]:
		return ResourceLoader.exists(asset_path) or FileAccess.file_exists(asset_path)
	return ResourceLoader.exists(asset_path)

func _format_attachment_size(size_bytes: int) -> String:
	if size_bytes <= 0:
		return ""
	if size_bytes < 1024:
		return str(size_bytes) + " B"
	if size_bytes < 1048576:
		return "%.1f KB" % (float(size_bytes) / 1024.0)
	return "%.1f MB" % (float(size_bytes) / 1048576.0)

func _open_response_choices() -> void:
	if choice_submission_pending:
		return
	var episode_choices: Array = active_conversation.get("choices", [])
	if episode_choices.is_empty():
		return
	var conversation_id := str(active_conversation.get("id", active_conversation.get("name", "conversation")))
	var prompt_id := str(active_conversation.get("choice_prompt_id", "default"))
	var available_choices: Array = []
	for choice_value in episode_choices:
		if not choice_value is Dictionary:
			continue
		var choice_data: Dictionary = choice_value
		var choice_id := str(choice_data.get("id", ""))
		if choice_id.is_empty() or not bool(choice_data.get("condition_met", true)):
			continue
		var submission_key := conversation_id + "::" + prompt_id + "::" + choice_id
		if submitted_choice_ids.has(submission_key):
			continue
		if str(choice_data.get("cost_type", "invalid")) == "premium":
			var currency_id := str(choice_data.get("currency_id", "gems"))
			var balance := gems
			if is_instance_valid(episode_runtime) and is_instance_valid(episode_runtime.player_state):
				balance = episode_runtime.player_state.get_currency(currency_id)
			choice_data["available_balance"] = balance
			choice_data["affordable"] = balance >= int(choice_data.get("price", 0))
		available_choices.append(choice_data.duplicate(true))
	if available_choices.is_empty():
		_toast("No responses are currently available.")
		return
	NightwireUIOverlays.show_episode_choice_sheet(choice_layer, available_choices, func(choice: Dictionary):
		if choice_submission_pending:
			return false
		var choice_id := str(choice.get("id", ""))
		var choice_text := str(choice.get("text", ""))
		var cost_type := str(choice.get("cost_type", "invalid"))
		var submission_key := conversation_id + "::" + prompt_id + "::" + choice_id
		if choice_id.is_empty() or choice_text.is_empty() or not bool(choice.get("condition_met", true)) or submitted_choice_ids.has(submission_key):
			_toast("This response is unavailable.")
			return false
		if is_instance_valid(episode_runtime) and not episode_runtime.active_episode_id.is_empty():
			var result := request_engine_command("choice.submit", {"conversation_id": conversation_id, "prompt_id": prompt_id, "choice_id": choice_id})
			if str(result.get("status", "")) == "accepted":
				submitted_choice_ids[submission_key] = true
				episode_runtime.open_conversation(conversation_id)
				return true
			_toast(str(result.get("message", "This response is unavailable.")))
			return false
		if cost_type == "premium":
			var price := int(choice.get("price", 0))
			if price <= 0:
				_toast("This premium response is unavailable.")
			elif gems < price:
				_toast("Not enough diamonds.")
			else:
				_show_info_dialog("PREMIUM CHOICE", "Premium choice purchasing is not connected yet. No diamonds were deducted.")
			return false
		if cost_type != "free":
			_toast("This response is unavailable.")
			return false
		choice_submission_pending = true
		submitted_choice_ids[submission_key] = true
		chat_messages.append({"text": choice_text, "incoming": false, "timestamp": _current_timestamp(), "choice_id": choice_id, "choice_prompt_id": prompt_id})
		choice_submission_pending = false
		show_screen("chat")
		return true
	)

func _current_timestamp() -> String:
	var raw_time := Time.get_time_string_from_system()
	var time_parts := raw_time.split(":")
	var hour := int(time_parts[0])
	var minute := time_parts[1] if time_parts.size() > 1 else "00"
	var suffix := "AM" if hour < 12 else "PM"
	var display_hour := hour % 12
	if display_hour == 0:
		display_hour = 12
	return "%02d:%s %s" % [display_hour, minute, suffix]

func _send_message() -> void:
	if not is_instance_valid(message_input) or message_input.text.strip_edges().is_empty():
		return
	var clean_text := message_input.text.strip_edges()
	if is_instance_valid(episode_runtime) and not episode_runtime.active_episode_id.is_empty():
		var conversation_id := str(active_conversation.get("id", ""))
		var result := request_engine_command("message.send", {"conversation_id": conversation_id, "text": clean_text})
		if str(result.get("status", "")) != "accepted":
			_toast(str(result.get("message", "Message could not be sent.")))
			return
		episode_runtime.open_conversation(conversation_id)
		return
	var stamp := _current_timestamp()
	chat_messages.append({"text": clean_text, "incoming": false, "timestamp": stamp})
	show_screen("chat")

## Episode event entry point. Call screens bypass the normal app chrome.
func _find_episode_incoming_call_contact(number: String, caller_id: String = "") -> Dictionary:
	if not bool(call_capabilities.get("character_to_player", false)):
		return {}
	for contact in episode_call_contacts:
		if not bool(contact.get("enabled", false)) or not bool(contact.get("condition_met", false)):
			continue
		if not bool(contact.get("available", false)):
			continue
		if str(contact.get("direction", "character_to_player")) != "character_to_player":
			continue
		if str(contact.get("number", "")) != number:
			continue
		if not caller_id.is_empty() and str(contact.get("character_id", "")) != caller_id:
			continue
		return contact.duplicate(true)
	return {}

func present_incoming_call(number: String, duration_seconds: int = 40, avatar_asset_path: String = "", caller_id: String = "") -> void:
	if not is_ui_feature_visible("calls"):
		return
	var caller_contact := _find_episode_incoming_call_contact(number, caller_id)
	if caller_contact.is_empty():
		return
	_stop_call_audio()
	active_call_number = number
	active_call_avatar_path = avatar_asset_path if not avatar_asset_path.is_empty() else str(caller_contact.get("avatar_asset", ""))
	active_call_seconds = 0
	active_call_duration = max(1, int(caller_contact.get("duration_seconds", duration_seconds)))
	show_screen("incoming_call")

## Player-initiated calls are episode-configured. "unavailable" never auto-times out.
func present_player_call(number: String, response_mode: String = "unavailable", ring_duration_seconds: int = 18, avatar_asset_path: String = "", voicemail_asset_path: String = "", announcement: String = "", scripted_transcript: String = "", scripted_audio_asset_path: String = "") -> void:
	if not is_ui_feature_visible("calls"):
		return
	var configured_contact := _find_episode_call_contact(number)
	if configured_contact.is_empty():
		return
	response_mode = str(configured_contact.get("response_mode", "unavailable"))
	ring_duration_seconds = int(configured_contact.get("ring_duration_seconds", ring_duration_seconds))
	avatar_asset_path = str(configured_contact.get("avatar_asset", avatar_asset_path))
	voicemail_asset_path = str(configured_contact.get("voicemail_asset", voicemail_asset_path))
	announcement = str(configured_contact.get("announcement", announcement))
	scripted_transcript = str(configured_contact.get("transcript", scripted_transcript))
	scripted_audio_asset_path = str(configured_contact.get("scripted_audio_asset", scripted_audio_asset_path))
	_stop_call_audio()
	outgoing_call_token += 1
	var this_call_token := outgoing_call_token
	active_call_number = number
	active_call_avatar_path = avatar_asset_path
	outgoing_call_mode = response_mode if response_mode in ["voicemail", "scripted_answer"] else "unavailable"
	outgoing_call_ring_duration = max(1, ring_duration_seconds)
	voicemail_audio_path = voicemail_asset_path
	scripted_call_audio_path = scripted_audio_asset_path if not scripted_audio_asset_path.is_empty() else voicemail_asset_path
	scripted_call_transcript = scripted_transcript
	voicemail_message = announcement if not announcement.is_empty() else "This person is not available at the moment. Please leave a voicemail."
	show_screen("outgoing_call")
	if is_instance_valid(episode_runtime) and not episode_runtime.active_episode_id.is_empty():
		return
	if outgoing_call_mode == "voicemail":
		var ring_timer := get_tree().create_timer(float(outgoing_call_ring_duration))
		ring_timer.timeout.connect(func():
			if current_screen == "outgoing_call" and outgoing_call_mode == "voicemail" and outgoing_call_token == this_call_token:
				show_screen("voicemail")
				_play_voicemail_audio()
		)
	elif outgoing_call_mode == "scripted_answer":
		var scripted_stream: AudioStream = null
		if not scripted_call_audio_path.is_empty() and ResourceLoader.exists(scripted_call_audio_path):
			scripted_stream = load(scripted_call_audio_path) as AudioStream
		if scripted_stream == null:
			push_warning("Scripted call answer has no valid voice asset; keeping the call in the non-connected Calling state.")
			return
		var answer_timer := get_tree().create_timer(float(outgoing_call_ring_duration))
		answer_timer.timeout.connect(func():
			if current_screen != "outgoing_call" or outgoing_call_mode != "scripted_answer" or outgoing_call_token != this_call_token:
				return
			show_screen("scripted_call")
			_play_scripted_call_audio(scripted_stream, this_call_token)
		)

func _build_outgoing_call_screen(page: VBoxContainer) -> void:
	var canvas := Control.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(canvas)
	var number_label := _label(active_call_number, 28, WHITE, true)
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number_label.anchor_left = 0.10
	number_label.anchor_right = 0.90
	number_label.anchor_top = 0.15
	number_label.anchor_bottom = 0.20
	canvas.add_child(number_label)
	var status := _label("Calling...", 13, WHITE)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.anchor_left = 0.15
	status.anchor_right = 0.85
	status.anchor_top = 0.205
	status.anchor_bottom = 0.25
	canvas.add_child(status)
	var avatar := _avatar_art(202)
	if not active_call_avatar_path.is_empty() and ResourceLoader.exists(active_call_avatar_path):
		avatar.texture = load(active_call_avatar_path) as Texture2D
	avatar.anchor_left = 0.29
	avatar.anchor_right = 0.71
	avatar.anchor_top = 0.35
	avatar.anchor_bottom = 0.54
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	canvas.add_child(avatar)
	_call_action_button(canvas, "☎", Color("#C62828"), 0.41, 0.72, func(): _hang_up_outgoing_call())

func _hang_up_outgoing_call() -> void:
	if is_instance_valid(episode_runtime) and not episode_runtime.active_episode_id.is_empty():
		request_engine_command("call.hangup", {})
		return
	_hang_up_outgoing_call_ui()

func _hang_up_outgoing_call_ui() -> void:
	if current_screen in ["outgoing_call", "scripted_call", "voicemail", "incoming_call", "active_call"]:
		outgoing_call_token += 1
		_stop_call_audio()
		show_screen("chat")

func _build_scripted_call_screen(page: VBoxContainer) -> void:
	var canvas := Control.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(canvas)
	var number_label := _label(active_call_number, 28, WHITE, true)
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number_label.anchor_left = 0.10
	number_label.anchor_right = 0.90
	number_label.anchor_top = 0.15
	number_label.anchor_bottom = 0.20
	canvas.add_child(number_label)
	var status := _label("Connected", 13, WHITE)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.anchor_left = 0.15
	status.anchor_right = 0.85
	status.anchor_top = 0.205
	status.anchor_bottom = 0.25
	canvas.add_child(status)
	if subtitles_enabled and not scripted_call_transcript.is_empty():
		var transcript := _label(scripted_call_transcript, 12, Color("#D9DCE5"))
		transcript.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		transcript.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		transcript.anchor_left = 0.12
		transcript.anchor_right = 0.88
		transcript.anchor_top = 0.57
		transcript.anchor_bottom = 0.66
		canvas.add_child(transcript)
	var avatar := _avatar_art(202)
	if not active_call_avatar_path.is_empty() and ResourceLoader.exists(active_call_avatar_path):
		avatar.texture = load(active_call_avatar_path) as Texture2D
	avatar.anchor_left = 0.29
	avatar.anchor_right = 0.71
	avatar.anchor_top = 0.35
	avatar.anchor_bottom = 0.54
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	canvas.add_child(avatar)
	_call_action_button(canvas, "☎", Color("#C62828"), 0.41, 0.72, func(): _hang_up_outgoing_call())

func _play_scripted_call_audio(stream: AudioStream, call_token: int) -> void:
	if is_instance_valid(voicemail_player):
		voicemail_player.stop()
		voicemail_player.queue_free()
	voicemail_player = AudioStreamPlayer.new()
	voicemail_player.stream = stream
	add_child(voicemail_player)
	voicemail_player.finished.connect(func():
		if outgoing_call_token != call_token or current_screen != "scripted_call":
			return
		if is_instance_valid(voicemail_player):
			voicemail_player.queue_free()
			voicemail_player = null
		show_screen("chat")
	)
	voicemail_player.play()

func _build_voicemail_screen(page: VBoxContainer) -> void:
	var canvas := Control.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(canvas)
	var title := _label("VOICEMAIL", 20, WHITE, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.anchor_left = 0.08
	title.anchor_right = 0.92
	title.anchor_top = 0.20
	title.anchor_bottom = 0.26
	canvas.add_child(title)
	var announcement := _label(voicemail_message, 15, WHITE)
	announcement.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	announcement.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	announcement.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	announcement.anchor_left = 0.12
	announcement.anchor_right = 0.88
	announcement.anchor_top = 0.34
	announcement.anchor_bottom = 0.54
	canvas.add_child(announcement)
	var hangup := _call_action_button(canvas, "☎", Color("#C62828"), 0.41, 0.72, func(): _hang_up_outgoing_call())
	hangup.tooltip_text = "End call"

func _play_voicemail_audio() -> void:
	if voicemail_audio_path.is_empty() or not ResourceLoader.exists(voicemail_audio_path):
		return
	var stream := load(voicemail_audio_path) as AudioStream
	if stream == null:
		return
	if is_instance_valid(voicemail_player):
		voicemail_player.stop()
		voicemail_player.queue_free()
	voicemail_player = AudioStreamPlayer.new()
	voicemail_player.stream = stream
	add_child(voicemail_player)
	voicemail_player.finished.connect(func():
		if is_instance_valid(voicemail_player):
			voicemail_player.queue_free()
			voicemail_player = null
	)
	voicemail_player.play()

func _build_episode_call_screen(page: VBoxContainer, active: bool) -> void:
	var canvas := Control.new()
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(canvas)
	var number_label := _label(active_call_number, 28, WHITE, true)
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number_label.anchor_left = 0.10
	number_label.anchor_right = 0.90
	number_label.anchor_top = 0.135
	number_label.anchor_bottom = 0.19
	canvas.add_child(number_label)
	var subtitle := _label("00:00" if active else "Incoming phone call", 12, WHITE)
	subtitle.name = "CallTimer" if active else "CallSubtitle"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.anchor_left = 0.15
	subtitle.anchor_right = 0.85
	subtitle.anchor_top = 0.19
	subtitle.anchor_bottom = 0.23
	canvas.add_child(subtitle)
	var avatar := _avatar_art(202)
	if not active_call_avatar_path.is_empty() and ResourceLoader.exists(active_call_avatar_path):
		avatar.texture = load(active_call_avatar_path) as Texture2D
	avatar.anchor_left = 0.29
	avatar.anchor_right = 0.71
	avatar.anchor_top = 0.34
	avatar.anchor_bottom = 0.53
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	canvas.add_child(avatar)
	if active:
		_call_action_button(canvas, "☎", Color("#C62828"), 0.41, 0.72, func(): _finish_episode_call())
		var timer := Timer.new()
		timer.wait_time = 1.0
		timer.autostart = true
		timer.timeout.connect(func():
			if current_screen != "active_call":
				timer.stop()
				return
			active_call_seconds += 1
			var label := canvas.get_node_or_null("CallTimer") as Label
			if label != null:
				label.text = "%02d:%02d" % [int(active_call_seconds / 60), active_call_seconds % 60]
			if active_call_seconds >= active_call_duration:
				_finish_episode_call()
		)
		canvas.add_child(timer)
	else:
		_call_action_button(canvas, "☎", Color("#C62828"), 0.23, 0.72, func(): _decline_episode_call(), "Decline")
		_call_action_button(canvas, "☎", Color("#4CAF50"), 0.59, 0.72, func(): _accept_episode_call(), "Accept")

func _call_action_button(parent: Control, symbol: String, tint: Color, x: float, y: float, action: Callable, caption: String = "") -> Button:
	var button := Button.new()
	button.text = symbol
	button.anchor_left = x
	button.anchor_right = x + 0.18
	button.anchor_top = y
	button.anchor_bottom = y + 0.08
	button.add_theme_font_size_override("font_size", 32)
	NightwireUITheme.style_button(button, tint, WHITE, 72.0)
	button.pressed.connect(action)
	parent.add_child(button)
	if not caption.is_empty():
		var label := _label(caption, 11, WHITE)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.anchor_left = x
		label.anchor_right = x + 0.18
		label.anchor_top = y + 0.085
		label.anchor_bottom = y + 0.12
		parent.add_child(label)
	return button

func _accept_episode_call() -> void:
	if is_instance_valid(episode_runtime) and not episode_runtime.active_episode_id.is_empty():
		var result := request_engine_command("call.accept", {})
		if str(result.get("status", "")) != "accepted":
			_toast(str(result.get("message", "Call could not be accepted.")))
		return
	active_call_seconds = 0
	show_screen("active_call")

func _decline_episode_call() -> void:
	if is_instance_valid(episode_runtime) and not episode_runtime.active_episode_id.is_empty():
		var result := request_engine_command("call.decline", {})
		if str(result.get("status", "")) != "accepted":
			_toast(str(result.get("message", "Call could not be declined.")))
		return
	show_screen("chat")

func _finish_episode_call() -> void:
	if is_instance_valid(episode_runtime) and not episode_runtime.active_episode_id.is_empty():
		request_engine_command("call.hangup", {})
		return
	_finish_episode_call_ui()

func _finish_episode_call_ui() -> void:
	if current_screen != "active_call":
		return
	var post_call_messages: Array = active_conversation.get("post_call_messages", [])
	if not post_call_messages.is_empty():
		chat_new_messages_start = chat_messages.size()
		for message_value in post_call_messages:
			if message_value is Dictionary:
				chat_messages.append(message_value.duplicate(true))
	else:
		chat_new_messages_start = -1
	show_screen("chat")
	call_deferred("_scroll_chat_to_bottom")

func _new_messages_divider() -> Control:
	var outer := CenterContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pill := PanelContainer.new()
	pill.custom_minimum_size = Vector2(154, 32)
	pill.add_theme_stylebox_override("panel", _flat(INCOMING, 18))
	var label := _label("♧  NEW MESSAGES", 11, WHITE, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pill.add_child(label)
	outer.add_child(pill)
	return outer

func _scroll_chat_to_bottom() -> void:
	if is_instance_valid(chat_scroll):
		chat_scroll.scroll_vertical = int(chat_scroll.get_v_scroll_bar().max_value)

func _build_dialer_screen(page: VBoxContainer) -> void:
	var header := _button("‹   Apps / Call", NAVY, func(): show_screen("apps"))
	header.custom_minimum_size = Vector2(0, 56)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(header)
	call_number = LineEdit.new()
	call_number.placeholder_text = "Enter phone number"
	call_number.alignment = HORIZONTAL_ALIGNMENT_CENTER
	call_number.add_theme_font_size_override("font_size", 22)
	call_number.custom_minimum_size.y = 52
	call_number.add_theme_stylebox_override("normal", _flat(WHITE, 0))
	page.add_child(call_number)
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(center)
	var grid := GridContainer.new()
	grid.columns = 3
	var viewport_size := get_viewport_rect().size
	var key_size := _responsive_dialer_key_size(viewport_size)
	grid.add_theme_constant_override("h_separation", int(round(clampf(viewport_size.x * 0.025, 8.0, 12.0))))
	grid.add_theme_constant_override("v_separation", int(round(clampf(viewport_size.y * 0.014, 6.0, 9.0))))
	center.add_child(grid)
	var keys := ["1","2","3","4","5","6","7","8","9","*","0","#"]
	var letters := ["","ABC","DEF","GHI","JKL","MNO","PQRS","TUV","WXYZ","","+",""]
	for i in range(keys.size()):
		var key: String = str(keys[i])
		var b := _button(key + "\n" + str(letters[i]), FIELD, func(): call_number.text += key)
		b.custom_minimum_size = key_size
		b.add_theme_color_override("font_color", Color("#353846"))
		grid.add_child(b)
	var dialer_actions := HBoxContainer.new()
	dialer_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	dialer_actions.add_theme_constant_override("separation", 18)
	var delete_key := _button("⌫", Color("#E4E6EC"), func():
		if not call_number.text.is_empty():
			call_number.text = call_number.text.substr(0, call_number.text.length() - 1)
	)
	delete_key.custom_minimum_size = Vector2(52, 48)
	delete_key.add_theme_color_override("font_color", Color("#343846"))
	dialer_actions.add_child(delete_key)
	var call_btn := _button("☎", GREEN, func():
		if call_number.text.strip_edges().length() < 3:
			_toast("Enter a valid number first.")
		else:
			var configured_contact := _find_episode_call_contact(call_number.text.strip_edges())
			if configured_contact.is_empty():
				_toast("This number is not an available episode contact.")
			else:
				_start_configured_player_call(configured_contact)
	)
	call_btn.custom_minimum_size = Vector2(64, 60)
	dialer_actions.add_child(call_btn)
	var clear_key := _button("CLEAR", Color("#E4E6EC"), func(): call_number.clear())
	clear_key.custom_minimum_size = Vector2(60, 48)
	clear_key.add_theme_color_override("font_color", Color("#343846"))
	dialer_actions.add_child(clear_key)
	page.add_child(dialer_actions)
	_build_bottom_nav(page)

func _build_dedicated_feature_screen(page: VBoxContainer, screen_id: String) -> void:
	if screen_id == "story":
		_build_story_viewer(page)
		return
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", _flat(NAVY, 0))
	var header_box := _padded_box(header, 14, 10, 14, 10)
	var header_row := HBoxContainer.new()
	header_box.add_child(header_row)
	var back := _button("‹", NAVY, func(): show_screen("home" if screen_id in ["puzzle", "achievements"] else "apps"))
	back.custom_minimum_size.x = 38
	header_row.add_child(back)
	var title_text: String = str({"puzzle":"DAILY REWARDS", "webfox":"WEBFOX", "map":"MAP", "achievements":"ACHIEVEMENTS", "gallery":"GALLERY", "evidence":"EVIDENCE BOARD"}.get(screen_id, "NIGHTWIRE"))
	var title_label := _label(title_text, 17, WHITE, true)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(title_label)
	var progression_summary := str(ui_feature_content.get("progression_summary", ""))
	if screen_id in ["puzzle", "achievements"] and not progression_summary.is_empty():
		header_row.add_child(_label(progression_summary, 13, WHITE, true))
	header_row.add_child(_currency_pill("●", str(coins), GOLD))
	header_row.add_child(_currency_pill("◆", str(gems), Color("#B58BFF")))
	page.add_child(header)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 18)
	scroll.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(body)
	match screen_id:
		"puzzle":
			var puzzle_subtitle := str(ui_feature_content.get("puzzle_subtitle", ""))
			if not puzzle_subtitle.is_empty():
				body.add_child(_label(puzzle_subtitle, 13, MUTED))
			var rewards: Array = ui_feature_content.get("daily_rewards", [])
			if rewards.is_empty():
				body.add_child(_label("No daily rewards are configured for this episode.", 12, MUTED))
			for reward_value in rewards:
				var reward: Dictionary = reward_value if reward_value is Dictionary else {}
				var locked := bool(reward.get("locked", false))
				var reward_card := _panel(Color("#AEBBCB") if locked else Color("#DCE7F0"), 16)
				var reward_box := _padded_box(reward_card, 16, 18, 16, 18)
				reward_box.add_child(_label(("🔒  " if locked else "✦  ") + str(reward.get("title", "DAILY REWARD")), 15, Color("#273449"), true))
				reward_box.add_child(_label(str(reward.get("description", "Reward details are supplied by this episode.")), 13, Color("#3D5068"), true))
				var progress := ProgressBar.new()
				progress.custom_minimum_size.y = 12
				progress.value = clampf(float(reward.get("progress", 0.0)), 0.0, 100.0)
				reward_box.add_child(progress)
				var reward_id := str(reward.get("id", ""))
				var claimed := is_instance_valid(episode_runtime) and not episode_runtime.active_episode_id.is_empty() and episode_runtime.player_state.has_episode_event(episode_runtime.active_episode_id, "reward:" + reward_id)
				var claim_label := "CLAIMED" if claimed else ("LOCKED" if locked else "CLAIM REWARD")
				var claim := _button(claim_label, GOLD if not locked and not claimed else Color("#778397"), func():
					if is_instance_valid(episode_runtime) and not episode_runtime.active_episode_id.is_empty():
						var claim_result := request_engine_command("reward.claim", {"reward_id": reward_id})
						if str(claim_result.get("status", "")) == "accepted":
							_toast("Reward claimed.")
							show_screen("puzzle")
						else:
							_toast(str(claim_result.get("message", "Reward could not be claimed.")))
					else:
						_show_info_dialog("REWARD PREVIEW", "No episode is active, so no reward has been claimed.")
				)
				claim.disabled = locked or claimed or not bool(reward.get("claimable", false))
				reward_box.add_child(claim)
				body.add_child(reward_card)
			body.add_child(_label("DAILY REWARDS", 18, WHITE, true))
			body.add_child(_label("Reset timing and claim eligibility are supplied by episode state.", 12, MUTED))
			body.add_child(_button("RESET OPTIONS", NAVY, func():
				_show_reward_reset_confirmation(ui_feature_content.get("reward_reset", {}))
			))
		"webfox":
			var search_strip := _panel(Color("#493078"), 12)
			var search_box := _padded_box(search_strip, 12, 10, 12, 10)
			search_box.add_child(_label("🔒  Secure search", 13, WHITE))
			body.add_child(search_strip)
			var fox_card := _panel(Color("#E9EAF0"), 18)
			var fox_box := _padded_box(fox_card, 18, 28, 18, 28)
			var fox_mark := _label("🦊", 64, Color("#7654C9"), true)
			fox_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			fox_box.add_child(fox_mark)
			var fox_title := _label("WebFox", 24, Color("#292B38"), true)
			fox_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			fox_box.add_child(fox_title)
			var web_input := LineEdit.new()
			web_input.name = "WebFoxSearchInput"
			web_input.placeholder_text = "Search the web"
			web_input.custom_minimum_size.y = 48
			fox_box.add_child(web_input)
			var search_button := _button("SEARCH", PURPLE, func(): _submit_webfox_search(web_input.text))
			web_input.text_submitted.connect(_submit_webfox_search)
			fox_box.add_child(search_button)
			body.add_child(fox_card)
		"map":
			_build_episode_map(body)
		"achievements":
			var achievements: Array = ui_feature_content.get("achievements", [])
			if achievements.is_empty():
				body.add_child(_label("No achievements are configured for this episode yet.", 12, MUTED))
			for achievement_value in achievements:
				if not achievement_value is Dictionary:
					continue
				var achievement_data: Dictionary = achievement_value
				var achievement_id := str(achievement_data.get("id", ""))
				var achievement_status: Dictionary = episode_runtime.get_achievement_status(achievement_id) if is_instance_valid(episode_runtime) else {"status": "rejected"}
				var claimed := bool(achievement_status.get("claimed", false))
				var eligible := bool(achievement_status.get("eligible", false))
				var can_claim := bool(achievement_status.get("can_claim", false))
				var status_text := "✦   REWARD CLAIMED" if claimed else ("✦   READY TO CLAIM" if eligible else "○   IN PROGRESS")
				var status_color := Color("#7D633A") if claimed or eligible else Color("#606775")
				var achievement := _panel(Color("#F2E8D5") if claimed or eligible else Color("#D8DAE1"), 12)
				var achievement_box := _padded_box(achievement, 14, 12, 14, 12)
				achievement_box.add_child(_label(status_text, 10, status_color, true))
				achievement_box.add_child(_label(str(achievement_data.get("title", "Achievement")), 14, Color("#25232A"), true))
				achievement_box.add_child(_label(str(achievement_data.get("description", "")), 11, Color("#77727A")))
				var reward_payload: Dictionary = achievement_data.get("payload", {}) if achievement_data.get("payload", {}) is Dictionary else {}
				var reward_currencies: Dictionary = reward_payload.get("currencies", {}) if reward_payload.get("currencies", {}) is Dictionary else {}
				var reward_summary := PackedStringArray()
				for currency_id in reward_currencies:
					reward_summary.append("+%s %s" % [str(reward_currencies[currency_id]), str(currency_id)])
				for item_id in reward_payload.get("items", []):
					reward_summary.append("ITEM: " + str(item_id))
				if not reward_summary.is_empty():
					achievement_box.add_child(_label("REWARD  •  " + "  /  ".join(reward_summary), 10, Color("#8A6A35"), true))
				var claim_button := _button("CLAIM REWARD" if can_claim else ("CLAIMED" if claimed else "NOT YET UNLOCKED"), GOLD if can_claim else Color("#778397"), func():
					if not is_instance_valid(episode_runtime):
						_toast("Episode runtime is unavailable.")
						return
					var claim_result := request_engine_command("achievement.claim", {"achievement_id": achievement_id})
					if str(claim_result.get("status", "")) == "accepted":
						_toast("Achievement reward claimed.")
						show_screen("achievements")
					else:
						_toast(str(claim_result.get("message", "Achievement reward could not be claimed.")))
				)
				claim_button.custom_minimum_size.y = 48
				claim_button.disabled = not can_claim
				achievement_box.add_child(claim_button)
				body.add_child(achievement)
		"evidence":
			_build_evidence_board(body)
		"gallery":
			var grid := GridContainer.new()
			grid.columns = 3
			grid.add_theme_constant_override("h_separation", 8)
			grid.add_theme_constant_override("v_separation", 8)
			var gallery_items: Array = ui_feature_content.get("gallery_items", [])
			for item_value in gallery_items:
				var item: Dictionary = item_value if item_value is Dictionary else {"title": str(item_value)}
				var item_title := str(item.get("title", "MEDIA"))
				var is_video := str(item.get("type", "image")).to_lower() == "video"
				var tile := _button(item_title + ("\n▶" if is_video else ""), Color("#283044"), func():
					_open_ui_media_item(item, "gallery")
				)
				tile.custom_minimum_size = Vector2(0, 105)
				var asset := str(item.get("asset", ""))
				if not asset.is_empty() and ResourceLoader.exists(asset):
					var texture := TextureRect.new()
					texture.texture = load(asset) as Texture2D
					texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
					texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
					texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
					tile.add_child(texture)
					tile.move_child(texture, 0)
				grid.add_child(tile)
			if gallery_items.is_empty():
				body.add_child(_label("No gallery media is available in this episode.", 12, MUTED))
			else:
				body.add_child(grid)

func _build_evidence_board(body: VBoxContainer) -> void:
	body.add_child(_label("RECOVERED INTELLIGENCE", 11, Color("#B58BFF"), true))
	body.add_child(_label("Evidence recovered by the episode-authorized hacker appears here. Unverified leads remain hidden.", 12, MUTED))
	var discovered: Array = []
	if is_instance_valid(episode_runtime) and is_instance_valid(episode_runtime.world_director):
		var world_snapshot: Dictionary = episode_runtime.world_director.snapshot()
		for intelligence_value in world_snapshot.get("hacker_intelligence", []):
			if not intelligence_value is Dictionary:
				continue
			for evidence_value in intelligence_value.get("evidence", []):
				if not evidence_value is Dictionary:
					continue
				var evidence_id := str(evidence_value.get("id", ""))
				var already_added := false
				for existing_value in discovered:
					if str(existing_value.get("id", "")) == evidence_id:
						already_added = true
						break
				if not already_added and not evidence_id.is_empty():
					discovered.append(evidence_value.duplicate(true))
	if discovered.is_empty():
		var empty_card := _panel(Color("#20283A"), 14)
		var empty_box := _padded_box(empty_card, 16, 20, 16, 20)
		var lock_label := _label("◈", 34, Color("#B58BFF"), true)
		lock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_box.add_child(lock_label)
		empty_box.add_child(_label("NO RECOVERED EVIDENCE", 14, WHITE, true))
		empty_box.add_child(_label("Keep investigating. The board updates when the story reveals verified evidence.", 12, MUTED))
		body.add_child(empty_card)
		return
	for evidence_value in discovered:
		var evidence: Dictionary = evidence_value
		var card := _panel(Color("#20283A"), 14)
		var card_box := _padded_box(card, 14, 14, 14, 14)
		card_box.add_child(_label("✦  VERIFIED EVIDENCE", 10, Color("#B58BFF"), true))
		card_box.add_child(_label(str(evidence.get("title", "Recovered evidence")), 16, WHITE, true))
		card_box.add_child(_label(str(evidence.get("description", "No additional details available.")), 12, Color("#C0C7D5")))
		var source_id := str(evidence.get("source_conversation_id", ""))
		if not source_id.is_empty():
			card_box.add_child(_label("SOURCE  •  " + source_id.replace("_", " ").to_upper(), 9, MUTED))
		body.add_child(card)

func _submit_webfox_search(raw_query: String) -> void:
	var query := raw_query.strip_edges()
	if query.is_empty():
		webfox_search_status = "invalid"
		_toast("Enter a search term.")
		return
	webfox_last_query = query
	webfox_search_status = "unavailable"
	_toast("WebFox search is not connected yet. No search results were generated.")

func _share_map_place(location: Dictionary) -> void:
	var place_name := str(location.get("name", "Unknown place"))
	var description := str(location.get("description", ""))
	var hours := str(location.get("hours", ""))
	last_map_share_payload = place_name
	if not description.is_empty():
		last_map_share_payload += "\n" + description
	if not hours.is_empty():
		last_map_share_payload += "\n" + hours
	DisplayServer.clipboard_set(last_map_share_payload)
	_toast("Place details copied. Paste them into your preferred sharing app.")

func _build_episode_map(body: VBoxContainer) -> void:
	var locations: Array = ui_feature_content.get("map_locations", [])
	var selector_panel := _panel(NAVY, 14)
	var selector_box := _padded_box(selector_panel, 12, 10, 12, 10)
	var selector_row := HBoxContainer.new()
	selector_row.add_theme_constant_override("separation", 8)
	selector_box.add_child(selector_row)
	var location_picker := OptionButton.new()
	location_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	location_picker.add_item("Choose a place")
	var selected_index := 0
	for location_index in range(locations.size()):
		var location_value = locations[location_index]
		var location: Dictionary = location_value if location_value is Dictionary else {"name": str(location_value)}
		var location_id := str(location.get("id", location.get("name", "")))
		location_picker.add_item(str(location.get("name", "Location")))
		if location_id == selected_map_location_id:
			selected_index = location_index + 1
	if selected_index == 0 and not locations.is_empty():
		var first_location: Dictionary = locations[0] if locations[0] is Dictionary else {"name": str(locations[0])}
		selected_map_location_id = str(first_location.get("id", first_location.get("name", "")))
		selected_index = 1
	location_picker.select(selected_index)
	selector_row.add_child(location_picker)
	selector_row.add_child(_button("×", NAVY, func(): show_screen("apps")))
	body.add_child(selector_panel)

	var map_panel := _panel(Color("#D8DDE4"), 14)
	map_panel.custom_minimum_size.y = 290
	map_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var map_content := Control.new()
	map_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_panel.add_child(map_content)
	var map_asset := str(ui_feature_content.get("map_asset", ""))
	if not map_asset.is_empty() and ResourceLoader.exists(map_asset):
		var map_texture := TextureRect.new()
		map_texture.texture = load(map_asset) as Texture2D
		map_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		map_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		map_texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		map_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		map_content.add_child(map_texture)
	else:
		var map_art := _label("⌖", 72, Color("#53647B"), true)
		map_art.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		map_content.add_child(map_art)
	var map_controls := VBoxContainer.new()
	map_controls.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	map_controls.anchor_left = 1.0
	map_controls.anchor_right = 1.0
	map_controls.offset_left = -54
	map_controls.offset_right = -8
	map_controls.offset_top = 10
	map_controls.add_child(_button("+", WHITE, func():
		map_zoom_level = minf(3.0, map_zoom_level + 0.25)
		_toast("Map zoom: %.2fx" % map_zoom_level)
	))
	map_controls.add_child(_button("−", WHITE, func():
		map_zoom_level = maxf(0.75, map_zoom_level - 0.25)
		_toast("Map zoom: %.2fx" % map_zoom_level)
	))
	map_content.add_child(map_controls)
	var attribution := _label(str(ui_feature_content.get("map_attribution", "Map artwork supplied by this episode.")), 9, Color("#53647B"))
	attribution.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	attribution.anchor_top = 1.0
	attribution.anchor_bottom = 1.0
	attribution.offset_left = 8
	attribution.offset_top = -22
	attribution.offset_bottom = -5
	map_content.add_child(attribution)
	body.add_child(map_panel)

	var place_sheet := VBoxContainer.new()
	place_sheet.add_theme_constant_override("separation", 9)
	body.add_child(place_sheet)
	if locations.is_empty():
		place_sheet.add_child(_label("No places are configured for this episode.", 12, MUTED))
	else:
		var selected_value = locations[selected_index - 1]
		var selected_location: Dictionary = selected_value if selected_value is Dictionary else {"name": str(selected_value)}
		_populate_map_place_sheet(place_sheet, selected_location)
	location_picker.disabled = locations.is_empty()
	location_picker.item_selected.connect(func(index: int):
		if index > 0 and index - 1 < locations.size():
			var selected_value = locations[index - 1]
			var selected_location: Dictionary = selected_value if selected_value is Dictionary else {"name": str(selected_value)}
			selected_map_location_id = str(selected_location.get("id", selected_location.get("name", "")))
			for child in place_sheet.get_children():
				child.queue_free()
			_populate_map_place_sheet(place_sheet, selected_location)
	)

func _populate_map_place_sheet(sheet: VBoxContainer, location: Dictionary) -> void:
	var title := _label(str(location.get("name", "Unknown place")), 17, Color("#252833"), true)
	sheet.add_child(title)
	var description := _label(str(location.get("description", "")), 12, MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sheet.add_child(description)
	var place_id := str(location.get("id", location.get("name", "")))
	var user_rating := int(map_user_ratings.get(place_id, location.get("user_rating", 0)))
	var photos: Array = location.get("photos", [])
	if not photos.is_empty():
		var photo_row := HBoxContainer.new()
		photo_row.add_theme_constant_override("separation", 7)
		for photo_value in photos:
			var photo_path := str(photo_value)
			var photo_card := _panel(Color("#DDE1E8"), 10)
			photo_card.custom_minimum_size = Vector2(118, 76)
			if not photo_path.is_empty() and ResourceLoader.exists(photo_path):
				var photo := TextureRect.new()
				photo.texture = load(photo_path) as Texture2D
				photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
				photo_card.add_child(photo)
			else:
				var unavailable := _label("PHOTO", 10, MUTED, true)
				unavailable.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
				photo_card.add_child(unavailable)
			photo_row.add_child(photo_card)
		sheet.add_child(photo_row)
	var hours := _label("◷  " + str(location.get("hours", "Hours not provided")), 11, Color("#454B58"))
	sheet.add_child(hours)
	var rating := float(location.get("rating", 0.0))
	var review_count := int(location.get("review_count", 0))
	sheet.add_child(_label("★  %.1f   •   %d reviews" % [rating, review_count], 13, Color("#8A672B"), true))
	var distribution: Array = location.get("rating_distribution", [])
	for distribution_value in distribution:
		var distribution_data: Dictionary = distribution_value if distribution_value is Dictionary else {}
		var distribution_row := HBoxContainer.new()
		distribution_row.add_child(_label(str(distribution_data.get("stars", 5)) + " ★", 9, MUTED))
		var bar := ProgressBar.new()
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.custom_minimum_size.y = 7
		bar.show_percentage = false
		bar.value = clampf(float(distribution_data.get("percent", 0.0)), 0.0, 100.0)
		distribution_row.add_child(bar)
		sheet.add_child(distribution_row)
	var reviews: Array = location.get("reviews", [])
	for review_value in reviews:
		var review: Dictionary = review_value if review_value is Dictionary else {"text": str(review_value)}
		var review_card := _panel(Color("#F1F2F5"), 10)
		var review_box := _padded_box(review_card, 10, 8, 10, 8)
		review_box.add_child(_label(str(review.get("name", "Player")) + "  •  " + str(review.get("rating", "")) + " ★", 10, Color("#333846"), true))
		review_box.add_child(_label(str(review.get("text", "")), 11, Color("#555B68")))
		sheet.add_child(review_card)
	sheet.add_child(_label("RATE THIS PLACE", 10, MUTED, true))
	var stars_row := HBoxContainer.new()
	for star in range(1, 6):
		var star_value := star
		stars_row.add_child(_button("★" if star_value <= user_rating else "☆", CREAM, func():
			if is_instance_valid(episode_runtime) and not episode_runtime.active_episode_id.is_empty():
				var result := request_engine_command("map.place.rate", {"place_id": place_id, "rating": star_value})
				if str(result.get("status", "")) != "accepted":
					_toast(str(result.get("message", "Place rating was rejected.")))
					return
			map_user_ratings[place_id] = star_value
			selected_map_location_id = place_id
			_toast("Your rating is saved.")
			show_screen("map")
		))
	sheet.add_child(stars_row)
	var is_saved := map_saved_places.has(place_id)
	var action_row := HBoxContainer.new()
	action_row.add_child(_button("♥  " + ("SAVED" if is_saved else "SAVE"), NAVY, func():
		var should_save := not map_saved_places.has(place_id)
		if is_instance_valid(episode_runtime) and not episode_runtime.active_episode_id.is_empty():
			var result := request_engine_command("map.place.save", {"place_id": place_id, "saved": should_save})
			if str(result.get("status", "")) != "accepted":
				_toast(str(result.get("message", "Place save was rejected.")))
				return
		if should_save:
			map_saved_places.append(place_id)
		else:
			map_saved_places.erase(place_id)
		selected_map_location_id = place_id
		show_screen("map")
	))
	action_row.add_child(_button("↗  SHARE", NAVY, func():
		_share_map_place(location)
	))
	sheet.add_child(action_row)

func _build_story_viewer(page: VBoxContainer) -> void:
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", _flat(Color.BLACK, 0))
	var header_box := _padded_box(header, 14, 12, 14, 12)
	var row := HBoxContainer.new()
	header_box.add_child(row)
	row.add_child(_button("‹", Color.BLACK, func(): show_screen("home")))
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_child(_label(str(active_story.get("name", "STORY")), 13, WHITE, true))
	identity.add_child(_label(str(active_story.get("subtitle", "EPISODE MEDIA")), 10, MUTED))
	row.add_child(identity)
	page.add_child(header)
	var media := ColorRect.new()
	media.color = Color("#101522")
	media.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(media)
	var media_path := str(active_story.get("asset", ""))
	if not media_path.is_empty() and ResourceLoader.exists(media_path):
		var story_texture := TextureRect.new()
		story_texture.texture = load(media_path) as Texture2D
		story_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		story_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		story_texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		story_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		media.add_child(story_texture)
	else:
		var media_label := _label("STORY MEDIA UNAVAILABLE", 14, MUTED, true)
		media_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		media.add_child(media_label)
	var caption_text := str(active_story.get("caption", ""))
	if not caption_text.is_empty():
		var caption := _label(caption_text, 13, WHITE, true)
		caption.anchor_left = 0.05
		caption.anchor_right = 0.95
		caption.anchor_top = 0.82
		caption.anchor_bottom = 0.98
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		media.add_child(caption)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 26)
	var like_button := _button("♥  LIKED" if bool(active_story.get("liked", false)) else "♡  LIKE", NAVY, func():
		active_story["liked"] = not bool(active_story.get("liked", false))
		var active_story_id := str(active_story.get("id", ""))
		for story_index in range(episode_stories.size()):
			if str(episode_stories[story_index].get("id", "")) == active_story_id:
				episode_stories[story_index]["liked"] = bool(active_story.get("liked", false))
				break
		show_screen("story")
	)
	actions.add_child(like_button)
	actions.add_child(_button("▤  COMMENTS", NAVY, func():
		var comments: Array = active_story.get("comments", [])
		var lines := PackedStringArray()
		for comment_value in comments:
			if comment_value is Dictionary:
				lines.append(str(comment_value.get("name", "Player")) + ": " + str(comment_value.get("text", "")))
			else:
				lines.append(str(comment_value))
		var comment_text := "\n".join(lines) if not lines.is_empty() else "No comments yet."
		_show_info_dialog("COMMENTS", comment_text)
	))
	page.add_child(actions)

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
	var shop_title := _label("THE SHOP", 18, WHITE, true)
	shop_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	header_row.add_child(shop_title)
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
	_add_episode_banner(body)

	# Featured packages are deliberately presentation-only until a real store is integrated.
	var featured: Array = ui_feature_content.get("featured_shop_offers", [])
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
		price_button.custom_minimum_size = Vector2(104, 44)
		content_row.add_child(price_button)
		card_box.add_child(content_row)
		body.add_child(card)

	var offers: Array = ui_feature_content.get("shop_offers", [])
	if featured.is_empty() and offers.is_empty():
		var empty_offers := _label("Offers will appear here when this episode has configured a shop.", 12, MUTED)
		empty_offers.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_offers.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(empty_offers)
	var visible_offer_count: int = offers.size() if shop_more_expanded else mini(3, offers.size())
	for offer_index in range(visible_offer_count):
		var offer: Dictionary = offers[offer_index]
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
		buy.custom_minimum_size = Vector2(82, 44)
		offer_row.add_child(buy)
		body.add_child(offer_card)

	var more := _button("＋  " + ("HIDE OFFER DETAILS" if shop_more_expanded else "MORE OFFERS"), Color("#58327A"), func():
		shop_more_expanded = not shop_more_expanded
		show_screen("shop")
	)
	body.add_child(more)
	if shop_more_expanded:
		body.add_child(_label("%d configured gem packages are listed above. Regional offers can be changed without changing this screen." % offers.size(), 11, MUTED))
	var restore := _button("RESTORE PURCHASES", Color("#21113A"), func(): _toast("Restore purchases will be connected to the app store before release."))
	restore.add_theme_color_override("font_color", MUTED)
	body.add_child(restore)
	_build_bottom_nav(page)

func _build_bottom_nav(page: VBoxContainer) -> void:
	page.add_child(NightwireUIComponents.bottom_navigation(current_screen, func(target: String): show_screen(target), feature_state, get_viewport_rect().size))

func _open_drawer() -> void:
	NightwireUIDrawer.open(
		drawer_layer,
		get_viewport_rect().size.x,
		func(): _close_drawer(),
		func(message: String): _handle_drawer_action(message),
		str(player_profile_data.get("identifier", ""))
	)

func _handle_drawer_action(message: String) -> void:
	var action := message.replace(" selected.", "")
	match action:
		"SAVE / LOAD GAME PROGRESS":
			_show_save_load_dialog()
		"RESET EPISODE", "RESTART STORY", "DELETE ACCOUNT":
			_show_destructive_confirmation(action)
		"Language: English":
			_show_language_selector()
		"Subtitles: Off", "Subtitles: On":
			_show_subtitle_toggle()
		"Notifications: Off", "Notifications: On":
			_show_notification_permission_dialog()
		"OPEN HELP CENTER":
			_show_info_dialog("HELP CENTER", "Help and support destinations will be configured before release.")
		"Privacy Policy":
			_show_info_dialog("PRIVACY POLICY", "The final privacy policy URL will be connected before release.")
		"Data analysis and opt-out":
			_show_info_dialog("DATA & PRIVACY", "Analytics is optional. Your current consent choice is stored on this device.")
		"Personalized offerings":
			_show_info_dialog("PERSONALIZED OFFERINGS", "Personalized offers are not active in this UI prototype.")
		"Subscribe to our newsletter":
			_show_info_dialog("NEWSLETTER", "Newsletter signup will be connected only if enabled for the final release.")
		_:
			_toast(action)

func _show_add_contact_dialog() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "ADD CONTACT"
	dialog.dialog_text = "Enter a contact identifier to preview a new request."
	dialog.ok_button_text = "CONTINUE"
	dialog.cancel_button_text = "CANCEL"
	var contact_input := LineEdit.new()
	contact_input.placeholder_text = "+1 000 000"
	contact_input.custom_minimum_size.x = 270
	dialog.add_child(contact_input)
	add_child(dialog)
	dialog.confirmed.connect(func():
		var value := contact_input.text.strip_edges()
		dialog.queue_free()
		if value.length() < 3:
			_toast("Enter a valid contact identifier.")
		else:
			_toast("Contact request preview for " + value + ". Contact service will be connected later.")
	)
	dialog.canceled.connect(func(): dialog.queue_free())
	_popup_dialog_responsive(dialog, Vector2i(340, 190))

func _show_save_load_dialog() -> void:
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	var intro := _label("Three local save slots. Story progress, choices, messages and player data are stored on this device.", 12, MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(intro)
	for index in range(3):
		var slot_number := index + 1
		var slot_info := episode_runtime.save_service.get_slot_info(slot_number) if is_instance_valid(episode_runtime) else {"status": "empty"}
		var is_saved := str(slot_info.get("status", "")) == "accepted"
		var episode_id := str(slot_info.get("episode_id", ""))
		var slot_description := "EMPTY"
		if is_saved:
			var saved_at := int(slot_info.get("saved_at_unix", 0))
			var date_text := Time.get_datetime_string_from_unix_time(saved_at, true) if saved_at > 0 else "Saved"
			slot_description = (episode_id if not episode_id.is_empty() else "PLAYER DATA") + "\n" + date_text
		var slot_row := HBoxContainer.new()
		slot_row.add_theme_constant_override("separation", 6)
		var slot_label := _label("SLOT 0%d   •   %s" % [slot_number, slot_description], 10, WHITE, true)
		slot_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slot_row.add_child(slot_label)
		var load_button: Button
		var save_button := _button("SAVE", PURPLE, func():
			_save_game_slot(slot_number, slot_label, load_button)
		)
		save_button.custom_minimum_size.x = 62
		save_button.size_flags_horizontal = Control.SIZE_SHRINK_END
		slot_row.add_child(save_button)
		load_button = _button("LOAD", Color("#293247"), func():
			_load_game_slot(slot_number, modal_layer)
		)
		load_button.custom_minimum_size.x = 62
		load_button.size_flags_horizontal = Control.SIZE_SHRINK_END
		load_button.disabled = not is_saved
		slot_row.add_child(load_button)
		content.add_child(slot_row)
	_show_custom_modal("SAVE / LOAD GAME PROGRESS", "", content, [{"text": "CLOSE", "color": NAVY, "action": func(): pass}])

func _save_game_slot(slot_number: int, slot_label: Label, load_button: Button) -> void:
	if not is_instance_valid(episode_runtime):
		_toast("Save service is unavailable.")
		return
	var result := episode_runtime.save_slot(slot_number)
	if str(result.get("status", "")) != "accepted":
		_toast(str(result.get("message", "Save failed.")))
		return
	var episode_id := str(result.get("episode_id", ""))
	var saved_at := int(result.get("saved_at_unix", 0))
	var date_text := Time.get_datetime_string_from_unix_time(saved_at, true) if saved_at > 0 else "Saved"
	slot_label.text = "SLOT 0%d   •   %s\n%s" % [slot_number, episode_id if not episode_id.is_empty() else "PLAYER DATA", date_text]
	load_button.disabled = false
	_toast("Game progress saved to Slot 0%d." % slot_number)

func _load_game_slot(slot_number: int, dialog: Node) -> void:
	if not is_instance_valid(episode_runtime):
		_toast("Save service is unavailable.")
		return
	var result := episode_runtime.load_slot(slot_number)
	if str(result.get("status", "")) != "accepted":
		_toast(str(result.get("message", "Save could not be loaded.")))
		return
	var saved_data := episode_runtime.player_state.snapshot()
	_sync_player_state_snapshot(saved_data, false)
	player_profile_data["name"] = str(saved_data.get("display_name", "Player"))
	var saved_profile: Dictionary = saved_data.get("profile", {})
	profile_bio = _normalize_profile_bio(saved_profile.get("bio", {}))
	selected_avatar = int(saved_profile.get("avatar_id", selected_avatar))
	selected_frame = int(saved_profile.get("frame_id", selected_frame))
	selected_background = int(saved_profile.get("background_id", selected_background))
	var saved_preferences: Dictionary = saved_data.get("preferences", {})
	subtitles_enabled = bool(saved_preferences.get("subtitles", subtitles_enabled))
	achievement_notifications_enabled = bool(saved_preferences.get("notifications", achievement_notifications_enabled))
	consent_decided = bool(saved_preferences.get("analytics_consent_decided", consent_decided))
	analytics_allowed = bool(saved_preferences.get("analytics_allowed", analytics_allowed))
	_save_profile_preferences()
	_close_custom_modal()
	show_screen(current_screen)
	_toast("Slot 0%d loaded." % slot_number)

func _show_reward_chest_dialog() -> void:
	_show_info_dialog("REWARD CHEST", "Your reward chest will appear here when an episode or event grants one. No reward is claimed in this UI preview.")

func _show_progress_dialog(progress_data: Dictionary = {}) -> void:
	var dialog_title := str(progress_data.get("dialog_title", "PROGRESS PREVIEW"))
	var description := str(progress_data.get("description", "Progress details are not configured for this episode."))
	_show_info_dialog(dialog_title, description)

func _show_reward_reset_confirmation(reset_value: Variant) -> void:
	var reset_data: Dictionary = reset_value if reset_value is Dictionary else {}
	var eligible := bool(reset_data.get("eligible", false))
	var dialog := ConfirmationDialog.new()
	dialog.title = "RESET DAILY REWARDS"
	dialog.dialog_text = str(reset_data.get("description", "Reset eligibility is determined by the active episode."))
	if not eligible:
		dialog.dialog_text += "\n\nReset is not currently available."
	dialog.ok_button_text = "RESET"
	dialog.cancel_button_text = "CANCEL"
	dialog.get_ok_button().disabled = not eligible
	add_child(dialog)
	dialog.confirmed.connect(func():
		dialog.queue_free()
		if is_instance_valid(episode_runtime) and not episode_runtime.active_episode_id.is_empty():
			var reset_result := request_engine_command("reward.reset.request", {})
			if str(reset_result.get("status", "")) == "accepted":
				_toast("Daily rewards reset.")
				show_screen("puzzle")
			else:
				_toast(str(reset_result.get("message", "Daily rewards could not be reset.")))
		else:
			_toast("No episode is active, so reward state was not changed.")
	)
	dialog.canceled.connect(func(): dialog.queue_free())
	_popup_dialog_responsive(dialog, Vector2i(350, 210))

func _show_custom_modal(title: String, message: String, custom_content: Control = null, actions: Array = []) -> void:
	_close_custom_modal()
	var viewport_size := get_viewport_rect().size
	var scrim := ColorRect.new()
	scrim.color = Color(0.0, 0.0, 0.0, 0.62)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(scrim)
	var outside := Button.new()
	outside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outside.flat = true
	outside.pressed.connect(_close_custom_modal)
	scrim.add_child(outside)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 16
	center.offset_right = -16
	center.offset_top = 20
	center.offset_bottom = -20
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	modal_layer.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = minf(viewport_size.x * 0.88, 420.0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", NightwireUITheme.panel_style(Color("#20283B"), 18))
	center.add_child(panel)
	var margin := MarginContainer.new()
	for edge in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + edge, 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	margin.add_child(body)
	var heading := _label(title, 16, WHITE, true)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(heading)
	if not message.strip_edges().is_empty():
		var description := _label(message, 12, MUTED)
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(description)
	if custom_content != null:
		custom_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_child(custom_content)
	if not actions.is_empty():
		var button_row := HBoxContainer.new()
		button_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button_row.add_theme_constant_override("separation", 8)
		body.add_child(button_row)
		for action_data in actions:
			var action_button := _button(str(action_data.get("text", "OK")), action_data.get("color", PURPLE), func():
				_close_custom_modal()
				var callback: Callable = action_data.get("action", Callable())
				if callback.is_valid():
					callback.call()
			)
			action_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			action_button.custom_minimum_size.x = 0
			button_row.add_child(action_button)

func _close_custom_modal() -> void:
	if not is_instance_valid(modal_layer):
		return
	for child in modal_layer.get_children():
		child.queue_free()

func _show_info_dialog(title: String, message: String) -> void:
	_show_custom_modal(title, message, null, [{"text": "OK", "color": PURPLE, "action": func(): pass}])

func _show_destructive_confirmation(action: String) -> void:
	_show_custom_modal(action, "This action is not connected in the UI prototype. No progress or account data will be changed.", null, [
		{"text": "CANCEL", "color": NAVY, "action": func(): pass},
		{"text": "CONTINUE", "color": PURPLE, "action": func(): _toast(action + " is reserved for the game-storage phase.")}
	])

func _show_language_selector() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "LANGUAGE"
	var options := OptionButton.new()
	options.add_item("English")
	options.add_item("Español  •  Coming later")
	options.add_item("Français  •  Coming later")
	options.select(0)
	dialog.add_child(options)
	add_child(dialog)
	dialog.confirmed.connect(func():
		if options.selected != 0:
			_toast("That language pack is not available yet.")
		dialog.queue_free()
	)
	dialog.canceled.connect(func(): dialog.queue_free())
	_popup_dialog_responsive(dialog, Vector2i(320, 180))

func _show_notification_permission_dialog() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "ACHIEVEMENT NOTIFICATIONS"
	dialog.dialog_text = "In-game achievement alerts are currently " + ("enabled." if achievement_notifications_enabled else "disabled.") + "\n\nThis preference is saved on this device. Android system notification permission will be handled during Android integration; this UI preview does not request OS permission."
	dialog.ok_button_text = "DISABLE" if achievement_notifications_enabled else "ENABLE"
	dialog.cancel_button_text = "CLOSE"
	add_child(dialog)
	dialog.confirmed.connect(func():
		achievement_notifications_enabled = not achievement_notifications_enabled
		var saved := _save_profile_preferences()
		dialog.queue_free()
		if not saved:
			_toast("Notification preference could not be saved.")
			return
		if current_screen in ["profile", "settings"]:
			show_screen(current_screen)
		_toast("Achievement notification preference saved.")
	)
	dialog.canceled.connect(func(): dialog.queue_free())
	_popup_dialog_responsive(dialog, Vector2i(360, 230))

func _show_subtitle_toggle() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "SUBTITLES"
	dialog.dialog_text = "Subtitles are currently " + ("on." if subtitles_enabled else "off.")
	dialog.ok_button_text = "DISABLE" if subtitles_enabled else "ENABLE"
	dialog.cancel_button_text = "CLOSE"
	add_child(dialog)
	dialog.confirmed.connect(func():
		subtitles_enabled = not subtitles_enabled
		var saved := _save_profile_preferences()
		dialog.queue_free()
		if not saved:
			_toast("Subtitle preference could not be saved.")
			return
		show_screen("settings")
		_toast("Subtitle preference saved. Episode playback will respect this setting.")
	)
	dialog.canceled.connect(func(): dialog.queue_free())
	_popup_dialog_responsive(dialog, Vector2i(320, 170))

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
	NightwireUITheme.style_button(b, Color("#293247") if dark else Color("#E9EAF0"), WHITE if dark else Color("#454A56"), 38.0)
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

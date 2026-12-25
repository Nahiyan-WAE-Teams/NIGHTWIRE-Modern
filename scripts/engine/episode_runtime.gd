class_name NightwireEpisodeRuntime
extends Node
## Reusable episode interpreter. It consumes validated data and routes UI commands.

signal episode_activated(episode_id: String, version: String)
signal episode_deactivated(episode_id: String)
signal command_resolved(command_id: String, result: Dictionary)
signal player_state_committed(player_data: Dictionary)
signal event_dispatched(event_id: String, result: Dictionary)
signal notification_requested(notification_data: Dictionary)
signal call_requested(contact_data: Dictionary)
signal call_state_changed(state: String, call_data: Dictionary)
signal file_transfer_updated(transfer_id: String, status: String, details: Dictionary)
signal file_transfer_created(transfer_data: Dictionary)
signal world_changed(change_type: String, entity_id: String, data: Dictionary)
signal hacker_intelligence_revealed(data: Dictionary)

var player_state: NightwirePlayerState = NightwirePlayerState.new()
var validator: NightwireEpisodeValidator = NightwireEpisodeValidator.new()
var condition_evaluator: NightwireConditionEvaluator = NightwireConditionEvaluator.new()
var package_store: NightwireEpisodePackageStore = NightwireEpisodePackageStore.new()
var release_client: NightwireEpisodeReleaseClient
var save_service: NightwireSaveService = NightwireSaveService.new()
var command_router: NightwireCommandRouter = NightwireCommandRouter.new()
var effect_executor: NightwireEffectExecutor = NightwireEffectExecutor.new()
var scheduler: NightwireEventScheduler
var call_system: NightwireCallSystem
var file_transfer_system: NightwireFileTransferSystem = NightwireFileTransferSystem.new()
var progression_system: NightwireProgressionSystem = NightwireProgressionSystem.new()
var world_director: NightwireWorldDirector = NightwireWorldDirector.new()
var active_episode: Dictionary = {}
var active_episode_id := ""
var active_conversation_id := ""
var session_id := ""
var ui_root: Node
var runtime_state: Dictionary = {}
var _processed_commands: Dictionary = {}
var _command_sequence := 0
var _dispatching_events: Dictionary = {}
var player_save_path := "user://saves/player_state.json"
var _persistence_deferred := false
var _deferred_side_effects: Array[Dictionary] = []
var _flushing_side_effects := false

func _ready() -> void:
	scheduler = NightwireEventScheduler.new()
	scheduler.name = "EpisodeEventScheduler"
	add_child(scheduler)
	scheduler.event_due.connect(_on_scheduled_event_due)
	call_system = NightwireCallSystem.new()
	call_system.name = "EpisodeCallSystem"
	add_child(call_system)
	call_system.state_changed.connect(_on_call_state_changed)
	release_client = NightwireEpisodeReleaseClient.new()
	release_client.name = "EpisodeReleaseClient"
	add_child(release_client)
	world_director.world_changed.connect(_on_world_changed)
	world_director.intelligence_revealed.connect(_on_hacker_intelligence_revealed)
	if session_id.is_empty():
		_start_new_session()

func attach_ui(root: Node) -> void:
	ui_root = root
	if not active_episode.is_empty():
		_configure_ui_from_episode()

func activate_episode(episode_data: Dictionary) -> Dictionary:
	var validation := validator.validate_episode(episode_data)
	if not bool(validation.get("ok", false)):
		return {"status": "rejected", "code": "invalid_episode", "errors": validation.get("errors", [])}
	if not active_episode.is_empty():
		deactivate_episode()
	active_episode = episode_data.duplicate(true)
	active_episode_id = str(active_episode.get("id", ""))
	runtime_state = player_state.get_episode_progress(active_episode_id)
	runtime_state["features"] = active_episode.get("features", {}).duplicate(true)
	runtime_state["event_context"] = {}
	runtime_state["active_call"] = {}
	runtime_state["active_operations"] = {}
	world_director.configure_episode(active_episode, runtime_state)
	runtime_state.merge(world_director.snapshot(), true)
	_processed_commands.clear()
	_dispatching_events.clear()
	_start_new_session()
	_configure_ui_from_episode()
	_restore_scheduled_events()
	episode_activated.emit(active_episode_id, str(active_episode.get("version", "")))
	_dispatch_trigger("on_episode_start", {"episode_id": active_episode_id})
	return {"status": "accepted", "episode_id": active_episode_id, "session_id": session_id}


## Endpoint is supplied by deployment configuration; never embed repository credentials.
func configure_episode_release_service(endpoint: String, client_engine_version: String) -> Dictionary:
	if not is_instance_valid(release_client):
		return _reject("release_client_unavailable", "Episode release client is unavailable.")
	return release_client.configure(endpoint, client_engine_version)

func refresh_episode_catalogue() -> Dictionary:
	if not is_instance_valid(release_client):
		return _reject("release_client_unavailable", "Episode release client is unavailable.")
	return release_client.refresh_catalogue()

func download_released_episode(episode_id: String) -> Dictionary:
	if not is_instance_valid(release_client):
		return _reject("release_client_unavailable", "Episode release client is unavailable.")
	return release_client.download_episode(episode_id)

func activate_installed_episode(episode_id: String) -> Dictionary:
	var loaded := package_store.load_installed_episode(episode_id)
	if str(loaded.get("status", "")) != "accepted":
		return loaded
	return activate_episode(loaded.get("episode", {}))

func deactivate_episode() -> void:
	var old_id := active_episode_id
	if is_instance_valid(scheduler):
		scheduler.cancel_all()
	_persist_runtime_progress()
	save_player()
	if is_instance_valid(call_system) and call_system.is_call_active():
		call_system.interrupt("episode_deactivated")
	active_episode = {}
	active_episode_id = ""
	active_conversation_id = ""
	runtime_state.clear()
	_processed_commands.clear()
	_dispatching_events.clear()
	if is_instance_valid(ui_root) and ui_root.has_method("configure_episode_features"):
		ui_root.call("configure_episode_features", {})
	if not old_id.is_empty():
		episode_deactivated.emit(old_id)

func open_conversation(conversation_id: String) -> Dictionary:
	var conversation := _find_conversation(conversation_id)
	if conversation.is_empty():
		return _reject("conversation_not_found", "Conversation is not part of the active episode.")
	if not _feature_is_available("messenger"):
		return _reject("feature_unavailable", "Messenger is not available in this episode.")
	active_conversation_id = conversation_id
	var view_model := conversation.duplicate(true)
	view_model["group"] = str(view_model.get("type", "direct")) == "group" or bool(view_model.get("group", false))
	var overrides: Dictionary = runtime_state.get("conversation_overrides", {})
	var conversation_override: Dictionary = overrides.get(conversation_id, {})
	var base_messages: Array = view_model.get("messages", [])
	for override_message in conversation_override.get("messages", []):
		base_messages.append(override_message.duplicate(true) if override_message is Dictionary else override_message)
	view_model["messages"] = base_messages
	view_model.erase("choice_prompt_id")
	view_model.erase("choices")
	var prompts: Array = view_model.get("choice_prompts", [])
	for prompt_value in prompts:
		if not prompt_value is Dictionary:
			continue
		var prompt: Dictionary = prompt_value
		var prompt_id := str(prompt.get("id", ""))
		if prompt_id.is_empty() or player_state.has_episode_prompt_choice(active_episode_id, conversation_id, prompt_id):
			continue
		var choices: Array = []
		for choice_value in prompt.get("choices", []):
			if not choice_value is Dictionary:
				continue
			var choice: Dictionary = choice_value.duplicate(true)
			choice["condition_met"] = condition_evaluator.evaluate(choice.get("condition", true), _build_condition_context())
			choices.append(choice)
		var has_available_choice := false
		for choice in choices:
			if bool(choice.get("condition_met", false)):
				has_available_choice = true
				break
		if not has_available_choice:
			continue
		view_model["choice_prompt_id"] = prompt_id
		view_model["choices"] = choices
		break
	if is_instance_valid(ui_root):
		if ui_root.has_method("configure_conversation"):
			ui_root.call("configure_conversation", view_model)
		if ui_root.has_method("show_screen"):
			ui_root.call("show_screen", "chat")
	return {"status": "accepted", "conversation_id": conversation_id, "choice_prompt_id": str(view_model.get("choice_prompt_id", "")), "choice_count": (view_model.get("choices", []) as Array).size()}

func make_command(command_type: String, payload: Dictionary = {}) -> Dictionary:
	_command_sequence += 1
	return {
		"command_id": session_id + "-" + command_type.replace(".", "-") + "-" + str(_command_sequence),
		"session_id": session_id,
		"episode_id": active_episode_id,
		"command_type": command_type,
		"payload": payload.duplicate(true)
	}

func submit_command(command: Dictionary) -> Dictionary:
	var command_id := str(command.get("command_id", ""))
	if command_id.is_empty():
		return _reject("missing_command_id", "Every state-changing command requires a command ID.")
	if _processed_commands.has(command_id):
		var previous: Dictionary = _processed_commands[command_id].duplicate(true)
		previous["duplicate"] = true
		return previous
	var requested_episode := str(command.get("episode_id", active_episode_id))
	if not requested_episode.is_empty() and requested_episode != active_episode_id:
		return _reject("stale_episode", "Command belongs to a different episode.")
	var requested_session := str(command.get("session_id", session_id))
	if not requested_session.is_empty() and requested_session != session_id:
		return _reject("stale_session", "Command belongs to an expired game session.")

	# A command and every event it triggers share one durable commit boundary.
	# Nested event/scheduler handlers defer writes until the command is complete.
	var previous_player_state := player_state.snapshot()
	var previous_runtime_state := runtime_state.duplicate(true)
	var previous_call_state := call_system.transaction_snapshot() if is_instance_valid(call_system) else {}
	_deferred_side_effects.clear()
	_persistence_deferred = true
	var result := command_router.route(command, self)
	_persistence_deferred = false
	if str(result.get("status", "")) in ["accepted", "pending"]:
		var progress_result := _persist_runtime_progress()
		var save_result := save_player() if str(progress_result.get("status", "")) == "accepted" else progress_result
		if str(progress_result.get("status", "")) != "accepted" or str(save_result.get("status", "")) != "accepted":
			player_state.reset(previous_player_state)
			runtime_state = previous_runtime_state
			if is_instance_valid(call_system):
				call_system.restore_transaction_snapshot(previous_call_state)
			_deferred_side_effects.clear()
			if not active_episode.is_empty():
				world_director.configure_episode(active_episode, runtime_state)
				runtime_state.merge(world_director.snapshot(), true)
				_restore_scheduled_events()
			result = _reject("persistence_failed", "The command was not committed because player progress could not be saved.")
			command_resolved.emit(command_id, result)
			return result
		_restore_scheduled_events()
	else:
		# Rejected commands must not retain mutations made by a partially
		# executed effect batch or a nested event.
		player_state.reset(previous_player_state)
		runtime_state = previous_runtime_state
		if is_instance_valid(call_system):
			call_system.restore_transaction_snapshot(previous_call_state)
		_deferred_side_effects.clear()
		if not active_episode.is_empty():
			world_director.configure_episode(active_episode, runtime_state)
			runtime_state.merge(world_director.snapshot(), true)
			_restore_scheduled_events()
	_processed_commands[command_id] = result.duplicate(true)
	if str(result.get("status", "")) in ["accepted", "pending"]:
		_flush_deferred_side_effects()
		player_state_committed.emit(player_state.snapshot())
	command_resolved.emit(command_id, result)
	return result

func dispatch_trigger(trigger_type: String, trigger_payload: Dictionary = {}) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	if trigger_type.is_empty():
		return results
	for event_value in active_episode.get("events", []):
		if not event_value is Dictionary:
			continue
		var event_data: Dictionary = event_value
		var trigger_value: Variant = event_data.get("trigger", {})
		var configured_trigger := str(trigger_value) if trigger_value is String else str(trigger_value.get("type", "")) if trigger_value is Dictionary else ""
		if configured_trigger == trigger_type:
			results.append(dispatch_event(str(event_data.get("id", "")), trigger_payload))
	return results

func _dispatch_trigger(trigger_type: String, trigger_payload: Dictionary = {}) -> void:
	dispatch_trigger(trigger_type, trigger_payload)

func dispatch_event(event_id: String, event_payload: Dictionary = {}) -> Dictionary:
	if active_episode.is_empty():
		return _reject("no_active_episode", "No episode is active.")
	var event_data := _find_event(event_id)
	if event_data.is_empty():
		return _reject("event_not_found", "Event is not part of the active episode.")
	if player_state.has_episode_event(active_episode_id, event_id) and not bool(event_data.get("repeatable", false)):
		return _reject("event_already_completed", "This event has already completed.")
	if _dispatching_events.has(event_id):
		return _reject("recursive_event_dispatch", "Recursive event dispatch was blocked.")
	var context := _build_condition_context()
	context["event_payload"] = event_payload.duplicate(true)
	if not condition_evaluator.evaluate(event_data.get("condition", true), context):
		return _reject("condition_not_met", "Event conditions are not satisfied.")
	var owns_persistence_boundary := not _persistence_deferred
	var previous_player_state := player_state.snapshot() if owns_persistence_boundary else {}
	var previous_runtime_state := runtime_state.duplicate(true) if owns_persistence_boundary else {}
	var previous_call_state := call_system.transaction_snapshot() if owns_persistence_boundary and is_instance_valid(call_system) else {}
	if owns_persistence_boundary:
		_deferred_side_effects.clear()
		_persistence_deferred = true
	_dispatching_events[event_id] = true
	var result := effect_executor.apply_all(event_data.get("effects", []), self)
	_dispatching_events.erase(event_id)
	if str(result.get("status", "")) == "accepted" and bool(event_data.get("complete_on_dispatch", true)):
		player_state.record_episode_event(active_episode_id, event_id)
		var completed_events: Array = runtime_state.get("completed_events", [])
		if not completed_events.has(event_id):
			completed_events.append(event_id)
		runtime_state["completed_events"] = completed_events
	if owns_persistence_boundary:
		_persistence_deferred = false
		if str(result.get("status", "")) == "accepted":
			var progress_result := _persist_runtime_progress()
			var save_result := save_player() if str(progress_result.get("status", "")) == "accepted" else progress_result
			if str(progress_result.get("status", "")) != "accepted" or str(save_result.get("status", "")) != "accepted":
				result = _reject("persistence_failed", "The event was not committed because player progress could not be saved.")
		if str(result.get("status", "")) != "accepted":
			player_state.reset(previous_player_state)
			runtime_state = previous_runtime_state
			if is_instance_valid(call_system):
				call_system.restore_transaction_snapshot(previous_call_state)
			_deferred_side_effects.clear()
			if not active_episode.is_empty():
				world_director.configure_episode(active_episode, runtime_state)
				runtime_state.merge(world_director.snapshot(), true)
				_restore_scheduled_events()
		else:
			_restore_scheduled_events()
			_deferred_side_effects.append({"type": "event_dispatched", "data": {"event_id": event_id, "result": result.duplicate(true)}})
			_flush_deferred_side_effects()
			player_state_committed.emit(player_state.snapshot())
	else:
		_queue_side_effect("event_dispatched", {"event_id": event_id, "result": result})
	return result

func schedule_event(event_id: String, delay_seconds: float, payload: Dictionary = {}) -> bool:
	if not is_finite(delay_seconds) or delay_seconds < 0.0:
		return false
	if _find_event(event_id).is_empty() or not is_instance_valid(scheduler):
		return false
	var scheduled_events: Dictionary = runtime_state.get("scheduled_events", {})
	var safe_delay := maxf(0.01, delay_seconds)
	scheduled_events[event_id] = {"due_at_unix": Time.get_unix_time_from_system() + safe_delay, "payload": payload.duplicate(true)}
	runtime_state["scheduled_events"] = scheduled_events
	if not _persistence_deferred and not scheduler.schedule(event_id, safe_delay, payload):
		scheduled_events.erase(event_id)
		runtime_state["scheduled_events"] = scheduled_events
		return false
	if not _persistence_deferred:
		var progress_result := _persist_runtime_progress()
		if str(progress_result.get("status", "")) != "accepted" or str(save_player().get("status", "")) != "accepted":
			return false
	return true

func cancel_event(event_id: String) -> bool:
	var cancelled := is_instance_valid(scheduler) and scheduler.cancel(event_id)
	var scheduled_events: Dictionary = runtime_state.get("scheduled_events", {})
	if scheduled_events.has(event_id):
		scheduled_events.erase(event_id)
		runtime_state["scheduled_events"] = scheduled_events
		if not _persistence_deferred:
			var progress_result := _persist_runtime_progress()
			if str(progress_result.get("status", "")) != "accepted" or str(save_player().get("status", "")) != "accepted":
				return false
		return true
	return cancelled

func _restore_scheduled_events() -> void:
	if not is_instance_valid(scheduler):
		return
	var scheduled_events: Dictionary = runtime_state.get("scheduled_events", {})
	var changed := false
	for event_id_value in scheduled_events.keys():
		var event_id := str(event_id_value)
		var scheduled_data: Dictionary = scheduled_events.get(event_id, {})
		if _find_event(event_id).is_empty():
			scheduled_events.erase(event_id)
			changed = true
			continue
		var remaining := maxf(0.0, float(scheduled_data.get("due_at_unix", Time.get_unix_time_from_system())) - Time.get_unix_time_from_system())
		if not scheduler.schedule(event_id, remaining, scheduled_data.get("payload", {})):
			scheduled_events.erase(event_id)
			changed = true
	if changed:
		runtime_state["scheduled_events"] = scheduled_events
		if not _persistence_deferred:
			var progress_result := _persist_runtime_progress()
			if str(progress_result.get("status", "")) != "accepted" or str(save_player().get("status", "")) != "accepted":
				push_error("NIGHTWIRE could not persist the restored event schedule.")


func get_achievement_status(achievement_id: String) -> Dictionary:
	if active_episode.is_empty() or achievement_id.is_empty():
		return {"status": "rejected", "code": "achievement_unavailable"}
	var achievement := progression_system._find_by_id(active_episode.get("achievements", []), achievement_id)
	if achievement.is_empty():
		return {"status": "rejected", "code": "achievement_not_found"}
	var claimed := player_state.has_episode_event(active_episode_id, "achievement:" + achievement_id)
	var eligible := condition_evaluator.evaluate(achievement.get("condition", true), _build_condition_context())
	return {
		"status": "accepted",
		"achievement_id": achievement_id,
		"claimed": claimed,
		"eligible": eligible,
		"can_claim": eligible and not claimed,
		"title": str(achievement.get("title", "Achievement")),
		"description": str(achievement.get("description", "")),
		"payload": achievement.get("payload", {}).duplicate(true) if achievement.get("payload", {}) is Dictionary else {}
	}

func get_feature_state(feature_id: String) -> String:
	return str(runtime_state.get("features", {}).get(feature_id, "excluded"))

func save_player(path: String = "") -> Dictionary:
	var target_path := player_save_path if path.is_empty() else path
	return save_service.save_player_state(player_state, target_path)

func load_player(path: String = "user://saves/player_state.json") -> Dictionary:
	return save_service.load_player_state(player_state, path)

func save_slot(slot: int) -> Dictionary:
	if not active_episode_id.is_empty():
		_persist_runtime_progress()
	var result := save_service.save_slot(player_state, slot, active_episode_id)
	if str(result.get("status", "")) == "accepted":
		save_player()
	return result

func load_slot(slot: int) -> Dictionary:
	var slot_data := save_service.load_slot(slot)
	if str(slot_data.get("status", "")) != "accepted":
		return slot_data
	var episode_id := str(slot_data.get("episode_id", ""))
	var episode_data: Dictionary = {}
	if not episode_id.is_empty():
		var installed := package_store.load_installed_episode(episode_id)
		if str(installed.get("status", "")) != "accepted":
			return _reject("saved_episode_unavailable", "The episode required by this save is not installed.")
		episode_data = installed.get("episode", {})
		if str(episode_data.get("id", "")) != episode_id:
			return _reject("saved_episode_mismatch", "The installed episode does not match this save.")
	var previous_player_state := player_state.snapshot()
	var previous_episode := active_episode.duplicate(true)
	if not active_episode.is_empty():
		deactivate_episode()
	player_state.reset(slot_data.get("player_state", {}))
	if not episode_id.is_empty():
		var activation := activate_episode(episode_data)
		if str(activation.get("status", "")) != "accepted":
			player_state.reset(previous_player_state)
			if not previous_episode.is_empty():
				activate_episode(previous_episode)
			return _reject("saved_episode_activation_failed", "The saved episode could not be restored.")
	else:
		active_episode = {}
		active_episode_id = ""
		active_conversation_id = ""
		runtime_state.clear()
		_processed_commands.clear()
		_dispatching_events.clear()
		if is_instance_valid(ui_root) and ui_root.has_method("configure_episode_features"):
			ui_root.call("configure_episode_features", {})
	return {"status": "accepted", "slot": slot, "episode_id": episode_id, "saved_at_unix": int(slot_data.get("saved_at_unix", 0))}

func _route_command_internal(command: Dictionary) -> Dictionary:
	var command_type := str(command.get("command_type", ""))
	var payload: Dictionary = command.get("payload", {})
	match command_type:
		"profile.name.set":
			return player_state.set_display_name(str(payload.get("display_name", "")))
		"profile.customize":
			return _command_update_profile(payload)
		"preference.set":
			return player_state.set_preference(str(payload.get("key", "")), payload.get("value"))
		"message.send":
			return _command_send_message(command, payload)
		"choice.submit":
			return _command_submit_choice(command, payload)
		"map.place.save":
			return _command_save_place(payload)
		"map.place.rate":
			return _command_rate_place(payload)
		"file.transfer.request":
			return _command_request_file_transfer(command, payload)
		"file.transfer.cancel":
			return _command_cancel_file_transfer(payload)
		"file.transfer.retry":
			return _command_retry_file_transfer(payload)
		"call.request":
			return _command_request_call(payload)
		"call.accept":
			return call_system.accept_incoming() if is_instance_valid(call_system) else _reject("call_system_unavailable", "Call system is unavailable.")
		"call.decline":
			return call_system.decline_incoming() if is_instance_valid(call_system) else _reject("call_system_unavailable", "Call system is unavailable.")
		"call.hangup":
			return call_system.hangup() if is_instance_valid(call_system) else _reject("call_system_unavailable", "Call system is unavailable.")
		"call.interrupt":
			return call_system.interrupt(str(payload.get("reason", "episode_interruption"))) if is_instance_valid(call_system) else _reject("call_system_unavailable", "Call system is unavailable.")
		"cosmetic.select":
			return _command_select_cosmetic(payload)
		"reward.claim":
			return _command_claim_reward(payload)
		"achievement.claim":
			return _command_claim_achievement(payload)
		"reward.reset.request":
			return _command_reset_daily_rewards()
		"event.trigger":
			return dispatch_event(str(payload.get("event_id", "")), payload.get("event_payload", {}))
		"world.action":
			var world_action: Dictionary = payload.get("action", {})
			var world_actor := str(payload.get("actor_id", "player"))
			var world_result := world_director.execute_action(world_action, world_actor, runtime_state)
			if str(world_result.get("status", "")) == "accepted":
				runtime_state.merge(world_director.snapshot(), true)
				_persist_runtime_progress()
			return world_result
		_:
			return _reject("unknown_command", "Unsupported command type: " + command_type)

func _command_update_profile(payload: Dictionary) -> Dictionary:
	var bio_value: Variant = payload.get("bio", player_state.get_value("profile", {}).get("bio", {}))
	if not bio_value is Dictionary:
		return _reject("invalid_profile_bio", "Profile bio must be an object.")
	var clean_bio: Dictionary = {}
	for key_value in bio_value:
		if not key_value is String:
			return _reject("invalid_profile_field", "Profile bio field names must be text.")
		var field_key := str(key_value).strip_edges()
		if field_key.is_empty() or field_key.length() > 48:
			return _reject("invalid_profile_field", "Profile bio field names must contain 1 to 48 characters.")
		var raw_value: Variant = bio_value[key_value]
		if not raw_value is String:
			return _reject("invalid_profile_value", "Profile bio fields must contain text.")
		var max_length := 160
		if field_key == "own_panel_title":
			max_length = 32
		elif field_key == "own_panel_content":
			max_length = 280
		clean_bio[field_key] = str(raw_value).strip_edges().substr(0, max_length)
	for profile_key in ["avatar_id", "frame_id", "background_id"]:
		if payload.has(profile_key):
			var profile_value: Variant = payload[profile_key]
			if not profile_value is int or int(profile_value) < 0:
				return _reject("invalid_profile_value", "Cosmetic selections must be non-negative integer IDs.")
	var preferences_value: Variant = payload.get("preferences", {})
	if not preferences_value is Dictionary:
		return _reject("invalid_preferences", "Profile preferences must be an object.")
	for preference_key_value in preferences_value:
		var preference_key := str(preference_key_value)
		var preference_value: Variant = preferences_value[preference_key_value]
		if preference_key not in ["language", "subtitles", "analytics_consent", "analytics_consent_decided", "analytics_allowed", "notifications"]:
			return _reject("unknown_preference", "Unknown player preference.")
		if preference_key in ["subtitles", "analytics_consent", "analytics_consent_decided", "analytics_allowed", "notifications"] and not preference_value is bool:
			return _reject("invalid_preference_value", "This preference requires a boolean value.")
		if preference_key == "language" and (not preference_value is String or str(preference_value).strip_edges().is_empty()):
			return _reject("invalid_language", "A language code is required.")
	var result := player_state.set_profile_value("bio", clean_bio)
	if str(result.get("status", "")) != "accepted":
		return result
	for profile_key in ["avatar_id", "frame_id", "background_id"]:
		if payload.has(profile_key):
			result = player_state.set_profile_value(profile_key, int(payload[profile_key]))
			if str(result.get("status", "")) != "accepted":
				return result
	for preference_key_value in preferences_value:
		result = player_state.set_preference(str(preference_key_value), preferences_value[preference_key_value])
		if str(result.get("status", "")) != "accepted":
			return result
	return _accept({"profile": player_state.get_value("profile", {}).duplicate(true), "preferences": player_state.get_value("preferences", {}).duplicate(true)})

func _command_send_message(command: Dictionary, payload: Dictionary) -> Dictionary:
	var conversation_id := str(payload.get("conversation_id", active_conversation_id))
	var conversation := _find_conversation(conversation_id)
	var message_text := str(payload.get("text", "")).strip_edges()
	if conversation.is_empty() or conversation_id != active_conversation_id:
		return _reject("conversation_unavailable", "The target conversation is not open.")
	if message_text.is_empty() or message_text.length() > 4000:
		return _reject("invalid_message", "Message must contain 1 to 4000 characters.")
	var overrides: Dictionary = runtime_state.get("conversation_overrides", {})
	var state: Dictionary = overrides.get(conversation_id, {"messages": []})
	var messages: Array = state.get("messages", [])
	var message := {"id": str(command.get("command_id", "")), "sender_id": "player", "type": "text", "text": message_text, "delivery_state": "queued"}
	messages.append(message)
	state["messages"] = messages
	overrides[conversation_id] = state
	runtime_state["conversation_overrides"] = overrides
	_notify_hacker_live_monitors(conversation_id, message)
	_dispatch_trigger("on_message_sent", {"conversation_id": conversation_id, "message_id": str(command.get("command_id", ""))})
	return {"status": "accepted", "data": {"conversation_id": conversation_id, "message_count": messages.size()}}

func _command_submit_choice(command: Dictionary, payload: Dictionary) -> Dictionary:
	var conversation_id := str(payload.get("conversation_id", active_conversation_id))
	var prompt_id := str(payload.get("prompt_id", ""))
	var choice_id := str(payload.get("choice_id", ""))
	var conversation := _find_conversation(conversation_id)
	if conversation.is_empty() or prompt_id.is_empty() or choice_id.is_empty():
		return _reject("choice_not_found", "Choice prompt is unavailable.")
	if conversation_id != active_conversation_id:
		return _reject("conversation_unavailable", "The target conversation is not open.")
	var prompt := _find_choice_prompt(conversation, prompt_id)
	var choice := _find_choice(prompt, choice_id)
	if prompt.is_empty() or choice.is_empty():
		return _reject("choice_not_found", "Choice is not part of this prompt.")
	if player_state.has_episode_choice(active_episode_id, conversation_id, prompt_id, choice_id):
		return _reject("duplicate_choice", "This choice was already submitted.")
	if not condition_evaluator.evaluate(choice.get("condition", true), _build_condition_context()):
		return _reject("condition_not_met", "Choice conditions are not satisfied.")
	if player_state.has_episode_prompt_choice(active_episode_id, conversation_id, prompt_id):
		return _reject("prompt_already_answered", "A choice has already been submitted for this prompt.")
	var cost_type := str(choice.get("cost_type", "free"))
	if cost_type == "premium":
		var currency_id := str(choice.get("currency_id", "gems"))
		var price := int(choice.get("price", 0))
		if price <= 0:
			return _reject("invalid_price", "Premium choice price is invalid.")
		if player_state.get_currency(currency_id) < price:
			return _reject("insufficient_balance", "Not enough " + currency_id + ".")
	if cost_type != "free" and cost_type != "premium":
		return _reject("invalid_cost_type", "Choice cost type is unsupported.")
	# Resolve the configured branch before committing the player's choice. A
	# missing, already-completed or otherwise rejected outcome must not leave a
	# recorded choice/message with no corresponding story consequence.
	var outcome_event := str(choice.get("outcome_event_id", ""))
	if not outcome_event.is_empty():
		var outcome_result := dispatch_event(outcome_event)
		if str(outcome_result.get("status", "")) != "accepted":
			return _reject(
				str(outcome_result.get("code", "choice_outcome_failed")),
				str(outcome_result.get("message", "The choice outcome could not be applied."))
			)
	if cost_type == "premium":
		var spend_result := player_state.try_spend_currency(str(choice.get("currency_id", "gems")), int(choice.get("price", 0)))
		if str(spend_result.get("status", "")) != "accepted":
			return _reject(str(spend_result.get("code", "purchase_failed")), str(spend_result.get("message", "Premium choice payment failed.")))
	if not player_state.record_episode_choice(active_episode_id, conversation_id, prompt_id, choice_id):
		return _reject("duplicate_choice", "This choice was already submitted.")
	var completed_choices: Array = runtime_state.get("completed_choices", [])
	var selected_choice_key := conversation_id + "::" + prompt_id + "::" + choice_id
	if not completed_choices.has(selected_choice_key):
		completed_choices.append(selected_choice_key)
	runtime_state["completed_choices"] = completed_choices
	var overrides: Dictionary = runtime_state.get("conversation_overrides", {})
	var state: Dictionary = overrides.get(conversation_id, {"messages": []})
	var messages: Array = state.get("messages", [])
	messages.append({"id": str(command.get("command_id", "")), "sender_id": "player", "type": "choice", "text": str(choice.get("text", "")), "choice_id": choice_id, "prompt_id": prompt_id})
	state["messages"] = messages
	overrides[conversation_id] = state
	runtime_state["conversation_overrides"] = overrides
	_dispatch_trigger("on_choice_selected", {"conversation_id": conversation_id, "prompt_id": prompt_id, "choice_id": choice_id})
	return {"status": "accepted", "data": {"choice_id": choice_id, "prompt_id": prompt_id}}

func _command_save_place(payload: Dictionary) -> Dictionary:
	var place_id := str(payload.get("place_id", ""))
	if not _has_map_place(place_id):
		return _reject("place_not_found", "Map place is not part of this episode.")
	var map_state: Dictionary = runtime_state.get("map_state", {})
	var saved_places: Array = map_state.get("saved_places", [])
	if bool(payload.get("saved", true)) and not saved_places.has(place_id):
		saved_places.append(place_id)
	elif not bool(payload.get("saved", true)):
		saved_places.erase(place_id)
	map_state["saved_places"] = saved_places
	runtime_state["map_state"] = map_state
	return player_state.set_episode_progress(active_episode_id, runtime_state)

func _command_rate_place(payload: Dictionary) -> Dictionary:
	var place_id := str(payload.get("place_id", ""))
	var rating := int(payload.get("rating", 0))
	if not _has_map_place(place_id) or rating < 1 or rating > 5:
		return _reject("invalid_place_rating", "Place and rating (1 to 5) are required.")
	var map_state: Dictionary = runtime_state.get("map_state", {})
	var ratings: Dictionary = map_state.get("ratings", {})
	ratings[place_id] = rating
	map_state["ratings"] = ratings
	runtime_state["map_state"] = map_state
	return player_state.set_episode_progress(active_episode_id, runtime_state)

func _command_request_file_transfer(command: Dictionary, payload: Dictionary) -> Dictionary:
	var conversation_id := str(payload.get("conversation_id", active_conversation_id))
	var operation_id := str(command.get("command_id", ""))
	var result := file_transfer_system.request_transfer(active_episode, player_state, str(payload.get("event_id", "")), conversation_id, operation_id, condition_evaluator, _build_condition_context())
	if str(result.get("status", "")) == "pending":
		_dispatch_trigger("on_file_transfer_requested", {"event_id": str(payload.get("event_id", "")), "operation_id": operation_id, "conversation_id": conversation_id})
	return result

func _command_cancel_file_transfer(payload: Dictionary) -> Dictionary:
	var transfer_id := str(payload.get("transfer_id", ""))
	var result := file_transfer_system.cancel_transfer(player_state, transfer_id)
	if str(result.get("status", "")) == "accepted":
		_queue_side_effect("file_transfer_updated", {"transfer_id": transfer_id, "status": "cancelled", "details": {"cancelled": true}})
		_dispatch_trigger("on_file_transfer_cancelled", {"transfer_id": transfer_id})
	return result

func _command_retry_file_transfer(payload: Dictionary) -> Dictionary:
	var transfer_id := str(payload.get("transfer_id", ""))
	var result := file_transfer_system.retry_transfer(player_state, transfer_id)
	if str(result.get("status", "")) == "accepted":
		var transfer: Dictionary = result.get("data", {})
		_queue_side_effect("file_transfer_updated", {"transfer_id": transfer_id, "status": "pending", "details": {"attempt_count": int(transfer.get("attempt_count", 1)), "retry": true}})
		_dispatch_trigger("on_file_transfer_retried", {"transfer_id": transfer_id, "attempt_count": int(transfer.get("attempt_count", 1))})
	return result

func _command_request_call(payload: Dictionary) -> Dictionary:
	var capabilities: Dictionary = active_episode.get("call_capabilities", {})
	if not bool(capabilities.get("player_to_character", false)):
		return _reject("call_permission_denied", "Player-initiated calls are not enabled.")
	var contact_id := str(payload.get("contact_id", ""))
	for contact_value in active_episode.get("call_contacts", []):
		if not contact_value is Dictionary:
			continue
		var contact: Dictionary = contact_value
		if str(contact.get("id", "")) != contact_id:
			continue
		if str(contact.get("direction", "player_to_character")) != "player_to_character" or not bool(contact.get("enabled", false)) or not bool(contact.get("available", false)):
			return _reject("call_unavailable", "This contact is not available for calls.")
		if not condition_evaluator.evaluate(contact.get("condition", true), _build_condition_context()):
			return _reject("condition_not_met", "Call conditions are not satisfied.")
		var call_result := call_system.start_outgoing(contact) if is_instance_valid(call_system) else _reject("call_system_unavailable", "Call system is unavailable.")
		if str(call_result.get("status", "")) != "pending":
			return call_result
		_queue_side_effect("call_requested", {"contact": contact.duplicate(true)})
		_dispatch_trigger("on_call_requested", contact)
		return call_result
	return _reject("call_contact_not_found", "Call contact is not configured.")

func _command_select_cosmetic(payload: Dictionary) -> Dictionary:
	var item_id := str(payload.get("item_id", ""))
	if item_id.is_empty() or not player_state.owns_item(item_id):
		return _reject("cosmetic_not_owned", "Only owned cosmetics can be selected.")
	var slot := str(payload.get("slot", "avatar"))
	return player_state.select_cosmetic(slot, item_id)

func _command_claim_reward(payload: Dictionary) -> Dictionary:
	var reward_id := str(payload.get("reward_id", ""))
	var result := progression_system.claim_reward(active_episode, player_state, reward_id, condition_evaluator, _build_condition_context())
	if str(result.get("status", "")) == "accepted":
		runtime_state = player_state.get_episode_progress(active_episode_id)
		runtime_state["features"] = active_episode.get("features", {}).duplicate(true)
		_dispatch_trigger("on_reward_claimed", {"reward_id": reward_id})
	return result

func _command_claim_achievement(payload: Dictionary) -> Dictionary:
	var achievement_id := str(payload.get("achievement_id", ""))
	var result := progression_system.claim_achievement(active_episode, player_state, achievement_id, condition_evaluator, _build_condition_context())
	if str(result.get("status", "")) == "accepted":
		runtime_state = player_state.get_episode_progress(active_episode_id)
		runtime_state["features"] = active_episode.get("features", {}).duplicate(true)
		_dispatch_trigger("on_achievement_claimed", {"achievement_id": achievement_id})
	return result

func _command_reset_daily_rewards() -> Dictionary:
	var reset_result := progression_system.validate_daily_reset(active_episode, condition_evaluator, _build_condition_context())
	if str(reset_result.get("status", "")) != "accepted":
		return reset_result
	var reset_data: Dictionary = reset_result.get("data", {})
	return dispatch_event(str(reset_data.get("event_id", "")), {"reward_ids": reset_data.get("reward_ids", [])})

func _validate_effect_internal(effect: Dictionary) -> Dictionary:
	var effect_type := str(effect.get("type", ""))
	match effect_type:
		"set_flag":
			return _reject("invalid_flag_id", "Flag ID is required.") if str(effect.get("flag_id", "")).is_empty() else _accept()
		"set_variable":
			return _reject("invalid_variable_id", "Variable ID is required.") if str(effect.get("variable_id", "")).is_empty() else _accept()
		"set_progress":
			var progress_value: Variant = effect.get("value", -1.0)
			if str(effect.get("progress_id", "")).is_empty() or not (progress_value is int or progress_value is float) or not is_finite(float(progress_value)) or float(progress_value) < 0.0:
				return _reject("invalid_progress", "Progress ID and a finite, non-negative numeric value are required.")
			return _accept()
		"add_currency":
			var currency_amount: Variant = effect.get("amount", -1)
			if str(effect.get("currency_id", "")).is_empty() or not (currency_amount is int or currency_amount is float):
				return _reject("invalid_currency_delta", "Currency additions require a currency ID and a whole-number amount.")
			var numeric_amount := float(currency_amount)
			if not is_finite(numeric_amount) or numeric_amount < 0.0 or floorf(numeric_amount) != numeric_amount:
				return _reject("invalid_currency_delta", "Currency additions require a non-negative whole-number amount.")
			return _accept()
		"grant_item":
			return _reject("invalid_item_id", "Item ID is required.") if str(effect.get("item_id", "")).is_empty() else _accept()
		"append_message":
			var conversation_id := str(effect.get("conversation_id", active_conversation_id))
			var message_value: Variant = effect.get("message", {})
			if _find_conversation(conversation_id).is_empty():
				return _reject("conversation_not_found", "Message destination is not part of the active episode.")
			if not message_value is Dictionary or str(message_value.get("text", "")).strip_edges().is_empty():
				return _reject("invalid_message", "Episode messages require a non-empty message object.")
			return _accept()
		"schedule_event":
			var delay_value: Variant = effect.get("delay_seconds", 0.0)
			if not (delay_value is int or delay_value is float) or not is_finite(float(delay_value)) or float(delay_value) < 0.0:
				return _reject("invalid_event_delay", "Scheduled event delay must be a finite, non-negative number.")
			if _find_event(str(effect.get("event_id", ""))).is_empty():
				return _reject("event_not_found", "Scheduled event is not part of the active episode.")
			return _accept()
		"present_call":
			var call_value: Variant = effect.get("call", {})
			if not call_value is Dictionary:
				return _reject("invalid_call", "Call payload must be an object.")
			var direction := str(call_value.get("direction", "character_to_player"))
			if direction == "character_to_player" and bool(active_episode.get("call_capabilities", {}).get("character_to_player", false)):
				return _accept()
			if direction == "character_to_character" and bool(active_episode.get("call_capabilities", {}).get("character_to_character", false)):
				return _accept()
			return _reject("call_permission_denied", "Episode call direction is invalid or not enabled.")
		"world_action", "hacker_action":
			var action_value: Variant = effect.get("action", {})
			if not action_value is Dictionary or str(action_value.get("type", "")).is_empty():
				return _reject("invalid_world_action", "World action requires a typed action object.")
			if effect_type == "hacker_action" and str(effect.get("actor_id", "episode")) == "episode":
				return _reject("hacker_actor_required", "Hacker actions must identify the episode-configured NPC actor.")
			return _accept()
		_:
			return _accept()

func _apply_effect_internal(effect: Dictionary) -> Dictionary:
	var effect_type := str(effect.get("type", ""))
	match effect_type:
		"set_flag":
			var flags: Dictionary = runtime_state.get("flags", {})
			flags[str(effect.get("flag_id", ""))] = bool(effect.get("value", true))
			runtime_state["flags"] = flags
			return player_state.set_episode_flag(active_episode_id, str(effect.get("flag_id", "")), bool(effect.get("value", true)))
		"set_variable":
			var variables: Dictionary = runtime_state.get("variables", {})
			variables[str(effect.get("variable_id", ""))] = effect.get("value")
			runtime_state["variables"] = variables
			return player_state.set_episode_variable(active_episode_id, str(effect.get("variable_id", "")), effect.get("value"))
		"set_progress":
			var progress: Dictionary = runtime_state.get("progress", {})
			progress[str(effect.get("progress_id", ""))] = float(effect.get("value", 0.0))
			runtime_state["progress"] = progress
			return player_state.set_episode_progress_value(active_episode_id, str(effect.get("progress_id", "")), float(effect.get("value", 0.0)))
		"add_currency":
			return player_state.add_currency(str(effect.get("currency_id", "")), int(effect.get("amount", 0)))
		"grant_item":
			return player_state.grant_item(str(effect.get("item_id", "")))
		"append_message":
			var conversation_id := str(effect.get("conversation_id", active_conversation_id))
			var overrides: Dictionary = runtime_state.get("conversation_overrides", {})
			var state: Dictionary = overrides.get(conversation_id, {"messages": []})
			var messages: Array = state.get("messages", [])
			var message_data: Dictionary = effect.get("message", {}).duplicate(true)
			messages.append(message_data)
			state["messages"] = messages
			overrides[conversation_id] = state
			runtime_state["conversation_overrides"] = overrides
			_notify_hacker_live_monitors(conversation_id, message_data)
			return _accept()
		"show_notification":
			var notification: Dictionary = effect.get("notification", {}).duplicate(true)
			_queue_side_effect("notification", {"notification": notification})
			return _accept()
		"start_typing":
			_queue_ui_method("present_episode_typing_event", [effect.get("event", {}).duplicate(true)])
			return _accept()
		"stop_typing":
			_queue_ui_method("stop_episode_typing_event", [str(effect.get("participant_id", ""))])
			return _accept()
		"schedule_event":
			var scheduled := schedule_event(str(effect.get("event_id", "")), float(effect.get("delay_seconds", 0.0)), effect.get("payload", {}))
			return _accept() if scheduled else _reject("schedule_failed", "Could not schedule episode event.")
		"cancel_event":
			cancel_event(str(effect.get("event_id", "")))
			return _accept()
		"present_call":
			var call_data: Dictionary = effect.get("call", {}).duplicate(true)
			call_data["condition_met"] = true
			var direction := str(call_data.get("direction", "character_to_player"))
			if direction == "character_to_player":
				if not bool(active_episode.get("call_capabilities", {}).get("character_to_player", false)):
					return _reject("call_permission_denied", "Character-initiated calls are not enabled.")
				if is_instance_valid(call_system):
					call_system.receive_incoming(call_data)
			elif direction == "character_to_character":
				if not bool(active_episode.get("call_capabilities", {}).get("character_to_character", false)):
					return _reject("call_permission_denied", "Character-to-character calls are not enabled.")
				if is_instance_valid(call_system):
					call_system.record_character_to_character(call_data)
			else:
				return _reject("invalid_call_direction", "Episode call direction is invalid.")
			_queue_side_effect("call_requested", {"contact": call_data})
			return _accept()
		"end_call":
			if is_instance_valid(call_system) and call_system.is_call_active():
				call_system.hangup()
			return _accept()
		"create_file_transfer":
			var transfer_request: Dictionary = effect.get("transfer", {}).duplicate(true)
			var transfer_result := file_transfer_system.create_episode_transfer(active_episode, player_state, transfer_request, condition_evaluator, _build_condition_context())
			if str(transfer_result.get("status", "")) == "pending":
				var created_transfer: Dictionary = transfer_result.get("data", {})
				_queue_side_effect("file_transfer_created", {"transfer": created_transfer.duplicate(true)})
				_dispatch_trigger("on_file_transfer_created", created_transfer)
			return transfer_result
		"update_file_transfer":
			var transfer_id := str(effect.get("transfer_id", ""))
			var transfer_status := str(effect.get("status", ""))
			var transfer_details: Dictionary = effect.get("details", {})
			var transfer_result := file_transfer_system.update_transfer_status(player_state, transfer_id, transfer_status, transfer_details)
			if str(transfer_result.get("status", "")) == "accepted":
				_queue_side_effect("file_transfer_updated", {"transfer_id": transfer_id, "status": transfer_status, "details": transfer_details.duplicate(true)})
				_dispatch_trigger("on_file_transfer_" + transfer_status, {"transfer_id": transfer_id, "status": transfer_status})
			return transfer_result
		"world_action", "hacker_action":
			var world_action: Dictionary = effect.get("action", {}).duplicate(true)
			var actor_id := str(effect.get("actor_id", "episode"))
			if effect_type == "hacker_action" and actor_id == "episode":
				return _reject("hacker_actor_required", "Hacker actions must identify the episode-configured NPC actor.")
			var world_result := world_director.execute_action(world_action, actor_id, runtime_state)
			if str(world_result.get("status", "")) == "accepted":
				runtime_state.merge(world_director.snapshot(), true)
				var action_type := str(world_action.get("type", ""))
				var result_data: Dictionary = world_result.get("data", {})
				if action_type == "hacker.intervene":
					var intervention_result := dispatch_event(str(result_data.get("event_id", "")), {"initiated_by": actor_id})
					if str(intervention_result.get("status", "")) != "accepted":
						return intervention_result
				elif action_type in ["hacker.reveal_conversation", "hacker.replay_messages", "hacker.search_conversations", "hacker.contact_intelligence", "hacker.discover_evidence", "hacker.inspect_files", "hacker.investigate_identity"]:
					var destination_id := str(result_data.get("delivery_conversation_id", ""))
					if not destination_id.is_empty():
						_append_hacker_message(destination_id, actor_id, _format_hacker_intelligence(action_type, result_data), result_data)
					_queue_ui_method("present_hacker_intelligence", [result_data])
				elif action_type in ["hacker.send_message", "hacker.guide"]:
					var action_data: Dictionary = result_data.get("action", {})
					var message_value: Variant = action_data.get("message", {})
					var message_text := str(message_value.get("text", "") if message_value is Dictionary else message_value)
					var destination_id := str(action_data.get("conversation_id", result_data.get("delivery_conversation_id", "")))
					_append_hacker_message(destination_id, actor_id, message_text, {})
					_queue_ui_method("present_hacker_intelligence", [{"actor_id": actor_id, "delivery_conversation_id": destination_id}])
				elif action_type == "hacker.notify":
					_queue_side_effect("notification", {"notification": result_data.get("action", {}).get("notification", {})})
			return world_result
		"unlock_feature":
			var features: Dictionary = runtime_state.get("features", {})
			features[str(effect.get("feature_id", ""))] = "unlocked"
			runtime_state["features"] = features
			_queue_ui_method("configure_episode_features", [features.duplicate(true)])
			return _accept()
		"complete_reward":
			var reward_event_id := "reward:" + str(effect.get("reward_id", ""))
			player_state.record_episode_event(active_episode_id, reward_event_id)
			var reward_events: Array = runtime_state.get("completed_events", [])
			if not reward_events.has(reward_event_id):
				reward_events.append(reward_event_id)
			runtime_state["completed_events"] = reward_events
			return _accept()
		"reset_daily_rewards":
			var reset_result := player_state.clear_episode_reward_claims(active_episode_id, effect.get("reward_ids", []))
			if str(reset_result.get("status", "")) == "accepted":
				runtime_state["completed_events"] = player_state.get_episode_progress(active_episode_id).get("completed_events", [])
			return reset_result
		_:
			return _reject("unknown_effect", "Unsupported effect: " + effect_type)


func _format_hacker_intelligence(action_type: String, data: Dictionary) -> String:
	match action_type:
		"hacker.reveal_conversation", "hacker.replay_messages", "hacker.search_conversations":
			var lines: PackedStringArray = ["Intercepted conversation: " + str(data.get("conversation_id", "unknown"))]
			var messages: Array = data.get("messages", [])
			var start_index := maxi(0, messages.size() - 20)
			for index in range(start_index, messages.size()):
				var message: Dictionary = messages[index]
				var sender := str(message.get("sender_id", "Unknown"))
				var body := str(message.get("text", message.get("filename", message.get("type", "message"))))
				if bool(message.get("deleted", false)):
					body = "[RECOVERED DELETED MESSAGE] " + body
				if body.length() > 500:
					body = body.substr(0, 500) + "…"
				lines.append(sender + ": " + body)
			return "\n".join(lines)
		"hacker.contact_intelligence":
			var contact_lines: PackedStringArray = ["Contact intelligence:"]
			for character in data.get("characters", []):
				contact_lines.append(str(character.get("name", "Unknown")) + " | " + str(character.get("identifier", "No identifier")) + " | " + str(character.get("status", "Unknown")))
			return "\n".join(contact_lines)
		"hacker.discover_evidence":
			var evidence_lines: PackedStringArray = ["Evidence discovered:"]
			for evidence in data.get("evidence", []):
				evidence_lines.append(str(evidence.get("title", evidence.get("id", "Unknown evidence"))))
			return "\n".join(evidence_lines)
		"hacker.inspect_files":
			var file_lines: PackedStringArray = ["File intelligence:"]
			for file_data in data.get("files", []):
				file_lines.append(str(file_data.get("filename", file_data.get("id", "Unknown file"))))
			return "\n".join(file_lines)
		"hacker.investigate_identity":
			var identity: Dictionary = data.get("identity", {})
			return "Identity investigation for " + str(data.get("character_id", "unknown")) + ":\nAlias: " + str(identity.get("alias", "Unknown")) + "\n" + str(identity.get("identity_clue", "No further clue available."))
		_:
			return "I found something. Take a look at this intelligence."

func _notify_hacker_live_monitors(conversation_id: String, message: Dictionary) -> void:
	var conversation := _find_conversation(conversation_id)
	if conversation.is_empty():
		return
	var deliveries := world_director.capture_live_message(
		conversation_id,
		message,
		conversation.get("participants", [])
	)
	if not deliveries.is_empty():
		runtime_state.merge(world_director.snapshot(), true)
	for intelligence in deliveries:
		var destination_id := str(intelligence.get("delivery_conversation_id", ""))
		var sender_id := str(message.get("sender_id", "Unknown"))
		var message_text := str(message.get("text", message.get("filename", message.get("type", "message"))))
		var visible_text := "Live intercept from " + sender_id + " in " + str(conversation.get("name", conversation_id)) + ": " + message_text
		_append_hacker_message(destination_id, str(intelligence.get("actor_id", "")), visible_text, intelligence)
		_queue_ui_method("present_hacker_intelligence", [intelligence])

func _append_hacker_message(conversation_id: String, sender_id: String, message_text: String, intelligence: Dictionary) -> void:
	if conversation_id.is_empty() or _find_conversation(conversation_id).is_empty() or message_text.strip_edges().is_empty():
		return
	var overrides: Dictionary = runtime_state.get("conversation_overrides", {})
	var conversation_state: Dictionary = overrides.get(conversation_id, {"messages": []})
	var messages: Array = conversation_state.get("messages", [])
	var message_id := "hacker_message_" + str(messages.size() + 1) + "_" + str(_command_sequence)
	var message := {"id": message_id, "sender_id": sender_id, "type": "text", "text": message_text}
	if not intelligence.is_empty():
		message["intelligence"] = intelligence.duplicate(true)
	messages.append(message)
	conversation_state["messages"] = messages
	overrides[conversation_id] = conversation_state
	runtime_state["conversation_overrides"] = overrides

func _configure_ui_from_episode() -> void:
	if not is_instance_valid(ui_root):
		return
	if ui_root.has_method("configure_episode_features"):
		ui_root.call("configure_episode_features", runtime_state.get("features", {}))
	if ui_root.has_method("configure_player_profile"):
		var profile: Dictionary = active_episode.get("player_profile", {}).duplicate(true)
		profile["name"] = str(player_state.get_value("display_name", "Player"))
		ui_root.call("configure_player_profile", profile)
	if ui_root.has_method("configure_messenger_content"):
		var messenger: Dictionary = active_episode.get("messenger", {})
		ui_root.call("configure_messenger_content", messenger.get("banner", {}), messenger.get("stories", []), messenger.get("conversations", []))
	if ui_root.has_method("configure_world_state"):
		ui_root.call("configure_world_state", world_director.get_characters(), world_director.get_groups())
	if ui_root.has_method("configure_typing_capabilities"):
		ui_root.call("configure_typing_capabilities", active_episode.get("typing_capabilities", {}))
	if ui_root.has_method("configure_call_system"):
		var call_contacts: Array = []
		for contact_value in active_episode.get("call_contacts", []):
			if not contact_value is Dictionary:
				continue
			var contact: Dictionary = contact_value.duplicate(true)
			contact["condition_met"] = condition_evaluator.evaluate(contact.get("condition", true), _build_condition_context())
			call_contacts.append(contact)
		ui_root.call("configure_call_system", active_episode.get("call_capabilities", {}), call_contacts)
	if ui_root.has_method("configure_file_sharing"):
		var transfer_events: Array = []
		for event_value in active_episode.get("transfer_events", []):
			if not event_value is Dictionary:
				continue
			var transfer_event: Dictionary = event_value.duplicate(true)
			transfer_event["condition_met"] = condition_evaluator.evaluate(transfer_event.get("condition", true), _build_condition_context())
			transfer_events.append(transfer_event)
		ui_root.call("configure_file_sharing", active_episode.get("file_sharing", {}), active_episode.get("file_catalogue", []), transfer_events)
	if ui_root.has_method("configure_ui_feature_content"):
		var feature_content: Dictionary = active_episode.get("ui_feature_content", {}).duplicate(true)
		if not feature_content.has("daily_rewards") and active_episode.has("rewards"):
			feature_content["daily_rewards"] = active_episode.get("rewards", []).duplicate(true)
		if not feature_content.has("achievements") and active_episode.has("achievements"):
			feature_content["achievements"] = active_episode.get("achievements", []).duplicate(true)
		if not feature_content.has("reward_reset") and active_episode.has("reward_reset"):
			feature_content["reward_reset"] = active_episode.get("reward_reset", {}).duplicate(true)
		ui_root.call("configure_ui_feature_content", feature_content)
	if ui_root.has_method("configure_episode_map_state"):
		ui_root.call("configure_episode_map_state", runtime_state.get("map_state", {}))

func _persist_runtime_progress() -> Dictionary:
	if active_episode_id.is_empty() or runtime_state.is_empty():
		return _accept()
	runtime_state.merge(world_director.snapshot(), true)
	var durable_state := runtime_state.duplicate(true)
	for transient_key in ["features", "event_context", "active_call", "active_operations"]:
		durable_state.erase(transient_key)
	return player_state.set_episode_progress(active_episode_id, durable_state)

func _build_condition_context() -> Dictionary:
	var conversation_ids: Array = []
	for conversation in active_episode.get("conversations", []):
		if conversation is Dictionary:
			conversation_ids.append(str(conversation.get("id", "")))
	return {
		"player_state": player_state.snapshot(),
		"episode_state": runtime_state,
		"conversation_ids": conversation_ids
	}

func _find_conversation(conversation_id: String) -> Dictionary:
	for conversation_value in active_episode.get("conversations", []):
		if conversation_value is Dictionary and str(conversation_value.get("id", "")) == conversation_id:
			return conversation_value.duplicate(true)
	for group_value in world_director.get_groups():
		if str(group_value.get("conversation_id", "")) == conversation_id:
			return {"id": conversation_id, "type": "group", "group": true, "name": str(group_value.get("name", "Group")), "participants": group_value.get("members", []).duplicate(true), "messages": [], "choice_prompts": []}
	for character_value in world_director.get_characters():
		if str(character_value.get("conversation_id", "")) == conversation_id:
			return {"id": conversation_id, "type": "direct", "name": str(character_value.get("name", "Contact")), "participants": ["player", str(character_value.get("id", ""))], "messages": [], "choice_prompts": []}
	return {}

func _find_choice_prompt(conversation: Dictionary, prompt_id: String) -> Dictionary:
	for prompt_value in conversation.get("choice_prompts", []):
		if prompt_value is Dictionary and str(prompt_value.get("id", "")) == prompt_id:
			return prompt_value.duplicate(true)
	return {}

func _find_choice(prompt: Dictionary, choice_id: String) -> Dictionary:
	for choice_value in prompt.get("choices", []):
		if choice_value is Dictionary and str(choice_value.get("id", "")) == choice_id:
			return choice_value.duplicate(true)
	return {}

func _find_event(event_id: String) -> Dictionary:
	for event_value in active_episode.get("events", []):
		if event_value is Dictionary and str(event_value.get("id", "")) == event_id:
			return event_value.duplicate(true)
	return {}

func _find_transfer_event(event_id: String) -> Dictionary:
	for event_value in active_episode.get("transfer_events", []):
		if event_value is Dictionary and str(event_value.get("id", "")) == event_id:
			return event_value.duplicate(true)
	return {}

func _find_file(file_id: String) -> Dictionary:
	for file_value in active_episode.get("file_catalogue", []):
		if file_value is Dictionary and str(file_value.get("id", "")) == file_id:
			return file_value.duplicate(true)
	return {}

func _has_map_place(place_id: String) -> bool:
	var locations: Array = active_episode.get("map_locations", active_episode.get("ui_feature_content", {}).get("map_locations", []))
	for place_value in locations:
		if place_value is Dictionary and str(place_value.get("id", "")) == place_id:
			return true
	return false

func _feature_is_available(feature_id: String) -> bool:
	return str(runtime_state.get("features", {}).get(feature_id, "excluded")) == "unlocked"

func _on_scheduled_event_due(event_id: String, payload: Dictionary) -> void:
	if active_episode.is_empty():
		return
	var previous_player_state := player_state.snapshot()
	var previous_runtime_state := runtime_state.duplicate(true)
	var previous_call_state := call_system.transaction_snapshot() if is_instance_valid(call_system) else {}
	_deferred_side_effects.clear()
	_persistence_deferred = true
	var scheduled_events: Dictionary = runtime_state.get("scheduled_events", {})
	scheduled_events.erase(event_id)
	runtime_state["scheduled_events"] = scheduled_events
	var event_base_player_state := player_state.snapshot()
	var event_base_runtime_state := runtime_state.duplicate(true)
	var event_result := dispatch_event(event_id, payload)
	if str(event_result.get("status", "")) != "accepted":
		# A failed event does not retain partial effects, but the due schedule
		# is consumed so a malformed event cannot create an endless retry loop.
		player_state.reset(event_base_player_state)
		runtime_state = event_base_runtime_state
		world_director.configure_episode(active_episode, runtime_state)
		runtime_state.merge(world_director.snapshot(), true)
		if is_instance_valid(call_system):
			call_system.restore_transaction_snapshot(previous_call_state)
		_deferred_side_effects.clear()
	_persistence_deferred = false
	var progress_result := _persist_runtime_progress()
	var save_result := save_player() if str(progress_result.get("status", "")) == "accepted" else progress_result
	if str(progress_result.get("status", "")) != "accepted" or str(save_result.get("status", "")) != "accepted":
		player_state.reset(previous_player_state)
		runtime_state = previous_runtime_state
		if is_instance_valid(call_system):
			call_system.restore_transaction_snapshot(previous_call_state)
		_deferred_side_effects.clear()
		world_director.configure_episode(active_episode, runtime_state)
		runtime_state.merge(world_director.snapshot(), true)
		_restore_scheduled_events()
		push_error("NIGHTWIRE could not commit a due scheduled event.")
		return
	_restore_scheduled_events()
	if str(event_result.get("status", "")) == "accepted":
		_flush_deferred_side_effects()
	else:
		_deferred_side_effects.clear()
	player_state_committed.emit(player_state.snapshot())

func _on_world_changed(change_type: String, entity_id: String, data: Dictionary) -> void:
	_queue_side_effect("world_changed", {"change_type": change_type, "entity_id": entity_id, "data": data.duplicate(true)})

func _on_hacker_intelligence_revealed(data: Dictionary) -> void:
	_queue_side_effect("hacker_intelligence", {"data": data.duplicate(true)})

func _on_call_state_changed(state: String, call_data: Dictionary) -> void:
	if _persistence_deferred:
		_queue_side_effect("call_state", {"state": state, "call_data": call_data.duplicate(true)})
		return
	_process_call_state_changed(state, call_data)

func _process_call_state_changed(state: String, call_data: Dictionary) -> void:
	call_state_changed.emit(state, call_data.duplicate(true))
	match state:
		"connected":
			_dispatch_trigger("on_call_accepted", call_data)
		"declined":
			_dispatch_trigger("on_call_declined", call_data)
		"ended":
			_dispatch_trigger("on_call_ended", call_data)
		"missed":
			_dispatch_trigger("on_call_missed", call_data)
		"interrupted":
			_dispatch_trigger("on_call_interrupted", call_data)
		"voicemail":
			_dispatch_trigger("on_voicemail", call_data)
		"scripted_answer":
			_dispatch_trigger("on_scripted_call_answer", call_data)
		"character_to_character_activity":
			_dispatch_trigger("on_character_call_activity", call_data)


func _queue_ui_method(method_name: String, arguments: Array = []) -> void:
	_queue_side_effect("ui_method", {"method": method_name, "arguments": arguments.duplicate(true)})

func _queue_side_effect(effect_type: String, data: Dictionary) -> void:
	var entry := {"type": effect_type, "data": data.duplicate(true)}
	if _persistence_deferred:
		_deferred_side_effects.append(entry)
	else:
		_dispatch_side_effect(entry)

func _flush_deferred_side_effects() -> void:
	if _flushing_side_effects or _persistence_deferred:
		return
	_flushing_side_effects = true
	# A delivered call-state effect may dispatch a follow-up episode event,
	# which can append more effects. Drain until nested transactions are empty.
	while not _deferred_side_effects.is_empty():
		var pending := _deferred_side_effects.duplicate(true)
		_deferred_side_effects.clear()
		for entry in pending:
			_dispatch_side_effect(entry)
	_flushing_side_effects = false

func _dispatch_side_effect(entry: Dictionary) -> void:
	var data: Dictionary = entry.get("data", {})
	match str(entry.get("type", "")):
		"notification":
			var notification: Variant = data.get("notification", {})
			notification_requested.emit(notification.duplicate(true) if notification is Dictionary else {})
		"call_requested":
			var contact: Variant = data.get("contact", {})
			call_requested.emit(contact.duplicate(true) if contact is Dictionary else {})
		"call_state":
			_process_call_state_changed(str(data.get("state", "")), data.get("call_data", {}))
		"file_transfer_updated":
			file_transfer_updated.emit(str(data.get("transfer_id", "")), str(data.get("status", "")), data.get("details", {}).duplicate(true))
		"file_transfer_created":
			var transfer: Variant = data.get("transfer", {})
			file_transfer_created.emit(transfer.duplicate(true) if transfer is Dictionary else {})
		"world_changed":
			var change_type := str(data.get("change_type", ""))
			var entity_id := str(data.get("entity_id", ""))
			var world_data: Dictionary = data.get("data", {}).duplicate(true)
			world_changed.emit(change_type, entity_id, world_data)
			if is_instance_valid(ui_root) and ui_root.has_method("on_world_changed"):
				ui_root.call("on_world_changed", change_type, entity_id, world_data)
		"hacker_intelligence":
			var intelligence: Variant = data.get("data", {})
			hacker_intelligence_revealed.emit(intelligence.duplicate(true) if intelligence is Dictionary else {})
		"event_dispatched":
			event_dispatched.emit(str(data.get("event_id", "")), data.get("result", {}).duplicate(true))
		"ui_method":
			var method_name := str(data.get("method", ""))
			if is_instance_valid(ui_root) and not method_name.is_empty() and ui_root.has_method(method_name):
				ui_root.callv(method_name, data.get("arguments", []))

func _start_new_session() -> void:
	_command_sequence += 1
	session_id = str(Time.get_ticks_usec()) + "-" + str(_command_sequence)

func _accept(data: Dictionary = {}) -> Dictionary:
	return {"status": "accepted", "data": data}

func _reject(code: String, message: String) -> Dictionary:
	return {"status": "rejected", "code": code, "message": message}

func _exit_tree() -> void:
	if is_instance_valid(scheduler):
		scheduler.cancel_all()
	active_episode.clear()
	_processed_commands.clear()

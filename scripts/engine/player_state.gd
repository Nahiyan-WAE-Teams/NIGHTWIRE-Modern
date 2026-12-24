class_name NightwirePlayerState
extends RefCounted
## Durable player-owned state. Episode packages never overwrite this object.

const SAVE_SCHEMA_VERSION := 1
const MAX_DISPLAY_NAME_LENGTH := 24
const ALLOWED_PREFERENCES := ["language", "subtitles", "analytics_consent", "analytics_consent_decided", "analytics_allowed", "notifications"]
var _data: Dictionary = {}
var revision: int = 0

func _init(initial_data: Dictionary = {}) -> void:
	reset(initial_data)

func reset(initial_data: Dictionary = {}) -> void:
	_data = _default_state()
	for key in initial_data.keys():
		var value: Variant = initial_data[key]
		_data[key] = value.duplicate(true) if value is Dictionary or value is Array else value
	_normalize()
	revision += 1

func snapshot() -> Dictionary:
	return _data.duplicate(true)

func get_value(key: String, fallback: Variant = null) -> Variant:
	return _data.get(key, fallback)

func set_display_name(raw_name: String) -> Dictionary:
	var clean_name := raw_name.strip_edges()
	if clean_name.is_empty():
		return _reject("empty_display_name", "Display name cannot be empty.")
	if clean_name.length() > MAX_DISPLAY_NAME_LENGTH:
		clean_name = clean_name.substr(0, MAX_DISPLAY_NAME_LENGTH)
	_data["display_name"] = clean_name
	revision += 1
	return _accept({"display_name": clean_name})

func set_profile_value(key: String, value: Variant) -> Dictionary:
	if key.is_empty() or key in ["player_id", "currencies", "inventory"]:
		return _reject("invalid_profile_field", "That profile field cannot be edited here.")
	var profile: Dictionary = _data.get("profile", {})
	profile[key] = value
	_data["profile"] = profile
	revision += 1
	return _accept({"profile": profile.duplicate(true)})

func set_preference(key: String, value: Variant) -> Dictionary:
	if not key in ALLOWED_PREFERENCES:
		return _reject("unknown_preference", "Unknown player preference.")
	if key in ["subtitles", "analytics_consent", "analytics_consent_decided", "analytics_allowed", "notifications"] and not value is bool:
		return _reject("invalid_preference_value", "This preference requires a boolean value.")
	if key == "language" and (not value is String or str(value).strip_edges().is_empty()):
		return _reject("invalid_language", "A language code is required.")
	var preferences: Dictionary = _data.get("preferences", {})
	preferences[key] = value
	_data["preferences"] = preferences
	revision += 1
	return _accept({"preferences": preferences.duplicate(true)})

func get_currency(currency_id: String) -> int:
	return int((_data.get("currencies", {}) as Dictionary).get(currency_id, 0))

func add_currency(currency_id: String, amount: int) -> Dictionary:
	if currency_id.is_empty() or amount < 0:
		return _reject("invalid_currency_delta", "Currency additions must be non-negative.")
	var currencies: Dictionary = _data.get("currencies", {})
	var current_balance := int(currencies.get(currency_id, 0))
	if amount > 2147483647 - current_balance:
		return _reject("currency_limit_exceeded", "Currency balance would exceed the supported limit.")
	currencies[currency_id] = current_balance + amount
	_data["currencies"] = currencies
	revision += 1
	return _accept({"currency_id": currency_id, "balance": int(currencies[currency_id])})

func try_spend_currency(currency_id: String, amount: int) -> Dictionary:
	if currency_id.is_empty() or amount <= 0:
		return _reject("invalid_currency_cost", "Currency cost must be positive.")
	var balance := get_currency(currency_id)
	if balance < amount:
		return _reject("insufficient_balance", "Not enough " + currency_id + ".")
	var currencies: Dictionary = _data.get("currencies", {})
	currencies[currency_id] = balance - amount
	_data["currencies"] = currencies
	revision += 1
	return _accept({"currency_id": currency_id, "balance": int(currencies[currency_id])})

func owns_item(item_id: String) -> bool:
	var inventory: Dictionary = _data.get("inventory", {})
	return (inventory.get("owned_item_ids", []) as Array).has(item_id)

func grant_item(item_id: String) -> Dictionary:
	if item_id.is_empty():
		return _reject("invalid_item_id", "Item ID is required.")
	var inventory: Dictionary = _data.get("inventory", {})
	var owned: Array = inventory.get("owned_item_ids", [])
	if not owned.has(item_id):
		owned.append(item_id)
	inventory["owned_item_ids"] = owned
	_data["inventory"] = inventory
	revision += 1
	return _accept({"item_id": item_id, "owned": true})

func set_saved_place(place_id: String, saved: bool) -> Dictionary:
	if place_id.is_empty():
		return _reject("invalid_place_id", "Place ID is required.")
	var places: Array = _data.get("saved_places", [])
	if saved and not places.has(place_id):
		places.append(place_id)
	elif not saved:
		places.erase(place_id)
	_data["saved_places"] = places
	revision += 1
	return _accept({"place_id": place_id, "saved": places.has(place_id)})

func set_place_rating(place_id: String, rating: int) -> Dictionary:
	if place_id.is_empty() or rating < 1 or rating > 5:
		return _reject("invalid_place_rating", "Place ID and a rating from 1 to 5 are required.")
	var ratings: Dictionary = _data.get("ratings", {})
	ratings[place_id] = rating
	_data["ratings"] = ratings
	revision += 1
	return _accept({"place_id": place_id, "rating": rating})

func set_file_transfer(transfer_id: String, transfer_data: Dictionary) -> Dictionary:
	if transfer_id.is_empty():
		return _reject("invalid_transfer_id", "Transfer ID is required.")
	var transfers: Dictionary = _data.get("file_transfers", {})
	transfers[transfer_id] = transfer_data.duplicate(true)
	_data["file_transfers"] = transfers
	revision += 1
	return _accept({"transfer_id": transfer_id})

func get_file_transfer(transfer_id: String) -> Dictionary:
	return (_data.get("file_transfers", {}) as Dictionary).get(transfer_id, {}).duplicate(true)

func update_file_transfer(transfer_id: String, status: String, details: Dictionary = {}) -> Dictionary:
	var transfers: Dictionary = _data.get("file_transfers", {})
	if not transfers.has(transfer_id):
		return _reject("transfer_not_found", "Transfer operation was not found.")
	var transfer: Dictionary = transfers[transfer_id]
	var current_status := str(transfer.get("status", ""))
	var allowed_transitions := {
		"pending": ["delivered", "completed", "failed", "unavailable", "cancelled"],
		"failed": ["pending"],
		"unavailable": ["pending"]
	}
	if not status in allowed_transitions.get(current_status, []):
		return _reject("invalid_transfer_transition", "File transfer status cannot move from " + current_status + " to " + status + ".")
	var mutable_fields := ["attempt_count", "retry_of_status", "last_retry_at_unix", "failure_reason", "delivery_event_id"]
	for key in details.keys():
		if not key in mutable_fields:
			return _reject("invalid_transfer_detail", "Transfer detail cannot modify protected field: " + str(key) + ".")
	if status == "pending" and current_status in ["failed", "unavailable"]:
		var previous_attempts := int(transfer.get("attempt_count", 1))
		var next_attempts: Variant = details.get("attempt_count", previous_attempts + 1)
		if not (next_attempts is int) or int(next_attempts) != previous_attempts + 1 or int(next_attempts) > 3:
			return _reject("invalid_transfer_attempt", "A retry must increment the attempt count by exactly one and stay within the retry limit.")
	transfer["status"] = status
	for key in details.keys():
		transfer[key] = details[key]
	transfers[transfer_id] = transfer
	_data["file_transfers"] = transfers
	revision += 1
	return _accept({"transfer_id": transfer_id, "status": status})

func select_cosmetic(slot: String, item_id: String) -> Dictionary:
	if slot.is_empty() or not owns_item(item_id):
		return _reject("cosmetic_not_owned", "Only owned cosmetics can be selected.")
	var inventory: Dictionary = _data.get("inventory", {})
	var selected: Dictionary = inventory.get("selected", {})
	selected[slot] = item_id
	inventory["selected"] = selected
	_data["inventory"] = inventory
	revision += 1
	return _accept({"slot": slot, "item_id": item_id})

func set_flag(flag_id: String, value: bool) -> Dictionary:
	if flag_id.is_empty():
		return _reject("invalid_flag_id", "Flag ID is required.")
	var flags: Dictionary = _data.get("flags", {})
	flags[flag_id] = value
	_data["flags"] = flags
	revision += 1
	return _accept({"flag_id": flag_id, "value": value})

func get_flag(flag_id: String, fallback: bool = false) -> bool:
	return bool((_data.get("flags", {}) as Dictionary).get(flag_id, fallback))

func set_progress(progress_id: String, value: float) -> Dictionary:
	if progress_id.is_empty() or not is_finite(value) or value < 0.0:
		return _reject("invalid_progress", "Progress ID and a non-negative value are required.")
	var progress: Dictionary = _data.get("progress", {})
	progress[progress_id] = value
	_data["progress"] = progress
	revision += 1
	return _accept({"progress_id": progress_id, "value": value})

func record_choice(episode_id: String, conversation_id: String, prompt_id: String, choice_id: String) -> bool:
	var key := _choice_key(episode_id, conversation_id, prompt_id, choice_id)
	if key.is_empty():
		return false
	var choices: Array = _data.get("completed_choices", [])
	if choices.has(key):
		return false
	choices.append(key)
	_data["completed_choices"] = choices
	revision += 1
	return true

func has_choice(episode_id: String, conversation_id: String, prompt_id: String, choice_id: String) -> bool:
	return (_data.get("completed_choices", []) as Array).has(_choice_key(episode_id, conversation_id, prompt_id, choice_id))

func record_event(event_id: String) -> bool:
	if event_id.is_empty():
		return false
	var events: Array = _data.get("completed_events", [])
	if events.has(event_id):
		return false
	events.append(event_id)
	_data["completed_events"] = events
	revision += 1
	return true

func has_completed_event(event_id: String) -> bool:
	return (_data.get("completed_events", []) as Array).has(event_id)

func get_episode_progress(episode_id: String) -> Dictionary:
	if episode_id.is_empty():
		return _default_episode_progress()
	var all_progress: Dictionary = _data.get("episode_progress", {})
	var progress: Dictionary = all_progress.get(episode_id, _default_episode_progress())
	return _merge_episode_progress_defaults(progress)

func set_episode_progress(episode_id: String, progress: Dictionary) -> Dictionary:
	if episode_id.is_empty():
		return _reject("invalid_episode_id", "Episode ID is required.")
	var all_progress: Dictionary = _data.get("episode_progress", {})
	all_progress[episode_id] = _merge_episode_progress_defaults(progress)
	_data["episode_progress"] = all_progress
	revision += 1
	return _accept({"episode_id": episode_id})

func set_episode_flag(episode_id: String, flag_id: String, value: bool) -> Dictionary:
	if flag_id.is_empty():
		return _reject("invalid_flag_id", "Flag ID is required.")
	var progress := get_episode_progress(episode_id)
	var flags: Dictionary = progress.get("flags", {})
	flags[flag_id] = value
	progress["flags"] = flags
	return set_episode_progress(episode_id, progress)

func set_episode_variable(episode_id: String, variable_id: String, value: Variant) -> Dictionary:
	if variable_id.is_empty():
		return _reject("invalid_variable_id", "Variable ID is required.")
	var progress := get_episode_progress(episode_id)
	var variables: Dictionary = progress.get("variables", {})
	variables[variable_id] = value
	progress["variables"] = variables
	return set_episode_progress(episode_id, progress)

func set_episode_progress_value(episode_id: String, progress_id: String, value: float) -> Dictionary:
	if progress_id.is_empty() or not is_finite(value) or value < 0.0:
		return _reject("invalid_progress", "Progress ID and a non-negative value are required.")
	var progress := get_episode_progress(episode_id)
	var values: Dictionary = progress.get("progress", {})
	values[progress_id] = value
	progress["progress"] = values
	return set_episode_progress(episode_id, progress)

func record_episode_choice(episode_id: String, conversation_id: String, prompt_id: String, choice_id: String) -> bool:
	if episode_id.is_empty() or conversation_id.is_empty() or prompt_id.is_empty() or choice_id.is_empty():
		return false
	var progress := get_episode_progress(episode_id)
	var choices: Array = progress.get("completed_choices", [])
	var key := conversation_id + "::" + prompt_id + "::" + choice_id
	if choices.has(key):
		return false
	choices.append(key)
	progress["completed_choices"] = choices
	set_episode_progress(episode_id, progress)
	return true

func has_episode_choice(episode_id: String, conversation_id: String, prompt_id: String, choice_id: String) -> bool:
	var progress := get_episode_progress(episode_id)
	var key := conversation_id + "::" + prompt_id + "::" + choice_id
	return (progress.get("completed_choices", []) as Array).has(key)

func has_episode_prompt_choice(episode_id: String, conversation_id: String, prompt_id: String) -> bool:
	if episode_id.is_empty() or conversation_id.is_empty() or prompt_id.is_empty():
		return false
	var prefix := conversation_id + "::" + prompt_id + "::"
	for choice_key in get_episode_progress(episode_id).get("completed_choices", []):
		if str(choice_key).begins_with(prefix):
			return true
	return false

func record_episode_event(episode_id: String, event_id: String) -> bool:
	if episode_id.is_empty() or event_id.is_empty():
		return false
	var progress := get_episode_progress(episode_id)
	var events: Array = progress.get("completed_events", [])
	if events.has(event_id):
		return false
	events.append(event_id)
	progress["completed_events"] = events
	set_episode_progress(episode_id, progress)
	return true

func has_episode_event(episode_id: String, event_id: String) -> bool:
	return (get_episode_progress(episode_id).get("completed_events", []) as Array).has(event_id)

func clear_episode_reward_claims(episode_id: String, reward_ids: Array = []) -> Dictionary:
	var progress := get_episode_progress(episode_id)
	var events: Array = progress.get("completed_events", [])
	var filtered: Array = []
	for event_id in events:
		var value := str(event_id)
		var reward_id := value.trim_prefix("reward:")
		if value.begins_with("reward:") and (reward_ids.is_empty() or reward_ids.has(reward_id)):
			continue
		filtered.append(event_id)
	progress["completed_events"] = filtered
	return set_episode_progress(episode_id, progress)

func _default_episode_progress() -> Dictionary:
	return {"flags": {}, "variables": {}, "progress": {}, "completed_choices": [], "completed_events": [], "conversation_overrides": {}, "story_state": {}, "map_state": {"saved_places": [], "ratings": {}}, "scheduled_events": {}}

func _merge_episode_progress_defaults(value: Dictionary) -> Dictionary:
	var result := _default_episode_progress()
	for key in value.keys():
		result[key] = value[key].duplicate(true) if value[key] is Dictionary or value[key] is Array else value[key]
	for key in ["flags", "variables", "progress", "conversation_overrides", "story_state", "scheduled_events"]:
		if not result.get(key, {}) is Dictionary:
			result[key] = {}
	for key in ["completed_choices", "completed_events"]:
		if not result.get(key, []) is Array:
			result[key] = []
	var map_state: Variant = result.get("map_state", {})
	if not map_state is Dictionary:
		map_state = {}
	if not map_state.get("saved_places", []) is Array:
		map_state["saved_places"] = []
	if not map_state.get("ratings", {}) is Dictionary:
		map_state["ratings"] = {}
	result["map_state"] = map_state
	var conversation_overrides: Dictionary = result["conversation_overrides"]
	for conversation_id in conversation_overrides.keys():
		var conversation_value: Variant = conversation_overrides[conversation_id]
		if not conversation_value is Dictionary:
			conversation_overrides.erase(conversation_id)
			continue
		if not conversation_value.get("messages", []) is Array:
			conversation_value["messages"] = []
		conversation_overrides[conversation_id] = conversation_value
	var scheduled_events: Dictionary = result["scheduled_events"]
	for event_id in scheduled_events.keys():
		var scheduled_value: Variant = scheduled_events[event_id]
		if not scheduled_value is Dictionary:
			scheduled_events.erase(event_id)
			continue
		var due_at: Variant = scheduled_value.get("due_at_unix", null)
		if not (due_at is int or due_at is float) or not is_finite(float(due_at)) or float(due_at) < 0.0:
			scheduled_events.erase(event_id)
			continue
		if not scheduled_value.get("payload", {}) is Dictionary:
			scheduled_value["payload"] = {}
		scheduled_events[event_id] = scheduled_value
	result["conversation_overrides"] = conversation_overrides
	result["scheduled_events"] = scheduled_events
	return result

func _normalize() -> void:
	for key in ["profile", "currencies", "inventory", "preferences", "flags", "variables", "progress", "ratings", "conversation_state", "file_transfers", "episode_progress"]:
		if not _data.get(key, {}) is Dictionary:
			_data[key] = {}
	for key in ["saved_places", "completed_choices", "completed_events", "call_history"]:
		if not _data.get(key, []) is Array:
			_data[key] = []
	var normalized_episode_progress: Dictionary = {}
	for episode_id in _data["episode_progress"].keys():
		var episode_value: Variant = _data["episode_progress"][episode_id]
		if episode_value is Dictionary:
			normalized_episode_progress[str(episode_id)] = _merge_episode_progress_defaults(episode_value)
	_data["episode_progress"] = normalized_episode_progress
	var currencies: Dictionary = _data["currencies"]
	for currency_id in currencies.keys():
		var amount: Variant = currencies[currency_id]
		if not currency_id is String or currency_id.strip_edges().is_empty() or not (amount is int or amount is float) or not is_finite(float(amount)) or float(amount) < 0.0 or float(amount) > 2147483647.0 or floorf(float(amount)) != float(amount):
			currencies[currency_id] = 0
		else:
			currencies[currency_id] = int(amount)
	_data["currencies"] = currencies
	var inventory: Dictionary = _data["inventory"]
	var owned_item_ids: Variant = inventory.get("owned_item_ids", [])
	if not owned_item_ids is Array:
		owned_item_ids = []
	else:
		var normalized_owned: Array[String] = []
		for item_id in owned_item_ids:
			if item_id is String and not item_id.strip_edges().is_empty() and not normalized_owned.has(item_id):
				normalized_owned.append(item_id)
		owned_item_ids = normalized_owned
	inventory["owned_item_ids"] = owned_item_ids
	if not inventory.get("selected", {}) is Dictionary:
		inventory["selected"] = {}
	_data["inventory"] = inventory
	var profile: Dictionary = _data["profile"]
	if not profile.get("bio", {}) is Dictionary:
		profile["bio"] = {}
	_data["profile"] = profile
	var display_name := str(_data.get("display_name", "Player")).strip_edges()
	if display_name.is_empty():
		display_name = "Player"
	_data["display_name"] = display_name.substr(0, MAX_DISPLAY_NAME_LENGTH)
	_data["schema_version"] = SAVE_SCHEMA_VERSION

func _default_state() -> Dictionary:
	return {
		"schema_version": SAVE_SCHEMA_VERSION,
		"player_id": "",
		"display_name": "Player",
		"profile": {"identifier": "", "avatar_id": "", "frame_id": "", "background_id": "", "bio": {}},
		"currencies": {"coins": 0, "gems": 0},
		"inventory": {"owned_item_ids": [], "selected": {}},
		"preferences": {"language": "en", "subtitles": false, "analytics_consent": false, "analytics_consent_decided": false, "analytics_allowed": false, "notifications": false},
		"flags": {}, "variables": {}, "progress": {}, "saved_places": [], "ratings": {},
		"completed_choices": [], "completed_events": [], "conversation_state": {}, "file_transfers": {}, "episode_progress": {}, "call_history": []
	}

func _choice_key(episode_id: String, conversation_id: String, prompt_id: String, choice_id: String) -> String:
	if episode_id.is_empty() or conversation_id.is_empty() or prompt_id.is_empty() or choice_id.is_empty():
		return ""
	return episode_id + "::" + conversation_id + "::" + prompt_id + "::" + choice_id

func _accept(data: Dictionary = {}) -> Dictionary:
	return {"status": "accepted", "data": data}

func _reject(code: String, message: String) -> Dictionary:
	return {"status": "rejected", "code": code, "message": message}

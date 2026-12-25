class_name NightwireEpisodeValidator
extends RefCounted
## Validates declarative episode data. Unknown executable content is rejected.

const SUPPORTED_SCHEMA_VERSION := 1
const VALID_FEATURE_STATES := ["excluded", "included_locked", "unlocked", "temporarily_unavailable"]
const FORBIDDEN_EXECUTABLE_KEYS := ["script", "scripts", "gdscript", "csharp", "source_code", "bytecode", "shell_command"]
const VALID_HACKER_ABILITIES := ["character_management", "group_management", "conversation_access", "message_replay", "live_monitoring", "conversation_search", "message_recovery", "contact_intelligence", "evidence_discovery", "file_intelligence", "identity_investigation", "threat_alerts", "mission_guidance", "emergency_intervention"]

func validate_episode(data: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	for required_key in ["id", "title", "version", "schema_version", "characters", "conversations", "events"]:
		if not data.has(required_key):
			errors.append("Missing required field: " + required_key)
	if not errors.is_empty():
		return _failure(errors)
	if not _valid_id(str(data.get("id", ""))):
		errors.append("Episode ID is invalid.")
	if int(data.get("schema_version", 0)) != SUPPORTED_SCHEMA_VERSION:
		errors.append("Unsupported episode schema version.")
	if str(data.get("version", "")).is_empty() or str(data.get("title", "")).strip_edges().is_empty():
		errors.append("Episode title and version are required.")
	_validate_no_executable_content(data, "$", errors)
	_validate_feature_states(data.get("features", {}), errors)
	_validate_entities(data.get("characters", []), "character", errors)
	_validate_conversations(data.get("conversations", []), errors)
	_validate_events(data.get("events", []), errors)
	_validate_achievements(data.get("achievements", []), errors)
	_validate_typing_capabilities(data, errors)
	_validate_world_config(data, errors)
	_validate_hacker_evidence_visibility(data, errors)
	_validate_cross_references(data, errors)
	_validate_media_references(data.get("media", []), errors)
	return {"ok": errors.is_empty(), "errors": errors, "episode_id": str(data.get("id", ""))}


func _validate_no_executable_content(value: Variant, path: String, errors: Array[String]) -> void:
	if value is Dictionary:
		for key in value:
			var key_name := str(key).to_lower()
			if key_name in FORBIDDEN_EXECUTABLE_KEYS:
				errors.append("Executable episode field is forbidden at " + path + "." + key_name)
			_validate_no_executable_content(value[key], path + "." + str(key), errors)
	elif value is Array:
		for index in range(value.size()):
			_validate_no_executable_content(value[index], path + "[" + str(index) + "]", errors)

func validate_manifest(data: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	if int(data.get("manifest_version", 0)) != 1:
		errors.append("Unsupported manifest version.")
	var episodes: Variant = data.get("episodes", null)
	if not episodes is Array:
		errors.append("Manifest episodes must be an array.")
	if not errors.is_empty():
		return _failure(errors)
	var seen: Dictionary = {}
	for entry_value in episodes:
		if not entry_value is Dictionary:
			errors.append("Manifest episode entries must be objects.")
			continue
		var entry: Dictionary = entry_value
		var episode_id := str(entry.get("id", ""))
		if not _valid_id(episode_id):
			errors.append("Manifest contains an invalid episode ID.")
		elif seen.has(episode_id):
			errors.append("Duplicate manifest episode ID: " + episode_id)
		else:
			seen[episode_id] = true
		var version := str(entry.get("version", ""))
		if not _valid_semver(version):
			errors.append("Manifest entry " + episode_id + " has an invalid semantic version.")
		if not entry.get("released") is bool:
			errors.append("Manifest entry " + episode_id + " must declare released as a boolean.")
		if int(entry.get("schema_version", 0)) != SUPPORTED_SCHEMA_VERSION:
			errors.append("Manifest entry " + episode_id + " uses an unsupported episode schema.")
		var package_path := str(entry.get("package", ""))
		if not _valid_relative_path(package_path):
			errors.append("Manifest package path is missing or unsafe for " + episode_id + ".")
		var checksum := str(entry.get("checksum", "")).to_lower().trim_prefix("sha256:")
		if checksum.length() != 64 or not checksum.is_valid_hex_number(false):
			errors.append("Manifest entry " + episode_id + " has an invalid SHA-256 checksum.")
		var minimum_engine := str(entry.get("minimum_engine_version", ""))
		if not _valid_semver(minimum_engine):
			errors.append("Manifest entry " + episode_id + " has an invalid minimum engine version.")
	return {"ok": errors.is_empty(), "errors": errors}

func _valid_semver(value: String) -> bool:
	var regex := RegEx.new()
	regex.compile("^[0-9]+\\.[0-9]+\\.[0-9]+$")
	return regex.search(value) != null

func _validate_feature_states(value: Variant, errors: Array[String]) -> void:
	if value == null:
		return
	if not value is Dictionary:
		errors.append("Feature states must be an object.")
		return
	for feature_id in value.keys():
		if not _valid_id(str(feature_id)) or not str(value[feature_id]) in VALID_FEATURE_STATES:
			errors.append("Invalid feature state for " + str(feature_id) + ".")

func _validate_entities(value: Variant, label: String, errors: Array[String]) -> void:
	if not value is Array:
		errors.append(label.capitalize() + " collection must be an array.")
		return
	var seen: Dictionary = {}
	for item_value in value:
		if not item_value is Dictionary:
			errors.append(label.capitalize() + " entries must be objects.")
			continue
		var entity_id := str(item_value.get("id", ""))
		if not _valid_id(entity_id):
			errors.append(label.capitalize() + " has an invalid stable ID.")
		elif seen.has(entity_id):
			errors.append("Duplicate " + label + " ID: " + entity_id)
		else:
			seen[entity_id] = true

func _validate_conversations(value: Variant, errors: Array[String]) -> void:
	if not value is Array:
		errors.append("Conversations must be an array.")
		return
	var seen: Dictionary = {}
	for conversation_value in value:
		if not conversation_value is Dictionary:
			errors.append("Conversation entries must be objects.")
			continue
		var conversation: Dictionary = conversation_value
		var conversation_id := str(conversation.get("id", ""))
		if not _valid_id(conversation_id):
			errors.append("Conversation has an invalid stable ID.")
		elif seen.has(conversation_id):
			errors.append("Duplicate conversation ID: " + conversation_id)
		else:
			seen[conversation_id] = true
		if not conversation.get("messages", []) is Array:
			errors.append("Conversation " + conversation_id + " messages must be an array.")
		if not conversation.get("participants", []) is Array:
			errors.append("Conversation " + conversation_id + " participants must be an array.")
		var prompts: Variant = conversation.get("choice_prompts", [])
		if not prompts is Array:
			errors.append("Conversation " + conversation_id + " choice_prompts must be an array.")
			continue
		var prompt_ids: Dictionary = {}
		for prompt_value in prompts:
			if not prompt_value is Dictionary:
				errors.append("Choice prompt entries must be objects.")
				continue
			var prompt: Dictionary = prompt_value
			var prompt_id := str(prompt.get("id", ""))
			if not _valid_id(prompt_id) or prompt_ids.has(prompt_id):
				errors.append("Choice prompt ID is invalid or duplicated in " + conversation_id + ".")
			else:
				prompt_ids[prompt_id] = true
			var choices: Variant = prompt.get("choices", [])
			if not choices is Array:
				errors.append("Choice prompt " + prompt_id + " choices must be an array.")
				continue
			var choice_ids: Dictionary = {}
			for choice_value in choices:
				if not choice_value is Dictionary:
					errors.append("Choice entries must be objects.")
					continue
				var choice: Dictionary = choice_value
				var choice_id := str(choice.get("id", ""))
				if not _valid_id(choice_id) or choice_ids.has(choice_id):
					errors.append("Choice ID is invalid or duplicated in prompt " + prompt_id + ".")
				else:
					choice_ids[choice_id] = true
				var cost_type := str(choice.get("cost_type", "free"))
				if cost_type == "premium":
					var currency_id := str(choice.get("currency_id", "gems"))
					var price: Variant = choice.get("price", 0)
					if not _valid_id(currency_id):
						errors.append("Premium choice " + choice_id + " has an invalid currency ID.")
					if not (price is int or price is float) or not is_finite(float(price)) or float(price) <= 0.0 or float(price) > 2147483647.0 or floorf(float(price)) != float(price):
						errors.append("Premium choice " + choice_id + " must have a positive, finite whole-number price within the supported currency range.")
				elif cost_type != "free":
					errors.append("Choice " + choice_id + " has an unsupported cost type: " + cost_type + ".")

func _validate_events(value: Variant, errors: Array[String]) -> void:
	if not value is Array:
		errors.append("Events must be an array.")
		return
	var seen: Dictionary = {}
	for event_value in value:
		if not event_value is Dictionary:
			errors.append("Event entries must be objects.")
			continue
		var event: Dictionary = event_value
		var event_id := str(event.get("id", ""))
		if not _valid_id(event_id):
			errors.append("Event has an invalid stable ID.")
		elif seen.has(event_id):
			errors.append("Duplicate event ID: " + event_id)
		else:
			seen[event_id] = true
		if not event.get("effects", []) is Array:
			errors.append("Event " + event_id + " effects must be an array.")


func _validate_achievements(value: Variant, errors: Array[String]) -> void:
	if not value is Array:
		errors.append("Achievements must be an array.")
		return
	var seen: Dictionary = {}
	var evaluator := NightwireConditionEvaluator.new()
	for achievement_value in value:
		if not achievement_value is Dictionary:
			errors.append("Achievement entries must be objects.")
			continue
		var achievement: Dictionary = achievement_value
		var achievement_id := str(achievement.get("id", ""))
		if not _valid_id(achievement_id) or seen.has(achievement_id):
			errors.append("Achievement ID is invalid or duplicated: " + achievement_id)
		seen[achievement_id] = true
		if str(achievement.get("title", "")).strip_edges().is_empty():
			errors.append("Achievement " + achievement_id + " requires a title.")
		if not achievement.get("description", "") is String:
			errors.append("Achievement " + achievement_id + " description must be text.")
		if not evaluator.is_valid_condition(achievement.get("condition", true)):
			errors.append("Achievement " + achievement_id + " has an invalid condition.")
		var payload: Variant = achievement.get("payload", {})
		if not payload is Dictionary:
			errors.append("Achievement " + achievement_id + " payload must be an object.")
			continue
		var currencies: Variant = payload.get("currencies", {})
		var items: Variant = payload.get("items", [])
		var progress: Variant = payload.get("progress", {})
		if not currencies is Dictionary or not items is Array or not progress is Dictionary:
			errors.append("Achievement " + achievement_id + " reward currencies, items and progress have invalid types.")
			continue
		for currency_id in currencies:
			var amount: Variant = currencies[currency_id]
			if str(currency_id).strip_edges().is_empty() or not (amount is int or amount is float) or not is_finite(float(amount)) or float(amount) < 0.0 or floorf(float(amount)) != float(amount) or float(amount) > 2147483647.0:
				errors.append("Achievement " + achievement_id + " has an invalid currency reward.")
		for item_id in items:
			if not item_id is String or str(item_id).strip_edges().is_empty():
				errors.append("Achievement " + achievement_id + " has an invalid item reward.")
		for progress_id in progress:
			var progress_value: Variant = progress[progress_id]
			if str(progress_id).strip_edges().is_empty() or not (progress_value is int or progress_value is float) or not is_finite(float(progress_value)) or float(progress_value) < 0.0:
				errors.append("Achievement " + achievement_id + " has an invalid progress reward.")


func _validate_typing_capabilities(data: Dictionary, errors: Array[String]) -> void:
	var capabilities: Variant = data.get("typing_capabilities", {})
	if not capabilities is Dictionary:
		errors.append("typing_capabilities must be an object.")
		return
	var character_ids: Dictionary = {}
	for character_value in data.get("characters", []):
		if character_value is Dictionary:
			character_ids[str(character_value.get("id", ""))] = true
	var conversation_ids: Dictionary = {}
	for conversation_value in data.get("conversations", []):
		if conversation_value is Dictionary:
			conversation_ids[str(conversation_value.get("id", ""))] = true
	for participant_value in capabilities:
		var participant_id := str(participant_value)
		if not character_ids.has(participant_id):
			errors.append("Typing capability references unknown character: " + participant_id)
			continue
		var permission: Variant = capabilities[participant_value]
		if permission is bool:
			continue
		if not permission is Dictionary:
			errors.append("Typing capability for " + participant_id + " must be a boolean or conversation map.")
			continue
		for conversation_value in permission:
			var conversation_id := str(conversation_value)
			if not conversation_ids.has(conversation_id) or not permission[conversation_value] is bool:
				errors.append("Typing capability for " + participant_id + " contains an invalid conversation permission: " + conversation_id)

func _validate_world_config(data: Dictionary, errors: Array[String]) -> void:
	var groups: Variant = data.get("groups", [])
	if not groups is Array:
		errors.append("Groups must be an array.")
	else:
		var group_ids: Dictionary = {}
		for group_value in groups:
			if not group_value is Dictionary:
				errors.append("Group entries must be objects.")
				continue
			var group: Dictionary = group_value
			var group_id := str(group.get("id", ""))
			if not _valid_id(group_id) or group_ids.has(group_id):
				errors.append("Group ID is invalid or duplicated: " + group_id)
			group_ids[group_id] = true
			if str(group.get("name", "")).strip_edges().is_empty() or not group.get("members", []) is Array:
				errors.append("Group " + group_id + " requires a name and members array.")
			else:
				var member_ids: Dictionary = {}
				for member_value in group.get("members", []):
					var member_id := str(member_value)
					if member_ids.has(member_id):
						errors.append("Group " + group_id + " contains duplicate member " + member_id + ".")
					member_ids[member_id] = true
					var member_found := member_id == "player"
					for character_value in data.get("characters", []):
						if character_value is Dictionary and str(character_value.get("id", "")) == member_id:
							member_found = true
							break
					if not member_found:
						errors.append("Group " + group_id + " references unknown member " + member_id + ".")
	var world_rules: Variant = data.get("world_management", {})
	if not world_rules is Dictionary:
		errors.append("world_management must be an object.")
	else:
		var actor_rules: Variant = world_rules.get("actors", {})
		if not actor_rules is Dictionary:
			errors.append("world_management.actors must be an object.")
		else:
			for actor_id_value in actor_rules:
				var actor_id := str(actor_id_value)
				var actor_found := false
				for character_value in data.get("characters", []):
					if character_value is Dictionary and str(character_value.get("id", "")) == actor_id:
						actor_found = true
						break
				var permissions: Variant = actor_rules[actor_id_value]
				if not _valid_id(actor_id) or not actor_found or not permissions is Dictionary:
					errors.append("world_management actor " + actor_id + " must reference a character and contain permission flags.")
					continue
				for permission_id in permissions:
					var permission_key := str(permission_id)
					if permission_key in ["character_management", "group_management"]:
						if not permissions[permission_id] is bool:
							errors.append("Invalid world-management permission for actor " + actor_id + ": " + permission_key)
					elif permission_key in ["characters", "groups"]:
						var operation_permissions: Variant = permissions[permission_id]
						if not operation_permissions is Dictionary:
							errors.append("World-management operations for actor " + actor_id + " must be an object.")
							continue
						var valid_operations: Array = ["create", "update", "remove"] if permission_key == "characters" else ["create", "update", "add_member", "remove_member", "delete"]
						for operation_id in operation_permissions:
							if not str(operation_id) in valid_operations or not operation_permissions[operation_id] is bool:
								errors.append("Invalid world-management operation for actor " + actor_id + ": " + str(operation_id))
					else:
						errors.append("Unknown world-management permission for actor " + actor_id + ": " + permission_key)
	var npc_profiles: Variant = data.get("npc_profiles", [])
	if not npc_profiles is Array:
		errors.append("npc_profiles must be an array.")
		return
	var npc_ids: Dictionary = {}
	for npc_value in npc_profiles:
		if not npc_value is Dictionary:
			errors.append("NPC profiles must be objects.")
			continue
		var npc: Dictionary = npc_value
		var npc_id := str(npc.get("id", ""))
		if not _valid_id(npc_id) or npc_ids.has(npc_id):
			errors.append("NPC profile ID is invalid or duplicated: " + npc_id)
		npc_ids[npc_id] = true
		var character_found := false
		for character_value in data.get("characters", []):
			if character_value is Dictionary and str(character_value.get("id", "")) == npc_id:
				character_found = true
				break
		if not character_found:
			errors.append("NPC profile " + npc_id + " must reference a declared character.")
		if str(npc.get("role", "")) == "hacker":
			var hacker_conversation_id := str(npc.get("conversation_id", ""))
			var hacker_conversation_found := false
			for conversation_value in data.get("conversations", []):
				if conversation_value is Dictionary and str(conversation_value.get("id", "")) == hacker_conversation_id:
					hacker_conversation_found = true
					break
			if not _valid_id(hacker_conversation_id) or not hacker_conversation_found:
				errors.append("Hacker NPC " + npc_id + " requires a valid episode conversation_id.")
			else:
				for conversation_value in data.get("conversations", []):
					if not conversation_value is Dictionary or str(conversation_value.get("id", "")) != hacker_conversation_id:
						continue
					var hacker_participants: Variant = conversation_value.get("participants", [])
					if not hacker_participants is Array or not hacker_participants.has(npc_id):
						errors.append("Hacker NPC " + npc_id + " must be a participant in its configured conversation.")
					break
		var abilities: Variant = npc.get("abilities", {})
		var access: Variant = npc.get("access", {})
		if not abilities is Dictionary or not access is Dictionary:
			errors.append("NPC profile " + npc_id + " requires abilities and access objects.")
			continue
		for ability_id in abilities.keys():
			if not str(ability_id) in VALID_HACKER_ABILITIES or not abilities[ability_id] is bool:
				errors.append("NPC " + npc_id + " has an unknown or invalid ability flag: " + str(ability_id))
		for access_key in ["conversation_ids", "character_ids", "file_ids"]:
			if access.has(access_key) and not access[access_key] is Array:
				errors.append("NPC " + npc_id + " access." + access_key + " must be an array.")
		if access.has("deleted_messages") and not access["deleted_messages"] is bool:
			errors.append("NPC " + npc_id + " access.deleted_messages must be a boolean.")
		if npc.has("enabled") and not npc["enabled"] is bool:
			errors.append("NPC " + npc_id + " enabled must be a boolean.")


func _validate_hacker_evidence_visibility(data: Dictionary, errors: Array[String]) -> void:
	for collection_key in ["evidence", "evidence_items"]:
		if not data.has(collection_key):
			continue
		var evidence_value: Variant = data[collection_key]
		if not evidence_value is Array:
			errors.append(collection_key + " must be an array.")
			continue
		for evidence_item in evidence_value:
			if not evidence_item is Dictionary:
				errors.append(collection_key + " entries must be objects.")
				continue
			if evidence_item.has("visible_to_hacker") and not evidence_item["visible_to_hacker"] is bool:
				errors.append("Evidence visible_to_hacker must be a boolean when provided.")


func _collect_entity_ids(value: Variant, label: String, errors: Array[String]) -> Dictionary:
	var ids: Dictionary = {}
	if not value is Array:
		return ids
	for item_value in value:
		if not item_value is Dictionary:
			continue
		var entity_id := str(item_value.get("id", ""))
		if not entity_id.is_empty():
			ids[entity_id] = true
	return ids


func _validate_cross_references(data: Dictionary, errors: Array[String]) -> void:
	var character_ids := _collect_entity_ids(data.get("characters", []), "character", errors)
	var conversation_ids := _collect_entity_ids(data.get("conversations", []), "conversation", errors)
	var event_ids := _collect_entity_ids(data.get("events", []), "event", errors)
	var file_ids := _collect_entity_ids(data.get("file_catalogue", []), "file", errors)
	var media_ids := _collect_entity_ids(data.get("media", []), "media", errors)
	var valid_senders := character_ids.duplicate()
	valid_senders["player"] = true

	var conversations: Variant = data.get("conversations", [])
	if conversations is Array:
		for conversation_value in conversations:
			if not conversation_value is Dictionary:
				continue
			var conversation: Dictionary = conversation_value
			var conversation_id := str(conversation.get("id", ""))
			var participants: Variant = conversation.get("participants", [])
			var participant_ids: Dictionary = {}
			if participants is Array:
				for participant_value in participants:
					var participant_id := str(participant_value)
					if participant_ids.has(participant_id):
						errors.append("Conversation " + conversation_id + " contains duplicate participant " + participant_id + ".")
					participant_ids[participant_id] = true
					if not valid_senders.has(participant_id):
						errors.append("Conversation " + conversation_id + " references unknown participant " + participant_id + ".")
			var messages: Variant = conversation.get("messages", [])
			if messages is Array:
				var message_ids: Dictionary = {}
				for message_value in messages:
					if not message_value is Dictionary:
						continue
					var message: Dictionary = message_value
					var message_id := str(message.get("id", ""))
					if not message_id.is_empty():
						if message_ids.has(message_id):
							errors.append("Conversation " + conversation_id + " contains duplicate message ID " + message_id + ".")
						message_ids[message_id] = true
					var sender_id := str(message.get("sender_id", ""))
					if not sender_id.is_empty() and not participant_ids.has(sender_id):
						errors.append("Message " + message_id + " sender " + sender_id + " is not a participant in " + conversation_id + ".")
					var media_id := str(message.get("media_id", ""))
					if not media_id.is_empty() and not media_ids.has(media_id):
						errors.append("Message " + message_id + " references unknown media " + media_id + ".")
			var prompts: Variant = conversation.get("choice_prompts", [])
			if prompts is Array:
				for prompt_value in prompts:
					if not prompt_value is Dictionary:
						continue
					for choice_value in prompt_value.get("choices", []):
						if not choice_value is Dictionary:
							continue
						var choice: Dictionary = choice_value
						var outcome_event_id := str(choice.get("outcome_event_id", ""))
						if not outcome_event_id.is_empty() and not event_ids.has(outcome_event_id):
							errors.append("Choice " + str(choice.get("id", "")) + " references unknown outcome event " + outcome_event_id + ".")

	var events: Variant = data.get("events", [])
	if events is Array:
		for event_value in events:
			if not event_value is Dictionary:
				continue
			var event: Dictionary = event_value
			for effect_value in event.get("effects", []):
				if not effect_value is Dictionary:
					continue
				var effect: Dictionary = effect_value
				if str(effect.get("type", "")) != "show_notification":
					continue
				var notification: Variant = effect.get("notification", {})
				if not notification is Dictionary:
					errors.append("Notification in event " + str(event.get("id", "")) + " must be an object.")
					continue
				var notification_conversation_id := str(notification.get("conversation_id", ""))
				if not notification_conversation_id.is_empty() and not conversation_ids.has(notification_conversation_id):
					errors.append("Notification in event " + str(event.get("id", "")) + " references unknown conversation " + notification_conversation_id + ".")

	var call_contacts: Variant = data.get("call_contacts", [])
	if call_contacts is Array:
		for contact_value in call_contacts:
			if not contact_value is Dictionary:
				continue
			var character_id := str(contact_value.get("character_id", ""))
			if not character_id.is_empty() and not character_ids.has(character_id):
				errors.append("Call contact " + str(contact_value.get("id", "")) + " references unknown character " + character_id + ".")

	var transfer_events: Variant = data.get("transfer_events", [])
	if transfer_events is Array:
		for transfer_value in transfer_events:
			if not transfer_value is Dictionary:
				continue
			var transfer: Dictionary = transfer_value
			var transfer_id := str(transfer.get("id", ""))
			var file_id := str(transfer.get("file_id", ""))
			var conversation_id := str(transfer.get("conversation_id", ""))
			if not file_ids.has(file_id):
				errors.append("Transfer event " + transfer_id + " references unknown file " + file_id + ".")
			if not conversation_ids.has(conversation_id):
				errors.append("Transfer event " + transfer_id + " references unknown conversation " + conversation_id + ".")
			for actor_key in ["sender_id", "recipient_id"]:
				var actor_id := str(transfer.get(actor_key, ""))
				if not actor_id.is_empty() and not valid_senders.has(actor_id):
					errors.append("Transfer event " + transfer_id + " references unknown " + actor_key + " " + actor_id + ".")

	var npc_profiles: Variant = data.get("npc_profiles", [])
	if npc_profiles is Array:
		for npc_value in npc_profiles:
			if not npc_value is Dictionary:
				continue
			var npc: Dictionary = npc_value
			var npc_id := str(npc.get("id", ""))
			var access: Variant = npc.get("access", {})
			if not access is Dictionary:
				continue
			for access_key in ["conversation_ids", "character_ids", "file_ids"]:
				var references: Variant = access.get(access_key, [])
				if not references is Array:
					continue
				var known_ids: Dictionary = conversation_ids if access_key == "conversation_ids" else (file_ids if access_key == "file_ids" else character_ids)
				for reference_value in references:
					var reference_id := str(reference_value)
					if reference_id != "*" and not known_ids.has(reference_id):
						errors.append("NPC " + npc_id + " access." + access_key + " references unknown ID " + reference_id + ".")

func _validate_media_references(value: Variant, errors: Array[String]) -> void:
	if value == null:
		return
	if not value is Array:
		errors.append("Media references must be an array.")
		return
	for media_value in value:
		if not media_value is Dictionary:
			errors.append("Media entries must be objects.")
			continue
		var path := str(media_value.get("path", ""))
		if not _valid_relative_path(path):
			errors.append("Unsafe package-relative media path: " + path)

func _valid_id(value: String) -> bool:
	if value.is_empty() or value.length() > 64:
		return false
	var regex := RegEx.new()
	regex.compile("^[a-zA-Z0-9][a-zA-Z0-9_.-]*$")
	return regex.search(value) != null

func _valid_relative_path(value: String) -> bool:
	if value.is_empty() or value.begins_with("/") or value.contains("..") or value.contains("\\") or not value.ends_with(".json"):
		return false
	var regex := RegEx.new()
	regex.compile("^[A-Za-z0-9_-][A-Za-z0-9_./-]*\\.json$")
	return regex.search(value) != null

func _failure(errors: Array[String]) -> Dictionary:
	return {"ok": false, "errors": errors}

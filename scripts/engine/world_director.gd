class_name NightwireWorldDirector
extends RefCounted
## Episode-authorized character, group and fictional hacker operations.

signal world_changed(change_type: String, entity_id: String, data: Dictionary)
signal intelligence_revealed(data: Dictionary)

const HACKER_ABILITIES := [
	"character_management", "group_management", "conversation_access",
	"message_replay", "live_monitoring", "conversation_search",
	"message_recovery", "contact_intelligence", "evidence_discovery",
	"file_intelligence", "identity_investigation", "threat_alerts",
	"mission_guidance", "emergency_intervention"
]

var _episode: Dictionary = {}
var _characters: Dictionary = {}
var _groups: Dictionary = {}
var _rules: Dictionary = {}
var _npc_profiles: Dictionary = {}
var _revealed_intelligence: Array = []

func configure_episode(episode: Dictionary, saved_state: Dictionary = {}) -> void:
	_episode = episode.duplicate(true)
	_rules = _episode.get("world_management", {}).duplicate(true)
	_npc_profiles.clear()
	for npc_value in _episode.get("npc_profiles", []):
		if npc_value is Dictionary:
			var npc: Dictionary = npc_value
			_npc_profiles[str(npc.get("id", ""))] = npc.duplicate(true)
	_characters.clear()
	for character_value in _episode.get("characters", []):
		if character_value is Dictionary:
			var character: Dictionary = character_value
			_characters[str(character.get("id", ""))] = character.duplicate(true)
	_groups.clear()
	for group_value in _episode.get("groups", []):
		if group_value is Dictionary:
			var group: Dictionary = group_value
			_groups[str(group.get("id", ""))] = group.duplicate(true)
	var character_overrides: Dictionary = saved_state.get("world_characters", {})
	for character_id in character_overrides:
		var character_override: Variant = character_overrides[character_id]
		if character_override is Dictionary:
			_characters[str(character_id)] = character_override.duplicate(true)
	var group_overrides: Dictionary = saved_state.get("world_groups", {})
	for group_id in group_overrides:
		var group_override: Variant = group_overrides[group_id]
		if group_override is Dictionary:
			_groups[str(group_id)] = group_override.duplicate(true)
	_revealed_intelligence = saved_state.get("hacker_intelligence", []).duplicate(true)

func snapshot() -> Dictionary:
	return {
		"world_characters": _characters.duplicate(true),
		"world_groups": _groups.duplicate(true),
		"hacker_intelligence": _revealed_intelligence.duplicate(true)
	}

func get_characters() -> Array:
	var result: Array = []
	for character_id in _characters:
		var character: Dictionary = _characters[character_id].duplicate(true)
		if not bool(character.get("removed", false)):
			result.append(character)
	return result

func get_groups() -> Array:
	var result: Array = []
	for group_id in _groups:
		var group: Dictionary = _groups[group_id].duplicate(true)
		if not bool(group.get("deleted", false)):
			result.append(group)
	return result

func execute_action(action: Dictionary, actor_id: String = "episode", context: Dictionary = {}) -> Dictionary:
	var action_type := str(action.get("type", ""))
	match action_type:
		"character.create":
			if not _authorized(actor_id, "character_management", "characters", "create"):
				return _reject("character_create_denied", "Character creation is not permitted for this actor.")
			return _create_character(action.get("character", {}))
		"character.update":
			if not _authorized(actor_id, "character_management", "characters", "update"):
				return _reject("character_update_denied", "Character updates are not permitted for this actor.")
			return _update_character(str(action.get("character_id", "")), action.get("changes", {}))
		"character.remove":
			if not _authorized(actor_id, "character_management", "characters", "remove"):
				return _reject("character_remove_denied", "Character removal is not permitted for this actor.")
			return _remove_character(str(action.get("character_id", "")))
		"group.create":
			if not _authorized(actor_id, "group_management", "groups", "create"):
				return _reject("group_create_denied", "Group creation is not permitted for this actor.")
			return _create_group(action.get("group", {}))
		"group.update":
			if not _authorized(actor_id, "group_management", "groups", "update"):
				return _reject("group_update_denied", "Group updates are not permitted for this actor.")
			return _update_group(str(action.get("group_id", "")), action.get("changes", {}))
		"group.add_member":
			if not _authorized(actor_id, "group_management", "groups", "add_member"):
				return _reject("group_member_denied", "Adding group members is not permitted for this actor.")
			return _change_group_member(str(action.get("group_id", "")), str(action.get("character_id", "")), true)
		"group.remove_member":
			if not _authorized(actor_id, "group_management", "groups", "remove_member"):
				return _reject("group_member_denied", "Removing group members is not permitted for this actor.")
			return _change_group_member(str(action.get("group_id", "")), str(action.get("character_id", "")), false)
		"group.delete":
			if not _authorized(actor_id, "group_management", "groups", "delete"):
				return _reject("group_delete_denied", "Group deletion is not permitted for this actor.")
			return _delete_group(str(action.get("group_id", "")))
		"hacker.reveal_conversation", "hacker.replay_messages", "hacker.search_conversations":
			return _hacker_conversation_action(action, actor_id, context)
		"hacker.contact_intelligence":
			return _hacker_contact_intelligence(action, actor_id)
		"hacker.discover_evidence":
			return _hacker_discover_evidence(action, actor_id)
		"hacker.inspect_files":
			return _hacker_inspect_files(action, actor_id)
		"hacker.investigate_identity":
			return _hacker_investigate_identity(action, actor_id)
		"hacker.intervene":
			return _hacker_intervene(action, actor_id)
		"hacker.send_message", "hacker.guide", "hacker.notify":
			var required_ability := "threat_alerts" if action_type == "hacker.notify" else "mission_guidance"
			if not _hacker_has_ability(actor_id, required_ability):
				return _reject("hacker_ability_denied", "The hacker does not have this episode-enabled ability.")
			var npc: Dictionary = _npc_profiles.get(actor_id, {})
			var action_data: Dictionary = action.duplicate(true)
			if action_type == "hacker.send_message":
				var target_conversation := str(action.get("conversation_id", npc.get("conversation_id", "")))
				var access: Dictionary = npc.get("access", {})
				var allowed_conversations: Array = access.get("conversation_ids", [])
				if target_conversation.is_empty() or (not allowed_conversations.has("*") and not allowed_conversations.has(target_conversation)):
					return _reject("hacker_access_denied", "The hacker cannot message this conversation.")
				var target_exists := false
				for conversation_value in _episode.get("conversations", []):
					if conversation_value is Dictionary and str(conversation_value.get("id", "")) == target_conversation:
						target_exists = true
						break
				if not target_exists:
					return _reject("conversation_not_found", "Hacker message destination does not exist.")
				action_data["conversation_id"] = target_conversation
			var result := {"status": "accepted", "data": {"actor_id": actor_id, "action": action_data, "delivery_conversation_id": str(npc.get("conversation_id", ""))}}
			world_changed.emit(action_type, actor_id, result.data)
			return result
		_:
			return _reject("unknown_world_action", "Unsupported world action: " + action_type)

func _authorized(actor_id: String, ability: String, rule_group: String, operation: String) -> bool:
	var group_rules: Dictionary = _rules.get(rule_group, {})
	if not bool(group_rules.get(operation, false)):
		return false
	if actor_id == "episode":
		return true
	if actor_id == "player":
		return bool(_rules.get("player", {}).get(ability, false))
	var actor_rules: Dictionary = _rules.get("actors", {})
	var configured_actor: Variant = actor_rules.get(actor_id, {})
	var operation_configured := false
	var operation_allowed := false
	if configured_actor is Dictionary and configured_actor.has(rule_group):
		var actor_operations: Variant = configured_actor.get(rule_group, {})
		if not actor_operations is Dictionary:
			return false
		operation_configured = true
		operation_allowed = bool(actor_operations.get(operation, false))
	if _npc_profiles.has(actor_id):
		return _hacker_has_ability(actor_id, ability) and (not operation_configured or operation_allowed)
	if operation_configured:
		return operation_allowed
	return configured_actor is Dictionary and bool(configured_actor.get(ability, false))

func _hacker_has_ability(actor_id: String, ability: String) -> bool:
	var npc: Dictionary = _npc_profiles.get(actor_id, {})
	if str(npc.get("role", "")) != "hacker" or not bool(npc.get("enabled", false)):
		return false
	var abilities: Dictionary = npc.get("abilities", {})
	return bool(abilities.get(ability, false))

func _create_character(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return _reject("invalid_character", "Character definition must be an object.")
	var character: Dictionary = value.duplicate(true)
	var character_id := str(character.get("id", ""))
	if not _valid_id(character_id) or str(character.get("name", "")).strip_edges().is_empty():
		return _reject("invalid_character", "A stable character ID and name are required.")
	if _characters.has(character_id):
		return _reject("character_id_reserved", "Character IDs cannot be reused, including after removal.")
	character.erase("removed")
	if bool(character.get("contact_visible", false)) and str(character.get("conversation_id", "")).is_empty():
		character["conversation_id"] = "dm_" + character_id
	_characters[character_id] = character
	world_changed.emit("character.created", character_id, character.duplicate(true))
	return _accept(character)

func _update_character(character_id: String, changes: Variant) -> Dictionary:
	if not _characters.has(character_id) or bool(_characters[character_id].get("removed", false)) or not changes is Dictionary:
		return _reject("character_not_found", "Character or update data is unavailable.")
	var character: Dictionary = _characters[character_id]
	for key in changes:
		if str(key) in ["id", "removed"]:
			continue
		character[str(key)] = changes[key]
	_characters[character_id] = character
	world_changed.emit("character.updated", character_id, character.duplicate(true))
	return _accept(character)

func _remove_character(character_id: String) -> Dictionary:
	if not _characters.has(character_id) or bool(_characters[character_id].get("removed", false)):
		return _reject("character_not_found", "Character is not active.")
	var character: Dictionary = _characters[character_id]
	character["removed"] = true
	_characters[character_id] = character
	for group_id in _groups:
		var group: Dictionary = _groups[group_id]
		var members: Array = group.get("members", [])
		members.erase(character_id)
		group["members"] = members
		_groups[group_id] = group
	world_changed.emit("character.removed", character_id, {"id": character_id})
	return _accept({"character_id": character_id})

func _create_group(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return _reject("invalid_group", "Group definition must be an object.")
	var group: Dictionary = value.duplicate(true)
	var group_id := str(group.get("id", ""))
	var members: Variant = group.get("members", [])
	if not _valid_id(group_id) or str(group.get("name", "")).strip_edges().is_empty() or not members is Array:
		return _reject("invalid_group", "A stable group ID, name and member list are required.")
	if _groups.has(group_id):
		return _reject("group_id_reserved", "Group IDs cannot be reused, including after deletion.")
	var seen_members: Dictionary = {}
	for member_value in members:
		var member_id := str(member_value)
		if seen_members.has(member_id):
			return _reject("duplicate_group_member", "Group contains a duplicate member: " + member_id)
		seen_members[member_id] = true
		if member_id != "player" and (not _characters.has(member_id) or bool(_characters[member_id].get("removed", false))):
			return _reject("group_member_not_found", "Group contains an unavailable character: " + member_id)
	group.erase("deleted")
	if str(group.get("conversation_id", "")).is_empty():
		group["conversation_id"] = "group_" + group_id
	_groups[group_id] = group
	world_changed.emit("group.created", group_id, group.duplicate(true))
	return _accept(group)

func _update_group(group_id: String, changes: Variant) -> Dictionary:
	if not _groups.has(group_id) or bool(_groups[group_id].get("deleted", false)) or not changes is Dictionary:
		return _reject("group_not_found", "Group or update data is unavailable.")
	var group: Dictionary = _groups[group_id]
	for key in changes:
		if str(key) in ["id", "deleted", "members"]:
			continue
		group[str(key)] = changes[key]
	_groups[group_id] = group
	world_changed.emit("group.updated", group_id, group.duplicate(true))
	return _accept(group)

func _change_group_member(group_id: String, character_id: String, add_member: bool) -> Dictionary:
	if not _groups.has(group_id) or bool(_groups[group_id].get("deleted", false)):
		return _reject("group_not_found", "Group is unavailable.")
	if character_id != "player" and (not _characters.has(character_id) or bool(_characters[character_id].get("removed", false))):
		return _reject("group_member_not_found", "Character is unavailable.")
	var group: Dictionary = _groups[group_id]
	var members: Array = group.get("members", [])
	if add_member:
		if members.has(character_id):
			return _reject("member_exists", "Character is already in this group.")
		members.append(character_id)
	else:
		if not members.has(character_id):
			return _reject("member_not_found", "Character is not in this group.")
		members.erase(character_id)
	group["members"] = members
	_groups[group_id] = group
	world_changed.emit("group.members_changed", group_id, group.duplicate(true))
	return _accept(group)

func _delete_group(group_id: String) -> Dictionary:
	if not _groups.has(group_id) or bool(_groups[group_id].get("deleted", false)):
		return _reject("group_not_found", "Group is unavailable.")
	var group: Dictionary = _groups[group_id]
	group["deleted"] = true
	_groups[group_id] = group
	world_changed.emit("group.deleted", group_id, {"id": group_id})
	return _accept({"group_id": group_id})


func _hacker_contact_intelligence(action: Dictionary, actor_id: String) -> Dictionary:
	if not _hacker_has_ability(actor_id, "contact_intelligence"):
		return _reject("hacker_ability_denied", "Contact intelligence is not enabled.")
	var access: Dictionary = _npc_profiles[actor_id].get("access", {})
	var allowed: Array = access.get("character_ids", [])
	var requested_id := str(action.get("character_id", ""))
	var results: Array = []
	for character in get_characters():
		var character_id := str(character.get("id", ""))
		if not allowed.has("*") and not allowed.has(character_id):
			continue
		if not requested_id.is_empty() and requested_id != character_id:
			continue
		results.append({
			"id": character_id,
			"name": str(character.get("name", "")),
			"identifier": str(character.get("identifier", "")),
			"status": str(character.get("status", "")),
			"subtitle": str(character.get("subtitle", ""))
		})
	if not requested_id.is_empty() and results.is_empty():
		return _reject("hacker_access_denied", "The requested character is outside the hacker's scope.")
	var data := {"actor_id": actor_id, "delivery_conversation_id": str(_npc_profiles[actor_id].get("conversation_id", "")), "characters": results}
	_revealed_intelligence.append(data.duplicate(true))
	intelligence_revealed.emit(data.duplicate(true))
	return _accept(data)

func _hacker_discover_evidence(action: Dictionary, actor_id: String) -> Dictionary:
	if not _hacker_has_ability(actor_id, "evidence_discovery"):
		return _reject("hacker_ability_denied", "Evidence discovery is not enabled.")
	var evidence: Variant = _episode.get("evidence", _episode.get("evidence_items", []))
	if not evidence is Array:
		return _reject("evidence_unavailable", "This episode has no evidence catalogue.")
	var requested_id := str(action.get("evidence_id", ""))
	var found: Array = []
	for item in evidence:
		if not item is Dictionary or not bool(item.get("visible_to_hacker", false)):
			continue
		if requested_id.is_empty() or str(item.get("id", "")) == requested_id:
			found.append(item.duplicate(true))
	var data := {"actor_id": actor_id, "delivery_conversation_id": str(_npc_profiles[actor_id].get("conversation_id", "")), "evidence": found}
	_revealed_intelligence.append(data.duplicate(true))
	intelligence_revealed.emit(data.duplicate(true))
	return _accept(data)

func _hacker_inspect_files(action: Dictionary, actor_id: String) -> Dictionary:
	if not _hacker_has_ability(actor_id, "file_intelligence"):
		return _reject("hacker_ability_denied", "File intelligence is not enabled.")
	var access: Dictionary = _npc_profiles[actor_id].get("access", {})
	var allowed_files: Array = access.get("file_ids", [])
	if allowed_files.is_empty():
		return _reject("hacker_access_denied", "This hacker has no episode-authorized file scope.")
	var catalogue: Array = []
	for file_value in _episode.get("file_catalogue", []):
		if file_value is Dictionary and (allowed_files.has("*") or allowed_files.has(str(file_value.get("id", "")))):
			catalogue.append(file_value.duplicate(true))
	var data := {"actor_id": actor_id, "delivery_conversation_id": str(_npc_profiles[actor_id].get("conversation_id", "")), "files": catalogue}
	_revealed_intelligence.append(data.duplicate(true))
	intelligence_revealed.emit(data.duplicate(true))
	return _accept(data)

func _hacker_investigate_identity(action: Dictionary, actor_id: String) -> Dictionary:
	if not _hacker_has_ability(actor_id, "identity_investigation"):
		return _reject("hacker_ability_denied", "Identity investigation is not enabled.")
	var character_id := str(action.get("character_id", ""))
	var access: Dictionary = _npc_profiles[actor_id].get("access", {})
	var allowed: Array = access.get("character_ids", [])
	if not allowed.has("*") and not allowed.has(character_id):
		return _reject("hacker_access_denied", "This character is outside the hacker's identity-investigation scope.")
	var character: Dictionary = _characters.get(character_id, {})
	if character.is_empty() or bool(character.get("removed", false)):
		return _reject("character_not_found", "The target character is unavailable.")
	var identity_data: Dictionary = character.get("identity_intelligence", {})
	var data := {"actor_id": actor_id, "delivery_conversation_id": str(_npc_profiles[actor_id].get("conversation_id", "")), "character_id": character_id, "identity": identity_data.duplicate(true)}
	_revealed_intelligence.append(data.duplicate(true))
	intelligence_revealed.emit(data.duplicate(true))
	return _accept(data)

func _hacker_intervene(action: Dictionary, actor_id: String) -> Dictionary:
	if not _hacker_has_ability(actor_id, "emergency_intervention"):
		return _reject("hacker_ability_denied", "Emergency intervention is not enabled.")
	var event_id := str(action.get("event_id", ""))
	for event_value in _episode.get("events", []):
		if event_value is Dictionary and str(event_value.get("id", "")) == event_id:
			return _accept({"actor_id": actor_id, "event_id": event_id})
	return _reject("event_not_found", "The intervention event is not defined by this episode.")

func _hacker_conversation_action(action: Dictionary, actor_id: String, context: Dictionary) -> Dictionary:
	var ability := "conversation_access"
	var action_type := str(action.get("type", ""))
	if action_type == "hacker.replay_messages":
		ability = "message_replay"
	elif action_type == "hacker.search_conversations":
		ability = "conversation_search"
	if bool(action.get("live", false)):
		ability = "live_monitoring"
	if not _hacker_has_ability(actor_id, ability):
		return _reject("hacker_ability_denied", "The episode has not granted this hacker ability.")
	var conversation_id := str(action.get("conversation_id", ""))
	var access: Dictionary = _npc_profiles[actor_id].get("access", {})
	var allowed_ids: Array = access.get("conversation_ids", [])
	if not allowed_ids.has("*") and not allowed_ids.has(conversation_id):
		return _reject("hacker_access_denied", "This conversation is outside the hacker's episode-authorized scope.")
	var conversation: Dictionary = {}
	for conversation_value in _episode.get("conversations", []):
		if conversation_value is Dictionary and str(conversation_value.get("id", "")) == conversation_id:
			conversation = conversation_value.duplicate(true)
			break
	if conversation.is_empty():
		for group_value in _groups.values():
			if group_value is Dictionary and str(group_value.get("conversation_id", "")) == conversation_id and not bool(group_value.get("deleted", false)):
				conversation = {"id": conversation_id, "type": "group", "participants": group_value.get("members", []), "messages": []}
				break
	if conversation.is_empty():
		for character_value in _characters.values():
			if character_value is Dictionary and str(character_value.get("conversation_id", "")) == conversation_id and not bool(character_value.get("removed", false)):
				conversation = {"id": conversation_id, "type": "direct", "participants": ["player", str(character_value.get("id", ""))], "messages": []}
				break
	if conversation.is_empty():
		return _reject("conversation_not_found", "Conversation does not exist in this episode.")
	var allowed_characters: Array = access.get("character_ids", [])
	if not allowed_characters.has("*"):
		for participant_value in conversation.get("participants", []):
			var participant_id := str(participant_value)
			if participant_id != "player" and not allowed_characters.has(participant_id):
				return _reject("hacker_access_denied", "A conversation participant is outside the hacker's episode-authorized scope.")
	if bool(access.get("deleted_messages", false)) and not _hacker_has_ability(actor_id, "message_recovery"):
		return _reject("hacker_ability_denied", "Message recovery is not enabled for this hacker.")
	var messages: Array = conversation.get("messages", []).duplicate(true)
	var overrides: Dictionary = context.get("conversation_overrides", {})
	messages.append_array(overrides.get(conversation_id, {}).get("messages", []).duplicate(true))
	if action_type == "hacker.search_conversations":
		var needle := str(action.get("query", "")).to_lower()
		if needle.is_empty():
			return _reject("invalid_search", "A search phrase is required.")
		messages = messages.filter(func(message): return str(message.get("text", "")).to_lower().contains(needle))
	if not bool(access.get("deleted_messages", false)):
		messages = messages.filter(func(message): return not bool(message.get("deleted", false)))
	var result_data := {
		"actor_id": actor_id,
		"delivery_conversation_id": str(_npc_profiles.get(actor_id, {}).get("conversation_id", "")),
		"conversation_id": conversation_id,
		"source_participants": conversation.get("participants", []).duplicate(true),
		"messages": messages.duplicate(true),
		"revealed_at_event": str(action.get("event_id", ""))
	}
	_revealed_intelligence.append(result_data)
	intelligence_revealed.emit(result_data.duplicate(true))
	world_changed.emit("hacker.intelligence_revealed", conversation_id, result_data.duplicate(true))
	return _accept(result_data)


## Called whenever a new fictional message is committed to a conversation.
## Only NPCs explicitly granted live_monitoring and matching episode scopes receive it.
func capture_live_message(conversation_id: String, message: Dictionary, participants: Array) -> Array:
	var deliveries: Array = []
	if conversation_id.is_empty() or message.is_empty():
		return deliveries
	for actor_id_value in _npc_profiles.keys():
		var actor_id := str(actor_id_value)
		var npc: Dictionary = _npc_profiles[actor_id]
		if str(npc.get("role", "")) != "hacker" or not bool(npc.get("enabled", false)):
			continue
		if not bool(npc.get("abilities", {}).get("live_monitoring", false)):
			continue
		var access: Dictionary = npc.get("access", {})
		var allowed_conversations: Array = access.get("conversation_ids", [])
		if not allowed_conversations.has("*") and not allowed_conversations.has(conversation_id):
			continue
		var allowed_characters: Array = access.get("character_ids", [])
		var in_scope := true
		if not allowed_characters.has("*"):
			for participant_value in participants:
				var participant_id := str(participant_value)
				if participant_id != "player" and not allowed_characters.has(participant_id):
					in_scope = false
					break
		if not in_scope or conversation_id == str(npc.get("conversation_id", "")):
			continue
		var data := {
			"actor_id": actor_id,
			"delivery_conversation_id": str(npc.get("conversation_id", "")),
			"conversation_id": conversation_id,
			"live": true,
			"message": message.duplicate(true)
		}
		_revealed_intelligence.append(data.duplicate(true))
		deliveries.append(data)
		intelligence_revealed.emit(data.duplicate(true))
	return deliveries

func _valid_id(value: String) -> bool:
	if value.is_empty() or value.length() > 64:
		return false
	var regex := RegEx.new()
	regex.compile("^[a-zA-Z0-9][a-zA-Z0-9_.-]*$")
	return regex.search(value) != null

func _accept(data: Dictionary = {}) -> Dictionary:
	return {"status": "accepted", "data": data.duplicate(true)}

func _reject(code: String, message: String) -> Dictionary:
	return {"status": "rejected", "code": code, "message": message}

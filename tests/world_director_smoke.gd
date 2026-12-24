extends SceneTree

func _initialize() -> void:
	var file := FileAccess.open("res://tests/fixtures/episodes/episode_smoke/episode.json", FileAccess.READ)
	if file == null:
		_fail("Could not open world director fixture.")
		return
	var episode: Variant = JSON.parse_string(file.get_as_text())
	if not episode is Dictionary:
		_fail("World director fixture is not valid JSON.")
		return
	var validator := NightwireEpisodeValidator.new()
	var validation := validator.validate_episode(episode)
	if not bool(validation.get("ok", false)):
		_fail("Episode validator rejected world fixture: " + str(validation.get("errors", [])))
		return

	var director := NightwireWorldDirector.new()
	director.configure_episode(episode)
	var create_group := director.execute_action({
		"type": "group.create",
		"group": {"id": "secret_room", "name": "Secret Room", "members": ["player", "mara"]}
	}, "unknown_hacker")
	if str(create_group.get("status", "")) != "accepted":
		_fail("Episode-authorized hacker could not create a group.")
		return
	var add_member := director.execute_action({"type": "group.add_member", "group_id": "secret_room", "character_id": "unknown_hacker"}, "unknown_hacker")
	if str(add_member.get("status", "")) != "accepted":
		_fail("Hacker could not add a character to a group.")
		return
	var remove_member := director.execute_action({"type": "group.remove_member", "group_id": "secret_room", "character_id": "mara"}, "unknown_hacker")
	if str(remove_member.get("status", "")) != "accepted":
		_fail("Hacker could not remove a character from a group.")
		return
	var update_group := director.execute_action({"type": "group.update", "group_id": "secret_room", "changes": {"name": "Private Investigation"}}, "unknown_hacker")
	if str(update_group.get("data", {}).get("name", "")) != "Private Investigation":
		_fail("Episode-authorized group rename failed.")
		return
	var character_managed_group := director.execute_action({
		"type": "group.create",
		"group": {"id": "mara_group", "name": "Mara Group", "members": ["player", "mara"]}
	}, "mara")
	if str(character_managed_group.get("status", "")) != "accepted":
		_fail("Episode-specific permissions did not allow Mara to create her group.")
		return
	var mara_delete_denied := director.execute_action({"type": "group.delete", "group_id": "secret_room"}, "mara")
	if str(mara_delete_denied.get("status", "")) != "rejected":
		_fail("Mara's episode permissions allowed a group deletion that was not granted.")
		return
	print("WORLD_GROUP_LIFECYCLE_OK")

	var create_character := director.execute_action({"type": "character.create", "character": {"id": "new_contact", "name": "New Contact"}}, "unknown_hacker")
	if str(create_character.get("status", "")) != "accepted":
		_fail("Hacker could not create an episode-authorized character.")
		return
	var remove_character := director.execute_action({"type": "character.remove", "character_id": "new_contact"}, "unknown_hacker")
	if str(remove_character.get("status", "")) != "accepted":
		_fail("Hacker could not remove a character.")
		return
	var reused_character_id := director.execute_action({"type": "character.create", "character": {"id": "new_contact", "name": "Reused Contact"}}, "unknown_hacker")
	if str(reused_character_id.get("code", "")) != "character_id_reserved":
		_fail("Removed character IDs must remain reserved as world tombstones.")
		return
	var duplicate_members := director.execute_action({"type": "group.create", "group": {"id": "duplicate_members", "name": "Duplicate Members", "members": ["player", "player"]}}, "unknown_hacker")
	if str(duplicate_members.get("code", "")) != "duplicate_group_member":
		_fail("Group creation must reject duplicate member IDs.")
		return
	print("WORLD_CHARACTER_LIFECYCLE_OK")

	var reveal := director.execute_action({"type": "hacker.reveal_conversation", "conversation_id": "intro_chat", "event_id": "test_reveal"}, "unknown_hacker")
	var revealed_data: Dictionary = reveal.get("data", {})
	if str(reveal.get("status", "")) != "accepted" or (revealed_data.get("messages", []) as Array).size() != 2:
		_fail("Hacker did not reveal the authorized conversation including recoverable deleted messages.")
		return
	if str(revealed_data.get("delivery_conversation_id", "")) != "hacker_chat":
		_fail("Hacker intelligence was not routed to its episode-defined player conversation.")
		return
	var search := director.execute_action({"type": "hacker.search_conversations", "conversation_id": "intro_chat", "query": "made"}, "unknown_hacker")
	if str(search.get("status", "")) != "accepted" or (search.get("data", {}).get("messages", []) as Array).size() != 1:
		_fail("Hacker conversation search returned an unexpected result.")
		return
	var unauthorized := director.execute_action({"type": "group.delete", "group_id": "secret_room"}, "unprivileged_character")
	if str(unauthorized.get("status", "")) != "rejected":
		_fail("An NPC without hacker permissions performed a restricted world action.")
		return
	var live_deliveries := director.capture_live_message("intro_chat", {"id": "live_001", "sender_id": "mara", "type": "text", "text": "Do not trust the station records."}, ["player", "mara"])
	if live_deliveries.size() != 1 or str(live_deliveries[0].get("delivery_conversation_id", "")) != "hacker_chat":
		_fail("Episode-enabled live monitoring did not deliver a new conversation message to the hacker.")
		return
	print("HACKER_ACCESS_SEARCH_AND_RECOVERY_OK")
	var contact_intel := director.execute_action({"type": "hacker.contact_intelligence"}, "unknown_hacker")
	if str(contact_intel.get("status", "")) != "accepted" or (contact_intel.get("data", {}).get("characters", []) as Array).size() != 2:
		_fail("Hacker contact intelligence did not return episode-scoped characters.")
		return
	var evidence_intel := director.execute_action({"type": "hacker.discover_evidence", "evidence_id": "clue_001"}, "unknown_hacker")
	if str(evidence_intel.get("status", "")) != "accepted" or (evidence_intel.get("data", {}).get("evidence", []) as Array).size() != 1:
		_fail("Hacker evidence discovery did not return the configured clue.")
		return
	var malformed_visibility_episode: Dictionary = episode.duplicate(true)
	malformed_visibility_episode["evidence"][0]["visible_to_hacker"] = "false"
	if bool(validator.validate_episode(malformed_visibility_episode).get("ok", true)):
		_fail("Episode validator must reject non-boolean hacker evidence visibility.")
		return
	var implicit_evidence_episode: Dictionary = episode.duplicate(true)
	implicit_evidence_episode["evidence"][0].erase("visible_to_hacker")
	var implicit_evidence_director := NightwireWorldDirector.new()
	implicit_evidence_director.configure_episode(implicit_evidence_episode)
	var implicit_evidence := implicit_evidence_director.execute_action({"type": "hacker.discover_evidence"}, "unknown_hacker")
	if str(implicit_evidence.get("status", "")) != "accepted" or not (implicit_evidence.get("data", {}).get("evidence", []) as Array).is_empty():
		_fail("Evidence without explicit episode hacker visibility must remain hidden.")
		return
	var file_intel := director.execute_action({"type": "hacker.inspect_files"}, "unknown_hacker")
	if str(file_intel.get("status", "")) != "accepted" or (file_intel.get("data", {}).get("files", []) as Array).size() != 1:
		_fail("Hacker file intelligence did not return the authorized file catalogue.")
		return
	var identity_intel := director.execute_action({"type": "hacker.investigate_identity", "character_id": "mara"}, "unknown_hacker")
	if str(identity_intel.get("status", "")) != "accepted" or str(identity_intel.get("data", {}).get("identity", {}).get("alias", "")) != "M-17":
		_fail("Hacker identity investigation did not return episode-authored identity clues.")
		return
	var intervention := director.execute_action({"type": "hacker.intervene", "event_id": "hacker_intervention_event"}, "unknown_hacker")
	if str(intervention.get("status", "")) != "accepted":
		_fail("Hacker emergency intervention did not resolve its episode-authored event.")
		return
	print("HACKER_FULL_CAPABILITY_TOOLKIT_OK")

	var snapshot := director.snapshot()
	var restored := NightwireWorldDirector.new()
	restored.configure_episode(episode, snapshot)
	if restored.get_groups().size() != director.get_groups().size() or restored.get_characters().size() != director.get_characters().size():
		_fail("Dynamic character/group state did not restore from saved episode state.")
		return
	if (restored.snapshot().get("hacker_intelligence", []) as Array).size() < 6:
		_fail("Hacker intelligence history did not persist all revealed intelligence records.")
		return
	print("WORLD_STATE_PERSISTENCE_OK")

	var restricted_episode: Dictionary = episode.duplicate(true)
	restricted_episode["npc_profiles"][0]["abilities"]["group_management"] = false
	var restricted := NightwireWorldDirector.new()
	restricted.configure_episode(restricted_episode)
	var denied := restricted.execute_action({"type": "group.create", "group": {"id": "blocked", "name": "Blocked", "members": ["player"]}}, "unknown_hacker")
	if str(denied.get("status", "")) != "rejected":
		_fail("Episode-disabled hacker ability was not denied.")
		return
	print("EPISODE_ABILITY_PERMISSION_GATE_OK")
	var runtime_episode: Dictionary = episode.duplicate(true)
	runtime_episode["events"].append({
		"id": "runtime_world_setup",
		"condition": true,
		"effects": [
			{"type": "world_action", "actor_id": "unknown_hacker", "action": {"type": "group.create", "group": {"id": "runtime_group", "name": "Runtime Group", "members": ["player", "mara"]}}}
		]
	})
	runtime_episode["events"].append({
		"id": "runtime_hacker_reveal",
		"condition": true,
		"effects": [
			{"type": "hacker_action", "actor_id": "unknown_hacker", "action": {"type": "hacker.reveal_conversation", "conversation_id": "intro_chat"}}
		]
	})
	var runtime := NightwireEpisodeRuntime.new()
	root.add_child(runtime)
	if str(runtime.activate_episode(runtime_episode).get("status", "")) != "accepted":
		_fail("Runtime rejected the episode with world and hacker events.")
		return
	if str(runtime.dispatch_event("runtime_world_setup").get("status", "")) != "accepted":
		_fail("Episode event could not create a dynamic group through the runtime.")
		return
	if str(runtime.open_conversation("group_runtime_group").get("status", "")) != "accepted":
		_fail("Runtime could not open a dynamically created group conversation.")
		return
	if str(runtime.submit_command({"command_id": "live-monitor-001", "command_type": "message.send", "payload": {"conversation_id": "group_runtime_group", "text": "Someone is following us."}}).get("status", "")) != "accepted":
		_fail("Player message could not be sent into the dynamic group.")
		return
	var live_hacker_messages: Array = runtime.runtime_state.get("conversation_overrides", {}).get("hacker_chat", {}).get("messages", [])
	if live_hacker_messages.size() != 1 or not str(live_hacker_messages[0].get("text", "")).contains("Someone is following us."):
		_fail("Live monitoring did not surface the player's message in the hacker conversation.")
		return
	if str(runtime.dispatch_event("runtime_hacker_reveal").get("status", "")) != "accepted":
		_fail("Episode hacker action did not dispatch through the effect executor.")
		return
	var hacker_chat_state: Dictionary = runtime.runtime_state.get("conversation_overrides", {}).get("hacker_chat", {})
	if (hacker_chat_state.get("messages", []) as Array).size() != 2:
		_fail("Hacker intelligence was not delivered into the episode-defined hacker conversation.")
		return
	var delivered_hacker_messages: Array = hacker_chat_state.get("messages", [])
	if not str(delivered_hacker_messages[1].get("text", "")).contains("You made it."):
		_fail("Recovered conversation content was not rendered as readable hacker chat text.")
		return
	if (runtime.runtime_state.get("hacker_intelligence", []) as Array).size() != 2:
		_fail("Runtime did not persist the hacker's revealed intelligence.")
		return
	runtime.deactivate_episode()
	runtime.queue_free()
	print("WORLD_DIRECTOR_RUNTIME_INTEGRATION_OK")
	print("NIGHTWIRE_WORLD_DIRECTOR_TEST: PASS")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	print("NIGHTWIRE_WORLD_DIRECTOR_TEST: FAIL")
	quit(1)

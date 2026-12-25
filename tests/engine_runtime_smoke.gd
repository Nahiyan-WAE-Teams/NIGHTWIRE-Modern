extends SceneTree
## Headless tests for the first reusable episode runtime foundation.

var watchdog: Timer

func _initialize() -> void:
	watchdog = Timer.new()
	watchdog.one_shot = true
	watchdog.wait_time = 30.0
	root.add_child(watchdog)
	watchdog.timeout.connect(func():
		push_error("ENGINE smoke test watchdog expired")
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

func _run() -> void:
	var damaged_player_state := NightwirePlayerState.new({
		"display_name": "   ",
		"profile": {"bio": "not-an-object"},
		"currencies": {"coins": 8.0, "gems": "untrusted", "bad_float": INF, "negative": -2, "fractional": 1.5},
		"inventory": {"owned_item_ids": ["avatar_01", "", 42, "avatar_01"], "selected": "not-an-object"},
		"episode_progress": {
			"invalid_episode_state": "not-an-object",
			"episode_smoke": {
				"flags": [],
				"completed_choices": {},
				"conversation_overrides": {"intro_chat": "not-an-object"},
				"map_state": [],
				"scheduled_events": {
					"invalid_delay": {"due_at_unix": "tomorrow", "payload": []},
					"valid_delay": {"due_at_unix": 123.0, "payload": "not-an-object"}
				}
			}
		}
	})
	var normalized_episode_state := damaged_player_state.get_episode_progress("episode_smoke")
	var normalized_schedules: Dictionary = normalized_episode_state.get("scheduled_events", {})
	if damaged_player_state.get_episode_progress("invalid_episode_state").get("flags", null) == null or not normalized_episode_state.get("flags", {}) is Dictionary or not normalized_episode_state.get("completed_choices", []) is Array or not normalized_episode_state.get("map_state", {}).get("saved_places", []) is Array or normalized_episode_state.get("conversation_overrides", {}).has("intro_chat") or normalized_schedules.has("invalid_delay") or not normalized_schedules.get("valid_delay", {}).get("payload", {}) is Dictionary:
		_fail("Malformed nested save data was not normalized safely before episode use.")
		return
	var normalized_currencies: Dictionary = damaged_player_state.get_value("currencies", {})
	var normalized_inventory: Dictionary = damaged_player_state.get_value("inventory", {})
	var normalized_profile: Dictionary = damaged_player_state.get_value("profile", {})
	if damaged_player_state.get_value("display_name", "") != "Player" or normalized_currencies.get("coins", 0) != 8 or normalized_currencies.get("gems", -1) != 0 or normalized_currencies.get("bad_float", -1) != 0 or normalized_currencies.get("negative", -1) != 0 or normalized_currencies.get("fractional", -1) != 0 or normalized_inventory.get("owned_item_ids", []) != ["avatar_01"] or not normalized_inventory.get("selected", {}) is Dictionary or not normalized_profile.get("bio", {}) is Dictionary:
		_fail("Malformed player economy, identity, inventory, or profile data was not normalized safely.")
		return
	print("NESTED_EPISODE_SAVE_NORMALIZATION_OK")
	# Release-service configuration is HTTPS-only and rejects credential-bearing or
	# ambiguous endpoints before any request can be made.
	var release_config_client := NightwireEpisodeReleaseClient.new()
	if str(release_config_client.configure("http://episodes.example.test", "1.0.0").get("code", "")) != "unsafe_endpoint":
		_fail("Episode release client accepted a non-HTTPS endpoint.")
		return
	if str(release_config_client.configure("https://user:secret@episodes.example.test", "1.0.0").get("code", "")) != "unsafe_endpoint":
		_fail("Episode release client accepted endpoint credentials.")
		return
	if str(release_config_client.configure("https://episodes.example.test/api?token=secret", "1.0.0").get("code", "")) != "unsafe_endpoint":
		_fail("Episode release client accepted query parameters in its base endpoint.")
		return
	if str(release_config_client.configure("https://episodes.example.test/api#fragment", "1.0.0").get("code", "")) != "unsafe_endpoint":
		_fail("Episode release client accepted a URL fragment in its base endpoint.")
		return
	if str(release_config_client.configure("https://episodes.example.test/api/", "1.0.0").get("status", "")) != "accepted" or release_config_client.base_url != "https://episodes.example.test/api":
		_fail("Episode release client did not normalize a valid HTTPS base endpoint.")
		return
	if str(release_config_client.configure("https://episodes.example.test/api", "1.x").get("code", "")) != "invalid_engine_version":
		_fail("Episode release client accepted an invalid engine version.")
		return
	release_config_client.free()
	var release_manifest := {
		"manifest_version": 1,
		"episodes": [
			{"id": "released_compatible", "version": "1.0.0", "released": true, "schema_version": 1, "package": "episodes/released_compatible/episode.json", "checksum": "a".repeat(64), "minimum_engine_version": "1.0.0"},
			{"id": "unreleased", "version": "1.0.0", "released": false, "schema_version": 1, "package": "episodes/unreleased/episode.json", "checksum": "b".repeat(64), "minimum_engine_version": "1.0.0"},
			{"id": "requires_newer_engine", "version": "1.0.0", "released": true, "schema_version": 1, "package": "episodes/requires_newer_engine/episode.json", "checksum": "c".repeat(64), "minimum_engine_version": "1.1.0"}
		]
	}
	var release_catalogue := NightwireEpisodePackageStore.new().get_released_catalogue(release_manifest, "1.0.0")
	var released_entries: Array = release_catalogue.get("episodes", [])
	if str(release_catalogue.get("status", "")) != "accepted" or released_entries.size() != 1 or str(released_entries[0].get("id", "")) != "released_compatible":
		_fail("Release catalogue exposed an unreleased or engine-incompatible episode.")
		return
	print("EPISODE_RELEASE_ENDPOINT_AND_CATALOGUE_GUARDS_OK")
	var store := NightwireEpisodePackageStore.new()
	for unsafe_episode_path in ["res://../../private/episode.json", "user://episodes/../../private/episode.json", "res://episodes\\\\private/episode.json", "res://episodes/./episode.json"]:
		if str(store.load_episode_file(unsafe_episode_path).get("code", "")) != "unsafe_path":
			_fail("Episode package loader accepted an unsafe local path: " + unsafe_episode_path)
			return
	var production_episode := store.load_episode_file("res://episodes/ep01_signal_zero/episode.json")
	if str(production_episode.get("status", "")) != "accepted":
		_fail("Signal Zero production episode package failed validation: " + str(production_episode.get("errors", [])))
		return
	if str(production_episode.get("episode_id", "")) != "ep01_signal_zero":
		_fail("Signal Zero package loader returned the wrong episode identity.")
		return

	var bundled_install_result := store.load_installed_episode("ep01_signal_zero")
	if str(bundled_install_result.get("status", "")) != "accepted" or str(bundled_install_result.get("episode_id", "")) != "ep01_signal_zero" or not str(bundled_install_result.get("source_path", "")).begins_with("res://episodes/"):
		_fail("A clean device could not resolve the bundled Signal Zero package before any remote download.")
		return
	var bundled_boot_runtime := NightwireEpisodeRuntime.new()
	root.add_child(bundled_boot_runtime)
	var bundled_boot := bundled_boot_runtime.activate_installed_episode("ep01_signal_zero")
	if str(bundled_boot.get("status", "")) != "accepted" or bundled_boot_runtime.active_episode_id != "ep01_signal_zero":
		_fail("The first-run installed-episode activation path failed for bundled Signal Zero.")
		return
	bundled_boot_runtime.deactivate_episode()
	bundled_boot_runtime.queue_free()
	print("BUNDLED_EPISODE_FIRST_RUN_BOOTSTRAP_OK")

	var signal_zero_data: Dictionary = production_episode.get("episode", {})

	# Achievement claims are episode-defined, condition-gated, idempotent and durable.
	var achievement_episode: Dictionary = production_episode.get("episode", {}).duplicate(true)
	achievement_episode["achievements"] = [{
		"id": "runtime_claim_test",
		"title": "RUNTIME CLAIM TEST",
		"description": "A test-only achievement.",
		"condition": {"op": "flag_equals", "id": "test_achievement_unlocked", "value": true},
		"payload": {"currencies": {"coins": 25}, "items": ["test_achievement_badge"], "progress": {"test_claims": 1}}
	}]
	var achievement_runtime := NightwireEpisodeRuntime.new()
	root.add_child(achievement_runtime)
	achievement_runtime.player_save_path = "user://engine_smoke/achievement_claims.json"
	achievement_runtime.player_state.set_episode_flag("ep01_signal_zero", "test_achievement_unlocked", false)
	if str(achievement_runtime.activate_episode(achievement_episode).get("status", "")) != "accepted":
		_fail("Achievement test episode failed to activate.")
		return
	var locked_achievement := achievement_runtime.get_achievement_status("runtime_claim_test")
	var locked_claim := achievement_runtime.submit_command(achievement_runtime.make_command("achievement.claim", {"achievement_id": "runtime_claim_test"}))
	if bool(locked_achievement.get("can_claim", true)) or str(locked_claim.get("code", "")) != "achievement_incomplete" or achievement_runtime.player_state.get_currency("coins") != 0:
		_fail("An achievement reward was claimable before its episode condition was satisfied.")
		return
	var achievement_flags: Dictionary = achievement_runtime.runtime_state.get("flags", {})
	achievement_flags["test_achievement_unlocked"] = true
	achievement_runtime.runtime_state["flags"] = achievement_flags
	var ready_achievement := achievement_runtime.get_achievement_status("runtime_claim_test")
	if not bool(ready_achievement.get("can_claim", false)):
		_fail("A condition-satisfied achievement was not exposed as claimable.")
		return
	var achievement_claim := achievement_runtime.submit_command(achievement_runtime.make_command("achievement.claim", {"achievement_id": "runtime_claim_test"}))
	if str(achievement_claim.get("status", "")) != "accepted" or achievement_runtime.player_state.get_currency("coins") != 25 or not achievement_runtime.player_state.owns_item("test_achievement_badge") or not achievement_runtime.player_state.has_episode_event("ep01_signal_zero", "achievement:runtime_claim_test"):
		_fail("Achievement claim did not grant and persist its complete reward payload.")
		return
	var duplicate_achievement_claim := achievement_runtime.submit_command(achievement_runtime.make_command("achievement.claim", {"achievement_id": "runtime_claim_test"}))
	if str(duplicate_achievement_claim.get("code", "")) != "achievement_already_claimed" or achievement_runtime.player_state.get_currency("coins") != 25:
		_fail("Achievement reward could be claimed more than once.")
		return
	achievement_runtime.queue_free()
	await process_frame
	var achievement_reload_runtime := NightwireEpisodeRuntime.new()
	root.add_child(achievement_reload_runtime)
	achievement_reload_runtime.player_save_path = "user://engine_smoke/achievement_claims.json"
	if str(achievement_reload_runtime.load_player(achievement_reload_runtime.player_save_path).get("status", "")) != "accepted" or str(achievement_reload_runtime.activate_episode(achievement_episode).get("status", "")) != "accepted":
		_fail("Achievement save could not be loaded and its episode reactivated.")
		return
	var reloaded_achievement := achievement_reload_runtime.get_achievement_status("runtime_claim_test")
	var reloaded_duplicate := achievement_reload_runtime.submit_command(achievement_reload_runtime.make_command("achievement.claim", {"achievement_id": "runtime_claim_test"}))
	if not bool(reloaded_achievement.get("claimed", false)) or bool(reloaded_achievement.get("can_claim", true)) or achievement_reload_runtime.player_state.get_currency("coins") != 25 or not achievement_reload_runtime.player_state.owns_item("test_achievement_badge") or str(reloaded_duplicate.get("code", "")) != "achievement_already_claimed":
		_fail("Achievement claim, reward balance or duplicate guard did not survive save/reload.")
		return
	achievement_reload_runtime.queue_free()
	await process_frame
	print("ACHIEVEMENT_CONDITION_CLAIM_DUPLICATE_AND_SAVE_RELOAD_OK")
	var signal_zero_maya: Dictionary = {}
	for conversation in signal_zero_data.get("conversations", []):
		if str(conversation.get("id", "")) == "maya_chat":
			signal_zero_maya = conversation
			break
	var production_prompt_ids: Array[String] = []
	for prompt in signal_zero_maya.get("choice_prompts", []):
		production_prompt_ids.append(str(prompt.get("id", "")))
	if not production_prompt_ids.has("annex_entry") or not production_prompt_ids.has("annex_confrontation"):
		_fail("Signal Zero is missing the Riverside Annex entry or confrontation decision.")
		return
	var required_annex_events := ["enter_riverside_control_room", "enter_riverside_by_terminal", "challenge_annex_operator", "record_annex_operator"]
	var production_event_ids: Array[String] = []
	for event in signal_zero_data.get("events", []):
		production_event_ids.append(str(event.get("id", "")))
	for event_id in required_annex_events:
		if not production_event_ids.has(event_id):
			_fail("Signal Zero is missing Riverside Annex event: " + event_id)
			return

	var annex_trace_prompt_found := false
	for prompt in signal_zero_maya.get("choice_prompts", []):
		if str(prompt.get("id", "")) == "annex_session_trace":
			annex_trace_prompt_found = true
			break
	if not annex_trace_prompt_found:
		_fail("Signal Zero is missing the Riverside Annex session-trace decision.")
		return
	var greybridge_investigation_prompt_found := false
	for prompt in signal_zero_maya.get("choice_prompts", []):
		if str(prompt.get("id", "")) == "greybridge_investigation":
			greybridge_investigation_prompt_found = true
			break
	if not greybridge_investigation_prompt_found:
		_fail("Signal Zero is missing the Greybridge follow-up investigation decision.")
		return
	var greybridge_contractor_prompt_found := false
	for prompt in signal_zero_maya.get("choice_prompts", []):
		if str(prompt.get("id", "")) == "greybridge_contractor_trace":
			greybridge_contractor_prompt_found = true
			break
	if not greybridge_contractor_prompt_found:
		_fail("Signal Zero is missing the Greybridge contractor credential investigation.")
		return
	var greybridge_origin_prompt_found := false
	for prompt in signal_zero_maya.get("choice_prompts", []):
		if str(prompt.get("id", "")) == "greybridge_credential_origin":
			greybridge_origin_prompt_found = true
			break
	if not greybridge_origin_prompt_found:
		_fail("Signal Zero is missing the AFS-17 credential-origin decision.")
		return
	var freeze_audit_prompt_found := false
	for prompt in signal_zero_maya.get("choice_prompts", []):
		if str(prompt.get("id", "")) == "northline_freeze_audit":
			freeze_audit_prompt_found = true
			break
	if not freeze_audit_prompt_found:
		_fail("Signal Zero is missing the post-disappearance account-freeze investigation.")
		return
	var mara_origin_prompt_found := false
	for prompt in signal_zero_maya.get("choice_prompts", []):
		if str(prompt.get("id", "")) == "mara_override_origin":
			mara_origin_prompt_found = true
			break
	if not mara_origin_prompt_found:
		_fail("Signal Zero is missing the retired-account override origin investigation.")
		return
	for event_id in ["decode_annex_operator_tag", "trace_annex_second_device", "correlate_greybridge_maintenance", "recover_greybridge_access_ledger", "identify_greybridge_vendor", "reconstruct_greybridge_invoice", "audit_asterion_credential_issue", "trace_asterion_credential_approval", "recover_ethan_freeze_log", "compare_northline_override_signature", "trace_mara_override_origin_audit", "inspect_mara_delegation_record"]:
		if not production_event_ids.has(event_id):
			_fail("Signal Zero is missing the Greybridge relay investigation event: " + event_id)
			return
	if not production_prompt_ids.has("legacy_override_validation"):
		_fail("Signal Zero is missing the legacy override validation decision.")
		return
	for event_id in ["recover_legacy_terminal_asset", "audit_emergency_token_renewal"]:
		if not production_event_ids.has(event_id):
			_fail("Signal Zero is missing legacy override validation event: " + event_id)
			return
	if not production_prompt_ids.has("signal_zero_final_decision"):
		_fail("Signal Zero is missing its episode-ending decision.")
		return
	for event_id in ["seal_signal_zero_evidence", "follow_signal_zero_ping"]:
		if not production_event_ids.has(event_id):
			_fail("Signal Zero is missing episode-ending event: " + event_id)
			return
	var greybridge_evidence_found := false
	for evidence in signal_zero_data.get("evidence", []):
		if str(evidence.get("id", "")) == "greybridge_relay_route" and bool(evidence.get("visible_to_hacker", false)):
			greybridge_evidence_found = true
			break
	if not greybridge_evidence_found:
		_fail("Greybridge relay evidence is missing or not explicitly visible to the hacker.")
		return
	var greybridge_maintenance_evidence_found := false
	for evidence in signal_zero_data.get("evidence", []):
		if str(evidence.get("id", "")) == "greybridge_maintenance_window" and bool(evidence.get("visible_to_hacker", false)):
			greybridge_maintenance_evidence_found = true
			break
	if not greybridge_maintenance_evidence_found:
		_fail("Greybridge contractor maintenance evidence is missing or hidden from the hacker.")
		return
	var asterion_credential_evidence_found := false
	for evidence in signal_zero_data.get("evidence", []):
		if str(evidence.get("id", "")) == "asterion_contractor_credential" and bool(evidence.get("visible_to_hacker", false)):
			asterion_credential_evidence_found = true
			break
	if not asterion_credential_evidence_found:
		_fail("Asterion contractor credential evidence is missing or hidden from the hacker.")
		return
	var ethan_authorization_evidence_found := false
	for evidence in signal_zero_data.get("evidence", []):
		if str(evidence.get("id", "")) == "ethan_post_disappearance_authorization" and bool(evidence.get("visible_to_hacker", false)):
			ethan_authorization_evidence_found = true
			break
	if not ethan_authorization_evidence_found:
		_fail("Post-disappearance Ethan authorization evidence is missing or hidden from the hacker.")
		return
	var mara_override_evidence_found := false
	for evidence in signal_zero_data.get("evidence", []):
		if str(evidence.get("id", "")) == "mara_account_override_after_resignation" and bool(evidence.get("visible_to_hacker", false)):
			mara_override_evidence_found = true
			break
	if not mara_override_evidence_found:
		_fail("Retired Mara Vale account override evidence is missing or hidden from the hacker.")
		return
	var legacy_override_evidence_found := false
	for evidence in signal_zero_data.get("evidence", []):
		if str(evidence.get("id", "")) == "legacy_override_access_chain" and bool(evidence.get("visible_to_hacker", false)):
			legacy_override_evidence_found = true
			break
	if not legacy_override_evidence_found:
		_fail("Legacy override access-chain evidence is missing or hidden from the hacker.")
		return
	var mara_origin_evidence_found := false
	for evidence in signal_zero_data.get("evidence", []):
		if str(evidence.get("id", "")) == "mara_override_origin_trace" and bool(evidence.get("visible_to_hacker", false)):
			mara_origin_evidence_found = true
			break
	if not mara_origin_evidence_found:
		_fail("Mara override origin evidence is missing or hidden from the hacker.")
		return
	print("SIGNAL_ZERO_GREYBRIDGE_RELAY_STORY_VALIDATION_OK")
	print("SIGNAL_ZERO_RIVERSIDE_ANNEX_STORY_VALIDATION_OK")
	print("SIGNAL_ZERO_EPISODE_PACKAGE_VALIDATION_OK")
	var signal_zero_runtime := NightwireEpisodeRuntime.new()
	root.add_child(signal_zero_runtime)
	if str(signal_zero_runtime.activate_episode(production_episode.get("episode", {})).get("status", "")) != "accepted":
		_fail("Signal Zero could not activate in the runtime integration test.")
		return
	var maya_open := signal_zero_runtime.open_conversation("maya_chat")
	if str(maya_open.get("status", "")) != "accepted" or int(maya_open.get("choice_count", 0)) != 2:
		_fail("Signal Zero did not expose Maya's opening messages and two initial responses.")
		return
	var maya_data: Dictionary = signal_zero_runtime.active_episode.get("conversations", [])[0]
	if (maya_data.get("messages", []) as Array).size() != 3:
		_fail("Signal Zero Maya conversation is missing its opening story messages.")
		return

	# A command must not report success or retain mutations when its durable
	# player save cannot be committed. Retrying the same command ID is safe.
	var original_player_name := str(signal_zero_runtime.player_state.get_value("display_name", "Player"))
	var blocked_save_path := "user://engine_smoke/blocked_save_target"
	var blocked_save_absolute := ProjectSettings.globalize_path(blocked_save_path)
	var blocked_dir_error := DirAccess.make_dir_recursive_absolute(blocked_save_absolute)
	if blocked_dir_error != OK and blocked_dir_error != ERR_ALREADY_EXISTS:
		_fail("Could not prepare the save-failure regression fixture.")
		return

	# Keep a live outgoing call before the failed event. Its incoming-call
	# effect replaces this call temporarily, so rollback must restore its ID,
	# state and remaining timer rather than merely leaving the call system idle.
	var baseline_call_result := signal_zero_runtime.call_system.start_outgoing({
		"direction": "player_to_character",
		"enabled": true,
		"available": true,
		"response_mode": "voicemail",
		"ring_duration_seconds": 60.0,
		"voicemail_duration_seconds": 30.0
	})
	if str(baseline_call_result.get("status", "")) != "pending":
		_fail("Could not prepare the active-call replacement rollback fixture.")
		return
	var baseline_call_id := str(signal_zero_runtime.call_system.active_call.get("call_id", ""))
	# Visible effects are held in the runtime outbox until the event's state
	# and player save have committed successfully.
	var notification_outbox_hits: Array = []
	var call_state_outbox_hits: Array = []
	var transfer_outbox_hits: Array = []
	signal_zero_runtime.notification_requested.connect(func(data: Dictionary): notification_outbox_hits.append(data))
	signal_zero_runtime.call_state_changed.connect(func(state: String, data: Dictionary): call_state_outbox_hits.append(state))
	signal_zero_runtime.file_transfer_updated.connect(func(transfer_id: String, status: String, details: Dictionary): transfer_outbox_hits.append({ "transfer_id": transfer_id, "status": status }))
	var world_outbox_hits: Array = []
	signal_zero_runtime.world_changed.connect(func(change_type: String, entity_id: String, data: Dictionary): world_outbox_hits.append({ "change_type": change_type, "entity_id": entity_id }))
	var previous_outbox_world_management: Dictionary = signal_zero_runtime.active_episode.get("world_management", {}).duplicate(true)
	var outbox_world_management := previous_outbox_world_management.duplicate(true)
	var outbox_group_rules: Dictionary = outbox_world_management.get("groups", {}).duplicate(true)
	outbox_group_rules["create"] = true
	outbox_world_management["groups"] = outbox_group_rules
	signal_zero_runtime.active_episode["world_management"] = outbox_world_management
	signal_zero_runtime.world_director.configure_episode(signal_zero_runtime.active_episode, signal_zero_runtime.runtime_state)
	var seeded_transfer := signal_zero_runtime.player_state.set_file_transfer("ci_outbox_transfer", {
		"operation_id": "ci_outbox_transfer",
		"status": "pending",
		"sender_id": "player",
		"recipient_id": "mara",
		"attempt_count": 1
	})
	if str(seeded_transfer.get("status", "")) != "accepted":
		_fail("Could not prepare file-transfer rollback fixture.")
		return
	var previous_outbox_call_capabilities: Dictionary = signal_zero_runtime.active_episode.get("call_capabilities", {}).duplicate(true)
	var outbox_call_capabilities := previous_outbox_call_capabilities.duplicate(true)
	outbox_call_capabilities["character_to_player"] = true
	signal_zero_runtime.active_episode["call_capabilities"] = outbox_call_capabilities
	var outbox_event := {
		"id": "ci_outbox_save_failure",
		"condition": true,
		"complete_on_dispatch": true,
		"effects": [
			{"type": "set_flag", "flag_id": "ci_outbox_flag", "value": true},
			{"type": "show_notification", "notification": {"title": "Must Not Escape", "body": "Uncommitted event"}},
			{"type": "present_call", "call": {"direction": "character_to_player", "number": "Mara", "ring_timeout_seconds": 60.0}},
			{"type": "update_file_transfer", "transfer_id": "ci_outbox_transfer", "status": "delivered", "details": {"delivery_event_id": "ci_outbox_save_failure"}},
			{"type": "world_action", "actor_id": "episode", "action": {"type": "group.create", "group": {"id": "rollback_group", "name": "Rollback Group", "members": ["player"]}}},
			{"type": "schedule_event", "event_id": "player_supports_maya", "delay_seconds": 60.0}
		]
	}
	var runtime_events: Array = signal_zero_runtime.active_episode.get("events", [])
	runtime_events.append(outbox_event)
	signal_zero_runtime.active_episode["events"] = runtime_events
	signal_zero_runtime.player_save_path = blocked_save_path
	var outbox_failure := signal_zero_runtime.dispatch_event("ci_outbox_save_failure")
	var outbox_flags: Dictionary = signal_zero_runtime.player_state.get_episode_progress("ep01_signal_zero").get("flags", {})
	var rolled_back_transfer := signal_zero_runtime.player_state.get_file_transfer("ci_outbox_transfer")
	var rolled_back_groups: Array = signal_zero_runtime.world_director.get_groups()
	var rollback_group_exists := false
	for group_data in rolled_back_groups:
		if str(group_data.get("id", "")) == "rollback_group":
			rollback_group_exists = true
	var rolled_back_schedules: Dictionary = signal_zero_runtime.runtime_state.get("scheduled_events", {})
	if str(outbox_failure.get("code", "")) != "persistence_failed" or not notification_outbox_hits.is_empty() or not call_state_outbox_hits.is_empty() or not transfer_outbox_hits.is_empty() or not world_outbox_hits.is_empty() or str(signal_zero_runtime.call_system.active_call.get("call_id", "")) != baseline_call_id or str(signal_zero_runtime.call_system.active_call.get("state", "")) != "outgoing_ringing" or str(rolled_back_transfer.get("status", "")) != "pending" or bool(outbox_flags.get("ci_outbox_flag", false)) or rollback_group_exists or rolled_back_schedules.has("player_supports_maya"):
		_fail("A notification/call/file-transfer/world/scheduler effect escaped the side-effect outbox or state survived a failed save.")
		return
	runtime_events.erase(outbox_event)
	signal_zero_runtime.active_episode["events"] = runtime_events
	signal_zero_runtime.active_episode["call_capabilities"] = previous_outbox_call_capabilities
	signal_zero_runtime.active_episode["world_management"] = previous_outbox_world_management
	signal_zero_runtime.world_director.configure_episode(signal_zero_runtime.active_episode, signal_zero_runtime.runtime_state)
	signal_zero_runtime.call_system.clear()
	print("EVENT_OUTBOX_CALL_REPLACEMENT_FILE_WORLD_AND_SCHEDULER_ROLLBACK_OK")

	signal_zero_runtime.player_save_path = blocked_save_path
	var save_failure_command := {
		"command_id": "save-failure-retry-001",
		"command_type": "profile.name.set",
		"payload": {"display_name": "Must Roll Back"}
	}
	var save_failure_result := signal_zero_runtime.submit_command(save_failure_command)
	if str(save_failure_result.get("code", "")) != "persistence_failed" or str(signal_zero_runtime.player_state.get_value("display_name", "")) != original_player_name:
		_fail("A failed durable save was reported as success or left player state mutated.")
		return
	signal_zero_runtime.player_save_path = "user://saves/player_state.json"
	var save_retry_result := signal_zero_runtime.submit_command(save_failure_command)
	if str(save_retry_result.get("status", "")) != "accepted" or str(signal_zero_runtime.player_state.get_value("display_name", "")) != "Must Roll Back":
		_fail("A command rejected by save failure was incorrectly cached or could not be retried.")
		return
	signal_zero_runtime.player_state.set_display_name(original_player_name)
	print("COMMAND_SAVE_FAILURE_ROLLBACK_AND_RETRY_OK")
	var original_profile_snapshot: Dictionary = signal_zero_runtime.player_state.snapshot()
	var profile_customization_command := signal_zero_runtime.make_command("profile.customize", {
		"bio": {"status": "Investigator", "own_panel_title": "CASE FILES", "own_panel_content": "Evidence notes stay private."},
		"avatar_id": 1,
		"frame_id": 2,
		"background_id": 3,
		"preferences": {"notifications": true, "subtitles": true, "analytics_consent_decided": true, "analytics_allowed": false}
	})
	signal_zero_runtime.player_save_path = blocked_save_path
	var failed_profile_customization := signal_zero_runtime.submit_command(profile_customization_command)
	var profile_after_failed_customization: Dictionary = signal_zero_runtime.player_state.snapshot()
	if str(failed_profile_customization.get("code", "")) != "persistence_failed" or profile_after_failed_customization.get("profile", {}) != original_profile_snapshot.get("profile", {}) or profile_after_failed_customization.get("preferences", {}) != original_profile_snapshot.get("preferences", {}):
		_fail("A failed profile customization save did not roll back profile fields, cosmetics and preferences.")
		return
	signal_zero_runtime.player_save_path = "user://saves/player_state.json"
	var saved_profile_customization := signal_zero_runtime.submit_command(profile_customization_command)
	var committed_profile: Dictionary = signal_zero_runtime.player_state.get_value("profile", {})
	var committed_preferences: Dictionary = signal_zero_runtime.player_state.get_value("preferences", {})
	if str(saved_profile_customization.get("status", "")) != "accepted" or str(committed_profile.get("bio", {}).get("status", "")) != "Investigator" or int(committed_profile.get("avatar_id", -1)) != 1 or int(committed_profile.get("frame_id", -1)) != 2 or int(committed_profile.get("background_id", -1)) != 3 or not bool(committed_preferences.get("notifications", false)) or not bool(committed_preferences.get("subtitles", false)):
		_fail("A valid profile customization command did not commit all profile and preference fields.")
		return
	signal_zero_runtime.player_state.reset(original_profile_snapshot)
	signal_zero_runtime.save_player()
	print("PROFILE_CUSTOMIZATION_COMMAND_ATOMIC_SAVE_OK")
	var maya_choice := signal_zero_runtime.submit_command(signal_zero_runtime.make_command("choice.submit", {
		"conversation_id": "maya_chat",
		"prompt_id": "maya_first_response",
		"choice_id": "steady_maya"
	}))
	if str(maya_choice.get("status", "")) != "accepted" or not bool(signal_zero_runtime.runtime_state.get("flags", {}).get("maya_trust_open", false)):
		_fail("Signal Zero's supportive opening choice did not unlock Maya's trust branch.")
		return
	var maya_followup := signal_zero_runtime.open_conversation("maya_chat")
	if str(maya_followup.get("status", "")) != "accepted" or str(maya_followup.get("choice_prompt_id", "")) != "maya_followup" or int(maya_followup.get("choice_count", 0)) != 2:
		_fail("Signal Zero did not reveal the correct conditional follow-up after the supportive choice.")
		return
	var last_seen_choice := signal_zero_runtime.submit_command(signal_zero_runtime.make_command("choice.submit", {
		"conversation_id": "maya_chat",
		"prompt_id": "maya_followup",
		"choice_id": "ask_about_last_seen"
	}))
	if str(last_seen_choice.get("status", "")) != "accepted":
		_fail("Signal Zero could not advance the last-seen branch.")
		return
	var next_step := signal_zero_runtime.open_conversation("maya_chat")
	if str(next_step.get("choice_prompt_id", "")) != "maya_next_step" or int(next_step.get("choice_count", 0)) != 2:
		_fail("Signal Zero did not unlock the next-step prompt after the last-seen branch.")
		return
	var warning_choice := signal_zero_runtime.submit_command(signal_zero_runtime.make_command("choice.submit", {
		"conversation_id": "maya_chat",
		"prompt_id": "maya_next_step",
		"choice_id": "ask_about_warning"
	}))
	var supportive_messages: Array = signal_zero_runtime.runtime_state.get("conversation_overrides", {}).get("maya_chat", {}).get("messages", [])
	var warning_reply_found := false
	for message_value in supportive_messages:
		if message_value is Dictionary and str(message_value.get("text", "")).contains("not to trust the first explanation"):
			warning_reply_found = true
	var hidden_hacker_messages: Array = signal_zero_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	var hacker_warning_found := false
	var recovered_evidence_found := false
	for message_value in hidden_hacker_messages:
		if message_value is Dictionary and str(message_value.get("sender_id", "")) == "unknown_hacker":
			var hacker_text := str(message_value.get("text", ""))
			if hacker_text.contains("recovered messages"):
				hacker_warning_found = true
			if hacker_text.contains("Evidence discovered:") and hacker_text.contains("Deleted message from Ethan"):
				recovered_evidence_found = true
	var evidence_feature_unlocked := str(signal_zero_runtime.runtime_state.get("features", {}).get("evidence", "")) == "unlocked"
	if str(warning_choice.get("status", "")) != "accepted" or not warning_reply_found or not hacker_warning_found or not recovered_evidence_found or not evidence_feature_unlocked or not bool(signal_zero_runtime.runtime_state.get("flags", {}).get("ethan_warning_confirmed", false)):
		_fail("Signal Zero's warning branch did not recover Ethan's evidence, unlock the evidence feature, and persist its story state.")
		return
	var warning_investigation := signal_zero_runtime.open_conversation("maya_chat")
	var timestamp_choice := signal_zero_runtime.submit_command(signal_zero_runtime.make_command("choice.submit", {"conversation_id":"maya_chat","prompt_id":"maya_investigation","choice_id":"compare_message_time"}))
	var warning_followup_messages: Array = signal_zero_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	var timestamp_clue_found := false
	for message_value in warning_followup_messages:
		if message_value is Dictionary and str(message_value.get("text", "")).contains("terminal registered near the old railway station"):
			timestamp_clue_found = true
	if str(warning_investigation.get("choice_prompt_id", "")) != "maya_investigation" or str(timestamp_choice.get("status", "")) != "accepted" or not timestamp_clue_found or not bool(signal_zero_runtime.runtime_state.get("flags", {}).get("ethan_timestamp_checked", false)):
		_fail("Signal Zero warning route did not unlock the timestamp investigation and old-station lead.")
		return
	var station_terminal_prompt := signal_zero_runtime.open_conversation("maya_chat")
	var terminal_choice := signal_zero_runtime.submit_command(signal_zero_runtime.make_command("choice.submit", {"conversation_id":"maya_chat","prompt_id":"station_next_move","choice_id":"check_terminal"}))
	var terminal_evidence_found := false
	var terminal_hacker_messages: Array = signal_zero_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	for message_value in terminal_hacker_messages:
		if message_value is Dictionary and str(message_value.get("text", "")).contains("Evidence discovered:") and str(message_value.get("text", "")).contains("Station terminal access log"):
			terminal_evidence_found = true
	if str(station_terminal_prompt.get("choice_prompt_id", "")) != "station_next_move" or str(terminal_choice.get("status", "")) != "accepted" or not terminal_evidence_found or not bool(signal_zero_runtime.runtime_state.get("flags", {}).get("station_terminal_inspected", false)):
		_fail("Signal Zero timestamp route did not complete the station terminal investigation and recover its evidence.")
		return
	var terminal_followup_prompt := signal_zero_runtime.open_conversation("maya_chat")
	var print_record_choice := signal_zero_runtime.submit_command(signal_zero_runtime.make_command("choice.submit", {"conversation_id":"maya_chat","prompt_id":"station_followup","choice_id":"recover_print_record"}))
	var print_record_messages: Array = signal_zero_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	var print_record_evidence_found := false
	for message_value in print_record_messages:
		if message_value is Dictionary and str(message_value.get("text", "")).contains("Evidence discovered:") and str(message_value.get("text", "")).contains("Northline terminal print record"):
			print_record_evidence_found = true
	if str(terminal_followup_prompt.get("choice_prompt_id", "")) != "station_followup" or str(print_record_choice.get("status", "")) != "accepted" or not print_record_evidence_found or str(signal_zero_runtime.runtime_state.get("variables", {}).get("signal_zero_next_location", "")) != "northline_freight_yard":
		_fail("Signal Zero terminal route did not connect its print record to the Northline freight lead.")
		return
	var dispatch_prompt := signal_zero_runtime.open_conversation("maya_chat")
	var dispatch_choice := signal_zero_runtime.submit_command(signal_zero_runtime.make_command("choice.submit", {"conversation_id":"maya_chat","prompt_id":"northline_arrival","choice_id":"check_dispatch_office"}))
	var dispatch_messages: Array = signal_zero_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	var forged_signature_found := false
	for message_value in dispatch_messages:
		if message_value is Dictionary and str(message_value.get("text", "")).contains("Evidence discovered:") and str(message_value.get("text", "")).contains("Forged collection signature"):
			forged_signature_found = true
	if str(dispatch_prompt.get("choice_prompt_id", "")) != "northline_arrival" or str(dispatch_choice.get("status", "")) != "accepted" or not forged_signature_found or not bool(signal_zero_runtime.runtime_state.get("flags", {}).get("northline_dispatch_inspected", false)):
		_fail("Signal Zero terminal route did not expose the Northline dispatch investigation and forged signature evidence.")
		return
	var reveal_dispatch_prompt := signal_zero_runtime.open_conversation("maya_chat")
	var reveal_dispatch_choice := signal_zero_runtime.submit_command(signal_zero_runtime.make_command("choice.submit", {"conversation_id":"maya_chat","prompt_id":"northline_reveal","choice_id":"verify_dispatch_signature"}))
	var reveal_dispatch_messages: Array = signal_zero_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	var m_vale_dispatch_evidence := false
	for message_value in reveal_dispatch_messages:
		if message_value is Dictionary and str(message_value.get("text", "")).contains("Evidence discovered:") and str(message_value.get("text", "")).contains("Manifest fragment: M. Vale"):
			m_vale_dispatch_evidence = true
	if str(reveal_dispatch_prompt.get("choice_prompt_id", "")) != "northline_reveal" or str(reveal_dispatch_choice.get("status", "")) != "accepted" or not m_vale_dispatch_evidence or str(signal_zero_runtime.runtime_state.get("variables", {}).get("signal_zero_major_reveal", "")) != "m_vale":
		_fail("Signal Zero dispatch route did not reveal the M. Vale manifest clue.")
		return
	var vale_roster_prompt := signal_zero_runtime.open_conversation("maya_chat")
	var vale_roster_choice := signal_zero_runtime.submit_command(signal_zero_runtime.make_command("choice.submit", {"conversation_id":"maya_chat","prompt_id":"vale_identity","choice_id":"search_staff_roster"}))
	var vale_roster_messages: Array = signal_zero_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	var vale_roster_evidence_found := false
	for message_value in vale_roster_messages:
		if message_value is Dictionary and str(message_value.get("text", "")).contains("Evidence discovered:") and str(message_value.get("text", "")).contains("Mara Vale: personnel record"):
			vale_roster_evidence_found = true
	if str(vale_roster_prompt.get("choice_prompt_id", "")) != "vale_identity" or str(vale_roster_choice.get("status", "")) != "accepted" or not vale_roster_evidence_found or not bool(signal_zero_runtime.runtime_state.get("flags", {}).get("mara_vale_identified", false)):
		_fail("Signal Zero dispatch route did not identify Mara Vale through the personnel archive.")
		return
	var mara_contact_prompt := signal_zero_runtime.open_conversation("maya_chat")
	var mara_contact_choice := signal_zero_runtime.submit_command(signal_zero_runtime.make_command("choice.submit", {"conversation_id":"maya_chat","prompt_id":"mara_next_move","choice_id":"send_mara_message"}))
	var mara_contact_messages: Array = signal_zero_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	var mara_warning_found := false
	for message_value in mara_contact_messages:
		if message_value is Dictionary and str(message_value.get("text", "")).contains("Evidence discovered:") and str(message_value.get("text", "")).contains("Mara's warning"):
			mara_warning_found = true
	if str(mara_contact_prompt.get("choice_prompt_id", "")) != "mara_next_move" or str(mara_contact_choice.get("status", "")) != "accepted" or not mara_warning_found or not bool(signal_zero_runtime.runtime_state.get("flags", {}).get("mara_contact_attempted", false)):
		_fail("Signal Zero contact route did not record Mara's warning and evidence.")
		return

	var admin_audit_prompt := signal_zero_runtime.open_conversation("maya_chat")
	var admin_audit_choice := signal_zero_runtime.submit_command(signal_zero_runtime.make_command("choice.submit", {"conversation_id":"maya_chat","prompt_id":"admin_console_investigation","choice_id":"audit_admin_override"}))
	var admin_audit_messages: Array = signal_zero_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	var admin_audit_evidence_found := false
	for message_value in admin_audit_messages:
		if message_value is Dictionary and str(message_value.get("text", "")).contains("Evidence discovered:") and str(message_value.get("text", "")).contains("OPS-04 override audit"):
			admin_audit_evidence_found = true
	if str(admin_audit_prompt.get("choice_prompt_id", "")) != "admin_console_investigation" or str(admin_audit_choice.get("status", "")) != "accepted" or not admin_audit_evidence_found or str(signal_zero_runtime.runtime_state.get("variables", {}).get("signal_zero_next_location", "")) != "riverside_annex":
		_fail("Signal Zero contact route did not trace OPS-04 to Riverside Annex.")
		return
	signal_zero_runtime.queue_free()
	var evidence_runtime := NightwireEpisodeRuntime.new()
	root.add_child(evidence_runtime)
	if str(evidence_runtime.activate_episode(production_episode.get("episode", {})).get("status", "")) != "accepted":
		_fail("Signal Zero evidence branch runtime could not activate.")
		return
	evidence_runtime.open_conversation("maya_chat")
	var evidence_choice := evidence_runtime.submit_command(evidence_runtime.make_command("choice.submit", {
		"conversation_id": "maya_chat",
		"prompt_id": "maya_first_response",
		"choice_id": "press_for_details"
	}))
	evidence_runtime.open_conversation("maya_chat")
	var card_choice := evidence_runtime.submit_command(evidence_runtime.make_command("choice.submit", {
		"conversation_id": "maya_chat",
		"prompt_id": "maya_followup",
		"choice_id": "ask_about_card"
	}))
	var photo_prompt := evidence_runtime.open_conversation("maya_chat")
	var photo_choice := evidence_runtime.submit_command(evidence_runtime.make_command("choice.submit", {
		"conversation_id": "maya_chat",
		"prompt_id": "maya_next_step",
		"choice_id": "request_card_photo"
	}))
	var evidence_hacker_messages: Array = evidence_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	var hacker_photo_guidance_found := false
	var card_evidence_recovered := false
	for message_value in evidence_hacker_messages:
		if message_value is Dictionary and str(message_value.get("sender_id", "")) == "unknown_hacker":
			var hacker_text := str(message_value.get("text", ""))
			if hacker_text.contains("number on its back"):
				hacker_photo_guidance_found = true
			if hacker_text.contains("Evidence discovered:") and hacker_text.contains("Photograph of the marked card"):
				card_evidence_recovered = true
	var card_evidence_unlocked := str(evidence_runtime.runtime_state.get("features", {}).get("evidence", "")) == "unlocked"
	if str(evidence_choice.get("status", "")) != "accepted" or str(card_choice.get("status", "")) != "accepted" or str(photo_prompt.get("choice_prompt_id", "")) != "maya_next_step" or str(photo_choice.get("status", "")) != "accepted" or not bool(evidence_runtime.runtime_state.get("flags", {}).get("card_photo_requested", false)) or not hacker_photo_guidance_found or not card_evidence_recovered or not card_evidence_unlocked:
		_fail("Signal Zero's card-photo branch did not recover its evidence, unlock the evidence board, and reveal the episode-authorized hacker guidance.")
		return
	var card_investigation := evidence_runtime.open_conversation("maya_chat")
	var number_choice := evidence_runtime.submit_command(evidence_runtime.make_command("choice.submit", {"conversation_id":"maya_chat","prompt_id":"maya_investigation","choice_id":"trace_card_number"}))
	var number_followup_messages: Array = evidence_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	var number_clue_found := false
	for message_value in number_followup_messages:
		if message_value is Dictionary and str(message_value.get("text", "")).contains("archived locker reference near the old railway station"):
			number_clue_found = true
	if str(card_investigation.get("choice_prompt_id", "")) != "maya_investigation" or str(number_choice.get("status", "")) != "accepted" or not number_clue_found or not bool(evidence_runtime.runtime_state.get("flags", {}).get("card_number_trace_requested", false)):
		_fail("Signal Zero card route did not trace the number into the old-station lead.")
		return
	var station_locker_prompt := evidence_runtime.open_conversation("maya_chat")
	var locker_choice := evidence_runtime.submit_command(evidence_runtime.make_command("choice.submit", {"conversation_id":"maya_chat","prompt_id":"station_next_move","choice_id":"inspect_locker"}))
	var locker_evidence_found := false
	var locker_hacker_messages: Array = evidence_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	for message_value in locker_hacker_messages:
		if message_value is Dictionary and str(message_value.get("text", "")).contains("Evidence discovered:") and str(message_value.get("text", "")).contains("Torn locker claim ticket"):
			locker_evidence_found = true
	if str(station_locker_prompt.get("choice_prompt_id", "")) != "station_next_move" or str(locker_choice.get("status", "")) != "accepted" or not locker_evidence_found or not bool(evidence_runtime.runtime_state.get("flags", {}).get("station_locker_inspected", false)):
		_fail("Signal Zero card route did not complete the station locker investigation and recover its evidence.")
		return
	var locker_followup_prompt := evidence_runtime.open_conversation("maya_chat")
	var ticket_match_choice := evidence_runtime.submit_command(evidence_runtime.make_command("choice.submit", {"conversation_id":"maya_chat","prompt_id":"station_followup","choice_id":"match_locker_ticket"}))
	var ticket_match_messages: Array = evidence_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	var ticket_match_evidence_found := false
	for message_value in ticket_match_messages:
		if message_value is Dictionary and str(message_value.get("text", "")).contains("Evidence discovered:") and str(message_value.get("text", "")).contains("Northline collection ticket"):
			ticket_match_evidence_found = true
	if str(locker_followup_prompt.get("choice_prompt_id", "")) != "station_followup" or str(ticket_match_choice.get("status", "")) != "accepted" or not ticket_match_evidence_found or str(evidence_runtime.runtime_state.get("variables", {}).get("signal_zero_next_location", "")) != "northline_freight_yard":
		_fail("Signal Zero locker route did not connect its ticket to the Northline freight lead.")
		return
	var yard_prompt := evidence_runtime.open_conversation("maya_chat")
	var yard_choice := evidence_runtime.submit_command(evidence_runtime.make_command("choice.submit", {"conversation_id":"maya_chat","prompt_id":"northline_arrival","choice_id":"watch_bay_six"}))
	var yard_messages: Array = evidence_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	var van_evidence_found := false
	for message_value in yard_messages:
		if message_value is Dictionary and str(message_value.get("text", "")).contains("Evidence discovered:") and str(message_value.get("text", "")).contains("Unmarked van at Bay 6"):
			van_evidence_found = true
	if str(yard_prompt.get("choice_prompt_id", "")) != "northline_arrival" or str(yard_choice.get("status", "")) != "accepted" or not van_evidence_found or not bool(evidence_runtime.runtime_state.get("flags", {}).get("northline_yard_observed", false)):
		_fail("Signal Zero locker route did not expose the Northline yard investigation and van evidence.")
		return
	var reveal_yard_prompt := evidence_runtime.open_conversation("maya_chat")
	var reveal_yard_choice := evidence_runtime.submit_command(evidence_runtime.make_command("choice.submit", {"conversation_id":"maya_chat","prompt_id":"northline_reveal","choice_id":"inspect_manifest_copy"}))
	var reveal_yard_messages: Array = evidence_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	var m_vale_yard_evidence := false
	for message_value in reveal_yard_messages:
		if message_value is Dictionary and str(message_value.get("text", "")).contains("Evidence discovered:") and str(message_value.get("text", "")).contains("Manifest fragment: M. Vale"):
			m_vale_yard_evidence = true
	if str(reveal_yard_prompt.get("choice_prompt_id", "")) != "northline_reveal" or str(reveal_yard_choice.get("status", "")) != "accepted" or not m_vale_yard_evidence or str(evidence_runtime.runtime_state.get("variables", {}).get("signal_zero_major_reveal", "")) != "m_vale":
		_fail("Signal Zero yard route did not reveal the M. Vale manifest clue.")
		return
	var vale_badge_prompt := evidence_runtime.open_conversation("maya_chat")
	var vale_badge_choice := evidence_runtime.submit_command(evidence_runtime.make_command("choice.submit", {"conversation_id":"maya_chat","prompt_id":"vale_identity","choice_id":"trace_badge_number"}))
	var vale_badge_messages: Array = evidence_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	var vale_badge_evidence_found := false
	for message_value in vale_badge_messages:
		if message_value is Dictionary and str(message_value.get("text", "")).contains("Evidence discovered:") and str(message_value.get("text", "")).contains("Mara Vale: badge trace"):
			vale_badge_evidence_found = true
	if str(vale_badge_prompt.get("choice_prompt_id", "")) != "vale_identity" or str(vale_badge_choice.get("status", "")) != "accepted" or not vale_badge_evidence_found or not bool(evidence_runtime.runtime_state.get("flags", {}).get("mara_vale_identified", false)):
		_fail("Signal Zero yard route did not identify Mara Vale through the badge archive.")
		return
	var credential_prompt := evidence_runtime.open_conversation("maya_chat")
	var credential_choice := evidence_runtime.submit_command(evidence_runtime.make_command("choice.submit", {"conversation_id":"maya_chat","prompt_id":"mara_next_move","choice_id":"trace_credential_breach"}))
	var credential_messages: Array = evidence_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	var credential_evidence_found := false
	for message_value in credential_messages:
		if message_value is Dictionary and str(message_value.get("text", "")).contains("Evidence discovered:") and str(message_value.get("text", "")).contains("Ethan's cloned credentials"):
			credential_evidence_found = true
	if str(credential_prompt.get("choice_prompt_id", "")) != "mara_next_move" or str(credential_choice.get("status", "")) != "accepted" or not credential_evidence_found or not bool(evidence_runtime.runtime_state.get("flags", {}).get("ethan_credential_breach_traced", false)):
		_fail("Signal Zero credential route did not trace the cloned account and evidence.")
		return

	var terminal_trace_prompt := evidence_runtime.open_conversation("maya_chat")
	var terminal_trace_choice := evidence_runtime.submit_command(evidence_runtime.make_command("choice.submit", {"conversation_id":"maya_chat","prompt_id":"admin_console_investigation","choice_id":"trace_terminal_fingerprint"}))
	var terminal_trace_messages: Array = evidence_runtime.runtime_state.get("conversation_overrides", {}).get("unknown_chat", {}).get("messages", [])
	var terminal_trace_evidence_found := false
	for message_value in terminal_trace_messages:
		if message_value is Dictionary and str(message_value.get("text", "")).contains("Evidence discovered:") and str(message_value.get("text", "")).contains("Riverside Annex terminal fingerprint"):
			terminal_trace_evidence_found = true
	if str(terminal_trace_prompt.get("choice_prompt_id", "")) != "admin_console_investigation" or str(terminal_trace_choice.get("status", "")) != "accepted" or not terminal_trace_evidence_found or str(evidence_runtime.runtime_state.get("variables", {}).get("signal_zero_next_location", "")) != "riverside_annex":
		_fail("Signal Zero credential route did not trace terminal R-04 to Riverside Annex.")
		return
	evidence_runtime.queue_free()
	# Isolate the finale prompt so this test verifies the ending transaction
	# itself, rather than assuming every earlier investigation prompt was played.
	var finale_episode: Dictionary = signal_zero_data.duplicate(true)
	var finale_prompt: Dictionary = {}
	for prompt_value in signal_zero_maya.get("choice_prompts", []):
		if prompt_value is Dictionary and str(prompt_value.get("id", "")) == "signal_zero_final_decision":
			finale_prompt = prompt_value.duplicate(true)
			break
	if finale_prompt.is_empty():
		_fail("Signal Zero finale prompt fixture could not be isolated.")
		return
	for conversation_value in finale_episode.get("conversations", []):
		if conversation_value is Dictionary and str(conversation_value.get("id", "")) == "maya_chat":
			conversation_value["choice_prompts"] = [finale_prompt]
			break
	var ending_runtime := NightwireEpisodeRuntime.new()
	root.add_child(ending_runtime)
	if str(ending_runtime.activate_episode(finale_episode).get("status", "")) != "accepted":
		_fail("Signal Zero ending runtime could not activate.")
		return
	var ending_prerequisite := ending_runtime.dispatch_event("audit_emergency_token_renewal")
	if str(ending_prerequisite.get("status", "")) != "accepted":
		_fail("Signal Zero finale prerequisite event could not establish the legacy access-chain flag.")
		return
	var ending_prompt := ending_runtime.open_conversation("maya_chat")
	var preserved_ending := ending_runtime.submit_command(ending_runtime.make_command("choice.submit", {
		"conversation_id": "maya_chat",
		"prompt_id": "signal_zero_final_decision",
		"choice_id": "preserve_the_evidence"
	}))
	var ending_messages: Array = ending_runtime.runtime_state.get("conversation_overrides", {}).get("maya_chat", {}).get("messages", [])
	var ending_message_found := false
	for message_value in ending_messages:
		if message_value is Dictionary and str(message_value.get("id", "")) == "maya_signal_zero_end_002":
			ending_message_found = true
	if str(ending_prompt.get("choice_prompt_id", "")) != "signal_zero_final_decision" or str(preserved_ending.get("status", "")) != "accepted" or not bool(ending_runtime.runtime_state.get("flags", {}).get("episode_complete", false)) or str(ending_runtime.runtime_state.get("variables", {}).get("episode_ending", "")) != "evidence_preserved" or not ending_message_found:
		_fail("Signal Zero evidence-preservation ending did not complete and append its finale messages.")
		return
	ending_runtime.queue_free()
	var alternate_ending_runtime := NightwireEpisodeRuntime.new()
	root.add_child(alternate_ending_runtime)
	if str(alternate_ending_runtime.activate_episode(finale_episode).get("status", "")) != "accepted":
		_fail("Signal Zero alternate ending runtime could not activate.")
		return
	var alternate_prerequisite := alternate_ending_runtime.dispatch_event("audit_emergency_token_renewal")
	if str(alternate_prerequisite.get("status", "")) != "accepted":
		_fail("Signal Zero alternate finale prerequisite event could not run.")
		return
	var followed_prompt := alternate_ending_runtime.open_conversation("maya_chat")
	var followed_ending := alternate_ending_runtime.submit_command(alternate_ending_runtime.make_command("choice.submit", {
		"conversation_id": "maya_chat",
		"prompt_id": "signal_zero_final_decision",
		"choice_id": "follow_the_live_signal"
	}))
	if str(followed_prompt.get("choice_prompt_id", "")) != "signal_zero_final_decision" or str(followed_ending.get("status", "")) != "accepted" or not bool(alternate_ending_runtime.runtime_state.get("flags", {}).get("episode_complete", false)) or str(alternate_ending_runtime.runtime_state.get("variables", {}).get("episode_ending", "")) != "signal_followed":
		_fail("Signal Zero live-signal ending did not complete its alternate finale.")
		return
	alternate_ending_runtime.queue_free()
	print("SIGNAL_ZERO_BRANCHING_EPISODE_ENDINGS_OK")
	print("SIGNAL_ZERO_BOTH_BRANCHES_AND_FOLLOWUP_OK")
	print("SIGNAL_ZERO_PLAYABLE_BRANCH_INTEGRATION_OK")
	var release_client := NightwireEpisodeReleaseClient.new()
	root.add_child(release_client)
	if str(release_client.configure("http://untrusted.example", "1.0.0").get("code", "")) != "unsafe_endpoint":
		_fail("Episode release client accepted a non-HTTPS endpoint.")
		return
	if release_client.engine_version != NightwireEpisodeReleaseClient.DEFAULT_ENGINE_API_VERSION:
		_fail("Release client default engine API version is not the declared compatibility version.")
		return
	if str(release_client.configure("https://release.example.invalid", "1.0.0").get("status", "")) != "accepted":
		_fail("Episode release client rejected a valid configurable HTTPS endpoint.")
		return
	if not release_client.get_catalogue().is_empty():
		_fail("Unqueried release client should start with an empty catalogue.")
		return
	release_client.catalogue = [{"id": "unsafe_fixture", "package": "../private/episode.json"}]
	if str(release_client.download_episode("unsafe_fixture").get("code", "")) != "unsafe_package_path":
		_fail("Release client accepted a traversal path after catalogue selection.")
		return
	release_client.queue_free()
	var loaded := store.load_episode_file("res://tests/fixtures/episodes/episode_smoke/episode.json")
	if str(loaded.get("status", "")) != "accepted":
		_fail("Valid fixture episode did not load: " + str(loaded.get("errors", loaded.get("message", ""))))
		return
	var episode: Dictionary = loaded.get("episode", {})
	var release_metadata_guard := NightwireEpisodeReleaseClient.new()
	var release_metadata := {"id": str(episode.get("id", "")), "version": str(episode.get("version", "")), "schema_version": int(episode.get("schema_version", 0))}
	if str(release_metadata_guard._validate_release_metadata(episode, release_metadata).get("status", "")) != "accepted":
		_fail("Matching downloaded episode metadata was rejected by the release guard.")
		return
	var mismatched_release := release_metadata.duplicate(true)
	mismatched_release["version"] = "99.0.0"
	if str(release_metadata_guard._validate_release_metadata(episode, mismatched_release).get("code", "")) != "package_version_mismatch":
		_fail("Release client accepted a package version different from its catalogue entry.")
		return
	mismatched_release = release_metadata.duplicate(true)
	mismatched_release["schema_version"] = 99
	if str(release_metadata_guard._validate_release_metadata(episode, mismatched_release).get("code", "")) != "package_schema_mismatch":
		_fail("Release client accepted a package schema different from its catalogue entry.")
		return
	release_metadata_guard.free()
	print("RELEASE_PACKAGE_MANIFEST_METADATA_BINDING_OK")
	var alternate_loaded := store.load_episode_file("res://tests/fixtures/episodes/episode_smoke_alt/episode.json")
	if str(alternate_loaded.get("status", "")) != "accepted":
		_fail("Second independent episode fixture failed package validation: " + str(alternate_loaded.get("errors", [])))
		return
	var alternate_runtime := NightwireEpisodeRuntime.new()
	root.add_child(alternate_runtime)
	if str(alternate_runtime.activate_episode(alternate_loaded.get("episode", {})).get("status", "")) != "accepted":
		_fail("The reusable runtime could not activate a second distinct episode package.")
		return
	if str(alternate_runtime.open_conversation("alternate_chat").get("status", "")) != "accepted":
		_fail("The reusable runtime could not open the second episode's conversation.")
		return
	var alternate_choice := alternate_runtime.submit_command(alternate_runtime.make_command("choice.submit", {
		"conversation_id": "alternate_chat",
		"prompt_id": "intro_prompt",
		"choice_id": "say_hello"
	}))
	if str(alternate_choice.get("status", "")) != "accepted" or not bool(alternate_runtime.runtime_state.get("flags", {}).get("met_rhea", false)) or int(alternate_runtime.player_state.get_currency("coins")) != 2:
		_fail("The second episode did not execute its own choice and economy outcome through the shared runtime.")
		return
	if alternate_runtime.player_state.get_episode_progress("episode_smoke").get("flags", {}).has("met_rhea"):
		_fail("The second episode leaked story state into the first episode's progress namespace.")
		return
	alternate_runtime.deactivate_episode()
	alternate_runtime.queue_free()
	print("MULTI_EPISODE_RUNTIME_REUSE_AND_STATE_ISOLATION_OK")
	var package_fixture := episode.duplicate(true)
	package_fixture["id"] = "smoke_install_fixture"
	var package_text := JSON.stringify(package_fixture)
	var package_install := store.install_episode_package(package_text)
	if str(package_install.get("status", "")) != "accepted":
		_fail("Valid episode package could not be installed atomically: " + str(package_install))
		return
	var installed_fixture := store.load_installed_episode("smoke_install_fixture")
	if str(installed_fixture.get("status", "")) != "accepted" or str(installed_fixture.get("episode_id", "")) != "smoke_install_fixture":
		_fail("Installed episode package could not be loaded from the local cache.")
		return
	var rejected_replacement := store.install_episode_package(package_text + " ", "0000000000000000000000000000000000000000000000000000000000000000")
	var preserved_fixture := store.load_installed_episode("smoke_install_fixture")
	if str(rejected_replacement.get("code", "")) != "checksum_mismatch" or str(preserved_fixture.get("status", "")) != "accepted":
		_fail("Checksum failure damaged or replaced the last installed episode package.")
		return
	var installed_path := ProjectSettings.globalize_path("user://episodes/smoke_install_fixture/episode.json")
	var backup_path := ProjectSettings.globalize_path("user://episodes/smoke_install_fixture/episode.json.bak")
	if DirAccess.rename_absolute(installed_path, backup_path) != OK:
		_fail("Could not prepare interrupted-install recovery fixture.")
		return
	var recovered_fixture := store.load_installed_episode("smoke_install_fixture")
	if str(recovered_fixture.get("status", "")) != "accepted" or not FileAccess.file_exists("user://episodes/smoke_install_fixture/episode.json") or FileAccess.file_exists("user://episodes/smoke_install_fixture/episode.json.bak"):
		_fail("Episode cache did not recover the previous package after an interrupted replacement.")
		return
	if DirAccess.rename_absolute(installed_path, backup_path) != OK:
		_fail("Could not prepare corrupted-cache recovery fixture.")
		return
	var corrupt_cache := FileAccess.open("user://episodes/smoke_install_fixture/episode.json", FileAccess.WRITE)
	if corrupt_cache == null:
		_fail("Could not prepare corrupted cached package fixture.")
		return
	corrupt_cache.store_string("{invalid json")
	corrupt_cache.close()
	var restored_fixture := store.load_installed_episode("smoke_install_fixture")
	if str(restored_fixture.get("status", "")) != "accepted" or FileAccess.file_exists("user://episodes/smoke_install_fixture/episode.json.bak"):
		_fail("Episode cache did not restore a valid backup over a corrupted installed package.")
		return
	DirAccess.remove_absolute(installed_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://episodes/smoke_install_fixture/episode.json.tmp"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://episodes/smoke_install_fixture"))
	print("EPISODE_PACKAGE_INSTALL_CACHE_AND_CHECKSUM_OK")
	var package_release_manifest := {
		"manifest_version": 1,
		"episodes": [
			{"id": "episode_released", "version": "1.2.0", "released": true, "schema_version": 1, "package": "episodes/episode_released.json", "checksum": "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa", "minimum_engine_version": "1.0.0"},
			{"id": "episode_draft", "version": "1.0.0", "released": false, "schema_version": 1, "package": "episodes/episode_draft.json", "checksum": "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb", "minimum_engine_version": "1.0.0"},
			{"id": "episode_future", "version": "1.0.0", "released": true, "schema_version": 1, "package": "episodes/episode_future.json", "checksum": "cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc", "minimum_engine_version": "2.0.0"}
		]
	}
	var catalogue := store.get_released_catalogue(package_release_manifest, "1.4.0")
	if str(catalogue.get("status", "")) != "accepted" or int(catalogue.get("count", 0)) != 1 or str(catalogue.get("episodes", [])[0].get("id", "")) != "episode_released":
		_fail("Release catalogue did not filter unpublished or engine-incompatible episodes.")
		return
	var invalid_manifest := package_release_manifest.duplicate(true)
	invalid_manifest["episodes"][0]["checksum"] = "not-a-checksum"
	if bool(store.validator.validate_manifest(invalid_manifest).get("ok", true)):
		_fail("Release manifest accepted a malformed package checksum.")
		return
	invalid_manifest = package_release_manifest.duplicate(true)
	invalid_manifest["episodes"][0]["package"] = "../private/episode.json"
	if bool(store.validator.validate_manifest(invalid_manifest).get("ok", true)):
		_fail("Release manifest accepted a path traversal package reference.")
		return
	for unsafe_package_path in ["episodes/episode.json?redirect=https://evil.invalid", "episodes/episode.json#fragment", "episodes/%2e%2e/private.json", "episodes\\\\private.json", "episodes/episode.json:alternate"]:
		invalid_manifest = package_release_manifest.duplicate(true)
		invalid_manifest["episodes"][0]["package"] = unsafe_package_path
		if bool(store.validator.validate_manifest(invalid_manifest).get("ok", true)):
			_fail("Release manifest accepted an unsafe package URL/path: " + unsafe_package_path)
			return
	invalid_manifest = package_release_manifest.duplicate(true)
	invalid_manifest["episodes"][0]["package"] = "episodes/episode.json"
	if not bool(store.validator.validate_manifest(invalid_manifest).get("ok", false)):
		_fail("Release manifest rejected a valid JSON package path.")
		return
	print("RELEASE_CATALOGUE_COMPATIBILITY_AND_MANIFEST_SECURITY_OK")
	var validator := NightwireEpisodeValidator.new()
	var invalid_episode := episode.duplicate(true)
	invalid_episode["schema_version"] = 99
	if bool(validator.validate_episode(invalid_episode).get("ok", true)):
		_fail("Unsupported episode schema version must be rejected")
		return
	invalid_episode = episode.duplicate(true)
	var hacker_profile: Dictionary = invalid_episode.get("npc_profiles", [])[0]
	var hacker_id := str(hacker_profile.get("id", ""))
	var hacker_chat_id := str(hacker_profile.get("conversation_id", ""))
	for conversation_value in invalid_episode.get("conversations", []):
		if conversation_value is Dictionary and str(conversation_value.get("id", "")) == hacker_chat_id:
			conversation_value["participants"].erase(hacker_id)
	if bool(validator.validate_episode(invalid_episode).get("ok", true)):
		_fail("Hacker profile must be a participant in its configured delivery conversation.")
		return
	invalid_episode = episode.duplicate(true)
	invalid_episode["scripts"] = ["res://bad.gd"]
	if bool(validator.validate_episode(invalid_episode).get("ok", true)):
		_fail("Executable episode content must be rejected")
		return
	invalid_episode = episode.duplicate(true)
	invalid_episode["characters"][0]["metadata"] = {"nested": [{"script": "res://nested_payload.gd"}]}
	if bool(validator.validate_episode(invalid_episode).get("ok", true)):
		_fail("Nested executable episode content must be rejected at every depth.")
		return
	invalid_episode = episode.duplicate(true)
	var test_prompts: Array = invalid_episode["conversations"][0]["choice_prompts"]
	var test_choices: Array = test_prompts[0]["choices"]
	test_choices.append({"id": "bad_premium", "text": "Take the shortcut", "cost_type": "premium", "currency_id": "gems", "price": 0})
	test_prompts[0]["choices"] = test_choices
	invalid_episode["conversations"][0]["choice_prompts"] = test_prompts
	if bool(validator.validate_episode(invalid_episode).get("ok", true)):
		_fail("Premium choices with a zero price must be rejected by episode validation.")
		return
	for invalid_price in [INF, 1.5, 2147483648.0]:
		invalid_episode = episode.duplicate(true)
		var invalid_price_prompts: Array = invalid_episode["conversations"][0]["choice_prompts"]
		var invalid_price_choices: Array = invalid_price_prompts[0]["choices"]
		invalid_price_choices.append({"id": "invalid_price", "text": "Invalid price", "cost_type": "premium", "currency_id": "gems", "price": invalid_price})
		invalid_price_prompts[0]["choices"] = invalid_price_choices
		invalid_episode["conversations"][0]["choice_prompts"] = invalid_price_prompts
		if bool(validator.validate_episode(invalid_episode).get("ok", true)):
			_fail("Premium choices must reject non-finite, fractional, or out-of-range currency prices.")
			return
	invalid_episode = episode.duplicate(true)
	test_prompts = invalid_episode["conversations"][0]["choice_prompts"]
	test_choices = test_prompts[0]["choices"]
	test_choices.append({"id": "valid_premium", "text": "Take the shortcut", "cost_type": "premium", "currency_id": "gems", "price": 10})
	test_prompts[0]["choices"] = test_choices
	invalid_episode["conversations"][0]["choice_prompts"] = test_prompts
	if not bool(validator.validate_episode(invalid_episode).get("ok", false)):
		_fail("A correctly configured premium choice was rejected.")
		return
	invalid_episode = episode.duplicate(true)
	invalid_episode["typing_capabilities"] = {"unknown_character": true}
	if bool(validator.validate_episode(invalid_episode).get("ok", true)):
		_fail("Typing capabilities must reject undeclared characters.")
		return
	invalid_episode = episode.duplicate(true)
	invalid_episode["typing_capabilities"] = {"mara": {"missing_conversation": true}}
	if bool(validator.validate_episode(invalid_episode).get("ok", true)):
		_fail("Conversation-scoped typing capabilities must reject undeclared conversations.")
		return
	invalid_episode = episode.duplicate(true)
	invalid_episode["typing_capabilities"] = {"mara": {"intro_chat": "yes"}}
	if bool(validator.validate_episode(invalid_episode).get("ok", true)):
		_fail("Conversation-scoped typing permissions must be boolean.")
		return

	invalid_episode = episode.duplicate(true)
	invalid_episode["conversations"][0]["participants"].append("missing_character")
	if bool(validator.validate_episode(invalid_episode).get("ok", true)):
		_fail("Conversation participants must reference declared characters or the player.")
		return
	invalid_episode = episode.duplicate(true)
	invalid_episode["conversations"][0]["messages"][0]["sender_id"] = "unknown_sender"
	if bool(validator.validate_episode(invalid_episode).get("ok", true)):
		_fail("Message senders must be participants in their conversation.")
		return
	invalid_episode = episode.duplicate(true)
	invalid_episode["conversations"][0]["choice_prompts"][0]["choices"][0]["outcome_event_id"] = "missing_event"
	if bool(validator.validate_episode(invalid_episode).get("ok", true)):
		_fail("Choice outcomes must reference declared episode events.")
		return
	invalid_episode = episode.duplicate(true)
	invalid_episode["call_contacts"][0]["character_id"] = "missing_character"
	if bool(validator.validate_episode(invalid_episode).get("ok", true)):
		_fail("Call contacts must reference declared characters.")
		return
	invalid_episode = episode.duplicate(true)
	invalid_episode["transfer_events"][0]["file_id"] = "missing_file"
	if bool(validator.validate_episode(invalid_episode).get("ok", true)):
		_fail("File transfer events must reference declared files.")
		return
	invalid_episode = episode.duplicate(true)
	invalid_episode["transfer_events"][0]["conversation_id"] = "missing_chat"
	if bool(validator.validate_episode(invalid_episode).get("ok", true)):
		_fail("File transfer events must reference declared conversations.")
		return
	invalid_episode = episode.duplicate(true)
	invalid_episode["npc_profiles"][0]["access"]["conversation_ids"] = ["missing_chat"]
	if bool(validator.validate_episode(invalid_episode).get("ok", true)):
		_fail("NPC access lists must reference declared conversations, characters, and files.")
		return
	invalid_episode = episode.duplicate(true)
	invalid_episode["events"][0]["effects"][2]["notification"]["conversation_id"] = "missing_chat"
	if bool(validator.validate_episode(invalid_episode).get("ok", true)):
		_fail("Notification navigation targets must reference declared conversations.")
		return
	print("EPISODE_CROSS_REFERENCE_VALIDATION_OK")
	var manifest_result := validator.validate_manifest({
		"manifest_version": 1,
		"episodes": [{"id": "episode_smoke", "version": "1.0.0", "released": true, "schema_version": 1, "package": "episodes/episode_smoke/episode.json", "checksum": "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa", "minimum_engine_version": "1.0.0"}]
	})
	if not bool(manifest_result.get("ok", false)):
		_fail("Valid release manifest was rejected")
		return
	print("EPISODE_PACKAGE_VALIDATION_OK")

	var state := NightwirePlayerState.new()
	if str(state.set_display_name("  Nahiyan  ").get("status", "")) != "accepted" or str(state.get_value("display_name", "")) != "Nahiyan":
		_fail("Player display-name normalization failed")
		return
	if str(state.set_display_name("   ").get("status", "")) != "rejected":
		_fail("Empty player display names must be rejected")
		return
	state.add_currency("gems", 4)
	if str(state.try_spend_currency("gems", 5).get("code", "")) != "insufficient_balance":
		_fail("Currency service did not reject an insufficient balance")
		return
	if not state.grant_item("avatar_01").get("data", {}).get("owned", false) or not state.owns_item("avatar_01"):
		_fail("Player inventory ownership did not persist in state")
		return
	if not state.record_choice("episode_smoke", "intro_chat", "intro_prompt", "say_hello") or state.record_choice("episode_smoke", "intro_chat", "intro_prompt", "say_hello"):
		_fail("Stable choice IDs must be recorded exactly once")
		return
	print("PLAYER_STATE_AND_IDEMPOTENCY_OK")

	var evaluator := NightwireConditionEvaluator.new()
	var condition_context := {
		"player_state": state.snapshot(),
		"episode_state": {"variables": {"chapter": 2}, "features": {"map": "unlocked"}},
		"conversation_ids": ["intro_chat"]
	}
	var compound_condition := {
		"all": [
			{"op": "currency_at_least", "currency_id": "gems", "amount": 4},
			{"op": "item_owned", "item_id": "avatar_01"},
			{"op": "variable_equals", "id": "chapter", "value": 2},
			{"op": "feature_state_is", "feature_id": "map", "state": "unlocked"},
			{"op": "conversation_available", "conversation_id": "intro_chat"}
		]
	}
	if not evaluator.evaluate(compound_condition, condition_context) or evaluator.evaluate({"op": "unknown_operator"}, condition_context):
		_fail("Condition evaluator accepted/rejected the wrong expression")
		return
	var malformed_condition_context := {
		"player_state": {"currencies": "not-an-object", "inventory": {"owned_item_ids": "not-an-array"}},
		"episode_state": {"progress": {"clue_progress": "999"}, "completed_events": "not-an-array"},
		"conversation_ids": "not-an-array"
	}
	var malformed_conditions := [
		{"op": "currency_at_least", "currency_id": "gems", "amount": 0},
		{"op": "item_owned", "item_id": "avatar_01"},
		{"op": "progress_at_least", "progress_id": "clue_progress", "value": 1},
		{"op": "conversation_available", "conversation_id": "intro_chat"},
		{"op": "event_completed", "event_id": "event_one"},
		{"not": {"op": "unknown_operator"}}
	]
	for malformed_condition in malformed_conditions:
		if evaluator.evaluate(malformed_condition, malformed_condition_context):
			_fail("Malformed condition data must fail closed: " + str(malformed_condition))
			return
	var fractional_balance_context := {"player_state": {"currencies": {"gems": 3.5}}}
	if evaluator.evaluate({"op": "currency_at_least", "currency_id": "gems", "amount": 3.75}, fractional_balance_context):
		_fail("Currency conditions must compare numeric values without truncating balances.")
		return
	var invalid_numeric_conditions := [
		{"op": "currency_at_least", "currency_id": "gems", "amount": "4"},
		{"op": "progress_at_least", "progress_id": "clue_progress", "value": INF},
		{"op": "progress_at_least", "progress_id": "clue_progress", "value": "1"}
	]
	for invalid_condition in invalid_numeric_conditions:
		if evaluator.evaluate(invalid_condition, condition_context):
			_fail("Condition evaluator must reject coerced or non-finite numeric operands.")
			return
	print("CONDITION_EVALUATOR_OK")

	var runtime := NightwireEpisodeRuntime.new()
	root.add_child(runtime)
	var activation := runtime.activate_episode(episode)
	if str(activation.get("status", "")) != "accepted" or str(runtime.active_episode_id) != "episode_smoke":
		_fail("Runtime did not activate a validated episode")
		return
	var open_result := runtime.open_conversation("intro_chat")
	if str(open_result.get("status", "")) != "accepted":
		_fail("Runtime did not open an episode conversation")
		return
	var notification_events: Array[Dictionary] = []
	var call_events: Array[Dictionary] = []
	runtime.notification_requested.connect(func(data: Dictionary): notification_events.append(data))
	runtime.call_requested.connect(func(data: Dictionary): call_events.append(data))

	var name_command := {"command_id": "name-001", "command_type": "profile.name.set", "payload": {"display_name": "Mara's Investigator"}}
	if str(runtime.submit_command(name_command).get("status", "")) != "accepted":
		_fail("Runtime did not accept player display-name command")
		return
	var duplicate_name := name_command.duplicate(true)
	duplicate_name["payload"]["display_name"] = "Changed by duplicate"
	if not bool(runtime.submit_command(duplicate_name).get("duplicate", false)) or str(runtime.player_state.get_value("display_name", "")) != "Mara's Investigator":
		_fail("Duplicate command ID was not idempotent")
		return
	var preference_result := runtime.submit_command({"command_id": "pref-001", "command_type": "preference.set", "payload": {"key": "subtitles", "value": true}})
	if str(preference_result.get("status", "")) != "accepted":
		_fail("Player preference command failed")
		return

	var message_command := {"command_id": "message-001", "command_type": "message.send", "payload": {"conversation_id": "intro_chat", "text": "I am here."}}
	if str(runtime.submit_command(message_command).get("status", "")) != "accepted":
		_fail("Message command did not enqueue a player message")
		return
	var message_overrides: Dictionary = runtime.runtime_state.get("conversation_overrides", {})
	var message_state: Dictionary = message_overrides.get("intro_chat", {})
	if (message_state.get("messages", []) as Array).size() != 1:
		_fail("Message command wrote an unexpected number of messages")
		return
	runtime.submit_command(message_command)
	if (runtime.runtime_state.get("conversation_overrides", {}).get("intro_chat", {}).get("messages", []) as Array).size() != 1:
		_fail("Duplicate message command created a duplicate message")
		return

	var active_conversation_before_choice := runtime.active_conversation_id
	var gems_before_inactive_choice := runtime.player_state.get_currency("gems")
	runtime.active_conversation_id = "closed_chat"
	var inactive_conversation_choice := runtime.submit_command({
		"command_id": "choice-inactive-conversation",
		"command_type": "choice.submit",
		"payload": {"conversation_id": "intro_chat", "prompt_id": "intro_prompt", "choice_id": "say_hello"}
	})
	runtime.active_conversation_id = active_conversation_before_choice
	if str(inactive_conversation_choice.get("code", "")) != "conversation_unavailable" or runtime.player_state.has_episode_choice("episode_smoke", "intro_chat", "intro_prompt", "say_hello") or runtime.player_state.get_currency("gems") != gems_before_inactive_choice:
		_fail("A choice from a conversation that is not open must be rejected without applying story or currency changes.")
		return

	var choice_result := runtime.submit_command({
		"command_id": "choice-001",
		"command_type": "choice.submit",
		"payload": {"conversation_id": "intro_chat", "prompt_id": "intro_prompt", "choice_id": "say_hello"}
	})
	if str(choice_result.get("status", "")) != "accepted":
		_fail("Free episode choice was not accepted")
		return
	if not bool(runtime.runtime_state.get("flags", {}).get("met_mara", false)) or runtime.player_state.get_currency("coins") != 2 or notification_events.size() != 1:
		_fail("Choice outcome event did not apply its declarative effects")
		return
	var duplicate_choice := runtime.submit_command({
		"command_id": "choice-002",
		"command_type": "choice.submit",
		"payload": {"conversation_id": "intro_chat", "prompt_id": "intro_prompt", "choice_id": "say_hello"}
	})
	if str(duplicate_choice.get("code", "")) != "duplicate_choice":
		_fail("Previously selected choice was not rejected")
		return
	var locked_choice := runtime.submit_command({
		"command_id": "choice-003",
		"command_type": "choice.submit",
		"payload": {"conversation_id": "intro_chat", "prompt_id": "intro_prompt", "choice_id": "locked_answer"}
	})
	if str(locked_choice.get("code", "")) != "condition_not_met":
		_fail("Choice with unmet condition was not rejected")
		return
	var alternate_prompts: Array = runtime.active_episode.get("conversations", [])[0].get("choice_prompts", [])
	var alternate_choices: Array = alternate_prompts[0].get("choices", [])
	alternate_choices.append({"id": "alternate_answer", "text": "Ask another question", "cost_type": "free", "condition": true})
	alternate_prompts[0]["choices"] = alternate_choices
	var alternate_conversations: Array = runtime.active_episode.get("conversations", [])
	alternate_conversations[0]["choice_prompts"] = alternate_prompts
	runtime.active_episode["conversations"] = alternate_conversations
	var second_prompt_selection := runtime.submit_command({
		"command_id": "choice-second-selection",
		"command_type": "choice.submit",
		"payload": {"conversation_id": "intro_chat", "prompt_id": "intro_prompt", "choice_id": "alternate_answer"}
	})
	if str(second_prompt_selection.get("code", "")) != "prompt_already_answered":
		_fail("A prompt must not accept a second, different choice after one has been committed.")
		return
	var premium_prompts: Array = runtime.active_episode.get("conversations", [])[0].get("choice_prompts", [])
	premium_prompts.append({
		"id": "premium_prompt",
		"choices": [
			{"id": "premium_shortcut", "text": "Take the shortcut", "cost_type": "premium", "currency_id": "gems", "price": 10, "condition": true, "outcome_event_id": "premium_choice_outcome"},
			{"id": "broken_branch", "text": "Broken branch", "cost_type": "premium", "currency_id": "gems", "price": 4, "condition": true, "outcome_event_id": "missing_outcome_event"}
		]
	})
	var premium_outcome_event := {
		"id": "premium_choice_outcome",
		"condition": true,
		"effects": [
			{"type": "set_flag", "flag_id": "premium_outcome_committed", "value": true},
			{"type": "append_message", "conversation_id": "intro_chat", "message": {"id": "premium_outcome_message", "sender_id": "mara", "text": "The shortcut is open."}},
			{"type": "show_notification", "notification": {"title": "Route unlocked", "body": "Premium choice committed."}}
		]
	}
	var premium_events: Array = runtime.active_episode.get("events", [])
	premium_events.append(premium_outcome_event)
	runtime.active_episode["events"] = premium_events
	var premium_conversations: Array = runtime.active_episode.get("conversations", [])
	premium_conversations[0]["choice_prompts"] = premium_prompts
	runtime.active_episode["conversations"] = premium_conversations
	var advanced_prompt_view := runtime.open_conversation("intro_chat")
	if str(advanced_prompt_view.get("choice_prompt_id", "")) != "premium_prompt":
		_fail("Opening a conversation must advance past completed prompts to the next unanswered prompt.")
		return
	var poor_premium_choice := runtime.submit_command({
		"command_id": "choice-premium-poor",
		"command_type": "choice.submit",
		"payload": {"conversation_id": "intro_chat", "prompt_id": "premium_prompt", "choice_id": "premium_shortcut"}
	})
	if str(poor_premium_choice.get("code", "")) != "insufficient_balance":
		_fail("Premium choice must reject insufficient currency before purchase.")
		return
	runtime.player_state.add_currency("gems", 12)
	var gems_before_premium := runtime.player_state.get_currency("gems")
	var premium_notifications: Array = []
	runtime.notification_requested.connect(func(data: Dictionary): premium_notifications.append(data))
	var premium_messages_before: int = (runtime.runtime_state.get("conversation_overrides", {}).get("intro_chat", {}).get("messages", []) as Array).size()
	var premium_blocked_path := "user://engine_smoke/premium_blocked_save"
	var premium_blocked_absolute := ProjectSettings.globalize_path(premium_blocked_path)
	var premium_blocked_error := DirAccess.make_dir_recursive_absolute(premium_blocked_absolute)
	if premium_blocked_error != OK and premium_blocked_error != ERR_ALREADY_EXISTS:
		_fail("Could not prepare the premium-choice save failure fixture.")
		return
	runtime.player_save_path = premium_blocked_path
	var premium_purchase_command := {
		"command_id": "choice-premium-purchase",
		"command_type": "choice.submit",
		"payload": {"conversation_id": "intro_chat", "prompt_id": "premium_prompt", "choice_id": "premium_shortcut"}
	}
	var failed_premium_purchase := runtime.submit_command(premium_purchase_command)
	var premium_messages_after_failure: int = (runtime.runtime_state.get("conversation_overrides", {}).get("intro_chat", {}).get("messages", []) as Array).size()
	if str(failed_premium_purchase.get("code", "")) != "persistence_failed" or runtime.player_state.get_currency("gems") != gems_before_premium or runtime.player_state.has_episode_choice("episode_smoke", "intro_chat", "premium_prompt", "premium_shortcut") or bool(runtime.runtime_state.get("flags", {}).get("premium_outcome_committed", false)) or premium_messages_after_failure != premium_messages_before or not premium_notifications.is_empty():
		_fail("A premium choice save failure did not roll back its cost, branch, messages, choice history and notification.")
		return
	runtime.player_save_path = "user://saves/player_state.json"
	var purchased_premium_choice := runtime.submit_command(premium_purchase_command)
	var premium_messages_after_success: int = (runtime.runtime_state.get("conversation_overrides", {}).get("intro_chat", {}).get("messages", []) as Array).size()
	if str(purchased_premium_choice.get("status", "")) != "accepted" or runtime.player_state.get_currency("gems") != gems_before_premium - 10 or not runtime.player_state.has_episode_choice("episode_smoke", "intro_chat", "premium_prompt", "premium_shortcut") or not bool(runtime.runtime_state.get("flags", {}).get("premium_outcome_committed", false)) or premium_messages_after_success != premium_messages_before + 2 or premium_notifications.size() != 1:
		_fail("A valid premium choice must atomically spend gems, commit its branch/messages/choice and emit its notification once.")
		return
	var duplicate_premium_purchase := runtime.submit_command({
		"command_id": "choice-premium-purchase-duplicate",
		"command_type": "choice.submit",
		"payload": {"conversation_id": "intro_chat", "prompt_id": "premium_prompt", "choice_id": "premium_shortcut"}
	})
	if str(duplicate_premium_purchase.get("code", "")) != "duplicate_choice" or runtime.player_state.get_currency("gems") != gems_before_premium - 10 or premium_notifications.size() != 1:
		_fail("A repeated premium choice must be rejected as a duplicate without charging currency twice.")
		return
	# A broken outcome reference must reject the choice before recording it.
	var runtime_conversations: Array = runtime.active_episode.get("conversations", [])
	var runtime_prompts: Array = runtime_conversations[0].get("choice_prompts", [])
	var gems_before_broken_choice := runtime.player_state.get_currency("gems")
	var messages_before_broken_choice: int = (runtime.runtime_state.get("conversation_overrides", {}).get("intro_chat", {}).get("messages", []) as Array).size()
	var broken_choice := runtime.submit_command({
		"command_id": "choice-broken-001",
		"command_type": "choice.submit",
		"payload": {"conversation_id": "intro_chat", "prompt_id": "premium_prompt", "choice_id": "broken_branch"}
	})
	var messages_after_broken_choice: int = (runtime.runtime_state.get("conversation_overrides", {}).get("intro_chat", {}).get("messages", []) as Array).size()
	if str(broken_choice.get("status", "")) != "rejected" or runtime.player_state.has_episode_choice("episode_smoke", "intro_chat", "premium_prompt", "broken_branch") or messages_after_broken_choice != messages_before_broken_choice or runtime.player_state.get_currency("gems") != gems_before_broken_choice:
		_fail("A choice with a failed outcome must not partially commit its choice or player message")
		return
	var variables_before_invalid_batch: Dictionary = runtime.runtime_state.get("variables", {}).duplicate(true)
	var invalid_batch := runtime.effect_executor.apply_all([
		{"type": "set_variable", "variable_id": "must_not_commit", "value": true},
		{"type": "append_message", "conversation_id": "missing_chat", "message": {"text": "This must never appear."}}
	], runtime)
	if str(invalid_batch.get("status", "")) != "rejected" or runtime.runtime_state.get("variables", {}).has("must_not_commit") or runtime.runtime_state.get("variables", {}) != variables_before_invalid_batch:
		_fail("Effect batch preflight allowed an earlier mutation before a later invalid target.")
		return
	var unknown_effect_batch := runtime.effect_executor.apply_all([
		{"type": "set_variable", "variable_id": "unknown_must_not_commit", "value": true},
		{"type": "not_an_effect"}
	], runtime)
	if str(unknown_effect_batch.get("status", "")) != "rejected" or runtime.runtime_state.get("variables", {}).has("unknown_must_not_commit"):
		_fail("Unknown trailing effect partially committed an event batch.")
		return
	var broken_event: Dictionary = {
		"id": "broken_effect_batch",
		"trigger": "manual",
		"effects": [
			{"type": "set_variable", "variable_id": "event_must_not_commit", "value": true},
			{"type": "append_message", "conversation_id": "missing_chat", "message": {"text": "This must never appear."}}
		]
	}
	var events_before_broken_batch: Array = runtime.active_episode.get("events", []).duplicate(true)
	var test_events: Array = runtime.active_episode.get("events", [])
	test_events.append(broken_event)
	runtime.active_episode["events"] = test_events
	var broken_event_result := runtime.dispatch_event("broken_effect_batch")
	if str(broken_event_result.get("status", "")) != "rejected" or runtime.runtime_state.get("variables", {}).has("event_must_not_commit") or runtime.player_state.has_episode_event("episode_smoke", "broken_effect_batch"):
		_fail("Rejected event batch mutated state or was incorrectly marked complete.")
		return
	runtime.active_episode["events"] = events_before_broken_batch
	print("EVENT_EFFECT_BATCH_PREFLIGHT_ATOMICITY_OK")
	print("RUNTIME_COMMANDS_AND_CHOICE_BRANCHING_OK")

	var reward_result := runtime.submit_command({"command_id": "reward-001", "command_type": "reward.claim", "payload": {"reward_id": "first_clue_reward"}})
	if str(reward_result.get("status", "")) != "accepted" or runtime.player_state.get_currency("coins") != 7:
		_fail("Eligible reward did not apply its configured currency payload")
		return
	var duplicate_reward := runtime.submit_command({"command_id": "reward-duplicate-001", "command_type": "reward.claim", "payload": {"reward_id": "first_clue_reward"}})
	if str(duplicate_reward.get("code", "")) != "reward_already_claimed" or runtime.player_state.get_currency("coins") != 7:
		_fail("Reward claim must be idempotent and never grant currency twice")
		return
	# Invalid trailing item data must not leave earlier currency grants applied.
	var rewards_for_validation: Array = runtime.active_episode.get("rewards", [])
	rewards_for_validation.append({
		"id": "malformed_reward", "claimable": true, "condition": true,
		"payload": {"currencies": {"coins": 99}, "items": ["valid_item", 42], "progress": {}}
	})
	runtime.active_episode["rewards"] = rewards_for_validation
	var malformed_reward := runtime.submit_command({"command_id": "reward-malformed-001", "command_type": "reward.claim", "payload": {"reward_id": "malformed_reward"}})
	if str(malformed_reward.get("status", "")) != "rejected" or runtime.player_state.get_currency("coins") != 7 or runtime.player_state.owns_item("valid_item") or runtime.player_state.has_episode_event("episode_smoke", "reward:malformed_reward"):
		_fail("Malformed reward payload partially mutated player state")
		return
	rewards_for_validation.append({
		"id": "fractional_currency_reward", "claimable": true, "condition": true,
		"payload": {"currencies": {"coins": 1.5}, "items": [], "progress": {}}
	})
	runtime.active_episode["rewards"] = rewards_for_validation
	var fractional_reward := runtime.submit_command({"command_id": "reward-fractional-001", "command_type": "reward.claim", "payload": {"reward_id": "fractional_currency_reward"}})
	if str(fractional_reward.get("status", "")) != "rejected" or runtime.player_state.get_currency("coins") != 7 or runtime.player_state.has_episode_event("episode_smoke", "reward:fractional_currency_reward"):
		_fail("Fractional currency reward must be rejected without changing the balance.")
		return
	var capped_player_state := NightwirePlayerState.new({"currencies": {"coins": 2147483640}})
	var overflow_currency_result := capped_player_state.add_currency("coins", 10)
	if str(overflow_currency_result.get("code", "")) != "currency_limit_exceeded" or capped_player_state.get_currency("coins") != 2147483640:
		_fail("Direct currency additions must reject balances beyond the supported range.")
		return
	var overflow_reward_payload := {"currencies": {"coins": 10}, "items": ["must_not_grant"], "progress": {}}
	var overflow_reward_validation: Dictionary = runtime.progression_system.call("_validate_payload", overflow_reward_payload, capped_player_state)
	if str(overflow_reward_validation.get("status", "")) != "rejected" or capped_player_state.get_currency("coins") != 2147483640 or capped_player_state.owns_item("must_not_grant"):
		_fail("Reward preflight must reject currency overflow before applying any reward fields.")
		return
	var currency_before_invalid_effect := runtime.player_state.get_currency("coins")
	var invalid_currency_effect := runtime._validate_effect_internal({"type": "add_currency", "currency_id": "coins", "amount": 1.5})
	if str(invalid_currency_effect.get("status", "")) != "rejected" or runtime.player_state.get_currency("coins") != currency_before_invalid_effect:
		_fail("Fractional episode currency effects must be rejected before state mutation.")
		return
	var invalid_currency_type := runtime._validate_effect_internal({"type": "add_currency", "currency_id": "coins", "amount": "5"})
	if str(invalid_currency_type.get("status", "")) != "rejected":
		_fail("String currency amounts must be rejected instead of silently coerced.")
		return
	var invalid_progress_type := runtime._validate_effect_internal({"type": "set_progress", "progress_id": "clue_progress", "value": "5"})
	var invalid_progress_infinite := runtime._validate_effect_internal({"type": "set_progress", "progress_id": "clue_progress", "value": INF})
	if str(invalid_progress_type.get("status", "")) != "rejected" or str(invalid_progress_infinite.get("status", "")) != "rejected":
		_fail("Episode progress effects must reject strings and non-finite numbers.")
		return
	if str(runtime.player_state.set_episode_progress_value("episode_smoke", "invalid_progress", INF).get("status", "")) != "rejected":
		_fail("Player state must reject non-finite episode progress values.")
		return
	var invalid_reward_progress: Dictionary = runtime.progression_system.call("_validate_payload", {"currencies": {}, "items": [], "progress": {"clue_progress": INF}})
	if str(invalid_reward_progress.get("status", "")) != "rejected":
		_fail("Reward payload validation must reject non-finite progress values.")
		return
	var invalid_reward_currency: Dictionary = runtime.progression_system.call("_validate_payload", {"currencies": {"coins": INF}, "items": [], "progress": {}})
	if str(invalid_reward_currency.get("status", "")) != "rejected":
		_fail("Reward payload validation must reject non-finite currency values.")
		return
	var reset_result := runtime.submit_command({"command_id": "reward-reset-001", "command_type": "reward.reset.request", "payload": {}})
	if str(reset_result.get("status", "")) != "accepted":
		_fail("Episode-authorized daily reward reset was not dispatched")
		return
	var reward_again := runtime.submit_command({"command_id": "reward-again-001", "command_type": "reward.claim", "payload": {"reward_id": "first_clue_reward"}})
	if str(reward_again.get("status", "")) != "accepted" or runtime.player_state.get_currency("coins") != 12:
		_fail("Episode-authorized reset did not clear the reward claim exactly once")
		return
	var map_save := runtime.submit_command({"command_id": "map-save-001", "command_type": "map.place.save", "payload": {"place_id": "old_station", "saved": true}})
	var map_rate := runtime.submit_command({"command_id": "map-rate-001", "command_type": "map.place.rate", "payload": {"place_id": "old_station", "rating": 5}})
	if str(map_save.get("status", "")) != "accepted" or str(map_rate.get("status", "")) != "accepted":
		_fail("Map save/rating commands did not update episode state")
		return
	var saved_map_state: Dictionary = runtime.runtime_state.get("map_state", {})
	if not (saved_map_state.get("saved_places", []) as Array).has("old_station") or int(saved_map_state.get("ratings", {}).get("old_station", 0)) != 5:
		_fail("Map state was not stored under the active episode")
		return
	var call_result := runtime.submit_command({"command_id": "call-001", "command_type": "call.request", "payload": {"contact_id": "mara_call"}})
	if str(call_result.get("status", "")) != "pending" or call_events.size() != 1 or str(runtime.call_system.active_call.get("state", "")) != "outgoing_ringing":
		_fail("Episode-authorized player-to-character call request did not enter the outgoing state")
		return
	var hangup_result := runtime.submit_command({"command_id": "call-hangup-001", "command_type": "call.hangup", "payload": {}})
	if str(hangup_result.get("status", "")) != "accepted" or str(runtime.call_system.active_call.get("state", "")) != "ended":
		_fail("Call manager did not end an active outgoing call")
		return
	var incoming_result := runtime.call_system.receive_incoming({"direction": "character_to_player", "number": "+100000000", "ring_timeout_seconds": 0.04})
	if str(incoming_result.get("status", "")) != "pending":
		_fail("Call manager did not accept a configured incoming call")
		return
	await create_timer(0.08).timeout
	if str(runtime.call_system.active_call.get("state", "")) != "missed":
		_fail("Incoming call timeout did not transition to missed")
		return
	var accepted_incoming := runtime.call_system.receive_incoming({"direction": "character_to_player", "number": "+100000001"})
	if str(accepted_incoming.get("status", "")) != "pending" or str(runtime.call_system.accept_incoming().get("status", "")) != "accepted":
		_fail("Incoming call could not be accepted through the call state machine")
		return
	if not bool(runtime.runtime_state.get("variables", {}).get("call_accepted", false)):
		_fail("Episode call-accepted trigger did not dispatch its configured event")
		return
	runtime.call_system.hangup()
	var voicemail_start := runtime.call_system.start_outgoing({"direction": "player_to_character", "enabled": true, "available": true, "response_mode": "voicemail", "ring_duration_seconds": 0.12, "voicemail_duration_seconds": 0.12})
	if str(voicemail_start.get("status", "")) != "pending":
		_fail("Call manager did not start the episode-configured voicemail response")
		return
	await create_timer(0.45).timeout
	if str(runtime.call_system.active_call.get("state", "")) != "ended":
		_fail("Voicemail call lifecycle did not finish after its configured duration")
		return
	var preserved_call := runtime.call_system.start_outgoing({"direction": "player_to_character", "enabled": true, "available": true, "response_mode": "unavailable"})
	if str(preserved_call.get("status", "")) != "pending":
		_fail("Call manager did not start a valid baseline call.")
		return
	var preserved_call_id := str(runtime.call_system.active_call.get("call_id", ""))
	var invalid_replacement_call := runtime.call_system.start_outgoing({"direction": "player_to_character", "enabled": true, "available": true, "response_mode": "unsupported"})
	if str(invalid_replacement_call.get("code", "")) != "invalid_response_mode" or str(runtime.call_system.active_call.get("call_id", "")) != preserved_call_id or str(runtime.call_system.active_call.get("state", "")) != "outgoing_ringing":
		_fail("An invalid replacement call must not interrupt an existing valid call.")
		return
	var invalid_incoming_replacement := runtime.call_system.receive_incoming({"direction": "character_to_player", "ring_timeout_seconds": -1.0})
	if str(invalid_incoming_replacement.get("code", "")) != "invalid_call_timing" or str(runtime.call_system.active_call.get("call_id", "")) != preserved_call_id or str(runtime.call_system.active_call.get("state", "")) != "outgoing_ringing":
		_fail("An incoming call with invalid timing must not interrupt an existing valid call.")
		return
	var string_timing_call := runtime.call_system.receive_incoming({"direction": "character_to_player", "ring_timeout_seconds": "5"})
	if str(string_timing_call.get("code", "")) != "invalid_call_timing" or str(runtime.call_system.active_call.get("call_id", "")) != preserved_call_id:
		_fail("String call timing must be rejected without replacing the active call.")
		return
	runtime.call_system.hangup()
	var interruptible_call := runtime.call_system.start_outgoing({"direction": "player_to_character", "enabled": true, "available": true, "response_mode": "voicemail", "ring_duration_seconds": 0.08, "voicemail_duration_seconds": 0.08})
	if str(interruptible_call.get("status", "")) != "pending":
		_fail("Call manager could not start an interruptible episode call.")
		return
	var interrupt_result := runtime.submit_command({"command_id": "call-interrupt-001", "command_type": "call.interrupt", "payload": {"reason": "episode_transition"}})
	if str(interrupt_result.get("status", "")) != "accepted" or str(runtime.call_system.active_call.get("state", "")) != "interrupted" or str(runtime.call_system.active_call.get("interrupt_reason", "")) != "episode_transition":
		_fail("Episode interruption did not preserve the call's terminal state and reason.")
		return
	await create_timer(0.14).timeout
	if str(runtime.call_system.active_call.get("state", "")) != "interrupted":
		_fail("A cancelled call timer changed state after an episode interruption.")
		return
	var replacement_call := runtime.call_system.start_outgoing({"direction": "player_to_character", "enabled": true, "available": true, "response_mode": "unavailable"})
	var replacement_call_id := str(replacement_call.get("operation_id", ""))
	var incoming_replacement := runtime.call_system.receive_incoming({"direction": "character_to_player", "number": "+100000002"})
	if str(incoming_replacement.get("status", "")) != "pending" or str(runtime.call_system.active_call.get("state", "")) != "incoming_ringing" or str(runtime.call_system.active_call.get("call_id", "")) == replacement_call_id:
		_fail("A valid incoming call did not replace the previous outgoing call cleanly.")
		return
	if str(runtime.call_system.active_call.get("state", "")) != "incoming_ringing":
		_fail("Incoming replacement did not remain in the ringing state.")
		return
	runtime.call_system.hangup()
	print("EPISODE_CALL_STATE_MACHINE_OK")
	print("EPISODE_CALL_INTERRUPTION_AND_TIMER_CANCELLATION_OK")

	var transfer_updates: Array[Dictionary] = []
	runtime.file_transfer_updated.connect(func(transfer_id: String, status: String, details: Dictionary): transfer_updates.append({"id": transfer_id, "status": status, "details": details}))
	var transfer_result := runtime.submit_command({"command_id": "transfer-001", "command_type": "file.transfer.request", "payload": {"event_id": "send_field_note", "conversation_id": "intro_chat"}})
	if str(transfer_result.get("status", "")) != "pending":
		_fail("Episode-authorized player file transfer did not enter pending state")
		return
	var cancel_result := runtime.submit_command({"command_id": "transfer-cancel-001", "command_type": "file.transfer.cancel", "payload": {"transfer_id": "transfer-001"}})
	if str(cancel_result.get("status", "")) != "accepted" or str(runtime.player_state.get_file_transfer("transfer-001").get("status", "")) != "cancelled":
		_fail("Player could not cancel their pending file transfer")
		return
	if transfer_updates.size() != 1 or str(transfer_updates[0].get("status", "")) != "cancelled" or not bool(transfer_updates[0].get("details", {}).get("cancelled", false)):
		_fail("Cancelling a transfer did not notify the UI with its terminal state.")
		return
	var cancelled_retry := runtime.file_transfer_system.request_transfer(episode, runtime.player_state, "send_field_note", "intro_chat", "transfer-001", evaluator, {"player_state": runtime.player_state.snapshot(), "episode_state": runtime.runtime_state, "conversation_ids": ["intro_chat"]})
	if str(cancelled_retry.get("status", "")) != "cancelled" or not bool(cancelled_retry.get("duplicate", false)):
		_fail("Retrying a cancelled transfer must preserve its terminal status instead of reporting pending.")
		return
	var second_transfer := runtime.file_transfer_system.request_transfer(episode, runtime.player_state, "send_field_note", "intro_chat", "transfer-002", evaluator, {"player_state": runtime.player_state.snapshot(), "episode_state": runtime.runtime_state, "conversation_ids": ["intro_chat"]})
	if str(second_transfer.get("status", "")) != "pending":
		_fail("File transfer service did not create a second pending operation")
		return
	var delivery_effect: Dictionary = runtime.call("_apply_effect_internal", {"type": "update_file_transfer", "transfer_id": "transfer-002", "status": "delivered", "details": {"delivery_event_id": "delivery_test"}})
	if str(delivery_effect.get("status", "")) != "accepted" or str(runtime.player_state.get_file_transfer("transfer-002").get("status", "")) != "delivered" or transfer_updates.size() != 2 or str(transfer_updates[1].get("status", "")) != "delivered":
		_fail("Episode transfer outcome did not update player state and notify the UI")
		return
	var delivered_retry := runtime.file_transfer_system.request_transfer(episode, runtime.player_state, "send_field_note", "intro_chat", "transfer-002", evaluator, {"player_state": runtime.player_state.snapshot(), "episode_state": runtime.runtime_state, "conversation_ids": ["intro_chat"]})
	if str(delivered_retry.get("status", "")) != "delivered" or not bool(delivered_retry.get("duplicate", false)):
		_fail("Retrying a delivered transfer must preserve its terminal status.")
		return
	var third_transfer := runtime.submit_command({"command_id": "transfer-003", "command_type": "file.transfer.request", "payload": {"event_id": "send_field_note", "conversation_id": "intro_chat"}})
	if str(third_transfer.get("status", "")) != "pending":
		_fail("A new transfer could not be created for retry recovery coverage.")
		return
	var failed_effect: Dictionary = runtime.call("_apply_effect_internal", {"type": "update_file_transfer", "transfer_id": "transfer-003", "status": "failed", "details": {"failure_reason": "temporary_network_error"}})
	if str(failed_effect.get("status", "")) != "accepted":
		_fail("A pending transfer could not enter its failed state.")
		return
	var retry_updates_before := transfer_updates.size()
	var retry_result := runtime.submit_command({"command_id": "transfer-retry-003", "command_type": "file.transfer.retry", "payload": {"transfer_id": "transfer-003"}})
	var retried_transfer := runtime.player_state.get_file_transfer("transfer-003")
	if str(retry_result.get("status", "")) != "accepted" or str(retried_transfer.get("status", "")) != "pending" or int(retried_transfer.get("attempt_count", 0)) != 2 or str(retried_transfer.get("failure_reason", "not-cleared")) != "" or transfer_updates.size() != retry_updates_before + 1:
		_fail("Failed player transfer did not recover to pending with a tracked retry attempt and UI update.")
		return
	var retry_again := runtime.submit_command({"command_id": "transfer-retry-003-again", "command_type": "file.transfer.retry", "payload": {"transfer_id": "transfer-003"}})
	if str(retry_again.get("code", "")) != "transfer_not_retryable":
		_fail("A pending transfer must not be retried a second time concurrently.")
		return
	var cancelled_retry_command := runtime.submit_command({"command_id": "transfer-retry-001", "command_type": "file.transfer.retry", "payload": {"transfer_id": "transfer-001"}})
	if str(cancelled_retry_command.get("code", "")) != "transfer_not_retryable":
		_fail("A cancelled transfer must remain terminal and non-retryable.")
		return
	var illegal_terminal_transition := runtime.player_state.update_file_transfer("transfer-002", "pending")
	if str(illegal_terminal_transition.get("code", "")) != "invalid_transfer_transition":
		_fail("A delivered transfer must not return to pending.")
		return
	var protected_metadata_write := runtime.player_state.update_file_transfer("transfer-003", "failed", {"sender_id": "intruder"})
	if str(protected_metadata_write.get("code", "")) != "invalid_transfer_detail" or str(runtime.player_state.get_file_transfer("transfer-003").get("sender_id", "")) != "player":
		_fail("Transfer status updates must not overwrite protected sender metadata.")
		return
	var invalid_retry_counter := runtime.player_state.update_file_transfer("transfer-003", "failed")
	if str(invalid_retry_counter.get("status", "")) != "accepted":
		_fail("A pending transfer could not transition to failed for retry-limit coverage.")
		return
	var skipped_retry_attempt := runtime.player_state.update_file_transfer("transfer-003", "pending", {"attempt_count": 4})
	if str(skipped_retry_attempt.get("code", "")) != "invalid_transfer_attempt":
		_fail("Transfer retry counters must increment exactly once per retry.")
		return
	print("FILE_TRANSFER_STATE_TRANSITIONS_AND_METADATA_GUARDS_OK")
	print("FILE_TRANSFER_RETRY_AND_RECOVERY_OK")
	print("FILE_TRANSFER_PERMISSION_CANCELLATION_AND_DELIVERY_OK")
	var created_transfers: Array[Dictionary] = []
	runtime.file_transfer_created.connect(func(data: Dictionary): created_transfers.append(data))
	var incoming_file_event := runtime.dispatch_event("mara_sends_file")
	if str(incoming_file_event.get("status", "")) != "accepted" or created_transfers.size() != 1 or str(runtime.player_state.get_file_transfer("mara-note-001").get("direction", "")) != "character_to_player":
		_fail("Episode-authored character-to-player file transfer was not created")
		return
	var incoming_delivery: Dictionary = runtime.call("_apply_effect_internal", {"type": "update_file_transfer", "transfer_id": "mara-note-001", "status": "delivered"})
	if str(incoming_delivery.get("status", "")) != "accepted":
		_fail("Episode-authored incoming transfer could not be marked delivered.")
		return
	var incoming_retry := runtime.file_transfer_system.create_episode_transfer(episode, runtime.player_state, {"event_id": "mara_sends_note", "operation_id": "mara-note-001"}, evaluator, {"player_state": runtime.player_state.snapshot(), "episode_state": runtime.runtime_state, "conversation_ids": ["intro_chat"]})
	if str(incoming_retry.get("status", "")) != "delivered" or not bool(incoming_retry.get("duplicate", false)):
		_fail("Retrying a delivered episode-authored transfer must preserve its terminal status.")
		return
	print("CHARACTER_TO_PLAYER_FILE_TRANSFER_OK")
	print("REWARDS_MAP_CALL_AND_FILE_PERMISSIONS_OK")

	var invalid_schedule_batch := runtime.effect_executor.apply_all([
		{"type": "set_variable", "variable_id": "must_not_schedule", "value": true},
		{"type": "schedule_event", "event_id": "delayed_tip", "delay_seconds": "0.05"}
	], runtime)
	if str(invalid_schedule_batch.get("status", "")) != "rejected" or runtime.runtime_state.get("variables", {}).has("must_not_schedule") or (runtime.runtime_state.get("scheduled_events", {}) as Dictionary).has("delayed_tip"):
		_fail("Invalid scheduled-event timing partially committed an effect batch.")
		return
	if runtime.schedule_event("delayed_tip", -1.0) or (runtime.runtime_state.get("scheduled_events", {}) as Dictionary).has("delayed_tip"):
		_fail("Runtime accepted a negative scheduled-event delay.")
		return

	if not runtime.schedule_event("delayed_tip", 0.05):
		_fail("Runtime did not schedule a valid episode event")
		return
	await create_timer(0.12).timeout
	if not bool(runtime.runtime_state.get("variables", {}).get("tip_received", false)):
		_fail("Scheduled episode event did not dispatch its effect")
		return
	print("EPISODE_EVENT_SCHEDULER_OK")

	if not runtime.schedule_event("rehydrated_tip", 0.05):
		_fail("Runtime did not schedule an event for cancellation testing")
		return
	if not runtime.cancel_event("rehydrated_tip") or (runtime.runtime_state.get("scheduled_events", {}) as Dictionary).has("rehydrated_tip"):
		_fail("Cancelling a scheduled event did not remove its persisted schedule")
		return
	await create_timer(0.08).timeout
	if bool(runtime.runtime_state.get("variables", {}).get("rehydrated_tip", false)):
		_fail("A cancelled delayed event still dispatched")
		return
	print("EPISODE_EVENT_CANCELLATION_OK")

	var persisted_episode_state: Dictionary = runtime.player_state.get_episode_progress("episode_smoke")
	if not bool(persisted_episode_state.get("flags", {}).get("met_mara", false)) or not bool(persisted_episode_state.get("variables", {}).get("tip_received", false)) or not (persisted_episode_state.get("completed_events", []) as Array).has("player_greeted"):
		_fail("Episode-specific flags, variables and event completion were not persisted")
		return
	if not runtime.schedule_event("rehydrated_tip", 0.15):
		_fail("Runtime did not persist a delayed event for restoration")
		return
	var saved_before_restart: Dictionary = runtime.player_state.snapshot()
	runtime.deactivate_episode()
	var second_runtime := NightwireEpisodeRuntime.new()
	root.add_child(second_runtime)
	second_runtime.player_state.reset(saved_before_restart)
	if str(second_runtime.activate_episode(episode).get("status", "")) != "accepted":
		_fail("A second runtime could not restore the same episode progress")
		return
	if not second_runtime.player_state.has_episode_event("episode_smoke", "player_greeted") or not bool(second_runtime.runtime_state.get("flags", {}).get("met_mara", false)):
		_fail("Episode progress did not survive runtime recreation")
		return
	var restored_messages: Array = second_runtime.runtime_state.get("conversation_overrides", {}).get("intro_chat", {}).get("messages", [])
	if restored_messages.is_empty() or str(restored_messages[0].get("text", "")) != "I am here.":
		_fail("Conversation messages did not survive runtime recreation.")
		return
	await create_timer(0.22).timeout
	if not bool(second_runtime.runtime_state.get("variables", {}).get("rehydrated_tip", false)):
		_fail("Scheduled episode event did not resume after runtime recreation")
		return
	var other_episode := episode.duplicate(true)
	other_episode["id"] = "episode_other"
	second_runtime.deactivate_episode()
	if str(second_runtime.activate_episode(other_episode).get("status", "")) != "accepted" or bool(second_runtime.runtime_state.get("flags", {}).get("met_mara", false)):
		_fail("Progress from one episode leaked into another episode")
		return
	runtime.player_state.reset(second_runtime.player_state.snapshot())
	second_runtime.free()

	var save_service := NightwireSaveService.new()
	var save_path := "user://engine_smoke/player_state.json"
	var save_result := save_service.save_player_state(runtime.player_state, save_path)
	if str(save_result.get("status", "")) != "accepted":
		_fail("Player state save failed")
		return
	var restored_state := NightwirePlayerState.new()
	var load_result := save_service.load_player_state(restored_state, save_path)
	if str(load_result.get("status", "")) != "accepted" or str(restored_state.get_value("display_name", "")) != "Mara's Investigator" or restored_state.get_currency("coins") != 12 or not bool(restored_state.get_episode_progress("episode_smoke").get("flags", {}).get("met_mara", false)):
		_fail("Saved player state did not restore the expected identity/economy")
		return
	print("PLAYER_SAVE_LOAD_OK")

	var empty_slot := save_service.get_slot_info(1)
	if str(empty_slot.get("status", "")) != "empty":
		_fail("Unused save slot must be reported as empty.")
		return
	var invalid_slot := save_service.save_slot(runtime.player_state, 4, "episode_smoke")
	if str(invalid_slot.get("code", "")) != "invalid_slot":
		_fail("Save service accepted an out-of-range slot.")
		return
	var slot_saved := save_service.save_slot(runtime.player_state, 2, "episode_smoke")
	var slot_loaded := save_service.load_slot(2)
	if str(slot_saved.get("status", "")) != "accepted" or str(slot_loaded.get("status", "")) != "accepted" or str(slot_loaded.get("episode_id", "")) != "episode_smoke" or str(slot_loaded.get("player_state", {}).get("display_name", "")) != "Mara's Investigator" or not bool(slot_loaded.get("player_state", {}).get("episode_progress", {}).get("episode_smoke", {}).get("flags", {}).get("met_mara", false)):
		_fail("Save slot did not preserve the episode identity and durable player/story state.")
		return
	var slot_info := save_service.get_slot_info(2)
	if str(slot_info.get("status", "")) != "accepted" or int(slot_info.get("saved_at_unix", 0)) <= 0:
		_fail("Save slot metadata did not report a committed save timestamp.")
		return
	print("THREE_SLOT_STORY_SAVE_STORAGE_OK")

	var runtime_package_install := runtime.package_store.install_episode_package(JSON.stringify(episode))
	if str(runtime_package_install.get("status", "")) != "accepted":
		_fail("Runtime save/load integration fixture could not be installed.")
		return
	if str(runtime.activate_episode(episode).get("status", "")) != "accepted":
		_fail("Runtime could not activate the episode before slot persistence testing.")
		return
	runtime.player_state.set_display_name("Slot Restoration Check")
	var runtime_slot_saved := runtime.save_slot(3)
	if str(runtime_slot_saved.get("status", "")) != "accepted":
		_fail("Runtime could not save an active episode into a numbered slot.")
		return
	runtime.deactivate_episode()
	runtime.player_state.set_display_name("Unsaved Later State")
	var runtime_slot_loaded := runtime.load_slot(3)
	if str(runtime_slot_loaded.get("status", "")) != "accepted" or runtime.active_episode_id != "episode_smoke" or str(runtime.player_state.get_value("display_name", "")) != "Slot Restoration Check":
		_fail("Loading a runtime slot did not restore its installed episode and player snapshot together.")
		return
	runtime.deactivate_episode()
	print("RUNTIME_SLOT_EPISODE_REACTIVATION_OK")

	var recovery_path := "user://engine_smoke/recovery_test.json"
	if str(save_service.save_json(recovery_path, {"generation": 1}).get("status", "")) != "accepted" or str(save_service.save_json(recovery_path, {"generation": 2}).get("status", "")) != "accepted":
		_fail("Save service could not create successive recovery generations.")
		return
	var corrupt_file := FileAccess.open(recovery_path, FileAccess.WRITE)
	if corrupt_file == null:
		_fail("Could not prepare the corrupted-primary recovery test.")
		return
	corrupt_file.store_string("{broken-json")
	corrupt_file.close()
	var recovered_save := save_service.load_json(recovery_path)
	if str(recovered_save.get("status", "")) != "accepted" or int(recovered_save.get("data", {}).get("generation", 0)) != 1 or not str(recovered_save.get("path", "")).ends_with(".bak"):
		_fail("Corrupted primary save did not recover the previous valid generation.")
		return
	print("SAVE_BACKUP_RECOVERY_OK")

	# Exercise each filesystem failure boundary independently.
	var write_open_path := "user://engine_smoke/write_open_failure.json"
	var write_open_temp_dir := ProjectSettings.globalize_path(write_open_path + ".tmp")
	var write_open_dir_error := DirAccess.make_dir_recursive_absolute(write_open_temp_dir)
	if write_open_dir_error != OK and write_open_dir_error != ERR_ALREADY_EXISTS:
		_fail("Could not prepare the temporary-write open failure fixture.")
		return
	var write_open_failure := save_service.save_json(write_open_path, {"value": "new"})
	if str(write_open_failure.get("code", "")) != "write_open_error":
		_fail("Save service did not report a temporary-file open failure.")
		return
	DirAccess.remove_absolute(write_open_temp_dir)

	var backup_failure_path := "user://engine_smoke/backup_rotation_failure.json"
	var previous_save_file := FileAccess.open(backup_failure_path, FileAccess.WRITE)
	if previous_save_file == null:
		_fail("Could not prepare the previous save for backup-rotation failure testing.")
		return
	previous_save_file.store_string("{\"generation\":1}")
	previous_save_file.close()
	var backup_failure_dir := ProjectSettings.globalize_path(backup_failure_path + ".bak")
	var backup_dir_error := DirAccess.make_dir_recursive_absolute(backup_failure_dir)
	if backup_dir_error != OK and backup_dir_error != ERR_ALREADY_EXISTS:
		_fail("Could not prepare the backup-rotation failure fixture.")
		return
	var backup_sentinel := FileAccess.open(backup_failure_path + ".bak/keep.txt", FileAccess.WRITE)
	if backup_sentinel == null:
		_fail("Could not protect the backup-rotation fixture directory.")
		return
	backup_sentinel.store_string("keep")
	backup_sentinel.close()
	var backup_rotation_failure := save_service.save_json(backup_failure_path, {"generation": 2})
	var preserved_primary := FileAccess.open(backup_failure_path, FileAccess.READ)
	var preserved_primary_text := preserved_primary.get_as_text() if preserved_primary != null else ""
	if preserved_primary != null:
		preserved_primary.close()
	if str(backup_rotation_failure.get("code", "")) != "backup_error" or preserved_primary_text != "{\"generation\":1}":
		_fail("Backup rotation failure damaged the last committed primary save.")
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_failure_path + ".bak/keep.txt"))
	DirAccess.remove_absolute(backup_failure_dir)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_failure_path))

	var promotion_failure_path := "user://engine_smoke/promotion_failure.json"
	var promotion_failure_dir := ProjectSettings.globalize_path(promotion_failure_path)
	var promotion_dir_error := DirAccess.make_dir_recursive_absolute(promotion_failure_dir)
	if promotion_dir_error != OK and promotion_dir_error != ERR_ALREADY_EXISTS:
		_fail("Could not prepare the temporary-file promotion failure fixture.")
		return
	var promotion_failure := save_service.save_json(promotion_failure_path, {"generation": 1})
	if str(promotion_failure.get("code", "")) != "commit_error" or FileAccess.file_exists(promotion_failure_path + ".tmp"):
		_fail("Temporary-file promotion failure was not reported or left an abandoned temporary file.")
		return
	DirAccess.remove_absolute(promotion_failure_dir)
	print("SAVE_WRITE_OPEN_BACKUP_ROTATION_AND_PROMOTION_FAILURES_OK")

	if str(save_service.save_json("", {}).get("code", "")) != "invalid_path":
		_fail("Save service accepted an empty path.")
		return
	if str(save_service.load_json("").get("code", "")) != "invalid_path":
		_fail("Save service accepted an empty load path.")
		return
	var corrupt_backup := FileAccess.open(recovery_path + ".bak", FileAccess.WRITE)
	if corrupt_backup == null:
		_fail("Could not prepare the corrupted-backup test.")
		return
	corrupt_backup.store_string("[not-a-save-object]")
	corrupt_backup.close()
	var unrecoverable_save := save_service.load_json(recovery_path)
	if str(unrecoverable_save.get("status", "")) != "rejected" or str(unrecoverable_save.get("code", "")) != "invalid_json":
		_fail("Save service accepted invalid primary and backup data.")
		return
	print("SAVE_CORRUPTION_REJECTION_OK")

	runtime.deactivate_episode()
	runtime.free()
	watchdog.stop()
	watchdog.queue_free()
	await process_frame
	print("NIGHTWIRE_ENGINE_SMOKE_TEST: PASS")
	quit(0)

extends SceneTree
## End-to-end playable-path smoke test for the bundled Signal Zero episode.

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error(message)
	quit(1)

func _run() -> void:
	var episode_file := FileAccess.open("res://episodes/ep01_signal_zero/episode.json", FileAccess.READ)
	if episode_file == null:
		_fail("Could not open the bundled Signal Zero episode.")
		return
	var parsed: Variant = JSON.parse_string(episode_file.get_as_text())
	episode_file.close()
	if not parsed is Dictionary:
		_fail("Bundled Signal Zero episode is not valid JSON.")
		return
	var episode: Dictionary = parsed
	var validation := NightwireEpisodeValidator.new().validate_episode(episode)
	if not bool(validation.get("ok", false)):
		_fail("Signal Zero failed episode validation: " + str(validation.get("errors", [])))
		return

	var conversation: Dictionary = {}
	for conversation_value in episode.get("conversations", []):
		if conversation_value is Dictionary and str(conversation_value.get("id", "")) == "maya_chat":
			conversation = conversation_value
			break
	if conversation.is_empty():
		_fail("Signal Zero is missing Maya's primary conversation.")
		return

	var runtime := NightwireEpisodeRuntime.new()
	root.add_child(runtime)
	var save_path := "user://e2e/signal_zero_player.json"
	runtime.player_save_path = save_path
	if str(runtime.activate_episode(episode).get("status", "")) != "accepted":
		_fail("Signal Zero could not be activated for the end-to-end playthrough.")
		return

	var selected_choices: Array[String] = []
	var final_choice_id := ""
	for step in range(24):
		var opened := runtime.open_conversation("maya_chat")
		if str(opened.get("status", "")) != "accepted":
			_fail("Maya's conversation could not be opened at step %d." % step)
			return
		var prompt_id := str(opened.get("choice_prompt_id", ""))
		if prompt_id.is_empty():
			break
		var prompt: Dictionary = {}
		for prompt_value in conversation.get("choice_prompts", []):
			if prompt_value is Dictionary and str(prompt_value.get("id", "")) == prompt_id:
				prompt = prompt_value
				break
		if prompt.is_empty():
			_fail("Runtime exposed an unknown choice prompt: " + prompt_id)
			return
		var condition_context: Dictionary = runtime.call("_build_condition_context")
		var selected_choice: Dictionary = {}
		for choice_value in prompt.get("choices", []):
			if not choice_value is Dictionary:
				continue
			var choice: Dictionary = choice_value
			if runtime.condition_evaluator.evaluate(choice.get("condition", true), condition_context):
				selected_choice = choice.duplicate(true)
				break
		if selected_choice.is_empty():
			_fail("No valid branch was available for prompt: " + prompt_id)
			return
		var choice_id := str(selected_choice.get("id", ""))
		var result := runtime.submit_command(runtime.make_command("choice.submit", {
			"conversation_id": "maya_chat",
			"prompt_id": prompt_id,
			"choice_id": choice_id
		}))
		if str(result.get("status", "")) != "accepted":
			_fail("Choice %s/%s failed: %s" % [prompt_id, choice_id, str(result)])
			return
		selected_choices.append(prompt_id + ":" + choice_id)
		if prompt_id == "signal_zero_final_decision":
			final_choice_id = choice_id

	if selected_choices.size() != 21 or final_choice_id.is_empty():
		_fail("The playable path did not reach all 21 prompts and the episode-ending decision. Choices: " + str(selected_choices))
		return
	var ending := str(runtime.runtime_state.get("variables", {}).get("episode_ending", ""))
	var ending_event := "seal_signal_zero_evidence" if final_choice_id == "preserve_the_evidence" else "follow_signal_zero_ping"
	if not bool(runtime.runtime_state.get("flags", {}).get("episode_complete", false)) or ending.is_empty() or not runtime.player_state.has_episode_event("ep01_signal_zero", ending_event):
		_fail("Signal Zero did not commit its ending flag, ending variable and selected ending event.")
		return
	var ending_messages: Array = runtime.runtime_state.get("conversation_overrides", {}).get("maya_chat", {}).get("messages", [])
	var ending_message_found := false
	for message_value in ending_messages:
		if message_value is Dictionary and str(message_value.get("id", "")).begins_with("maya_signal_zero_end_"):
			ending_message_found = true
			break
	if not ending_message_found:
		_fail("The ending event did not append its authored ending messages.")
		return
	print("SIGNAL_ZERO_FULL_PLAYABLE_PATH_OK: " + ending + " | choices=" + str(selected_choices.size()))

	runtime.deactivate_episode()
	runtime.queue_free()
	await process_frame
	var restored := NightwireEpisodeRuntime.new()
	root.add_child(restored)
	restored.player_save_path = save_path
	var load_result := restored.load_player(save_path)
	if str(load_result.get("status", "")) != "accepted" or str(restored.activate_episode(episode).get("status", "")) != "accepted":
		_fail("Signal Zero save/reload did not restore the completed episode.")
		return
	var restored_progress: Dictionary = restored.runtime_state
	if not bool(restored_progress.get("flags", {}).get("episode_complete", false)) or str(restored_progress.get("variables", {}).get("episode_ending", "")) != ending or not restored.player_state.has_episode_choice("ep01_signal_zero", "maya_chat", "signal_zero_final_decision", final_choice_id):
		_fail("Reloaded Signal Zero lost its ending, progress or final choice history.")
		return
	var reopened := restored.open_conversation("maya_chat")
	if not str(reopened.get("choice_prompt_id", "")).is_empty():
		_fail("Completed Signal Zero offered an already-answered choice after reload.")
		return
	print("SIGNAL_ZERO_SAVE_RELOAD_AND_ENDING_PERSISTENCE_OK")
	restored.deactivate_episode()
	restored.queue_free()
	await process_frame
	print("NIGHTWIRE_SIGNAL_ZERO_E2E_TEST: PASS")
	quit(0)

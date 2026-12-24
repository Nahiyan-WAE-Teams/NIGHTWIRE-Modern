class_name NightwireProgressionSystem
extends RefCounted
## Episode-scoped rewards and achievement transactions.

func claim_reward(episode: Dictionary, player_state: NightwirePlayerState, reward_id: String, evaluator: NightwireConditionEvaluator, context: Dictionary) -> Dictionary:
	var episode_id := str(episode.get("id", ""))
	if reward_id.is_empty():
		return _reject("invalid_reward_id", "Reward ID is required.")
	if player_state.has_episode_event(episode_id, "reward:" + reward_id):
		return _reject("reward_already_claimed", "This reward has already been claimed.")
	var reward := _find_reward(episode, reward_id)
	if reward.is_empty():
		return _reject("reward_not_found", "Reward is not part of this episode.")
	if not bool(reward.get("claimable", false)) or not evaluator.evaluate(reward.get("condition", true), context):
		return _reject("reward_unavailable", "Reward is not currently claimable.")
	var payload_value: Variant = reward.get("payload", {})
	var validation := _validate_payload(payload_value, player_state)
	if str(validation.get("status", "")) != "accepted":
		return validation
	var payload: Dictionary = payload_value
	_apply_payload(episode_id, player_state, payload)
	player_state.record_episode_event(episode_id, "reward:" + reward_id)
	return {"status": "accepted", "data": {"reward_id": reward_id, "payload": payload.duplicate(true)}}

func claim_achievement(episode: Dictionary, player_state: NightwirePlayerState, achievement_id: String, evaluator: NightwireConditionEvaluator, context: Dictionary) -> Dictionary:
	var episode_id := str(episode.get("id", ""))
	if achievement_id.is_empty():
		return _reject("invalid_achievement_id", "Achievement ID is required.")
	if player_state.has_episode_event(episode_id, "achievement:" + achievement_id):
		return _reject("achievement_already_claimed", "Achievement reward has already been claimed.")
	var achievement := _find_by_id(episode.get("achievements", []), achievement_id)
	if achievement.is_empty():
		return _reject("achievement_not_found", "Achievement is not part of this episode.")
	if not bool(achievement.get("completed", false)) or not evaluator.evaluate(achievement.get("condition", true), context):
		return _reject("achievement_incomplete", "Achievement is not complete.")
	var payload_value: Variant = achievement.get("payload", {})
	var validation := _validate_payload(payload_value, player_state)
	if str(validation.get("status", "")) != "accepted":
		return _reject("invalid_achievement_payload", str(validation.get("message", "Achievement reward payload is invalid.")))
	var payload: Dictionary = payload_value
	_apply_payload(episode_id, player_state, payload)
	player_state.record_episode_event(episode_id, "achievement:" + achievement_id)
	return {"status": "accepted", "data": {"achievement_id": achievement_id, "payload": payload.duplicate(true)}}

## Validate the complete transaction before mutating player state. A malformed final
## field must never leave earlier currency or inventory grants partially applied.
func _validate_payload(value: Variant, player_state: NightwirePlayerState = null) -> Dictionary:
	if not value is Dictionary:
		return _reject("invalid_reward_payload", "Reward payload must be an object.")
	var payload: Dictionary = value
	var currencies: Variant = payload.get("currencies", {})
	var items: Variant = payload.get("items", [])
	var progress: Variant = payload.get("progress", {})
	if not currencies is Dictionary or not items is Array or not progress is Dictionary:
		return _reject("invalid_reward_payload", "Reward currencies, items, and progress must use the correct data types.")
	for currency_id in currencies.keys():
		var amount: Variant = currencies[currency_id]
		if str(currency_id).strip_edges().is_empty() or not (amount is int or amount is float) or not is_finite(float(amount)) or float(amount) < 0.0 or float(amount) > 2147483647.0 or floorf(float(amount)) != float(amount):
			return _reject("invalid_reward_payload", "Reward currency payload is invalid.")
		if player_state != null and float(amount) > float(2147483647 - player_state.get_currency(str(currency_id))):
			return _reject("invalid_reward_payload", "Reward would exceed the supported currency balance.")
	for item_id in items:
		if not item_id is String or str(item_id).strip_edges().is_empty():
			return _reject("invalid_reward_payload", "Reward item payload is invalid.")
	for progress_id in progress.keys():
		var progress_value: Variant = progress[progress_id]
		if str(progress_id).strip_edges().is_empty() or not (progress_value is int or progress_value is float) or not is_finite(float(progress_value)) or float(progress_value) < 0.0:
			return _reject("invalid_reward_payload", "Reward progress payload is invalid.")
	return {"status": "accepted"}

func _apply_payload(episode_id: String, player_state: NightwirePlayerState, payload: Dictionary) -> void:
	var currencies: Dictionary = payload.get("currencies", {})
	var items: Array = payload.get("items", [])
	var progress: Dictionary = payload.get("progress", {})
	for currency_id in currencies.keys():
		player_state.add_currency(str(currency_id), int(currencies[currency_id]))
	for item_id in items:
		player_state.grant_item(str(item_id))
	for progress_id in progress.keys():
		player_state.set_episode_progress_value(episode_id, str(progress_id), float(progress[progress_id]))

func validate_daily_reset(episode: Dictionary, evaluator: NightwireConditionEvaluator, context: Dictionary) -> Dictionary:
	var ui_content: Dictionary = episode.get("ui_feature_content", {})
	var reset_data: Dictionary = episode.get("reward_reset", ui_content.get("reward_reset", {}))
	if not bool(reset_data.get("eligible", false)) or not evaluator.evaluate(reset_data.get("condition", true), context):
		return _reject("reset_unavailable", "Daily reward reset is not currently available.")
	var event_id := str(reset_data.get("event_id", ""))
	if event_id.is_empty():
		return _reject("reset_event_missing", "Episode does not define a daily reward reset event.")
	return {"status": "accepted", "data": {"event_id": event_id, "reward_ids": reset_data.get("reward_ids", [])}}

func _find_reward(episode: Dictionary, reward_id: String) -> Dictionary:
	var reward := _find_by_id(episode.get("rewards", []), reward_id)
	if not reward.is_empty():
		return reward
	var ui_content: Dictionary = episode.get("ui_feature_content", {})
	return _find_by_id(ui_content.get("daily_rewards", []), reward_id)

func _find_by_id(values: Variant, target_id: String) -> Dictionary:
	if not values is Array:
		return {}
	for value in values:
		if value is Dictionary and str(value.get("id", "")) == target_id:
			return value.duplicate(true)
	return {}

func _reject(code: String, message: String) -> Dictionary:
	return {"status": "rejected", "code": code, "message": message}

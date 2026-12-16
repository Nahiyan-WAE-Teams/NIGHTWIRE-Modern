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
	var payload: Dictionary = reward.get("payload", {})
	var currencies: Dictionary = payload.get("currencies", {})
	var items: Array = payload.get("items", [])
	for currency_id in currencies.keys():
		if str(currency_id).is_empty() or int(currencies[currency_id]) < 0:
			return _reject("invalid_reward_payload", "Reward currency payload is invalid.")
	for item_id in items:
		if str(item_id).is_empty():
			return _reject("invalid_reward_payload", "Reward item payload is invalid.")
	for currency_id in currencies.keys():
		player_state.add_currency(str(currency_id), int(currencies[currency_id]))
	for item_id in items:
		player_state.grant_item(str(item_id))
	var progress_payload: Dictionary = payload.get("progress", {})
	for progress_id in progress_payload.keys():
		if str(progress_id).is_empty() or float(progress_payload[progress_id]) < 0.0:
			return _reject("invalid_reward_payload", "Reward progress payload is invalid.")
	for progress_id in progress_payload.keys():
		player_state.set_episode_progress_value(episode_id, str(progress_id), float(progress_payload[progress_id]))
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
	var payload: Dictionary = achievement.get("payload", {})
	var currencies: Dictionary = payload.get("currencies", {})
	for currency_id in currencies.keys():
		if int(currencies[currency_id]) < 0:
			return _reject("invalid_achievement_payload", "Achievement reward payload is invalid.")
	for currency_id in currencies.keys():
		player_state.add_currency(str(currency_id), int(currencies[currency_id]))
	for item_id in payload.get("items", []):
		player_state.grant_item(str(item_id))
	player_state.record_episode_event(episode_id, "achievement:" + achievement_id)
	return {"status": "accepted", "data": {"achievement_id": achievement_id, "payload": payload.duplicate(true)}}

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

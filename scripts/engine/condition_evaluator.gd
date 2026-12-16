class_name NightwireConditionEvaluator
extends RefCounted
## Safe, allow-listed condition interpreter. Episode data is never executed as code.

func evaluate(condition: Variant, context: Dictionary) -> bool:
	if condition == null:
		return true
	if condition is bool:
		return condition
	if not condition is Dictionary:
		return false
	var expression: Dictionary = condition
	if expression.has("all"):
		var all_values: Variant = expression.get("all")
		if not all_values is Array:
			return false
		for item in all_values:
			if not evaluate(item, context):
				return false
		return true
	if expression.has("any"):
		var any_values: Variant = expression.get("any")
		if not any_values is Array:
			return false
		for item in any_values:
			if evaluate(item, context):
				return true
		return false
	if expression.has("not"):
		return not evaluate(expression.get("not"), context)
	var player: Dictionary = context.get("player_state", {})
	var episode: Dictionary = context.get("episode_state", {})
	var op := str(expression.get("op", ""))
	match op:
		"flag_equals":
			return (episode.get("flags", player.get("flags", {})) as Dictionary).get(str(expression.get("id", "")), null) == expression.get("value")
		"variable_equals":
			return (episode.get("variables", {}) as Dictionary).get(str(expression.get("id", "")), null) == expression.get("value")
		"currency_at_least":
			return int((player.get("currencies", {}) as Dictionary).get(str(expression.get("currency_id", "")), 0)) >= int(expression.get("amount", 0))
		"item_owned":
			return ((player.get("inventory", {}) as Dictionary).get("owned_item_ids", []) as Array).has(str(expression.get("item_id", "")))
		"feature_state_is":
			return str((episode.get("features", {}) as Dictionary).get(str(expression.get("feature_id", "")), "excluded")) == str(expression.get("state", ""))
		"conversation_available":
			return (context.get("conversation_ids", []) as Array).has(str(expression.get("conversation_id", "")))
		"choice_selected":
			return (episode.get("completed_choices", player.get("completed_choices", [])) as Array).has(str(expression.get("key", "")))
		"event_completed":
			return (episode.get("completed_events", player.get("completed_events", [])) as Array).has(str(expression.get("event_id", "")))
		"event_not_completed":
			return not (episode.get("completed_events", player.get("completed_events", [])) as Array).has(str(expression.get("event_id", "")))
		"progress_at_least":
			return float((episode.get("progress", player.get("progress", {})) as Dictionary).get(str(expression.get("progress_id", "")), 0.0)) >= float(expression.get("value", 0.0))
		_:
			return false

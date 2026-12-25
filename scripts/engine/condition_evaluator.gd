class_name NightwireConditionEvaluator
extends RefCounted
## Safe, allow-listed condition interpreter. Episode data is never executed as code.

const SUPPORTED_OPERATORS := [
	"flag_equals", "variable_equals", "currency_at_least", "item_owned",
	"feature_state_is", "conversation_available", "choice_selected",
	"event_completed", "event_not_completed", "progress_at_least"
]

func evaluate(condition: Variant, context: Dictionary) -> bool:
	if condition == null:
		return true
	if condition is bool:
		return condition
	if not condition is Dictionary:
		return false
	var expression: Dictionary = condition
	if not _is_valid_expression(expression):
		return false
	if expression.has("all"):
		for item in expression["all"]:
			if not evaluate(item, context):
				return false
		return true
	if expression.has("any"):
		for item in expression["any"]:
			if evaluate(item, context):
				return true
		return false
	if expression.has("not"):
		return not evaluate(expression["not"], context)

	var player := _dictionary(context.get("player_state", {}))
	var episode := _dictionary(context.get("episode_state", {}))
	var op := str(expression.get("op", ""))
	match op:
		"flag_equals":
			var flags := _dictionary(episode.get("flags", player.get("flags", {})))
			return flags.get(str(expression["id"]), null) == expression["value"]
		"variable_equals":
			var variables := _dictionary(episode.get("variables", {}))
			return variables.get(str(expression["id"]), null) == expression["value"]
		"currency_at_least":
			var raw_currencies: Variant = player.get("currencies", {})
			if not raw_currencies is Dictionary:
				return false
			var currencies: Dictionary = raw_currencies
			var balance: Variant = currencies.get(str(expression["currency_id"]), 0)
			return _is_finite_number(balance) and float(balance) >= float(expression["amount"])
		"item_owned":
			var inventory := _dictionary(player.get("inventory", {}))
			var owned := _array(inventory.get("owned_item_ids", []))
			return owned.has(str(expression["item_id"]))
		"feature_state_is":
			var features := _dictionary(episode.get("features", {}))
			return str(features.get(str(expression["feature_id"]), "excluded")) == str(expression["state"])
		"conversation_available":
			return _array(context.get("conversation_ids", [])).has(str(expression["conversation_id"]))
		"choice_selected":
			var choices := _array(episode.get("completed_choices", player.get("completed_choices", [])))
			return choices.has(str(expression["key"]))
		"event_completed", "event_not_completed":
			var events := _array(episode.get("completed_events", player.get("completed_events", [])))
			var completed := events.has(str(expression["event_id"]))
			return completed if op == "event_completed" else not completed
		"progress_at_least":
			var progress := _dictionary(episode.get("progress", player.get("progress", {})))
			var current: Variant = progress.get(str(expression["progress_id"]), 0.0)
			return _is_finite_number(current) and float(current) >= float(expression["value"])
		_:
			return false


func is_valid_condition(condition: Variant) -> bool:
	if condition == null or condition is bool:
		return true
	return condition is Dictionary and _is_valid_expression(condition)


func _is_valid_expression(expression: Dictionary) -> bool:
	if expression.has("all"):
		if expression.size() != 1 or not expression["all"] is Array:
			return false
		for item in expression["all"]:
			if not _is_valid_nested_condition(item):
				return false
		return true
	if expression.has("any"):
		if expression.size() != 1 or not expression["any"] is Array:
			return false
		for item in expression["any"]:
			if not _is_valid_nested_condition(item):
				return false
		return true
	if expression.has("not"):
		return expression.size() == 1 and _is_valid_nested_condition(expression["not"])

	var op := str(expression.get("op", ""))
	if not op in SUPPORTED_OPERATORS:
		return false
	match op:
		"flag_equals", "variable_equals":
			return _non_empty_string(expression.get("id", null)) and expression.has("value")
		"currency_at_least":
			return _non_empty_string(expression.get("currency_id", null)) and _is_finite_non_negative_number(expression.get("amount", null))
		"item_owned":
			return _non_empty_string(expression.get("item_id", null))
		"feature_state_is":
			return _non_empty_string(expression.get("feature_id", null)) and expression.get("state", null) is String
		"conversation_available":
			return _non_empty_string(expression.get("conversation_id", null))
		"choice_selected":
			return _non_empty_string(expression.get("key", null))
		"event_completed", "event_not_completed":
			return _non_empty_string(expression.get("event_id", null))
		"progress_at_least":
			return _non_empty_string(expression.get("progress_id", null)) and _is_finite_non_negative_number(expression.get("value", null))
		_:
			return false


func _is_valid_nested_condition(condition: Variant) -> bool:
	if condition == null or condition is bool:
		return true
	if not condition is Dictionary:
		return false
	return _is_valid_expression(condition)


func _dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _array(value: Variant) -> Array:
	return value if value is Array else []


func _non_empty_string(value: Variant) -> bool:
	return value is String and not value.strip_edges().is_empty()


func _is_finite_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))


func _is_finite_non_negative_number(value: Variant) -> bool:
	return _is_finite_number(value) and float(value) >= 0.0

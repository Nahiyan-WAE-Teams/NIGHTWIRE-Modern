class_name NightwireEffectExecutor
extends RefCounted
## Executes only the engine's allow-listed declarative effect vocabulary.

const ALLOWED_EFFECTS := [
	"set_flag", "set_variable", "set_progress", "add_currency", "grant_item",
	"append_message", "show_notification", "start_typing", "stop_typing",
	"schedule_event", "cancel_event", "present_call", "end_call", "unlock_feature",
	"complete_reward", "update_file_transfer", "reset_daily_rewards", "create_file_transfer", "world_action", "hacker_action"
]

func apply_all(effects: Array, runtime: Node) -> Dictionary:
	var applied: Array[Dictionary] = []
	if not runtime.has_method("_apply_effect_internal"):
		return {"status": "rejected", "code": "runtime_unavailable", "message": "Effect runtime is unavailable.", "applied": applied}
	# Preflight the complete batch before applying anything. This prevents a
	# malformed trailing effect or invalid target from leaving earlier effects
	# committed while the event itself reports failure.
	for effect_value in effects:
		if not effect_value is Dictionary:
			return {"status": "rejected", "code": "invalid_effect", "message": "Episode effect must be an object.", "applied": applied}
		var effect: Dictionary = effect_value
		var effect_type := str(effect.get("type", ""))
		if not effect_type in ALLOWED_EFFECTS:
			return {"status": "rejected", "code": "unknown_effect", "message": "Unsupported episode effect: " + effect_type, "applied": applied}
		if runtime.has_method("_validate_effect_internal"):
			var validation: Dictionary = runtime.call("_validate_effect_internal", effect)
			if str(validation.get("status", "")) != "accepted":
				return {"status": "rejected", "code": str(validation.get("code", "effect_validation_failed")), "message": str(validation.get("message", "Episode effect validation failed.")), "applied": applied}
	for effect_value in effects:
		var effect: Dictionary = effect_value
		var result: Dictionary = runtime.call("_apply_effect_internal", effect)
		var result_status := str(result.get("status", ""))
		# Pending is a successful asynchronous outcome (for example, a newly
		# created file transfer). The event itself can complete once the
		# operation is safely recorded; the operation keeps its own pending state.
		if not result_status in ["accepted", "pending"]:
			return {"status": "rejected", "code": str(result.get("code", "effect_failed")), "message": str(result.get("message", "Episode effect failed.")), "applied": applied}
		applied.append(result)
	return {"status": "accepted", "applied": applied}

class_name NightwireCallSystem
extends Node
## Episode-authorized call state machine with cancellable, node-owned timing.

signal state_changed(state: String, call_data: Dictionary)

var active_call: Dictionary = {}
var _timer: Timer
var _sequence: int = 0

func _ready() -> void:
	_timer = Timer.new()
	_timer.name = "CallStateTimer"
	_timer.one_shot = true
	add_child(_timer)
	_timer.timeout.connect(_on_timer_timeout)

func start_outgoing(contact: Dictionary) -> Dictionary:
	if str(contact.get("direction", "player_to_character")) != "player_to_character" or not bool(contact.get("enabled", false)) or not bool(contact.get("available", false)):
		return _reject("call_unavailable", "This contact is not available for calls.")
	if not _has_valid_timing(contact, ["ring_duration_seconds", "voicemail_duration_seconds", "duration_seconds"]):
		return _reject("invalid_call_timing", "Call timing values must be finite, non-negative numbers.")
	var response_mode := str(contact.get("response_mode", "unavailable"))
	if not response_mode in ["unavailable", "voicemail", "scripted_answer"]:
		return _reject("invalid_response_mode", "Call response mode is unsupported.")
	if is_call_active():
		interrupt("replaced_by_new_call")
	_sequence += 1
	active_call = contact.duplicate(true)
	active_call["call_id"] = str(contact.get("call_id", "call-" + str(Time.get_ticks_usec()) + "-" + str(_sequence)))
	active_call["direction"] = "player_to_character"
	active_call["response_mode"] = response_mode
	active_call["started_at_unix"] = Time.get_unix_time_from_system()
	_emit_state("outgoing_ringing")
	var ring_seconds := maxf(0.0, float(contact.get("ring_duration_seconds", 18.0)))
	if response_mode in ["voicemail", "scripted_answer"] and ring_seconds > 0.0:
		_timer.start(ring_seconds)
	return {"status": "pending", "operation_id": str(active_call["call_id"]), "data": snapshot()}

func receive_incoming(call_data: Dictionary) -> Dictionary:
	if str(call_data.get("direction", "character_to_player")) != "character_to_player":
		return _reject("invalid_call_direction", "Incoming call direction is invalid.")
	if not _has_valid_timing(call_data, ["ring_timeout_seconds", "duration_seconds"]):
		return _reject("invalid_call_timing", "Call timing values must be finite, non-negative numbers.")
	if is_call_active():
		interrupt("incoming_call_replaced_active_call")
	_sequence += 1
	active_call = call_data.duplicate(true)
	active_call["call_id"] = str(call_data.get("call_id", "incoming-" + str(Time.get_ticks_usec()) + "-" + str(_sequence)))
	active_call["direction"] = "character_to_player"
	active_call["started_at_unix"] = Time.get_unix_time_from_system()
	_emit_state("incoming_ringing")
	var timeout_seconds := maxf(0.0, float(call_data.get("ring_timeout_seconds", 0.0)))
	if timeout_seconds > 0.0:
		_timer.start(timeout_seconds)
	return {"status": "pending", "operation_id": str(active_call["call_id"]), "data": snapshot()}

func accept_incoming() -> Dictionary:
	if str(active_call.get("state", "")) != "incoming_ringing":
		return _reject("call_not_ringing", "There is no incoming call to accept.")
	_timer.stop()
	active_call["connected_at_unix"] = Time.get_unix_time_from_system()
	_emit_state("connected")
	var duration := maxf(0.0, float(active_call.get("duration_seconds", 0.0)))
	if duration > 0.0:
		_timer.start(duration)
	return {"status": "accepted", "data": snapshot()}

func decline_incoming() -> Dictionary:
	if str(active_call.get("state", "")) != "incoming_ringing":
		return _reject("call_not_ringing", "There is no incoming call to decline.")
	_timer.stop()
	_emit_state("declined")
	return {"status": "accepted", "data": snapshot()}

func hangup() -> Dictionary:
	if not is_call_active():
		return _reject("no_active_call", "There is no active call to end.")
	_timer.stop()
	_emit_state("ended")
	return {"status": "accepted", "data": snapshot()}

func interrupt(reason: String = "interrupted") -> Dictionary:
	if active_call.is_empty() or not is_call_active():
		return _reject("no_active_call", "There is no active call to interrupt.")
	_timer.stop()
	active_call["interrupt_reason"] = reason
	_emit_state("interrupted")
	return {"status": "accepted", "data": snapshot()}

func record_character_to_character(event_data: Dictionary) -> Dictionary:
	var record := event_data.duplicate(true)
	record["state"] = "character_to_character_activity"
	state_changed.emit("character_to_character_activity", record)
	return {"status": "accepted", "data": record}

func is_call_active() -> bool:
	return str(active_call.get("state", "")) in ["outgoing_ringing", "incoming_ringing", "connected", "voicemail", "scripted_answer"]

func snapshot() -> Dictionary:
	return active_call.duplicate(true)

## Captures transient call state for an enclosing runtime transaction.
func transaction_snapshot() -> Dictionary:
	return {
		"active_call": active_call.duplicate(true),
		"timer_remaining_seconds": _timer.time_left if is_instance_valid(_timer) and not _timer.is_stopped() else 0.0
	}

## Restores call state and its remaining timer after a failed runtime commit.
func restore_transaction_snapshot(value: Dictionary) -> void:
	if is_instance_valid(_timer):
		_timer.stop()
	active_call = value.get("active_call", {}).duplicate(true)
	var remaining := maxf(0.0, float(value.get("timer_remaining_seconds", 0.0)))
	if remaining > 0.0 and is_call_active() and is_instance_valid(_timer):
		_timer.start(remaining)

func clear() -> void:
	if is_instance_valid(_timer):
		_timer.stop()
	active_call.clear()

func _on_timer_timeout() -> void:
	var state := str(active_call.get("state", ""))
	if state == "outgoing_ringing":
		var mode := str(active_call.get("response_mode", "unavailable"))
		if mode == "voicemail":
			_emit_state("voicemail")
			var voicemail_duration := maxf(0.0, float(active_call.get("voicemail_duration_seconds", 0.0)))
			if voicemail_duration > 0.0:
				_timer.start(voicemail_duration)
		elif mode == "scripted_answer":
			_emit_state("scripted_answer")
			var answer_duration := maxf(0.0, float(active_call.get("duration_seconds", 0.0)))
			if answer_duration > 0.0:
				_timer.start(answer_duration)
		else:
			_emit_state("no_answer")
	elif state == "incoming_ringing":
		_emit_state("missed")
	elif state == "connected" or state in ["voicemail", "scripted_answer"]:
		active_call["end_reason"] = "duration_elapsed"
		_emit_state("ended")

func _emit_state(state: String) -> void:
	active_call["previous_state"] = str(active_call.get("state", "idle"))
	active_call["state"] = state
	state_changed.emit(state, snapshot())

func _has_valid_timing(data: Dictionary, keys: Array) -> bool:
	for key in keys:
		if not data.has(key):
			continue
		var value: Variant = data[key]
		if not (value is int or value is float):
			return false
		var seconds := float(value)
		if not is_finite(seconds) or seconds < 0.0:
			return false
	return true

func _reject(code: String, message: String) -> Dictionary:
	return {"status": "rejected", "code": code, "message": message}

func _exit_tree() -> void:
	clear()

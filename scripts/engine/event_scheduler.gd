class_name NightwireEventScheduler
extends Node
## Node-owned timers can be cancelled and are freed with the runtime.

signal event_due(event_id: String, payload: Dictionary)
var _timers: Dictionary = {}

func schedule(event_id: String, delay_seconds: float, payload: Dictionary = {}) -> bool:
	if event_id.is_empty():
		return false
	cancel(event_id)
	var timer := Timer.new()
	timer.name = "EventTimer_" + event_id
	timer.one_shot = true
	timer.wait_time = maxf(0.01, delay_seconds)
	add_child(timer)
	_timers[event_id] = {"timer": timer, "payload": payload.duplicate(true)}
	timer.timeout.connect(func():
		var scheduled: Dictionary = _timers.get(event_id, {})
		var event_payload: Dictionary = scheduled.get("payload", {}).duplicate(true)
		_timers.erase(event_id)
		timer.queue_free()
		event_due.emit(event_id, event_payload)
	)
	timer.start()
	return true

func cancel(event_id: String) -> bool:
	if not _timers.has(event_id):
		return false
	var scheduled: Dictionary = _timers[event_id]
	var timer: Timer = scheduled.get("timer")
	_timers.erase(event_id)
	if is_instance_valid(timer):
		timer.stop()
		timer.queue_free()
	return true

func cancel_all() -> void:
	for event_id in _timers.keys():
		cancel(str(event_id))

func is_scheduled(event_id: String) -> bool:
	return _timers.has(event_id)

func _exit_tree() -> void:
	cancel_all()

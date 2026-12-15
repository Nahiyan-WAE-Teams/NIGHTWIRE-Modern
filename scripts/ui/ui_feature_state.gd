class_name NightwireUIFeatureState
extends RefCounted
## Episode-aware visibility policy for reusable NIGHTWIRE UI features.
## Excluded and included-but-locked features are hidden by default.

const EXCLUDED := "excluded"
const INCLUDED_LOCKED := "included_locked"
const UNLOCKED := "unlocked"
const TEMPORARILY_UNAVAILABLE := "temporarily_unavailable"

var _states: Dictionary = {}

func configure_episode(feature_states: Dictionary) -> void:
	_states.clear()
	for feature_id in NightwireUICatalog.FEATURE_DEFINITIONS.keys():
		_states[str(feature_id)] = EXCLUDED
	for feature_id in feature_states.keys():
		var state := str(feature_states[feature_id])
		if state in [EXCLUDED, INCLUDED_LOCKED, UNLOCKED, TEMPORARILY_UNAVAILABLE]:
			_states[str(feature_id)] = state
		else:
			push_warning("NIGHTWIRE: Unknown feature state '%s' for '%s'." % [state, feature_id])

func set_feature_state(feature_id: String, state: String) -> bool:
	if not NightwireUICatalog.FEATURE_DEFINITIONS.has(feature_id):
		push_warning("NIGHTWIRE: Unknown UI feature '%s'." % feature_id)
		return false
	if state not in [EXCLUDED, INCLUDED_LOCKED, UNLOCKED, TEMPORARILY_UNAVAILABLE]:
		push_warning("NIGHTWIRE: Invalid UI feature state '%s'." % state)
		return false
	_states[feature_id] = state
	return true

func get_feature_state(feature_id: String) -> String:
	return str(_states.get(feature_id, EXCLUDED))

func is_feature_visible(feature_id: String, show_locked_tile: bool = false) -> bool:
	var state := get_feature_state(feature_id)
	if state == UNLOCKED or state == TEMPORARILY_UNAVAILABLE:
		return true
	return state == INCLUDED_LOCKED and show_locked_tile

func is_feature_unlocked(feature_id: String) -> bool:
	return get_feature_state(feature_id) == UNLOCKED

func get_visible_feature_ids() -> Array[String]:
	var visible: Array[String] = []
	for feature_id in _states.keys():
		if is_feature_visible(str(feature_id)):
			visible.append(str(feature_id))
	return visible

class_name NightwireFileTransferSystem
extends RefCounted
## Validates episode-authored transfer permissions and records pending operations.

const PLAYER_SELECT_TRIGGERS := ["player_select"]
const PLAYER_SEND_DIRECTIONS := ["player_to_character", "player_to_group"]

func request_transfer(episode: Dictionary, player_state: NightwirePlayerState, event_id: String, conversation_id: String, operation_id: String, evaluator: NightwireConditionEvaluator, context: Dictionary) -> Dictionary:
	if operation_id.is_empty() or event_id.is_empty():
		return _reject("invalid_transfer_request", "Transfer event and operation IDs are required.")
	var event := _find_by_id(episode.get("transfer_events", []), event_id)
	if event.is_empty():
		return _reject("transfer_event_not_found", "Transfer event is not configured by this episode.")
	var direction := str(event.get("direction", ""))
	if not direction in PLAYER_SEND_DIRECTIONS:
		return _reject("transfer_direction_denied", "The player cannot initiate this transfer direction.")
	if not bool(episode.get("file_sharing", {}).get(direction, false)):
		return _reject("transfer_permission_denied", "This transfer direction is not permitted.")
	if str(event.get("trigger", "")) not in PLAYER_SELECT_TRIGGERS or not bool(event.get("visible_to_player", false)):
		return _reject("transfer_not_player_selectable", "This transfer is not selectable by the player.")
	if str(event.get("conversation_id", "")) != conversation_id:
		return _reject("conversation_mismatch", "Transfer event belongs to a different conversation.")
	var conversation := _find_by_id(episode.get("conversations", []), conversation_id)
	if conversation.is_empty():
		return _reject("conversation_not_found", "Transfer conversation is not part of the episode.")
	if direction == "player_to_group" and str(conversation.get("type", "")) != "group":
		return _reject("group_scope_mismatch", "Group transfers require a group conversation.")
	if direction == "player_to_character" and str(conversation.get("type", "direct")) == "group":
		return _reject("direct_scope_mismatch", "Character transfers cannot target a group conversation.")
	if not evaluator.evaluate(event.get("condition", true), context):
		return _reject("condition_not_met", "Transfer conditions are not satisfied.")
	var file_id := str(event.get("file_id", ""))
	var file_data := _find_by_id(episode.get("file_catalogue", []), file_id)
	if file_data.is_empty() or not bool(file_data.get("available", true)):
		return _reject("file_not_available", "Transfer file is not available in this episode.")
	var transfers: Dictionary = player_state.get_value("file_transfers", {})
	if transfers.has(operation_id):
		return {"status": "pending", "operation_id": operation_id, "duplicate": true, "data": transfers[operation_id].duplicate(true)}
	var transfer := {
		"operation_id": operation_id,
		"event_id": event_id,
		"file_id": file_id,
		"direction": direction,
		"conversation_id": conversation_id,
		"sender_id": "player",
		"recipient_id": str(event.get("recipient_id", "")),
		"status": "pending",
		"requested_at_unix": Time.get_unix_time_from_system()
	}
	var save_result := player_state.set_file_transfer(operation_id, transfer)
	if str(save_result.get("status", "")) != "accepted":
		return save_result
	return {"status": "pending", "operation_id": operation_id, "data": transfer}

func cancel_transfer(player_state: NightwirePlayerState, transfer_id: String) -> Dictionary:
	var transfer := player_state.get_file_transfer(transfer_id)
	if transfer.is_empty():
		return _reject("transfer_not_found", "Transfer operation was not found.")
	if str(transfer.get("sender_id", "")) != "player" or str(transfer.get("status", "")) != "pending":
		return _reject("transfer_not_cancellable", "Only a pending player-initiated transfer can be cancelled.")
	return player_state.update_file_transfer(transfer_id, "cancelled")

func update_transfer_status(player_state: NightwirePlayerState, transfer_id: String, status: String, details: Dictionary = {}) -> Dictionary:
	if not status in ["delivered", "completed", "failed", "unavailable"]:
		return _reject("invalid_transfer_status", "Episode transfer status is unsupported.")
	var transfer := player_state.get_file_transfer(transfer_id)
	if transfer.is_empty():
		return _reject("transfer_not_found", "Transfer operation was not found.")
	if str(transfer.get("status", "")) != "pending":
		return _reject("transfer_not_pending", "Only pending transfers can receive a final status.")
	return player_state.update_file_transfer(transfer_id, status, details)

func _find_by_id(values: Variant, target_id: String) -> Dictionary:
	if not values is Array:
		return {}
	for value in values:
		if value is Dictionary and str(value.get("id", "")) == target_id:
			return value.duplicate(true)
	return {}

func _reject(code: String, message: String) -> Dictionary:
	return {"status": "rejected", "code": code, "message": message}

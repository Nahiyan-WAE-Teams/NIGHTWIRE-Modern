class_name NightwireSaveService
extends RefCounted
## JSON save service with a temporary write and backup recovery path.

func save_json(path: String, data: Dictionary) -> Dictionary:
	if path.is_empty():
		return _failure("invalid_path", "Save path is empty.")
	var absolute_directory := ProjectSettings.globalize_path(path.get_base_dir())
	var make_error := DirAccess.make_dir_recursive_absolute(absolute_directory)
	if make_error != OK and make_error != ERR_ALREADY_EXISTS:
		return _failure("directory_error", "Could not create save directory.")
	var temp_path := path + ".tmp"
	var backup_path := path + ".bak"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return _failure("write_open_error", "Could not open temporary save file.")
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
		return _failure("write_error", "Could not write save data.")
	var absolute_path := ProjectSettings.globalize_path(path)
	var absolute_temp := ProjectSettings.globalize_path(temp_path)
	var absolute_backup := ProjectSettings.globalize_path(backup_path)
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(absolute_backup)
		var backup_error := DirAccess.rename_absolute(absolute_path, absolute_backup)
		if backup_error != OK:
			DirAccess.remove_absolute(absolute_temp)
			return _failure("backup_error", "Could not rotate the previous save.")
	var rename_error := DirAccess.rename_absolute(absolute_temp, absolute_path)
	if rename_error != OK:
		DirAccess.remove_absolute(absolute_temp)
		if FileAccess.file_exists(backup_path):
			DirAccess.rename_absolute(absolute_backup, absolute_path)
		return _failure("commit_error", "Could not commit the new save.")
	# Keep the previous committed save as the recovery generation. It is
	# replaced only when the next save has been written and committed.
	return {"status": "accepted", "path": path}

func load_json(path: String) -> Dictionary:
	if path.is_empty():
		return _failure("invalid_path", "Save path is empty.")
	var selected_path := path
	if not FileAccess.file_exists(selected_path):
		if FileAccess.file_exists(path + ".bak"):
			selected_path = path + ".bak"
		else:
			return _failure("not_found", "Save file does not exist.")
	var file := FileAccess.open(selected_path, FileAccess.READ)
	if file == null:
		return _failure("read_error", "Could not open save file.")
	var parsed: Variant = _parse_dictionary(file.get_as_text())
	file.close()
	if not parsed is Dictionary and selected_path == path and FileAccess.file_exists(path + ".bak"):
		selected_path = path + ".bak"
		file = FileAccess.open(selected_path, FileAccess.READ)
		if file == null:
			return _failure("read_error", "Could not open the recovery save file.")
		parsed = _parse_dictionary(file.get_as_text())
		file.close()
	if not parsed is Dictionary:
		return _failure("invalid_json", "Primary and recovery save files are invalid.")
	return {"status": "accepted", "data": parsed, "path": selected_path}

func save_slot(state: NightwirePlayerState, slot: int, episode_id: String = "") -> Dictionary:
	if slot < 1 or slot > 3:
		return _failure("invalid_slot", "Save slot must be between 1 and 3.")
	var payload := {
		"slot_schema_version": 1,
		"slot": slot,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"episode_id": episode_id,
		"player_state": state.snapshot()
	}
	var result := save_json(_slot_path(slot), payload)
	if str(result.get("status", "")) != "accepted":
		return result
	return {"status": "accepted", "slot": slot, "saved_at_unix": payload["saved_at_unix"], "episode_id": episode_id}

func load_slot(slot: int) -> Dictionary:
	if slot < 1 or slot > 3:
		return _failure("invalid_slot", "Save slot must be between 1 and 3.")
	var result := load_json(_slot_path(slot))
	if str(result.get("status", "")) != "accepted":
		return result
	var data: Dictionary = result.get("data", {})
	var player_data: Variant = data.get("player_state", null)
	var episode_id: Variant = data.get("episode_id", null)
	var saved_at: Variant = data.get("saved_at_unix", null)
	if int(data.get("slot_schema_version", 0)) != 1 or int(data.get("slot", 0)) != slot or not player_data is Dictionary or not episode_id is String or not (saved_at is int or saved_at is float) or not is_finite(float(saved_at)) or float(saved_at) < 0.0:
		return _failure("invalid_slot_data", "Save slot data is incomplete or unsupported.")
	return {"status": "accepted", "slot": slot, "saved_at_unix": int(saved_at), "episode_id": episode_id, "player_state": player_data.duplicate(true)}

func get_slot_info(slot: int) -> Dictionary:
	var result := load_slot(slot)
	if str(result.get("status", "")) == "accepted":
		return {"status": "accepted", "slot": slot, "saved_at_unix": int(result.get("saved_at_unix", 0)), "episode_id": str(result.get("episode_id", ""))}
	if str(result.get("code", "")) == "not_found":
		return {"status": "empty", "slot": slot}
	return result

func _slot_path(slot: int) -> String:
	return "user://saves/slot_%d.json" % slot

func _parse_dictionary(source: String) -> Variant:
	# JSON.parse_string() logs malformed input as an engine ERROR. Save
	# corruption is an expected recovery condition, so use the parser API
	# that returns a parse status without polluting CI's error stream.
	var parser := JSON.new()
	var parse_error := parser.parse(source)
	if parse_error != OK:
		return null
	var parsed: Variant = parser.data
	return parsed if parsed is Dictionary else null

func save_player_state(state: NightwirePlayerState, path: String = "user://saves/player_state.json") -> Dictionary:
	return save_json(path, state.snapshot())

func load_player_state(state: NightwirePlayerState, path: String = "user://saves/player_state.json") -> Dictionary:
	var result := load_json(path)
	if str(result.get("status", "")) != "accepted":
		return result
	state.reset(result.get("data", {}))
	return {"status": "accepted", "revision": state.revision}

func _failure(code: String, message: String) -> Dictionary:
	return {"status": "rejected", "code": code, "message": message}

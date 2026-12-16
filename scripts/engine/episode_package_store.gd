class_name NightwireEpisodePackageStore
extends RefCounted
## Loads already-installed, data-only episode packages. Network transport is a separate adapter.

var validator: NightwireEpisodeValidator = NightwireEpisodeValidator.new()

func load_episode_file(path: String) -> Dictionary:
	if not (path.begins_with("res://") or path.begins_with("user://")):
		return _failure("unsafe_path", "Episode file must use a project or user data path.")
	if not FileAccess.file_exists(path):
		return _failure("not_found", "Episode package file was not found.")
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _failure("read_error", "Episode package could not be opened.")
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return _failure("invalid_json", "Episode package must be a JSON object.")
	var validation := validator.validate_episode(parsed)
	if not bool(validation.get("ok", false)):
		return {"status": "rejected", "code": "invalid_episode", "errors": validation.get("errors", [])}
	return {"status": "accepted", "episode": parsed, "episode_id": str(parsed.get("id", "")), "source_path": path}

func load_installed_episode(episode_id: String) -> Dictionary:
	if not _valid_id(episode_id):
		return _failure("invalid_episode_id", "Episode ID is invalid.")
	var candidate_paths := [
		"user://episodes/" + episode_id + "/episode.json",
		"res://episodes/" + episode_id + "/episode.json"
	]
	for path in candidate_paths:
		if FileAccess.file_exists(path):
			return load_episode_file(path)
	return _failure("not_installed", "Episode is not installed on this device.")

func load_manifest_file(path: String) -> Dictionary:
	if not (path.begins_with("res://") or path.begins_with("user://")) or not FileAccess.file_exists(path):
		return _failure("manifest_not_found", "Release manifest is not available.")
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _failure("manifest_read_error", "Release manifest could not be opened.")
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return _failure("manifest_invalid_json", "Release manifest must be a JSON object.")
	var validation := validator.validate_manifest(parsed)
	if not bool(validation.get("ok", false)):
		return {"status": "rejected", "code": "invalid_manifest", "errors": validation.get("errors", [])}
	return {"status": "accepted", "manifest": parsed}

func _valid_id(value: String) -> bool:
	if value.is_empty() or value.length() > 64:
		return false
	var regex := RegEx.new()
	regex.compile("^[a-zA-Z0-9][a-zA-Z0-9_.-]*$")
	return regex.search(value) != null

func _failure(code: String, message: String) -> Dictionary:
	return {"status": "rejected", "code": code, "message": message}

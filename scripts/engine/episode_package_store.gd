class_name NightwireEpisodePackageStore
extends RefCounted
## Loads and atomically installs validated, data-only episode packages.

const MAX_PACKAGE_BYTES := 5 * 1024 * 1024

var validator: NightwireEpisodeValidator = NightwireEpisodeValidator.new()

func load_episode_file(path: String) -> Dictionary:
	if not _valid_episode_file_path(path):
		return _failure("unsafe_path", "Episode file must use a project or user data path.")
	if not FileAccess.file_exists(path):
		return _failure("not_found", "Episode package file was not found.")
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _failure("read_error", "Episode package could not be opened.")
	var parser := JSON.new()
	var parse_error := parser.parse(file.get_as_text())
	file.close()
	if parse_error != OK or not parser.data is Dictionary:
		return _failure("invalid_json", "Episode package must be a valid JSON object.")
	var episode: Dictionary = parser.data
	var validation := validator.validate_episode(episode)
	if not bool(validation.get("ok", false)):
		return {"status": "rejected", "code": "invalid_episode", "errors": validation.get("errors", [])}
	return {"status": "accepted", "episode": episode, "episode_id": str(episode.get("id", "")), "source_path": path}

## Validate before writing, verify the release digest, then replace the installed
## package with a same-directory rename. The previous package is restored if
## activation of the staged file fails.
func install_episode_package(package_text: String, expected_sha256: String = "") -> Dictionary:
	var package_bytes := package_text.to_utf8_buffer()
	if package_bytes.is_empty() or package_bytes.size() > MAX_PACKAGE_BYTES:
		return _failure("package_size_invalid", "Episode package is empty or exceeds the 5 MiB limit.")
	var digest_context := HashingContext.new()
	if digest_context.start(HashingContext.HASH_SHA256) != OK or digest_context.update(package_bytes) != OK:
		return _failure("checksum_unavailable", "Episode package checksum could not be calculated.")
	var digest := digest_context.finish().hex_encode()
	var expected := expected_sha256.to_lower().trim_prefix("sha256:")
	if not expected.is_empty() and (expected.length() != 64 or digest != expected):
		return _failure("checksum_mismatch", "Episode package checksum does not match the release manifest.")
	var parser := JSON.new()
	if parser.parse(package_text) != OK or not parser.data is Dictionary:
		return _failure("invalid_json", "Episode package must be a valid JSON object.")
	var episode: Dictionary = parser.data
	var validation := validator.validate_episode(episode)
	if not bool(validation.get("ok", false)):
		return {"status": "rejected", "code": "invalid_episode", "errors": validation.get("errors", [])}
	var episode_id := str(episode.get("id", ""))
	if not _valid_id(episode_id):
		return _failure("invalid_episode_id", "Episode ID is invalid.")
	var directory := "user://episodes/" + episode_id
	var directory_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		return _failure("install_directory_error", "Episode installation directory could not be created.")
	var final_path := directory + "/episode.json"
	var staged_path := directory + "/episode.json.tmp"
	var backup_path := directory + "/episode.json.bak"
	var staged_absolute := ProjectSettings.globalize_path(staged_path)
	var final_absolute := ProjectSettings.globalize_path(final_path)
	var backup_absolute := ProjectSettings.globalize_path(backup_path)
	if FileAccess.file_exists(staged_path):
		DirAccess.remove_absolute(staged_absolute)
	var staged_file := FileAccess.open(staged_path, FileAccess.WRITE)
	if staged_file == null:
		return _failure("install_write_error", "Episode package could not be staged.")
	staged_file.store_buffer(package_bytes)
	staged_file.flush()
	staged_file.close()
	if not FileAccess.file_exists(staged_path) or FileAccess.get_sha256(staged_path) != digest:
		DirAccess.remove_absolute(staged_absolute)
		return _failure("staged_verification_failed", "Staged episode package failed checksum verification.")
	if FileAccess.file_exists(backup_path):
		DirAccess.remove_absolute(backup_absolute)
	var had_previous := FileAccess.file_exists(final_path)
	if had_previous:
		var backup_error := DirAccess.rename_absolute(final_absolute, backup_absolute)
		if backup_error != OK:
			DirAccess.remove_absolute(staged_absolute)
			return _failure("backup_error", "Existing episode package could not be preserved.")
	var install_error := DirAccess.rename_absolute(staged_absolute, final_absolute)
	if install_error != OK:
		if had_previous:
			DirAccess.rename_absolute(backup_absolute, final_absolute)
		DirAccess.remove_absolute(staged_absolute)
		return _failure("install_commit_error", "Episode package could not be activated; the previous version was preserved.")
	if FileAccess.file_exists(backup_path):
		DirAccess.remove_absolute(backup_absolute)
	return {"status": "accepted", "episode_id": episode_id, "sha256": digest, "path": final_path}

func load_installed_episode(episode_id: String) -> Dictionary:
	if not _valid_id(episode_id):
		return _failure("invalid_episode_id", "Episode ID is invalid.")
	var installed_directory := "user://episodes/" + episode_id
	var installed_path := installed_directory + "/episode.json"
	var backup_path := installed_directory + "/episode.json.bak"
	var staged_path := installed_directory + "/episode.json.tmp"
	var installed_absolute := ProjectSettings.globalize_path(installed_path)
	var backup_absolute := ProjectSettings.globalize_path(backup_path)
	var staged_absolute := ProjectSettings.globalize_path(staged_path)
	if FileAccess.file_exists(installed_path):
		var installed_result := load_episode_file(installed_path)
		if str(installed_result.get("status", "")) == "accepted":
			if FileAccess.file_exists(backup_path):
				DirAccess.remove_absolute(backup_absolute)
			if FileAccess.file_exists(staged_path):
				DirAccess.remove_absolute(staged_absolute)
			return installed_result
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(installed_absolute)
			var recovery_error := DirAccess.rename_absolute(backup_absolute, installed_absolute)
			if recovery_error != OK:
				return _failure("install_recovery_failed", "The installed episode is invalid and its previous version could not be restored.")
			var recovered_result := load_episode_file(installed_path)
			if str(recovered_result.get("status", "")) == "accepted":
				if FileAccess.file_exists(staged_path):
					DirAccess.remove_absolute(staged_absolute)
				return recovered_result
			return _failure("install_recovery_invalid", "The previous episode package was restored but failed validation.")
		return installed_result
	if FileAccess.file_exists(backup_path):
		var recovery_error := DirAccess.rename_absolute(backup_absolute, installed_absolute)
		if recovery_error != OK:
			return _failure("install_recovery_failed", "The previous episode package exists but could not be restored.")
		var recovered_result := load_episode_file(installed_path)
		if str(recovered_result.get("status", "")) == "accepted":
			if FileAccess.file_exists(staged_path):
				DirAccess.remove_absolute(staged_absolute)
			return recovered_result
		return _failure("install_recovery_invalid", "The previous episode package was restored but failed validation.")
	if FileAccess.file_exists(staged_path):
		DirAccess.remove_absolute(staged_absolute)
	var bundled_path := "res://episodes/" + episode_id + "/episode.json"
	if FileAccess.file_exists(bundled_path):
		return load_episode_file(bundled_path)
	return _failure("not_installed", "Episode is not installed on this device.")

func load_manifest_file(path: String) -> Dictionary:
	if not _valid_episode_file_path(path) or not FileAccess.file_exists(path):
		return _failure("manifest_not_found", "Release manifest is not available.")
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _failure("manifest_read_error", "Release manifest could not be opened.")
	var parser := JSON.new()
	var parse_error := parser.parse(file.get_as_text())
	file.close()
	if parse_error != OK or not parser.data is Dictionary:
		return _failure("manifest_invalid_json", "Release manifest must be a valid JSON object.")
	var validation := validator.validate_manifest(parser.data)
	if not bool(validation.get("ok", false)):
		return {"status": "rejected", "code": "invalid_manifest", "errors": validation.get("errors", [])}
	return {"status": "accepted", "manifest": parser.data}


## Return only published episodes compatible with this client. The manifest is
## treated as untrusted data and is revalidated at the catalogue boundary.
func get_released_catalogue(manifest_data: Dictionary, engine_version: String) -> Dictionary:
	var manifest_validation := validator.validate_manifest(manifest_data)
	if not bool(manifest_validation.get("ok", false)):
		return {"status": "rejected", "code": "invalid_manifest", "errors": manifest_validation.get("errors", [])}
	if not _valid_semver(engine_version):
		return _failure("invalid_engine_version", "The running engine version is invalid.")
	var available: Array[Dictionary] = []
	for entry_value in manifest_data.get("episodes", []):
		var entry: Dictionary = entry_value
		if not bool(entry.get("released", false)):
			continue
		if _compare_versions(engine_version, str(entry.get("minimum_engine_version", "0.0.0"))) < 0:
			continue
		available.append(entry.duplicate(true))
	return {"status": "accepted", "episodes": available, "count": available.size()}

func _valid_episode_file_path(path: String) -> bool:
	if not (path.begins_with("res://") or path.begins_with("user://")):
		return false
	if path.contains("\\\\") or path.contains("?") or path.contains("#"):
		return false
	var separator := path.find("://")
	var relative_path := path.substr(separator + 3)
	if relative_path.is_empty() or path.simplify_path() != path:
		return false
	for segment in relative_path.split("/"):
		if segment.is_empty() or segment == "." or segment == "..":
			return false
	var regex := RegEx.new()
	regex.compile("^(res|user)://[A-Za-z0-9_./-]+$")
	return regex.search(path) != null

func _valid_semver(value: String) -> bool:
	var regex := RegEx.new()
	regex.compile("^[0-9]+\\.[0-9]+\\.[0-9]+$")
	return regex.search(value) != null

func _compare_versions(left: String, right: String) -> int:
	var left_parts := left.split(".")
	var right_parts := right.split(".")
	for index in range(3):
		var a := int(left_parts[index])
		var b := int(right_parts[index])
		if a < b:
			return -1
		if a > b:
			return 1
	return 0

func _valid_id(value: String) -> bool:
	if value.is_empty() or value.length() > 64:
		return false
	var regex := RegEx.new()
	regex.compile("^[a-zA-Z0-9][a-zA-Z0-9_.-]*$")
	return regex.search(value) != null

func _failure(code: String, message: String) -> Dictionary:
	return {"status": "rejected", "code": code, "message": message}

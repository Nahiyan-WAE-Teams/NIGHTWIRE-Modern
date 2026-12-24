class_name NightwireEpisodeReleaseClient
extends Node
## Optional HTTPS adapter for a controlled release backend. No repository
## credentials or private GitHub tokens are stored in the game client.

signal catalogue_ready(result: Dictionary)
signal episode_download_finished(episode_id: String, result: Dictionary)
signal request_failed(code: String, message: String)

const MAX_RESPONSE_BYTES := 5 * 1024 * 1024
const DEFAULT_ENGINE_API_VERSION := "1.0.0"

var package_store: NightwireEpisodePackageStore = NightwireEpisodePackageStore.new()
var base_url := ""
var engine_version := DEFAULT_ENGINE_API_VERSION
var catalogue: Array[Dictionary] = []
var _http: HTTPRequest
var _request_kind := ""
var _selected_release: Dictionary = {}

func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 30.0
	_http.body_size_limit = MAX_RESPONSE_BYTES
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)

func configure(endpoint: String, client_engine_api_version: String) -> Dictionary:
	var normalized := endpoint.strip_edges().trim_suffix("/")
	if not normalized.begins_with("https://") or normalized.contains("@") or normalized.contains("#") or normalized.contains("?"):
		return _failure("unsafe_endpoint", "Release service endpoint must be a plain HTTPS base URL.")
	if not _valid_semver(client_engine_api_version):
		return _failure("invalid_engine_version", "Client engine version must use major.minor.patch.")
	base_url = normalized
	engine_version = client_engine_api_version
	return {"status": "accepted"}

func refresh_catalogue() -> Dictionary:
	if not _configured():
		return _failure("endpoint_unconfigured", "Episode release service endpoint is not configured.")
	if _request_kind != "":
		return _failure("request_busy", "Another episode release request is already running.")
	_request_kind = "manifest"
	var error := _http.request(base_url + "/manifest.json", ["Accept: application/json"])
	if error != OK:
		_request_kind = ""
		return _failure("request_start_failed", "Could not start the release catalogue request.")
	return {"status": "pending"}

func download_episode(episode_id: String) -> Dictionary:
	if not _configured():
		return _failure("endpoint_unconfigured", "Episode release service endpoint is not configured.")
	if _request_kind != "":
		return _failure("request_busy", "Another episode release request is already running.")
	for entry in catalogue:
		if str(entry.get("id", "")) != episode_id:
			continue
		_selected_release = entry.duplicate(true)
		_request_kind = "package"
		var package_path := str(entry.get("package", ""))
		if not package_store.validator._valid_relative_path(package_path):
			_request_kind = ""
			_selected_release.clear()
			return _failure("unsafe_package_path", "Episode package URL must be a safe relative JSON path.")
		var error := _http.request(base_url + "/" + package_path, ["Accept: application/json"])
		if error != OK:
			_request_kind = ""
			_selected_release.clear()
			return _failure("request_start_failed", "Could not start the episode package download.")
		return {"status": "pending", "episode_id": episode_id}
	return _failure("release_not_found", "Episode is not present in the compatible released catalogue.")

func get_catalogue() -> Array[Dictionary]:
	return catalogue.duplicate(true)

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var completed_kind := _request_kind
	_request_kind = ""
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		var failure := _failure("http_request_failed", "Release service request failed (HTTP " + str(response_code) + ").")
		if completed_kind == "manifest":
			catalogue_ready.emit(failure)
		elif completed_kind == "package":
			episode_download_finished.emit(str(_selected_release.get("id", "")), failure)
		_selected_release.clear()
		request_failed.emit(str(failure.get("code", "")), str(failure.get("message", "")))
		return
	if body.size() > MAX_RESPONSE_BYTES:
		_finish_failure(completed_kind, "response_too_large", "Release service response exceeds the package size limit.")
		return
	if completed_kind == "manifest":
		_handle_manifest(body)
	elif completed_kind == "package":
		_handle_package(body)

func _handle_manifest(body: PackedByteArray) -> void:
	var parser := JSON.new()
	if parser.parse(body.get_string_from_utf8()) != OK or not parser.data is Dictionary:
		_finish_failure("manifest", "invalid_manifest_json", "Release catalogue response is not a valid JSON object.")
		return
	var filtered := package_store.get_released_catalogue(parser.data, engine_version)
	if str(filtered.get("status", "")) != "accepted":
		catalogue_ready.emit(filtered)
		request_failed.emit(str(filtered.get("code", "invalid_manifest")), "Release catalogue failed validation.")
		return
	catalogue = filtered.get("episodes", [])
	catalogue_ready.emit({"status": "accepted", "episodes": get_catalogue(), "count": catalogue.size()})

func _handle_package(body: PackedByteArray) -> void:
	var episode_id := str(_selected_release.get("id", ""))
	var package_text := body.get_string_from_utf8()
	var parser := JSON.new()
	if parser.parse(package_text) != OK or not parser.data is Dictionary:
		_finish_failure("package", "invalid_package_json", "Downloaded episode package is not valid JSON.")
		return
	var metadata_check := _validate_release_metadata(parser.data, _selected_release)
	if str(metadata_check.get("status", "")) != "accepted":
		_finish_failure("package", str(metadata_check.get("code", "release_metadata_mismatch")), str(metadata_check.get("message", "Downloaded package metadata does not match its release manifest.")))
		return
	var checksum := str(_selected_release.get("checksum", ""))
	var installed := package_store.install_episode_package(package_text, checksum)
	if str(installed.get("status", "")) != "accepted":
		episode_download_finished.emit(episode_id, installed)
		request_failed.emit(str(installed.get("code", "install_failed")), str(installed.get("message", "Episode installation failed.")))
		_selected_release.clear()
		return
	_selected_release.clear()
	episode_download_finished.emit(episode_id, installed)

func _finish_failure(kind: String, code: String, message: String) -> void:
	var failure := _failure(code, message)
	if kind == "manifest":
		catalogue_ready.emit(failure)
	elif kind == "package":
		episode_download_finished.emit(str(_selected_release.get("id", "")), failure)
	_selected_release.clear()
	request_failed.emit(code, message)

func _configured() -> bool:
	return not base_url.is_empty() and is_instance_valid(_http)

func _valid_semver(value: String) -> bool:
	var regex := RegEx.new()
	regex.compile("^[0-9]+\\.[0-9]+\\.[0-9]+$")
	return regex.search(value) != null

func _failure(code: String, message: String) -> Dictionary:
	return {"status": "rejected", "code": code, "message": message}


func _validate_release_metadata(package_data: Dictionary, release_data: Dictionary) -> Dictionary:
	if str(package_data.get("id", "")) != str(release_data.get("id", "")):
		return _failure("package_identity_mismatch", "Downloaded package ID does not match its release manifest entry.")
	if str(package_data.get("version", "")) != str(release_data.get("version", "")):
		return _failure("package_version_mismatch", "Downloaded package version does not match its release manifest entry.")
	if int(package_data.get("schema_version", 0)) != int(release_data.get("schema_version", -1)):
		return _failure("package_schema_mismatch", "Downloaded package schema does not match its release manifest entry.")
	return {"status": "accepted"}

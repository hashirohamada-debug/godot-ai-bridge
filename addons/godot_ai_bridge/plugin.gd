@tool
extends EditorPlugin

const DEFAULT_REPOSITORY := "hashirohamada-debug/godot-ai-bridge"
const API_BASE := "https://api.github.com/repos/"

var dock: VBoxContainer
var repository_input: LineEdit
var branch_input: LineEdit
var token_input: LineEdit
var status_label: Label
var request_node: HTTPRequest

var pending_paths: Array[String] = []
var active_repository := ""
var active_branch := ""
var active_token := ""
var manifest_loaded := false
var current_path := ""

func _enter_tree() -> void:
	_build_dock()
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, dock)

func _exit_tree() -> void:
	if is_instance_valid(dock):
		remove_control_from_docks(dock)
		dock.queue_free()

func _build_dock() -> void:
	dock = VBoxContainer.new()
	dock.name = "AI Bridge"
	dock.custom_minimum_size = Vector2(270, 0)

	var title := Label.new()
	title.text = "Godot AI Bridge"
	dock.add_child(title)

	repository_input = LineEdit.new()
	repository_input.placeholder_text = "owner/repository"
	repository_input.text = DEFAULT_REPOSITORY
	dock.add_child(repository_input)

	branch_input = LineEdit.new()
	branch_input.placeholder_text = "Branch"
	branch_input.text = "main"
	dock.add_child(branch_input)

	token_input = LineEdit.new()
	token_input.placeholder_text = "GitHub token (Contents: Read-only)"
	token_input.secret = true
	dock.add_child(token_input)

	var check_button := Button.new()
	check_button.text = "Check and apply updates"
	check_button.pressed.connect(_start_sync)
	dock.add_child(check_button)

	status_label = Label.new()
	status_label.text = "Enter a GitHub token to check for updates."
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dock.add_child(status_label)

	request_node = HTTPRequest.new()
	request_node.timeout = 30.0
	request_node.request_completed.connect(_on_request_completed)
	dock.add_child(request_node)

func _start_sync() -> void:
	if request_node.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		status_label.text = "A request is already running."
		return

	active_repository = repository_input.text.strip_edges().trim_suffix("/")
	active_branch = branch_input.text.strip_edges()
	active_token = token_input.text.strip_edges()

	if active_repository.is_empty() or active_branch.is_empty() or active_token.is_empty():
		status_label.text = "Enter repository, branch, and GitHub token."
		return
	if active_repository.count("/") != 1 or active_repository.contains(" ") or active_repository.ends_with("."):
		status_label.text = "Repository must be owner/name, without a final dot."
		return

	pending_paths.clear()
	manifest_loaded = false
	current_path = ""
	status_label.text = "Checking bridge manifest..."
	var url := API_BASE + active_repository + "/contents/bridge_manifest.json?ref=" + active_branch.uri_encode()
	_request_url(url)

func _request_url(url: String) -> void:
	var headers := PackedStringArray([
		"Accept: application/vnd.github+json",
		"Authorization: Bearer " + active_token,
		"X-GitHub-Api-Version: 2022-11-28"
	])
	var err := request_node.request(url, headers)
	if err != OK:
		_finish_with_error("Could not start request. Error: " + str(err))

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		_finish_with_error("Network error. Check your connection and try again.")
		return

	if response_code < 200 or response_code >= 300:
		var message := "GitHub returned HTTP " + str(response_code) + "."
		if response_code == 401 or response_code == 403:
			message += " Check token validity and Contents: Read-only permission."
		elif response_code == 404:
			message += " Check repository name, branch, and bridge_manifest.json."
		_finish_with_error(message)
		return

	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		_finish_with_error("GitHub returned an invalid JSON response.")
		return

	if not manifest_loaded:
		_process_manifest(parsed)
	else:
		_process_file_response(parsed)

func _process_manifest(data: Dictionary) -> void:
	var manifest_text := _decode_github_content(data)
	if manifest_text.is_empty():
		_finish_with_error("Could not decode bridge_manifest.json.")
		return

	var manifest = JSON.parse_string(manifest_text)
	if typeof(manifest) != TYPE_DICTIONARY or typeof(manifest.get("files", null)) != TYPE_ARRAY:
		_finish_with_error("Manifest format is invalid. Expected a files array.")
		return

	var delete_entries = manifest.get("delete", [])
	if typeof(delete_entries) == TYPE_ARRAY:
		for entry in delete_entries:
			if typeof(entry) == TYPE_STRING:
				var delete_path := _safe_project_path(entry)
				if not delete_path.is_empty():
					_delete_project_path(delete_path)

	for entry in manifest["files"]:
		if typeof(entry) == TYPE_STRING:
			var safe_path := _safe_project_path(entry)
			if not safe_path.is_empty() and not pending_paths.has(safe_path):
				pending_paths.append(safe_path)

	if pending_paths.is_empty():
		_finish_with_error("Manifest contains no approved project files.")
		return

	manifest_loaded = true
	status_label.text = "Manifest loaded. Downloading " + str(pending_paths.size()) + " file(s)..."
	_request_next_file()

func _process_file_response(data: Dictionary) -> void:
	var content := _decode_github_content(data)
	if not data.has("content") or str(data.get("encoding", "")) != "base64":
		_finish_with_error("GitHub returned invalid file content for " + current_path + ".")
		return

	if not _write_project_file(current_path, content):
		_finish_with_error("Could not write " + current_path + ".")
		return

	pending_paths.pop_front()
	if pending_paths.is_empty():
		EditorInterface.get_resource_filesystem().scan()
		status_label.text = "Sync complete. " + current_path + " and all listed files were updated."
		active_token = ""
		return

	status_label.text = "Applied " + current_path + ". Remaining: " + str(pending_paths.size())
	_request_next_file()

func _request_next_file() -> void:
	if pending_paths.is_empty():
		return
	current_path = pending_paths[0]
	var encoded_path := "/".join(current_path.split("/").map(func(part: String) -> String: return part.uri_encode()))
	var url := API_BASE + active_repository + "/contents/" + encoded_path + "?ref=" + active_branch.uri_encode()
	_request_url(url)

func _decode_github_content(data: Dictionary) -> String:
	if str(data.get("encoding", "")) != "base64" or not data.has("content"):
		return ""
	var encoded := str(data["content"]).replace("\n", "").replace("\r", "").strip_edges()
	return Marshalls.base64_to_utf8(encoded)

func _safe_project_path(path: String) -> String:
	if path.is_empty() or path.begins_with("/") or path.contains("..") or path.contains("\\"):
		return ""
	if path.begins_with(".godot/") or path.begins_with("addons/godot_ai_bridge/"):
		return ""
	return path

func _write_project_file(path: String, content: String) -> bool:
	var full_path := "res://" + path
	var directory := full_path.get_base_dir()
	var absolute_directory := ProjectSettings.globalize_path(directory)
	var make_error := DirAccess.make_dir_recursive_absolute(absolute_directory)
	if make_error != OK and make_error != ERR_ALREADY_EXISTS:
		return false
	var file := FileAccess.open(full_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(content)
	file.close()
	return file.get_error() == OK

func _finish_with_error(message: String) -> void:
	status_label.text = message
	pending_paths.clear()
	manifest_loaded = false
	current_path = ""
	active_token = ""

func _delete_project_path(path: String) -> void:
	var full_path := "res://" + path
	var absolute_path := ProjectSettings.globalize_path(full_path)
	if DirAccess.dir_exists_absolute(absolute_path):
		_delete_directory_contents(full_path)
	elif FileAccess.file_exists(full_path):
		DirAccess.remove_absolute(absolute_path)

func _delete_directory_contents(directory_path: String) -> void:
	var directory := DirAccess.open(directory_path)
	if directory == null:
		return
	directory.list_dir_begin()
	var entry := directory.get_next()
	while not entry.is_empty():
		if entry != "." and entry != "..":
			var child_path := directory_path.path_join(entry)
			var absolute_child := ProjectSettings.globalize_path(child_path)
			if directory.current_is_dir():
				_delete_directory_contents(child_path)
			else:
				DirAccess.remove_absolute(absolute_child)
		entry = directory.get_next()
	directory.list_dir_end()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(directory_path))

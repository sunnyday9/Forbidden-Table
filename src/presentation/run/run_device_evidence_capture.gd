class_name RunDeviceEvidenceCapture
extends Node

signal capture_changed(message: String)

const FINGERPRINT_ROOTS := ["res://scenes", "res://src"]
const EVIDENCE_DIRECTORY := "user://stage3-alpha-device-evidence"

var is_recording := false
var is_stop_requested := false
var _stop_requested := false
var _started_usec := 0
var _capture_started_utc := ""
var _previous_frame_usec := 0
var _frame_intervals_ms: Array[float] = []
var _feedback_latencies_ms: Array[float] = []
var _feedback_records: Array[Dictionary] = []
var _pending_feedback: Array[Dictionary] = []
var _observed_phases: Dictionary = {}
var _observed_acts: Dictionary = {}
var _run_summary_reached := false
var _run_outcome := "ONGOING"
var _target_label := ""
var _run_id := ""
var _content_version := ""
var _starting_pool_profile := ""
var _starting_pool_hash := ""

func start_capture(
	target_label: String,
	run_id: String,
	content_version: String,
	starting_pool_profile: String = "",
	starting_pool_hash: String = "",
) -> bool:
	if is_recording:
		return false
	_target_label = target_label.strip_edges()
	if _target_label.is_empty():
		_target_label = "Unspecified device"
	_run_id = run_id
	_content_version = content_version
	_starting_pool_profile = starting_pool_profile
	_starting_pool_hash = starting_pool_hash
	_started_usec = Time.get_ticks_usec()
	_capture_started_utc = Time.get_datetime_string_from_system(true)
	_previous_frame_usec = 0
	_frame_intervals_ms.clear()
	_feedback_latencies_ms.clear()
	_feedback_records.clear()
	_pending_feedback.clear()
	_observed_phases.clear()
	_observed_acts.clear()
	_run_summary_reached = false
	_run_outcome = "ONGOING"
	_stop_requested = false
	is_stop_requested = false
	is_recording = true
	if not RenderingServer.frame_post_draw.is_connected(_on_frame_post_draw):
		RenderingServer.frame_post_draw.connect(_on_frame_post_draw)
	capture_changed.emit("Recording device evidence. Finish the Run Summary, then choose Stop & Save.")
	return true

func note_run_state(phase: String, act_index: int, run_outcome: String = "ONGOING") -> void:
	if not is_recording:
		return
	_observed_phases[phase] = true
	_observed_acts[str(act_index)] = true
	if phase == "RUN_SUMMARY":
		_run_summary_reached = true
	if run_outcome != "ONGOING":
		_run_outcome = run_outcome

func note_starting_pool(profile_id: String, profile_hash: String) -> void:
	if not is_recording:
		return
	_starting_pool_profile = profile_id
	_starting_pool_hash = profile_hash

func note_accepted_command(accepted_at_usec: int, action_id: String) -> void:
	if not is_recording:
		return
	_pending_feedback.append({"accepted_at_usec": accepted_at_usec, "action_id": action_id})

func request_stop() -> void:
	if not is_recording or _stop_requested:
		return
	_stop_requested = true
	is_stop_requested = true
	capture_changed.emit("Saving after the next rendered frame…")

func _on_frame_post_draw() -> void:
	if not is_recording:
		return
	var now_usec := Time.get_ticks_usec()
	if _previous_frame_usec > 0:
		_frame_intervals_ms.append(float(now_usec - _previous_frame_usec) / 1000.0)
	_previous_frame_usec = now_usec
	for pending in _pending_feedback:
		var latency_ms := maxf(0.0, float(now_usec - int(pending.get("accepted_at_usec", now_usec))) / 1000.0)
		_feedback_latencies_ms.append(latency_ms)
		_feedback_records.append({"action_id": str(pending.get("action_id", "")), "latency_ms": latency_ms})
	_pending_feedback.clear()
	if _stop_requested:
		_finish_capture(now_usec)

func _finish_capture(finished_usec: int) -> void:
	var duration_seconds := maxf(0.0, float(finished_usec - _started_usec) / 1000000.0)
	var payload := {
		"schema": "forbidden_table.stage3_device_evidence.v1",
		"capture_started_utc": _capture_started_utc,
		"capture_finished_utc": Time.get_datetime_string_from_system(true),
		"target_label": _target_label,
		"run_id": _run_id,
		"content_version": _content_version,
		"project_version": str(ProjectSettings.get_setting("application/config/version", "unspecified")),
		"starting_pool_profile": _starting_pool_profile,
		"starting_pool_hash": _starting_pool_hash,
		"build_fingerprint_sha256": _build_fingerprint(),
		"environment": _environment_snapshot(),
		"capture": {
			"duration_seconds": duration_seconds,
			"run_summary_reached": _run_summary_reached,
			"run_outcome": _run_outcome,
			"two_act_victory_reached": _run_summary_reached and _observed_acts.has("2") and _run_outcome == "VICTORY",
			"act_indices_observed": _sorted_keys(_observed_acts),
			"phases_observed": _sorted_keys(_observed_phases),
			"accepted_command_count": _feedback_records.size() + _pending_feedback.size(),
		},
		"measurements": {
			"frame_metric": "Godot frame_post_draw interval; milliseconds",
			"frame_sample_count": _frame_intervals_ms.size(),
			"frame_interval_ms_p50": _percentile(_frame_intervals_ms, 0.50),
			"frame_interval_ms_p95": _percentile(_frame_intervals_ms, 0.95),
			"feedback_metric": "action submission to next frame_post_draw after an accepted command; milliseconds",
			"feedback_sample_count": _feedback_records.size(),
			"feedback_latency_ms_p50": _percentile(_feedback_latencies_ms, 0.50),
			"feedback_latency_ms_p95": _percentile(_feedback_latencies_ms, 0.95),
		},
		"raw_samples": {
			"frame_interval_ms": _frame_intervals_ms.duplicate(),
			"feedback": _feedback_records.duplicate(true),
		},
	}
	var directory_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(EVIDENCE_DIRECTORY))
	if directory_error != OK:
		_reset_after_save_failure()
		capture_changed.emit("Could not create evidence folder (error %d)." % directory_error)
		return
	var timestamp := Time.get_datetime_string_from_system(true).replace(":", "-")
	var evidence_path := "%s/device-evidence-%s.json" % [EVIDENCE_DIRECTORY, timestamp]
	var evidence_file := FileAccess.open(evidence_path, FileAccess.WRITE)
	if evidence_file == null:
		var open_error := FileAccess.get_open_error()
		_reset_after_save_failure()
		capture_changed.emit("Could not write evidence file (error %d)." % open_error)
		return
	evidence_file.store_string(JSON.stringify(payload, "\t", true, true) + "\n")
	var write_error := evidence_file.get_error()
	evidence_file.close()
	if write_error != OK:
		_reset_after_save_failure()
		capture_changed.emit("Could not finish evidence file (error %d)." % write_error)
		return
	is_recording = false
	_stop_requested = false
	is_stop_requested = false
	RenderingServer.frame_post_draw.disconnect(_on_frame_post_draw)
	capture_changed.emit("Saved %s" % ProjectSettings.globalize_path(evidence_path))

func _reset_after_save_failure() -> void:
	is_recording = false
	_stop_requested = false
	is_stop_requested = false
	if RenderingServer.frame_post_draw.is_connected(_on_frame_post_draw):
		RenderingServer.frame_post_draw.disconnect(_on_frame_post_draw)

func _environment_snapshot() -> Dictionary:
	var screen_size := DisplayServer.screen_get_size()
	return {
		"os_name": OS.get_name(),
		"os_version": OS.get_version(),
		"processor": OS.get_processor_name(),
		"video_adapter": RenderingServer.get_video_adapter_name(),
		"video_vendor": RenderingServer.get_video_adapter_vendor(),
		"screen_width": screen_size.x,
		"screen_height": screen_size.y,
		"viewport_width": get_viewport().get_visible_rect().size.x if get_viewport() != null else 0.0,
		"viewport_height": get_viewport().get_visible_rect().size.y if get_viewport() != null else 0.0,
		"godot_version": Engine.get_version_info().get("string", "unknown"),
		"project_version": str(ProjectSettings.get_setting("application/config/version", "unspecified")),
		"renderer": str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "unknown")),
	}

func _build_fingerprint() -> String:
	var context := HashingContext.new()
	if context.start(HashingContext.HASH_SHA256) != OK:
		return "unavailable"
	var paths: Array[String] = ["res://project.godot"]
	for root in FINGERPRINT_ROOTS:
		_collect_source_paths(root, paths)
	paths.sort()
	for path in paths:
		var source_file := FileAccess.open(path, FileAccess.READ)
		if source_file == null:
			return "unavailable"
		var path_bytes := path.to_utf8_buffer()
		var source_bytes := source_file.get_buffer(source_file.get_length())
		source_file.close()
		context.update(("%d:" % path_bytes.size()).to_utf8_buffer())
		context.update(path_bytes)
		context.update(("%d:" % source_bytes.size()).to_utf8_buffer())
		context.update(source_bytes)
	return context.finish().hex_encode()

func _collect_source_paths(directory_path: String, paths: Array[String]) -> void:
	var directory := DirAccess.open(directory_path)
	if directory == null:
		return
	var files := directory.get_files()
	files.sort()
	for file_name in files:
		if file_name.get_extension() in ["gd", "tscn", "tres"]:
			paths.append(directory_path.path_join(file_name))
	var directories := directory.get_directories()
	directories.sort()
	for child_directory in directories:
		_collect_source_paths(directory_path.path_join(child_directory), paths)

func _percentile(values: Array[float], quantile: float):
	if values.is_empty():
		return null
	var ordered := values.duplicate()
	ordered.sort()
	var index := clampi(int(ceil(float(ordered.size()) * quantile)) - 1, 0, ordered.size() - 1)
	return ordered[index]

func _sorted_keys(values: Dictionary) -> Array[String]:
	var keys: Array[String] = []
	for key in values.keys():
		keys.append(str(key))
	keys.sort()
	return keys

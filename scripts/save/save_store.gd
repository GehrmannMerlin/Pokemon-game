extends RefCounted
## 本地存档底层存储：隔离根目录、原子写入、备份与跨进程排他锁。
## UI 不直接调用本类；正式档校验与事务由 player_save_service.gd 负责。

enum State { EMPTY, VALID, RECOVERABLE, CORRUPTED, VERSION_TOO_HIGH, IO_ERROR, LOCKED }

const TMP_SUFFIX := ".tmp"
const BAK_SUFFIX := ".bak"
const BAK_TMP_SUFFIX := ".bak.tmp"
const PREV_SUFFIX := ".prev"

var root_dir := "user://"
var fail_at := ""
var simulate_io_error := false
var _held_lock_path := ""


func _init(root: String = "user://") -> void:
	set_root(root)


func set_root(root: String) -> void:
	var normalized := root.replace("\\", "/")
	if not normalized.ends_with("/"):
		normalized += "/"
	root_dir = normalized


func path_of(relative: String) -> String:
	return root_dir + relative.trim_prefix("/")


func exists(relative: String) -> bool:
	return FileAccess.file_exists(path_of(relative))


func dir_exists(relative: String) -> bool:
	var full := path_of(relative)
	return DirAccess.dir_exists_absolute(full) or DirAccess.dir_exists_absolute(full.trim_suffix("/"))


func ensure_parent(relative: String) -> bool:
	var full := path_of(relative)
	var parent := full.get_base_dir()
	if parent.is_empty():
		return true
	var err := DirAccess.make_dir_recursive_absolute(parent)
	return err == OK or DirAccess.dir_exists_absolute(parent)


func _check_fault(stage: String) -> bool:
	if not fail_at.is_empty() and fail_at == stage:
		# 故障注入只触发一次，模拟进程在该点被中断后的下一次重试。
		fail_at = ""
		return true
	return false


func _io_fail(stage: String, message: String = "") -> Dictionary:
	return {"ok": false, "code": "io_error", "stage": stage,
		"message": message if not message.is_empty() else "读写失败，请重试"}


func _write_text(relative: String, text: String) -> bool:
	if simulate_io_error:
		return false
	if not ensure_parent(relative):
		return false
	var file := FileAccess.open(path_of(relative), FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok


func _read_raw(relative: String) -> Dictionary:
	if simulate_io_error:
		return {"ok": false, "code": "io_error"}
	if not FileAccess.file_exists(path_of(relative)):
		return {"ok": false, "code": "missing"}
	var file := FileAccess.open(path_of(relative), FileAccess.READ)
	if file == null:
		return {"ok": false, "code": "io_error"}
	var text := file.get_as_text()
	var err := file.get_error()
	file.close()
	if err != OK and err != ERR_FILE_EOF:
		return {"ok": false, "code": "io_error"}
	return {"ok": true, "text": text}


func _copy_file(from_relative: String, to_relative: String) -> bool:
	if simulate_io_error or _check_fault("copy"):
		return false
	if not exists(from_relative) or not ensure_parent(to_relative):
		return false
	var source := FileAccess.open(path_of(from_relative), FileAccess.READ)
	if source == null:
		return false
	var data := source.get_buffer(source.get_length())
	source.close()
	var target := FileAccess.open(path_of(to_relative), FileAccess.WRITE)
	if target == null:
		return false
	target.store_buffer(data)
	target.flush()
	var ok := target.get_error() == OK
	target.close()
	return ok


func read_json(relative: String) -> Dictionary:
	var raw := _read_raw(relative)
	if not raw.get("ok", false):
		return raw
	var text := String(raw.text)
	if text.strip_edges().is_empty():
		return {"ok": false, "code": "corrupted", "message": "文件内容为空"}
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return {"ok": false, "code": "corrupted", "message": "文件不是有效的 JSON 对象"}
	var parsed: Variant = parser.data
	if parsed == null or not (parsed is Dictionary):
		return {"ok": false, "code": "corrupted", "message": "文件不是有效的 JSON 对象"}
	return {"ok": true, "data": _normalize_numbers(parsed)}


func _normalize_numbers(value: Variant) -> Variant:
	if value is Dictionary:
		var result := {}
		for key: Variant in value:
			result[key] = _normalize_numbers(value[key])
		return result
	if value is Array:
		var items: Array = []
		for item: Variant in value:
			items.append(_normalize_numbers(item))
		return items
	if value is float and is_finite(value) and value == floor(value) and abs(value) < 9.0e15:
		return int(value)
	return value


## 写临时档 -> 读回校验 -> 轮换备份 -> 替换主档 -> 复核。
## validator(data) 返回 {ok, code, message}；expected_kind 作为 version/kind 快速校验参数传入。
func write_json_atomic(relative: String, data: Dictionary, validator: Callable,
		expected_kind: String = "", expected_slot: String = "") -> Dictionary:
	if simulate_io_error:
		return _io_fail("open", "读写失败，请重试")
	if not ensure_parent(relative):
		return _io_fail("mkdir", "无法创建存档目录")
	var text := JSON.stringify(data, "\t")
	var tmp := relative + TMP_SUFFIX
	if not _write_text(tmp, text):
		return _io_fail("tmp", "写入临时档失败")
	var read_tmp := read_json(tmp)
	if not read_tmp.get("ok", false):
		return _io_fail("tmp_verify", "临时档回读失败")
	var checked: Dictionary = validator.call(read_tmp.data, expected_kind, expected_slot)
	if not checked.get("ok", false):
		remove(tmp)
		return {"ok": false, "code": String(checked.get("code", "validation_failed")),
			"message": String(checked.get("message", "存档校验失败"))}
	if _check_fault("after_tmp"):
		return {"ok": false, "code": "interrupted", "stage": "after_tmp", "message": "写入中断"}
	var had_valid_primary := false
	if FileAccess.file_exists(path_of(relative)):
		var old := read_json(relative)
		if old.get("ok", false):
			var old_checked: Dictionary = validator.call(old.data, expected_kind, expected_slot)
			had_valid_primary = old_checked.get("ok", false)
		if had_valid_primary:
			var backup := _install_backup_from(relative, BAK_SUFFIX)
			if not backup.get("ok", false):
				remove(tmp)
				return backup
	if _check_fault("before_replace"):
		return {"ok": false, "code": "interrupted", "stage": "before_replace", "message": "替换中断"}
	# 替换主档前保留上一份主档；Windows 目标已存在时先改名再落位。
	var prev := relative + PREV_SUFFIX
	if FileAccess.file_exists(path_of(prev)):
		DirAccess.remove_absolute(path_of(prev))
	if FileAccess.file_exists(path_of(relative)):
		var moved := DirAccess.rename_absolute(path_of(relative), path_of(prev))
		if moved != OK:
			remove(tmp)
			return _io_fail("replace", "无法替换主档")
	var renamed := DirAccess.rename_absolute(path_of(tmp), path_of(relative))
	if renamed != OK:
		if FileAccess.file_exists(path_of(prev)):
			DirAccess.rename_absolute(path_of(prev), path_of(relative))
		remove(tmp)
		return _io_fail("replace", "无法替换主档")
	# 复核主档：读取并校验。
	var read_back := read_json(relative)
	var verified := false
	if read_back.get("ok", false):
		var v: Dictionary = validator.call(read_back.data, expected_kind, expected_slot)
		verified = v.get("ok", false)
	if not verified:
		# 只在新档不可用时回滚到上一份有效主档，绝不删除唯一副本。
		if FileAccess.file_exists(path_of(prev)):
			remove(relative)
			DirAccess.rename_absolute(path_of(prev), path_of(relative))
		return _io_fail("verify", "主档回读校验失败")
	if _check_fault("after_replace"):
		# 模拟替换主档后进程中断：保留 .prev，由恢复扫描处理。
		return {"ok": false, "code": "interrupted", "stage": "after_replace", "message": "替换后中断"}
	remove(prev)
	if not had_valid_primary:
		if _check_fault("before_backup"):
			return {"ok": false, "code": "interrupted", "stage": "before_backup", "message": "首份备份前中断"}
		var made := _install_backup_from(relative, BAK_SUFFIX)
		if not made.get("ok", false):
			return made
		if _check_fault("after_backup"):
			return {"ok": false, "code": "interrupted", "stage": "after_backup", "message": "备份后中断"}
	return {"ok": true, "path": path_of(relative)}


func BAK_SUFFIX_OF(relative: String) -> String:
	return relative + BAK_SUFFIX


func _install_backup_from(relative: String, suffix: String) -> Dictionary:
	var backup_rel := relative + suffix
	var backup_tmp := backup_rel + ".new"
	if not _copy_file(relative, backup_tmp):
		return _io_fail("backup", "无法写入备份")
	var check_primary := read_json(relative)
	if not check_primary.get("ok", false):
		remove(backup_tmp)
		return _io_fail("backup", "备份源不可读")
	var old_archive := backup_rel + ".old"
	if FileAccess.file_exists(path_of(old_archive)):
		DirAccess.remove_absolute(path_of(old_archive))
	if FileAccess.file_exists(path_of(backup_rel)):
		var moved_old := DirAccess.rename_absolute(path_of(backup_rel), path_of(old_archive))
		if moved_old != OK:
			remove(backup_tmp)
			return _io_fail("backup", "无法轮换备份")
	var placed := DirAccess.rename_absolute(path_of(backup_tmp), path_of(backup_rel))
	if placed != OK:
		if FileAccess.file_exists(path_of(old_archive)):
			DirAccess.rename_absolute(path_of(old_archive), path_of(backup_rel))
		remove(backup_tmp)
		return _io_fail("backup", "无法安装备份")
	if FileAccess.file_exists(path_of(old_archive)):
		DirAccess.remove_absolute(path_of(old_archive))
	return {"ok": true}


func remove(relative: String) -> bool:
	if simulate_io_error:
		return false
	var full := path_of(relative)
	if FileAccess.file_exists(full):
		return DirAccess.remove_absolute(full) == OK
	return true


func modified_time(relative: String) -> int:
	if not FileAccess.file_exists(path_of(relative)):
		return 0
	return FileAccess.get_modified_time(path_of(relative))


func read_text(relative: String) -> String:
	if not FileAccess.file_exists(path_of(relative)):
		return ""
	return FileAccess.get_file_as_string(path_of(relative))


func write_text(relative: String, text: String) -> bool:
	return _write_text(relative, text)


## 检查单个档案的主档、临时档、备份、上一份快照和异常原件，按可用性给出结果。
func inspect_artifact(relative: String, validator: Callable, expected_kind: String = "",
		expected_slot: String = "") -> Dictionary:
	var full := path_of(relative)
	if simulate_io_error:
		return {"state": State.IO_ERROR, "code": "io_error", "relative": relative, "path": full}
	var artifact_exists := FileAccess.file_exists(full) or FileAccess.file_exists(full + TMP_SUFFIX) \
		or FileAccess.file_exists(full + BAK_SUFFIX) or FileAccess.file_exists(full + PREV_SUFFIX) \
		or FileAccess.file_exists(full + ".corrupt")
	if not artifact_exists:
		return {"state": State.EMPTY, "code": "empty", "relative": relative, "path": full}
	var saw_version_high := false
	var saw_corrupt := false
	var invalid_code := "corrupted"
	var invalid_message := "存档损坏或无法校验"
	var backup_time := modified_time(relative + BAK_SUFFIX)
	# 主档优先；主档版本过高时直接停止，绝不改用旧备份或临时档冒充新档。
	if FileAccess.file_exists(full):
		var parsed_primary := read_json(relative)
		if bool(parsed_primary.get("ok", false)):
			var primary_check: Dictionary = validator.call(parsed_primary.data, expected_kind, expected_slot)
			if String(primary_check.get("code", "")) == "version_too_high":
				return {"state": State.VERSION_TOO_HIGH, "code": "version_too_high",
					"message": "存档版本高于当前游戏支持的版本", "path": full, "relative": relative}
			if bool(primary_check.get("ok", false)):
				return {"state": State.VALID, "code": "valid", "source": "primary", "candidate": relative,
					"data": primary_check.get("data", parsed_primary.data), "backup_time": backup_time,
					"path": full, "relative": relative, "message": String(primary_check.get("message", ""))}
			if String(primary_check.get("code", "")) == "mapping_incompatible":
				invalid_code = "mapping_incompatible"
				invalid_message = String(primary_check.get("message", "精灵目录映射已变化，原档已保留"))
		saw_corrupt = true
	var candidates: Array[String] = []
	if FileAccess.file_exists(full + PREV_SUFFIX):
		candidates.append(relative + PREV_SUFFIX)
	if FileAccess.file_exists(full + BAK_SUFFIX):
		candidates.append(relative + BAK_SUFFIX)
	if FileAccess.file_exists(full + TMP_SUFFIX):
		candidates.append(relative + TMP_SUFFIX)
	for candidate in candidates:
		var parsed := read_json(candidate)
		if not parsed.get("ok", false):
			saw_corrupt = true
			continue
		var checked: Dictionary = validator.call(parsed.data, expected_kind, expected_slot)
		if String(checked.get("code", "")) == "version_too_high":
			saw_version_high = true
			continue
		if bool(checked.get("ok", false)):
			var source := "previous" if candidate.ends_with(PREV_SUFFIX) else ("backup" if candidate.ends_with(BAK_SUFFIX) else "temporary")
			return {"state": State.RECOVERABLE, "code": "recoverable", "source": source,
				"candidate": candidate, "data": checked.get("data", parsed.data),
				"backup_time": backup_time, "path": full, "relative": relative,
				"message": String(checked.get("message", ""))}
		saw_corrupt = true
	if saw_version_high:
		return {"state": State.VERSION_TOO_HIGH, "code": "version_too_high",
			"message": "存档版本高于当前游戏支持的版本", "path": full, "relative": relative}
	return {"state": State.CORRUPTED, "code": invalid_code if saw_corrupt else "invalid",
		"message": invalid_message if saw_corrupt else "存档损坏或无法校验", "path": full, "relative": relative}


## 用主档生成同目录备份，用于恢复后补齐。
func ensure_backup(relative: String) -> bool:
	if not FileAccess.file_exists(path_of(relative)):
		return false
	return _install_backup_from(relative, BAK_SUFFIX).get("ok", false)


func preserve_corrupt(relative: String) -> String:
	if simulate_io_error or not FileAccess.file_exists(path_of(relative)):
		return ""
	var target := relative + ".corrupt"
	if FileAccess.file_exists(path_of(target)):
		target = relative + ".corrupt.%d" % Time.get_ticks_msec()
	_copy_file(relative, target)
	return path_of(target)


# ── 跨进程排他锁 ───────────────────────────────────────────
func lock_path(lock_name: String = "battle") -> String:
	return path_of("%s/session.lock" % lock_name)


func acquire_lock(lock_name: String = "battle") -> bool:
	release_lock()
	var lock_dir := lock_path(lock_name)
	var parent := lock_dir.get_base_dir()
	DirAccess.make_dir_recursive_absolute(parent)
	if DirAccess.dir_exists_absolute(lock_dir):
		if not _lock_is_stale(lock_dir):
			return false
		_force_remove_lock(lock_dir)
	if DirAccess.make_dir_absolute(lock_dir) != OK:
		# 另一进程可能在同一帧取得。
		if DirAccess.dir_exists_absolute(lock_dir) and not _lock_is_stale(lock_dir):
			return false
		_force_remove_lock(lock_dir)
		if DirAccess.make_dir_absolute(lock_dir) != OK:
			return false
	var owner := {"pid": OS.get_process_id(), "started": Time.get_unix_time_from_system(), "root": root_dir}
	_write_text("%s/owner.json" % lock_dir.trim_prefix(root_dir).trim_prefix("/"), JSON.stringify(owner))
	_held_lock_path = lock_dir
	return true


func _lock_is_stale(lock_dir: String) -> bool:
	var owner_file := lock_dir + "/owner.json"
	if not FileAccess.file_exists(owner_file):
		# 同时启动时另一实例可能刚建目录尚未写入 owner；短暂等待后再判失效。
		OS.delay_msec(80)
		if not FileAccess.file_exists(owner_file):
			return true
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(owner_file))
	if not (parsed is Dictionary):
		return true
	var pid := int(parsed.get("pid", -1))
	if pid <= 0:
		return true
	if pid == OS.get_process_id():
		return false
	return not _pid_alive(pid)


func _pid_alive(pid: int) -> bool:
	if pid <= 0:
		return false
	if OS.get_name() == "Windows":
		# Godot 的 OS.is_process_running 在 Windows 上无法可靠看到其他存活进程；用 tasklist 的 CSV 输出核对 PID。
		var output: Array = []
		var code := OS.execute("tasklist", ["/FI", "PID eq %d" % pid, "/FO", "CSV", "/NH"], output, true)
		if code != 0:
			# 无法确认时按仍在使用处理，避免误删其他窗口的锁。
			return true
		for raw_line: Variant in output:
			var line := String(raw_line).strip_edges()
			var fields := line.split(",")
			if fields.size() >= 2:
				var value := String(fields[1]).strip_edges().trim_prefix("\"").trim_suffix("\"")
				if value == str(pid):
					return true
		return false
	return OS.is_process_running(pid)


func _force_remove_lock(lock_dir: String) -> void:
	var owner_file := lock_dir + "/owner.json"
	if FileAccess.file_exists(owner_file):
		DirAccess.remove_absolute(owner_file)
	if DirAccess.dir_exists_absolute(lock_dir):
		DirAccess.remove_absolute(lock_dir)


func release_lock() -> void:
	if _held_lock_path.is_empty():
		return
	_force_remove_lock(_held_lock_path)
	_held_lock_path = ""


func is_lock_held() -> bool:
	return not _held_lock_path.is_empty()


func held_lock_path() -> String:
	return _held_lock_path

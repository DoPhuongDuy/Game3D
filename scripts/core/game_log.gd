extends Node

const CAPACITY := 80
const ROTATE_BYTES := 512 * 1024
var lines: Array[String] = []
var path: String
var errors := 0
var disk_ok := true

func _ready() -> void:
	path = EventBus.local_file("game.log")
	info("Khởi động Game3D " + ProjectSettings.get_setting("application/config/version", ""))

func info(message: String) -> void:
	_write("INFO", message)

func warn(message: String) -> void:
	_write("WARN", message)

func error(message: String) -> void:
	errors += 1
	_write("ERROR", message)

func _write(level: String, message: String) -> void:
	var line := "%s  %s  %s" % [Time.get_datetime_string_from_system(false, true), level, message.replace("\n"," ")]
	lines.append(line)
	if lines.size() > CAPACITY:
		lines.pop_front()
	disk_ok = _append(line)
	if not disk_ok or level == "ERROR":
		printerr(line)
	EventBus.logged.emit(level, message)

func _append(line: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file == null:
		return false
	if file.get_length() >= ROTATE_BYTES:
		file.close()
		if DirAccess.rename_absolute(path, path + ".old") != OK:
			return false
		file = FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			return false
	file.seek_end()
	file.store_line(line)
	file.flush()
	return file.get_error() == OK

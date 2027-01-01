extends Node

## Bán kính tính theo số cột chunk mỗi phía. Luôn có một vành đệm để
## người chơi bước qua ranh giới trong lúc các cột xa còn đang dựng.
const MIN_RADIUS := 1
const MAX_RADIUS := 6
const MIN_SPEED := 25
const MAX_SPEED := 200
const DEFAULTS := {"fps": 60, "shadows": true, "radius": 1, "sensitivity": 100, "invert_y": false}
const LIMITS := [30, 60, 120]
var _values := DEFAULTS.duplicate()
var path: String

func _ready() -> void:
	path = EventBus.local_file("settings.cfg")
	reload()

func _valid(key: String, value: Variant) -> bool:
	match key:
		"fps": return value is int and value in LIMITS
		"shadows", "invert_y": return value is bool
		"radius": return value is int and value >= MIN_RADIUS and value <= MAX_RADIUS
		"sensitivity": return value is int and value >= MIN_SPEED and value <= MAX_SPEED and value % 25 == 0
	return false

## Giữ nguyên mục video để đọc được thiết lập từ bản 0.2.0.
func _section(key: String) -> String:
	return "controls" if key in ["sensitivity","invert_y"] else "video"

func reload() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(path)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		GameLog.warn("Không đọc được cấu hình, dùng mặc định.")
	for key: String in DEFAULTS:
		var v: Variant = cfg.get_value(_section(key), key, DEFAULTS[key]) if err == OK else DEFAULTS[key]
		if not _valid(key, v):
			GameLog.warn("Giá trị không hợp lệ cho " + key)
			v = DEFAULTS[key]
		_apply(key, v)

func read(key: String) -> Variant:
	return _values.get(key)

func change(key: String, value: Variant) -> bool:
	if not _valid(key, value):
		GameLog.warn("Từ chối cấu hình " + key)
		return false
	var cfg := ConfigFile.new()
	for k: String in DEFAULTS:
		cfg.set_value(_section(k), k, value if k == key else _values[k])
	if cfg.save(path + ".tmp") != OK or DirAccess.rename_absolute(path + ".tmp", path) != OK:
		GameLog.error("Không thể lưu cấu hình.")
		return false
	_apply(key, value)
	GameLog.info("%s = %s" % [key, value])
	return true

func _apply(key: String, value: Variant) -> void:
	_values[key] = value
	if key == "fps":
		Engine.max_fps = value
	EventBus.setting_changed.emit(key, value)

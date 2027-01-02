extends Node
## Mọi cài đặt của người chơi như màn Options của Minecraft: đồ họa, điều
## khiển, âm thanh và bảng phím. Kiểm tra từng giá trị, lưu nguyên tử xuống
## settings.cfg và áp dụng ngay. Mục không hợp lệ quay về mặc định.

## Bán kính tính theo số cột chunk mỗi phía. Luôn có một vành đệm để
## người chơi bước qua ranh giới trong lúc các cột xa còn đang dựng.
const MIN_RADIUS := 1
const MAX_RADIUS := 6
const MIN_SPEED := 25
const MAX_SPEED := 200
## 0 là không giới hạn khung hình.
const LIMITS := [30, 60, 120, 144, 240, 0]
const MSAA := [0, 1, 2, 3]
const MSAA_NAMES := ["Tắt", "2×", "4×", "8×"]
## Phím mặc định của từng thao tác. Lưu thành key_<tên> trong mục [keys].
const KEY_DEFAULTS := {
	"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D,
	"walk": KEY_SHIFT, "jump": KEY_SPACE, "inventory": KEY_I,
	"swap": KEY_V, "attack": KEY_X, "heavy": KEY_C, "practice": KEY_T,
	"view": KEY_G, "turn_left": KEY_Q, "turn_right": KEY_E, "reset_view": KEY_R,
	"perspective": KEY_F5,
	# B đổi camera, K mở thư viện, F và M điều khiển vật phẩm trong thế giới.
	"build": KEY_B, "rotate_piece": KEY_F, "move_piece": KEY_M, "carve": KEY_K,
	"atlas": KEY_P, "craft": KEY_J, "drop_item": KEY_H, "collect_item": KEY_L,
}
const KEY_NAMES := {
	"forward": "Đi tới", "back": "Đi lùi", "left": "Sang trái", "right": "Sang phải",
	"walk": "Đi bộ chậm", "jump": "Nhảy", "inventory": "Kho đồ",
	"swap": "Đổi tay", "attack": "Đánh", "heavy": "Bổ mạnh", "practice": "Bia tập",
	"view": "Đổi góc nhìn", "turn_left": "Xoay trái", "turn_right": "Xoay phải", "reset_view": "Về góc chéo",
	"perspective": "Đổi ngôi nhìn",
	"build": "Xây dựng", "rotate_piece": "Xoay đồ", "move_piece": "Dời đồ", "carve": "Đục gỗ",
	"atlas": "Bản đồ", "craft": "Chế tạo", "drop_item": "Thả đồ", "collect_item": "Nhặt đồ",
}
## Phím dành riêng cho hệ thống, không cho gán vào thao tác.
const RESERVED := [KEY_ESCAPE, KEY_F3, KEY_F8, KEY_CTRL, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]
const BASE := {
	"fps": 60, "vsync": true, "fullscreen": false, "shadows": true, "radius": 1,
	"msaa": 1, "scale3d": 100, "brightness": 100, "particles": true,
	"sensitivity": 100, "invert_y": false, "auto_run": true, "scroll_invert": false,
	"volume": 80, "game_mode": 0, "perspective": 0, "fov": 75,
}
## Số chế độ chơi trong scripts/modes/modes.gd. "game_mode" lưu số thứ tự.
const MODE_COUNT := 4
## 0 góc nhìn chéo từ trên cao, 1 góc nhìn thứ nhất.
const VIEW_NAMES := ["Góc chéo", "Thứ nhất"]
static var DEFAULTS := _defaults()
var _values := DEFAULTS.duplicate()
var path: String


static func _defaults() -> Dictionary:
	var result := BASE.duplicate()
	for action: String in KEY_DEFAULTS: result["key_"+action] = KEY_DEFAULTS[action]
	return result


func _ready() -> void:
	path = EventBus.local_file("settings.cfg")
	reload()


func _valid(key: String, value: Variant) -> bool:
	if key.begins_with("key_"):
		return value is int and value >= 0 and not value in RESERVED
	match key:
		"fps": return value is int and value in LIMITS
		"msaa": return value is int and value in MSAA
		"shadows", "invert_y", "vsync", "fullscreen", "particles", "auto_run", "scroll_invert": return value is bool
		"radius": return value is int and value >= MIN_RADIUS and value <= MAX_RADIUS
		"sensitivity": return value is int and value >= MIN_SPEED and value <= MAX_SPEED and value % 25 == 0
		"scale3d": return value is int and value >= 50 and value <= 100 and value % 10 == 0
		"brightness": return value is int and value >= 50 and value <= 150 and value % 5 == 0
		"volume": return value is int and value >= 0 and value <= 100 and value % 5 == 0
		"game_mode": return value is int and value >= 0 and value < MODE_COUNT
		"fov": return value is int and value >= 50 and value <= 110 and value % 5 == 0
		"perspective": return value is int and value >= 0 and value < VIEW_NAMES.size()
	return false


## Giữ nguyên mục video và controls để đọc được thiết lập từ bản 0.2.0.
func _section(key: String) -> String:
	if key.begins_with("key_"): return "keys"
	if key in ["sensitivity","invert_y","auto_run","scroll_invert"]: return "controls"
	if key == "volume": return "audio"
	if key in ["game_mode","perspective"]: return "game"
	return "video"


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
	var next := _values.duplicate()
	next[key] = value
	if not _save(next): return false
	_apply(key, value)
	GameLog.info("%s = %s" % [key, value])
	return true


## Gán phím cho một thao tác, 0 là để trống. Nếu phím đã thuộc thao tác khác
## thì hai thao tác đổi phím cho nhau, để không bao giờ có hai thao tác trùng
## một phím.
func bind(action: String, code: int) -> bool:
	var key := "key_"+action
	if not KEY_DEFAULTS.has(action) or not _valid(key, code): return false
	var next := _values.duplicate()
	var old: int = next[key]
	var other := ""
	for name: String in KEY_DEFAULTS:
		if code > 0 and name != action and next["key_"+name] == code: other = name
	next[key] = code
	if other != "": next["key_"+other] = old
	if not _save(next): return false
	_apply(key, code)
	if other != "": _apply("key_"+other, old)
	return true


## Đưa cả nhóm về mặc định: "video", "controls", "audio" hoặc "keys".
func reset(section: String) -> void:
	var next := _values.duplicate()
	for key: String in DEFAULTS:
		if _section(key) == section: next[key] = DEFAULTS[key]
	if not _save(next): return
	for key: String in DEFAULTS:
		if _section(key) == section: _apply(key, next[key])


func key(action: String) -> int:
	return _values.get("key_"+action, KEY_DEFAULTS.get(action, 0))


## Sự kiện bàn phím có đúng phím của thao tác này không.
func is_key(event: InputEvent, action: String) -> bool:
	var code := key(action)
	return code > 0 and event is InputEventKey and event.keycode == code


func held(action: String) -> bool:
	var code := key(action)
	return code > 0 and Input.is_key_pressed(code)


static func key_name(code: int) -> String:
	return OS.get_keycode_string(code) if code > 0 else "Trống"


func _save(values: Dictionary) -> bool:
	var cfg := ConfigFile.new()
	for k: String in DEFAULTS:
		cfg.set_value(_section(k), k, values[k])
	if cfg.save(path + ".tmp") != OK or DirAccess.rename_absolute(path + ".tmp", path) != OK:
		GameLog.error("Không thể lưu cấu hình.")
		return false
	return true


func _apply(key: String, value: Variant) -> void:
	_values[key] = value
	var headless := DisplayServer.get_name() == "headless"
	match key:
		"fps": Engine.max_fps = value
		"vsync":
			if not headless: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if value else DisplayServer.VSYNC_DISABLED)
		"fullscreen":
			if not headless and is_inside_tree():
				var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if value else DisplayServer.WINDOW_MODE_WINDOWED
				if DisplayServer.window_get_mode() != mode: DisplayServer.window_set_mode(mode)
		"msaa":
			if is_inside_tree(): get_tree().root.msaa_3d = value
		"scale3d":
			if is_inside_tree(): get_tree().root.scaling_3d_scale = value / 100.0
		"volume":
			AudioServer.set_bus_volume_db(0, linear_to_db(maxf(value / 100.0, 0.0001)))
	EventBus.setting_changed.emit(key, value)

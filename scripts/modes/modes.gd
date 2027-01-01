extends RefCounted
## Các chế độ chơi, ghép từ bộ luật. Thứ tự là số lưu trong cài đặt
## "game_mode": chỉ thêm chế độ mới vào cuối để số đã lưu không đổi nghĩa.
const GameMode = preload("res://scripts/modes/game_mode.gd")
const Build = GameMode.Build
const Body = GameMode.Body
const Move = GameMode.Move
enum { SURVIVAL, CREATIVE, ADVENTURE, SPECTATOR }
static var ALL: Array = []


static func _static_init() -> void:
	# Sinh tồn: máu, thể lực, khóa đập, khối tốn khi đặt và nhặt khi phá.
	ALL.append(GameMode.new("Sinh tồn",Build.new(),Body.new(),Move.new()))
	# Sáng tạo: phá mọi khối ngay khi bấm, không hiệu ứng đập, đặt không tốn,
	# không mất máu hay thể lực, nhấn nhảy hai lần để bay.
	ALL.append(GameMode.new("Sáng tạo",Build.new(true,true,false,true),
		Body.new(false,false,true,false),Move.new(true)))
	# Phiêu lưu: không đặt, không phá khối, vẫn đánh và dùng đèn được.
	ALL.append(GameMode.new("Phiêu lưu",Build.new(false),Body.new(),Move.new()))
	# Quan sát: luôn bay, đi xuyên tường và xuyên đất, thân ẩn, không chạm vào gì.
	ALL.append(GameMode.new("Quan sát",Build.new(false),
		Body.new(false,false,false,false,false,false),Move.new(true,true,false,10.0)))


static func count() -> int:
	return ALL.size()


## Chế độ đang chơi, đọc từ cài đặt.
static func current() -> GameMode:
	return ALL[clampi(int(Settings.read("game_mode")),0,ALL.size()-1)]


static func at(index: int) -> GameMode:
	return ALL[clampi(index,0,ALL.size()-1)]

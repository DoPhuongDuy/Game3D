extends RefCounted
## Home dùng bản nháp riêng. Trong thế giới, đổi trang bị sẽ lưu ngay.
const Equipment = preload("res://scripts/player/equipment.gd")
const STYLES := ["Vệ binh","Du lâm","Lữ khách"]
const HAIR := ["593729","a54e2a","282534","d69b52","c2c2c8","375568"]
const SKIN := ["f3bb88","ffd5ae","d89667","bb7851","945237","603934"]
const CLOTH := ["5399ab","4b9671","bb4946","e29837","7964a9","354961"]
const CUTS := ["Tóc gợn","Tóc buộc","Tóc ngắn"]
const COUNTS := {"style":3,"hair":6,"skin":6,"cloth":6,"cut":3,"beard":2}
var look := {}
var gear: Equipment


func _init() -> void:
	preset(0)


## Đổi mẫu chỉ nạp bộ ngoại hình gợi ý. Không kèm đồ: mọi món phải tự
## kiếm trong game, hồ sơ chỉ phản chiếu đồ đang có trong kho của thế giới.
func preset(index: int) -> void:
	if index < 0 or index >= STYLES.size(): return
	look = {"style":index,"hair":index,"skin":[0,2,1][index],"cloth":index,"cut":index,"beard":int(index==0)}
	if not gear: gear = Equipment.new({},[])


## Đọc từng mục để một trường hỏng không làm mất phần còn lại.
static func read_profile():
	var profile = load("res://scripts/player/appearance.gd").new()
	var cfg := ConfigFile.new()
	if cfg.load(EventBus.local_file("appearance.cfg")) != OK: return profile
	for key in COUNTS:
		var value: Variant = cfg.get_value("look",key,null)
		if value is int and value>=0 and value<COUNTS[key]: profile.look[key]=value
	var saved := {}
	for slot in Equipment.SLOTS:
		saved[slot]=cfg.get_value("gear",slot,"")
	# Không có danh sách dự trữ thì coi như chưa có đồ nào, không tặng đồ.
	var stash: Variant = cfg.get_value("items","reserve",[])
	if not stash is Array: stash = []
	profile.gear = Equipment.new(saved,stash)
	return profile


func save() -> bool:
	var cfg := ConfigFile.new()
	for key in look: cfg.set_value("look",key,look[key])
	for slot in gear.worn: cfg.set_value("gear",slot,gear.worn[slot])
	cfg.set_value("items","reserve",Array(gear.reserve))
	var path := EventBus.local_file("appearance.cfg")
	return cfg.save(path+".tmp")==OK and DirAccess.rename_absolute(path+".tmp",path)==OK

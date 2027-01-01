extends RefCounted
## Một danh mục chung cho mọi thứ nằm trong kho, như Minecraft: khối, công
## cụ, vũ khí, giáp và trang sức. Mỗi ô kho là Vector2i(mã, số lượng).
## Mã dưới 256 là ID khối. Mã từ GEAR trở lên là đồ, theo thứ tự đăng ký
## trong Equipment.TYPES. Chỉ được thêm đồ mới vào CUỐI danh sách đó để mã
## của bản lưu cũ không đổi nghĩa.
const Blocks = preload("res://scripts/voxel/blocks/danh_muc.gd")
const Gear = preload("res://scripts/player/equipment.gd")
const GEAR := 1000
## Khối chồng tới 64. Đồ không chồng, mỗi ô một món.
const STACK := 64
static var _ids: Array[String] = []


static func _static_init() -> void:
	for id: String in Gear.ITEMS:
		if id != "": _ids.append(id)


static func is_gear(code: int) -> bool:
	return code >= GEAR and code-GEAR < _ids.size()


static func is_block(code: int) -> bool:
	return code > 0 and code < GEAR and Blocks.known(code)


static func known(code: int) -> bool:
	return is_block(code) or is_gear(code)


## Mã lưu của một món đồ theo id chữ. Trả 0 nếu không có.
static func code(id: String) -> int:
	var index := _ids.find(id)
	return GEAR+index if index >= 0 else 0


## Id chữ của món đồ, hoặc "" nếu mã là khối hay ô trống.
static func gear_id(item: int) -> String:
	return _ids[item-GEAR] if is_gear(item) else ""


static func gear(item: int) -> Gear.Item:
	return Gear.ITEMS.get(gear_id(item)) if is_gear(item) else null


static func limit(item: int) -> int:
	return 1 if is_gear(item) else STACK


static func title(item: int) -> String:
	if is_gear(item): return gear(item).title
	if is_block(item): return Blocks.find(item).title
	return "Ô trống"


## Ô đeo mà món này thuộc về: head, chest, main, off, neck, ears, wrist,
## finger. Khối trả "" vì chỉ cầm tay.
static func socket(item: int) -> String:
	return gear(item).slot if is_gear(item) else ""


## Một món có được đặt vào ô đeo hay không. Tay phụ nhận mọi thứ như
## Minecraft. Đầu, thân và trang sức chỉ nhận đúng loại.
static func fits(item: int, place: String) -> bool:
	if item == 0 or place == "" or place == "off": return true
	return socket(item) == place

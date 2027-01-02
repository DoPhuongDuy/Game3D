extends RefCounted
## Một danh mục chung cho mọi thứ nằm trong kho, như Minecraft: khối, công
## cụ, vũ khí, giáp và trang sức. Mỗi ô kho là Vector2i(mã, số lượng).
## Block giữ ID từ lớp voxel. Trang bị, nội thất và vật liệu tra ItemDatabase.
## Thêm mã mới ở đó, không cấp lại mã trong bản lưu cũ.
const Blocks = preload("res://scripts/voxel/blocks/danh_muc.gd")
const Gear = preload("res://scripts/player/equipment.gd")
const Furniture = preload("res://scripts/inventory/furniture_items.gd")
const DB = preload("res://scripts/inventory/item_database.gd")
const GEAR := 1000
## Khối chồng tới 64. Đồ không chồng, mỗi ô một món.
const STACK := 64
static var _keys := {}


## Đăng ký khóa cố định cho mọi hệ thống sử dụng vật phẩm.
static func _static_init() -> void:
	# Đăng ký khóa dùng trong dữ liệu NPC, nhà và dungeon. Tên dịch chỉ dùng để vẽ.
	for id in DB.GEAR_IDS:
		assert(Gear.ITEMS.has(id))
		_keys[id] = DB.GEAR_IDS[id]
	for id in DB.GOODS: _keys[DB.GOODS[id].key] = id
	for model in DB.MODEL_IDS:
		if model!="solid": _keys["furniture."+model] = Furniture.standard(model)
	_keys.merge({"wood":DB.WOOD,"item.pine":DB.WOOD,"stone":DB.STONE,"plank":DB.PLANK,"grass":DB.GRASS})
	for id in Blocks.ids():
		if id>0: _keys["block."+str(id)] = id


static func is_gear(code: int) -> bool:
	return DB.GEAR_IDS.values().has(code)


static func is_block(code: int) -> bool:
	return code > 0 and code < GEAR and Blocks.known(code)


static func known(code: int) -> bool:
	return DB.GOODS.has(code) or is_block(code) or is_gear(code) or Furniture.kind(code)!=""


## Mọi vật phẩm trong trò chơi cho bảng Sáng tạo: khối theo ID rồi tới đồ
## theo thứ tự đăng ký. Không khí không phải vật phẩm nên bị bỏ qua.
static func catalog() -> Array[int]:
	var result: Array[int] = []
	for id: int in Blocks.ids():
		if id > 0: result.append(id)
	for id in DB.GEAR_IDS.values(): result.append(id)
	for id in DB.GOODS: result.append(id)
	result.append(Furniture.standard("chest"))
	# Giữ nguyên mã vật phẩm từng lưu, chỉ lọc danh mục cấp đồ mới.
	for kind in Furniture.Catalog.READY_MADE:
		result.append(Furniture.standard(kind))
	return result


## Tra khóa tĩnh. Với mẫu đục, bên gọi cần kiểm tra thêm designs của từng thế giới.
static func code(id: String) -> int:
	if id.begins_with("design."):
		var number := id.trim_prefix("design.")
		if number.is_valid_int() and number.to_int()>=Furniture.CUSTOM and known(number.to_int()): return number.to_int()
		return 0
	return _keys.get(id,0)


## Id chữ của món đồ, hoặc "" nếu mã là khối hay ô trống.
static func gear_id(item: int) -> String:
	return DB.GEAR_IDS.find_key(item) if is_gear(item) else ""


static func gear(item: int) -> Gear.Item:
	return Gear.ITEMS.get(gear_id(item)) if is_gear(item) else null


static func limit(item: int) -> int:
	if DB.GOODS.has(item): return DB.GOODS[item].limit
	return 1 if is_gear(item) else STACK


static func title(item: int) -> String:
	if DB.GOODS.has(item): return DB.GOODS[item].title
	if is_gear(item): return gear(item).title
	if is_block(item): return Blocks.find(item).title
	var kind := Furniture.kind(item)
	if kind!="": return Furniture.Catalog.LIST[kind][0]+(" · Đã đục" if item>=Furniture.CUSTOM else "")
	return "Ô trống"


## Trả bản sao mô tả chung cho mọi chủ kho. Trạng thái cá thể nằm trong kho thế giới.
static func definition(id: int) -> Dictionary:
	if not known(id): return {}
	var result: Dictionary = DB.GOODS.get(id,{}).duplicate(true)
	result.id = id
	result.key = _keys.find_key(id) if id<Furniture.CUSTOM else "design."+str(id)
	result.title = title(id)
	result.limit = limit(id)
	result.slot = socket(id)
	if not result.has("type"):
		result.type = "block" if is_block(id) else ("equipment" if is_gear(id) else "furniture")
	if is_gear(id):
		result.bonuses = gear(id).bonuses.duplicate()
		if gear(id) is Gear.Weapon: result.type = "weapon"
		elif result.slot in ["head","chest","off"]: result.type = "armor"
	if DB.TOOLS.has(id):
		result.type = "tool"
		result.tool = DB.TOOLS[id].duplicate()
	return result

## Ô đeo mà món này thuộc về: head, chest, main, off, neck, ears, wrist,
## finger. Khối trả "" vì chỉ cầm tay.
static func socket(item: int) -> String:
	return gear(item).slot if is_gear(item) else ""


## Một món có được đặt vào ô đeo hay không. Tay phụ nhận mọi thứ như
## Minecraft. Đầu, thân và trang sức chỉ nhận đúng loại.
static func fits(item: int, place: String) -> bool:
	if item == 0 or place == "" or place == "off": return true
	return socket(item) == place

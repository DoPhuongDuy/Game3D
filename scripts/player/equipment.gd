extends RefCounted
## Mỗi món chỉ nằm ở một nơi, trong ngăn dự trữ hoặc trên người.
## Các lớp con khai báo ô đeo. ItemDatabase giữ mã lưu độc lập với thứ tự chọn ở Home.
const Item = preload("res://scripts/items/gear_item.gd")
const Weapon = preload("res://scripts/items/weapon.gd")
const TYPES := [
	preload("res://scripts/items/sun_hat.gd"),
	preload("res://scripts/items/steel_helm.gd"),
	preload("res://scripts/items/steel.gd"),
	preload("res://scripts/items/hide.gd"),
	preload("res://scripts/items/sword.gd"),
	preload("res://scripts/items/pick.gd"),
	preload("res://scripts/items/spear.gd"),
	preload("res://scripts/items/dagger.gd"),
	preload("res://scripts/items/shield.gd"),
	preload("res://scripts/items/jade.gd"),
	preload("res://scripts/items/ruby.gd"),
	preload("res://scripts/items/earrings.gd"),
	preload("res://scripts/items/bangle.gd"),
	preload("res://scripts/items/ring.gd"),
	preload("res://scripts/items/chisel.gd")
]
static var SLOTS := {
	"head":["Đầu",""], "chest":["Thân",""], "main":["Tay chính",""], "off":["Tay phụ",""],
	"neck":["Cổ",""], "ears":["Tai",""], "wrist":["Cổ tay",""], "finger":["Ngón tay",""]
}
static var ITEMS := {}
var worn := {}
var reserve: Array[String] = []


static func _static_init() -> void:
	ITEMS[""] = Item.new("","Để trống","",{},[])
	for kind in TYPES:
		var item: Item = kind.new()
		assert(not ITEMS.has(item.id) and SLOTS.has(item.slot))
		ITEMS[item.id] = item
		SLOTS[item.slot].append(item.id)


## Hồ sơ cũ chưa có ngăn đồ. Tặng mỗi mẫu một món khi chuyển phiên bản.
## Hồ sơ mới chỉ khôi phục món đang đeo và món đã lưu trong kho.
func _init(saved: Dictionary = {}, stash: Variant = null) -> void:
	for id in ITEMS:
		if id=="" or (stash is Array and not stash.has(id) and not saved.values().has(id)): continue
		reserve.append(id)
	for slot in SLOTS:
		worn[slot]=""
		var id: Variant = saved.get(slot,"")
		if id is String: equip(slot,id)


static func weapon(id: String) -> Weapon:
	return ITEMS.get(id) as Weapon


## Kiểm tra đầy đủ trước khi chuyển. Đổi dây chuyền trả dây cũ về kho.
func equip(slot: String, id: String) -> bool:
	if not SLOTS.has(slot) or not ITEMS.has(id) or SLOTS[slot].find(id)<1: return false
	if id==worn[slot]: return true
	if id!="" and not reserve.has(id): return false
	if id!="": reserve.erase(id)
	if worn[slot]!="": reserve.append(worn[slot])
	worn[slot]=id
	return true


func choices(slot: String) -> Array:
	var result := []
	for id in SLOTS[slot].slice(1):
		if id=="" or reserve.has(id) or worn[slot]==id: result.append(id)
	return result


func cycle(slot: String) -> void:
	var ids := choices(slot)
	equip(slot,ids[(ids.find(worn[slot])+1)%ids.size()])


## Chỉ tính món nằm đúng ô của nó. Kiếm cầm ở tay phụ chỉ để mang, không
## cộng công như Minecraft; khiên ở tay phụ vẫn cộng giáp.
func bonus(key: String) -> int:
	var amount := 0
	for slot in worn:
		var item: Item = ITEMS.get(worn[slot])
		if item and item.slot == slot: amount+=int(item.bonuses.get(key,0))
	return amount


## Nhận trạng thái trên người từ kho của thế giới. Kho là nơi giữ đồ thật,
## hồ sơ chỉ phản chiếu để màn Nhân vật và mô hình đọc được. Trả các ô đổi.
func mirror(body: Dictionary, spare: Array) -> Array:
	var changed := []
	for slot in worn:
		var id: String = body.get(slot,"")
		if not ITEMS.has(id): id = ""
		if worn[slot] != id:
			worn[slot] = id
			changed.append(slot)
	reserve.clear()
	for id: String in spare:
		if ITEMS.has(id): reserve.append(id)
	return changed

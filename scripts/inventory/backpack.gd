extends RefCounted
## Kho kiểu Minecraft. Mỗi ô là Vector2i(mã vật phẩm, số lượng), ô trống là
## (0,0). Chín ô đầu là thanh công cụ phím 1–9, món ở ô đang chọn là tay
## chính. Tiếp theo 27 ô chứa, rồi 7 ô đeo trên người gồm cả tay phụ.
## Luôn làm trên bản sao để có thể bỏ toàn bộ nếu ghi đĩa thất bại.
const Blocks = preload("res://scripts/voxel/blocks/danh_muc.gd")
const Items = preload("res://scripts/inventory/items.gd")
const LIMIT := Items.STACK
const BAR := 9
const PACK := 36
const SOCKETS := ["head","chest","off","neck","ears","wrist","finger"]
const SIZE := PACK + 7
## Kích thước kho của bản lưu phiên bản 1: 7 ô nhanh và 14 ô dự trữ.
const OLD_SIZE := 21
var slots: Array = []
var selected := 0


func _init() -> void:
	for i in SIZE:
		var id := Blocks.for_slot(i+1) if i < 7 else 0
		slots.append(Vector2i(id,16) if id else Vector2i.ZERO)


static func socket(place: String) -> int:
	return PACK + SOCKETS.find(place)


## Tên ô đeo của chỉ số, hoặc "" với ô thường.
static func place_of(index: int) -> String:
	return SOCKETS[index-PACK] if index >= PACK and index < SIZE else ""


## Kiểm tra cả kho trước khi nhận dữ liệu lưu, kể cả quy ước ô trống (0,0).
static func valid(items: Variant) -> bool:
	if not items is Array or items.size()!=SIZE: return false
	for i in SIZE:
		var item: Variant = items[i]
		if not item is Vector2i: return false
		if item == Vector2i.ZERO: continue
		if not Items.known(item.x) or item.y<1 or item.y>Items.limit(item.x): return false
		if not Items.fits(item.x,place_of(i)): return false
	return true


## Chuyển kho 21 ô của bản lưu cũ: 7 ô nhanh giữ chỗ, dự trữ dời xuống ô 10.
static func upgrade(old: Variant) -> Variant:
	if not old is Array or old.size()!=OLD_SIZE: return null
	var result := []
	result.resize(SIZE)
	result.fill(Vector2i.ZERO)
	for i in OLD_SIZE:
		var item: Variant = old[i]
		if not item is Vector2i: return null
		result[i if i < 7 else BAR+i-7] = item
	return result


func held() -> int:
	return slots[selected].x


func at(place: String) -> int:
	return slots[socket(place)].x


## Chỉ số đầu tiên chứa mã này trong thanh và ô chứa, -1 nếu không có.
func find(item: int) -> int:
	for i in PACK:
		if slots[i].x == item: return i
	return -1


## Ưu tiên gộp đúng loại trước khi chiếm thêm ô. Mảng rỗng báo kho đầy.
## Không bao giờ nhặt thẳng vào ô đeo.
func collect(id: int) -> Array:
	if not Items.known(id): return []
	var empty := -1
	var result := slots.duplicate()
	for i in PACK:
		var item: Vector2i = slots[i]
		if item.x==id and item.y<Items.limit(id):
			result[i] = Vector2i(id,item.y+1)
			return result
		if item.x==0 and empty<0: empty=i
	if empty<0: return []
	result[empty] = Vector2i(id,1)
	return result


## Bớt một vật ở ô chỉ định, mặc định là tay chính. Hết thì trả ô về trống.
func consume(index := -1) -> Array:
	if index < 0: index = selected
	var item: Vector2i = slots[index]
	if item.y<=0: return []
	var result := slots.duplicate()
	result[index] = Vector2i(item.x,item.y-1) if item.y>1 else Vector2i.ZERO
	return result


## Trái để chuyển, gộp hoặc hoán đổi. Phải chỉ chuyển đúng một vật.
## Ô đeo chỉ nhận đúng loại, tay phụ nhận mọi thứ.
func move_stack(source: int, dest: int, single: bool) -> Array:
	if source<0 or dest<0 or source>=SIZE or dest>=SIZE or source==dest: return []
	var a: Vector2i = slots[source]
	var b: Vector2i = slots[dest]
	if a.x==0 or not Items.fits(a.x,place_of(dest)): return []
	var result := slots.duplicate()
	if b.x!=0 and (a.x!=b.x or Items.limit(a.x)==1):
		if single or not Items.fits(b.x,place_of(source)): return []
		result[source] = b
		result[dest] = a
	else:
		var count := mini(1 if single else a.y,Items.limit(a.x)-b.y)
		if count<=0: return []
		result[dest] = Vector2i(a.x,b.y+count)
		result[source] = Vector2i(a.x,a.y-count) if count<a.y else Vector2i.ZERO
	return result


## Bảng Sáng tạo thả một chồng mới vào ô. Cùng loại thì cộng tới giới hạn,
## khác loại thì thay món cũ. Ô đeo vẫn chỉ nhận đúng loại.
func put(index: int, item: int, count: int) -> Array:
	if index<0 or index>=SIZE or not Items.known(item) or count<1: return []
	if not Items.fits(item,place_of(index)): return []
	var here: Vector2i = slots[index]
	var total := mini((here.y if here.x==item else 0)+count,Items.limit(item))
	if here==Vector2i(item,total): return []
	var result := slots.duplicate()
	result[index] = Vector2i(item,total)
	return result


## Xóa hẳn một ô, như thả món vào bảng Sáng tạo để vứt.
func clear(index: int) -> Array:
	if index<0 or index>=SIZE or slots[index]==Vector2i.ZERO: return []
	var result := slots.duplicate()
	result[index] = Vector2i.ZERO
	return result


## Đổi đồ giữa tay chính và tay phụ, như phím F của Minecraft.
func swap_hands() -> Array:
	var off := socket("off")
	if slots[selected]==Vector2i.ZERO and slots[off]==Vector2i.ZERO: return []
	var result := slots.duplicate()
	result[selected] = slots[off]
	result[off] = slots[selected]
	return result


## Đưa món từ ô thường lên đúng ô đeo của nó, tráo món đang đeo về chỗ cũ.
func wear(index: int) -> Array:
	var place := Items.socket(slots[index].x)
	if place == "" or place == "main" or index >= PACK: return []
	return move_stack(index,socket(place),false)


## Tháo món ở ô đeo về ô trống đầu tiên, ưu tiên ô chứa rồi mới tới thanh.
func take_off(place: String) -> Array:
	var from := socket(place)
	if slots[from]==Vector2i.ZERO: return []
	for i in range(BAR,PACK)+range(0,BAR):
		if slots[i]==Vector2i.ZERO: return move_stack(from,i,false)
	return []


## Cất một món đồ mới vào ô trống, ưu tiên ô chứa. Trả chỉ số hoặc -1.
func give(item: int) -> int:
	for i in range(BAR,PACK)+range(0,BAR):
		if slots[i]==Vector2i.ZERO:
			slots[i] = Vector2i(item,1)
			return i
	return -1


## Những gì đang trên người để mô hình và chỉ số đọc, theo id chữ của đồ.
## Tay chính là ô đang chọn. Cầm khối hay trang sức thì tay chính trống.
func worn() -> Dictionary:
	var result := {"main":""}
	var hand := held()
	if Items.socket(hand) == "main": result.main = Items.gear_id(hand)
	for place in SOCKETS:
		result[place] = Items.gear_id(at(place))
	return result


## Mọi món đồ đang nằm trong kho mà không đeo trên người.
func spare() -> Array[String]:
	var main_id: String = worn().main
	var result: Array[String] = []
	for i in PACK:
		var id := Items.gear_id(slots[i].x)
		if id != "" and not (i == selected and id == main_id): result.append(id)
	return result

extends RefCounted
## Mẫu bất biến. Kích thước tính bằng ô, giá tính theo vật liệu trong kho.
const Land = preload("res://scripts/world/world_spec.gd")
const LIME = preload("res://scripts/voxel/blocks/voi.gd").ID
const TILE = preload("res://scripts/voxel/blocks/ngoi.gd").ID
## Mỗi dòng gồm tên trên HUD, ID vật liệu, số lượng và ID voxel đầu ra.
## ID đầu ra bằng 0 chuyển qua nhánh vật thể. Thứ tự là vị trí thẻ trên hai trang.
const LIST := {
	"plank": ["Sàn ván", Land.PLANK, 1, Land.PLANK],
	"beam": ["Cột gỗ", Land.WOOD, 1, Land.WOOD],
	"stone": ["Đá", Land.ROCK, 1, Land.ROCK],
	"lime": ["Tường vôi", Land.SOIL, 1, LIME],
	"tile": ["Mái ngói", Land.ROCK, 1, TILE],
	"earth": ["Đất", Land.SOIL, 1, Land.SOIL],
	"door": ["Cửa gỗ", Land.WOOD, 2, 0],
	"window": ["Cửa sổ", Land.WOOD, 1, 0],
	"stairs": ["Cầu thang", Land.WOOD, 1, 0],
	"fence": ["Hàng rào", Land.WOOD, 1, 0],
	"bed": ["Giường", Land.WOOD, 3, 0],
	"table": ["Bàn ăn", Land.WOOD, 2, 0],
	"chair": ["Ghế", Land.WOOD, 1, 0],
	"lamp": ["Đèn lồng", Land.WOOD, 1, 0],
	"forge": ["Lò rèn", Land.ROCK, 3, 0],
	"shelf": ["Kệ sách", Land.WOOD, 2, 0],
	# Chỉ xưởng đục tạo mẫu này. Hai trang xây vẫn dùng 16 thẻ đầu.
	"solid": ["Khối đặc", Land.WOOD, 1, 0],
	"chest": ["Rương gỗ", Land.PLANK, 4, 0],
}
## Các kiểu va chạm hợp lệ cho cả phôi gỗ và mẫu trang trí.
const CARVABLE := ["solid","stairs","chair","table","shelf","door","window","fence"]
## Mã cũ vẫn hợp lệ khi đọc thế giới, nhưng ba món này chỉ lấy sẵn trong kho.
const READY_MADE := ["bed","lamp","forge"]
const DIRECTIONS := [Vector3i.BACK,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.LEFT]

## Từ ô neo và góc 0–3, trả mọi ô bị chiếm cho Placement.check và Plot.install.
static func footprint(kind: String, anchor: Vector3i, turn: int) -> Array[Vector3i]:
	var result: Array[Vector3i] = [anchor]
	if kind == "bed": result.append(anchor + DIRECTIONS[turn])
	# Ghế, kệ và lò chỉ giữ ô neo khi đặt mới hoặc nạp lại nhà cũ.
	if kind in ["door","lamp","fence"]: result.append(anchor + Vector3i.UP)
	return result

## Kiểm tra ID, hướng, kiểu dữ liệu, biên và trùng ô trước khi InventoryStore ghi hoặc đọc.
static func valid(records: Variant, serial: int, width := Land.WIDTH) -> bool:
	if not records is Dictionary or serial < 1: return false
	var used := {}
	for uid in records:
		if not uid is int or uid <= 0 or uid >= serial: return false
		var r = records[uid]
		if not r is Dictionary or not r.get("kind") is String or not LIST.has(r.kind) or LIST[r.kind][3] != 0: return false
		if not r.get("cell") is Vector3i or not r.get("turn") is int or r.turn not in range(4): return false
		if not r.get("on") is bool or not r.get("paid") is bool: return false
		# Bản lưu cũ không có carving. Vật đục phải giữ đúng vật liệu để hoàn kho.
		if not r.get("inventory_item",false) is bool: return false
		if r.kind=="solid" and not r.has("carving"): return false
		if r.has("carving"):
			if not r.get("decorated",false) is bool: return false
			if (r.kind not in CARVABLE and r.kind not in READY_MADE) or r.get("stock") not in [Land.WOOD,Land.PLANK]: return false
			if not preload("res://scripts/building/carving.gd").valid(r.carving): return false
		for p in footprint(r.kind,r.cell,r.turn):
			if p.y < 1 or p.y >= Land.HEIGHT or p.x < 0 or p.z < 0 or p.x >= width or p.z >= width or used.has(p): return false
			used[p] = uid
	return true

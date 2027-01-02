extends RefCounted
## Dữ liệu thuần, độc lập với node và vòng đời nạp cột.
const Catalog = preload("res://scripts/building/catalog.gd")
var objects := {}
var serial := 1
var occupied := {}
var supports := {}
## Ô voxel do người chơi xây → vật liệu đã trả, 0 khi xây miễn phí.
var receipts := {}

## Nhận bố trí đã lưu, lập chỉ mục ô chiếm và sàn đỡ để World chặn sửa nhầm.
func install(records: Dictionary, next: int) -> void:
	objects = records
	serial = next
	occupied.clear()
	supports.clear()
	for uid in objects:
		# Chỉ hàng dưới cùng của đồ cần sàn. Các ô cao hơn vẫn chặn đặt xuyên.
		var r: Dictionary = objects[uid]
		for p in Catalog.footprint(r.kind,r.cell,r.turn):
			occupied[p] = uid
			if p.y == r.cell.y: supports[p+Vector3i.DOWN] = uid

## Đọc phần building của inventory.cfg. Trả false để kho khóa ghi nếu cấu trúc sai.
func read(cfg: ConfigFile, width := Catalog.Land.WIDTH) -> bool:
	if not cfg.has_section("building"): return true
	if cfg.get_value("building","version",0) != 1: return false
	var records = cfg.get_value("building","objects",null)
	var next = cfg.get_value("building","serial",null)
	var paid = cfg.get_value("building","receipts",null)
	if not next is int or not Catalog.valid(records,next,width) or not paid is Dictionary: return false
	for p in paid:
		if not p is Vector3i or not paid[p] is int or not Catalog.Land.Blocks.known(paid[p]): return false
	install(records,next)
	receipts = paid
	return true

## Thêm bố trí dự kiến và biên lai cũ vào ConfigFile. InventoryStore quyết định lúc ghi đĩa.
func write(cfg: ConfigFile, records: Dictionary, next: int) -> void:
	cfg.set_value("building","version",1)
	cfg.set_value("building","objects",records)
	cfg.set_value("building","serial",next)
	cfg.set_value("building","receipts",receipts)

## Chỉ gọi sau khi chunk đã đổi thành công hoặc khi khôi phục pending. Placement.remove đọc lại giá này.
func record(cell: Vector3i, id: int, cost: int) -> void:
	if id == 0: receipts.erase(cell)
	elif cost >= 0: receipts[cell] = cost

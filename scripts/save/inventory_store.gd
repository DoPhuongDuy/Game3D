extends RefCounted
## Cùng thư mục với chunk của thế giới. Bản ghi gồm kho trước giao dịch,
## kho dự kiến và ô địa hình quyết định giao dịch có thành công hay không.
## Phiên bản 2 giữ mọi vật phẩm như Minecraft: khối, công cụ, vũ khí, giáp
## và trang sức cùng nằm trong kho của thế giới.
const Bag = preload("res://scripts/inventory/backpack.gd")
const Items = preload("res://scripts/inventory/items.gd")
const World = preload("res://scripts/world/the_gioi_lon.gd")
const Gear = preload("res://scripts/player/equipment.gd")
const VERSION := 2
## Kho hoặc ô đang chọn vừa đổi. Nhân vật nghe để cập nhật tay cầm và chỉ số.
signal changed
## Builder.sync nghe tín hiệu sau khi vật thể và kho đã được ghi cùng nhau.
signal structures_changed
signal cargo_changed
const Cargo = preload("res://scripts/inventory/cargo.gd")
var cargo := Cargo.new()
var world: World
var furniture := Items.Furniture.new()
var bag := Bag.new()
var path := ""
var locked := false


## Đồ không được tạo sẵn: mọi món phải tự kiếm trong thế giới. Bản lưu
## phiên bản 1 được chuyển sang dạng mới và ghi lại ngay.
func _init(data: World) -> void:
	world = data
	var version := 0
	if not world.store.folder.is_empty():
		path = world.store.folder.path_join("inventory.cfg")
		if FileAccess.file_exists(path):
			version = _read()
			locked = version == 0
	if version == 1 and not locked: _write(bag.slots)


## Trả phiên bản đã đọc, 0 nếu hỏng. Nếu trò chơi đóng giữa hai lần ghi,
## đọc đúng chunk của giao dịch cuối. Chỉ áp dụng kho mới khi ô đó thực sự
## đã được lưu trên đĩa.
func _read() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(path)!=OK: return 0
	if not world.plot.read(cfg,world.width): return 0
	var version: Variant = cfg.get_value("bag","version",0)
	if not version in [1,VERSION]: return 0
	var before: Variant = _slots(cfg.get_value("bag","slots",[]),version)
	var shapes = cfg.get_value("bag","designs",{})
	if not shapes is Dictionary: return 0
	furniture.designs = shapes
	# Bản cũ không có khu vực này nên khởi tạo rương và đồ rơi rỗng.
	var bins = cfg.get_value("cargo","bins",{})
	var drops = cfg.get_value("cargo","drops",[])
	if not bins is Dictionary or not drops is Array: return 0
	var candidate := Cargo.new()
	candidate.bins = bins
	candidate.drops = drops
	if not candidate.valid(world,world.plot.objects,furniture): return 0
	cargo = candidate
	if not Bag.valid(before) or not furniture.valid(before): return 0
	bag.slots = before
	var chosen: Variant = cfg.get_value("bag","selected",0)
	if chosen is int and chosen>=0 and chosen<Bag.BAR: bag.selected = chosen
	if not cfg.has_section("pending"): return version
	var cell: Variant = cfg.get_value("pending","cell",null)
	var after: Variant = _slots(cfg.get_value("pending","slots",[]),version)
	var id: Variant = cfg.get_value("pending","id",-1)
	if not cell is Vector3i or not world.valid(cell) or not Bag.valid(after) or not furniture.valid(after): return 0
	if not id is int or not World.Blocks.known(id): return 0
	# Bản cũ không lưu giá nên -1 nghĩa là không có biên lai để hoàn.
	var cost = cfg.get_value("pending","cost",-1)
	if not cost is int or (cost != -1 and not World.Blocks.known(cost)): return 0
	var key := World.Chunk.address(cell)
	var loaded_here := not world.loaded.has(key)
	world.load_column(Vector2i(key.x,key.z))
	var readable: bool = world.loaded[key].readable
	# Chỉ nhận cả kho và biên lai mới nếu thay đổi voxel đã tới đĩa.
	if readable and world.get_block(cell)==id:
		bag.slots = after
		world.plot.record(cell,id,cost)
	if loaded_here:
		for p: Vector3i in world.loaded.keys():
			if p.x==key.x and p.z==key.z: world.loaded.erase(p)
	return version if readable else 0


static func _slots(items: Variant, version: int) -> Variant:
	return Bag.upgrade(items) if version == 1 else items


## Phát một bộ đồ vào kho: món đang đeo lên đúng ô trên người, món tay
## chính lên thanh công cụ và được chọn, đồ dự trữ vào ô chứa. Trò chơi
## không tự gọi hàm này; bộ kiểm thử dùng để có đồ thử nghiệm.
func bring(gear: Gear) -> void:
	for place in Bag.SOCKETS:
		var item := Items.code(gear.worn.get(place,""))
		if item and bag.at(place)==0: bag.slots[Bag.socket(place)] = Vector2i(item,1)
	var main := Items.code(gear.worn.get("main",""))
	if main:
		for i in Bag.BAR:
			if bag.slots[i]==Vector2i.ZERO:
				bag.slots[i] = Vector2i(main,1)
				bag.selected = i
				break
	for id in gear.reserve:
		var item := Items.code(id)
		if item and bag.find(item)<0: bag.give(item)


## Thay tệp nguyên tử. Không ghi đè khi phát hiện bản lưu hỏng.
func _write(items: Array, cell := Vector3i.ZERO, id := -1, cost := -1, layout := {}) -> bool:
	if locked or not Bag.valid(items) or not furniture.valid(items): return false
	var external: Cargo = layout.get("cargo",cargo)
	if not external.valid(world,layout.get("objects",world.plot.objects),furniture): return false
	if path.is_empty(): return true
	if DirAccess.make_dir_recursive_absolute(world.store.folder)!=OK: return false
	var cfg := ConfigFile.new()
	# Ghi phôi cùng giao dịch kho để chuyển ô hoặc tắt game không làm mất hình.
	cfg.set_value("cargo","bins",external.bins)
	cfg.set_value("cargo","drops",external.drops)
	var refs: Array = bag.slots+items if id>=0 else items
	cfg.set_value("bag","designs",furniture.used(refs+external.references()))
	cfg.set_value("bag","version",VERSION)
	cfg.set_value("bag","slots",bag.slots if id>=0 else items)
	cfg.set_value("bag","selected",bag.selected)
	# Mỗi lần ghi kho đều mang theo bố trí để thao tác đổi tay không làm mất nhà.
	world.plot.write(cfg,layout.get("objects",world.plot.objects),layout.get("serial",world.plot.serial))
	if id>=0:
		cfg.set_value("pending","cost",cost)
		cfg.set_value("pending","cell",cell)
		cfg.set_value("pending","id",id)
		cfg.set_value("pending","slots",items)
	return cfg.save(path+".tmp")==OK and DirAccess.rename_absolute(path+".tmp",path)==OK


## Ghi cả hai đầu chuyển đồ cùng lúc để không có khoảng trống giữa trừ và cộng.
func commit_cargo(items: Array, next: Cargo) -> bool:
	if not _write(items,Vector3i.ZERO,-1,-1,{"cargo":next}): return false
	bag.slots = items
	cargo = next
	furniture.retain(items+cargo.references())
	changed.emit()
	cargo_changed.emit()
	return true

## Chỉ áp dụng thay đổi ô nội bộ sau khi tệp tạm đã thay tệp chính.
func rearrange(items: Array) -> bool:
	if items.is_empty() or not _write(items): return false
	bag.slots = items
	furniture.retain(items+cargo.references())
	changed.emit()
	return true


## Đổi ô tay chính trên thanh công cụ. Ô chọn được ghi ở lần lưu kế tiếp.
func select(index: int) -> bool:
	if index<0 or index>=Bag.BAR: return false
	if bag.selected != index:
		bag.selected = index
		changed.emit()
	return true


## Không thay kho nếu chunk từ chối sửa. Giao dịch sau tự thay bản ghi trước.
func exchange(cell: Vector3i, id: int, items: Array, cost := -1, dismantle := false) -> bool:
	var constructed := dismantle and world.plot.receipts.has(cell)
	if id==World.AIR and not constructed and not world.can_break(cell): return false
	# Ghi ý định trước, sau đó thay tệp chunk. Nếu lỗi thì giữ nguyên kho trong RAM.
	if world.get_block(cell)==id or not _write(items,cell,id,cost): return false
	if not world.edit(cell,id,dismantle): return false
	# Sau khi thành công mới công bố giá và số lượng cho lần thao tác tiếp theo.
	world.plot.record(cell,id,cost)
	bag.slots = items
	furniture.retain(items+cargo.references())
	changed.emit()
	return true


## Kho và vật thể nằm trong cùng một lần thay tệp, không có bước ghi chunk.
func furnish(records: Dictionary, next: int, items: Array) -> bool:
	if not world.plot.Catalog.valid(records,next,world.width): return false
	if not _write(items,Vector3i.ZERO,-1,-1,{"objects":records,"serial":next}): return false
	world.plot.install(records,next)
	bag.slots = items
	furniture.retain(items+cargo.references())
	changed.emit()
	structures_changed.emit()
	return true

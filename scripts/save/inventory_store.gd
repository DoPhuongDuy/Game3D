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
var world: World
var bag := Bag.new()
var path := ""
var locked := false


## gear là hồ sơ trang bị ở Home. Lần đầu vào thế giới, hoặc khi mở bản lưu
## phiên bản 1, các món trong hồ sơ được đưa vào kho và lên người.
func _init(data: World, gear: Gear = null) -> void:
	world = data
	var version := 0
	if not world.store.folder.is_empty():
		path = world.store.folder.path_join("inventory.cfg")
		if FileAccess.file_exists(path):
			version = _read()
			locked = version == 0
	if locked or not gear: return
	if version < VERSION: bring(gear)
	else: adopt(gear)
	if not path.is_empty(): _write(bag.slots)


## Trả phiên bản đã đọc, 0 nếu hỏng. Nếu trò chơi đóng giữa hai lần ghi,
## đọc đúng chunk của giao dịch cuối. Chỉ áp dụng kho mới khi ô đó thực sự
## đã được lưu trên đĩa.
func _read() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(path)!=OK: return 0
	var version: Variant = cfg.get_value("bag","version",0)
	if not version in [1,VERSION]: return 0
	var before: Variant = _slots(cfg.get_value("bag","slots",[]),version)
	if not Bag.valid(before): return 0
	bag.slots = before
	var chosen: Variant = cfg.get_value("bag","selected",0)
	if chosen is int and chosen>=0 and chosen<Bag.BAR: bag.selected = chosen
	if not cfg.has_section("pending"): return version
	var cell: Variant = cfg.get_value("pending","cell",null)
	var after: Variant = _slots(cfg.get_value("pending","slots",[]),version)
	var id: Variant = cfg.get_value("pending","id",-1)
	if not cell is Vector3i or not world.valid(cell) or not Bag.valid(after): return 0
	if not id is int or not World.Blocks.known(id): return 0
	var key := World.Chunk.address(cell)
	var loaded_here := not world.loaded.has(key)
	world.load_column(Vector2i(key.x,key.z))
	var readable: bool = world.loaded[key].readable
	if readable and world.get_block(cell)==id: bag.slots = after
	if loaded_here:
		for p: Vector3i in world.loaded.keys():
			if p.x==key.x and p.z==key.z: world.loaded.erase(p)
	return version if readable else 0


static func _slots(items: Variant, version: int) -> Variant:
	return Bag.upgrade(items) if version == 1 else items


## Đưa đồ của hồ sơ vào kho: món đang đeo lên đúng ô trên người, món tay
## chính lên thanh công cụ và được chọn, đồ dự trữ vào ô chứa.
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


## Màn Nhân vật ở Home có thể đã đổi đồ đang đeo. Áp lại lựa chọn đó bằng
## cách tráo các món đã có sẵn trong kho, không tạo thêm món mới.
func adopt(gear: Gear) -> void:
	var body := bag.worn()
	for place in Bag.SOCKETS:
		var want: String = gear.worn.get(place,"")
		if want == body[place]: continue
		var items: Array = []
		if want == "":
			items = bag.take_off(place)
		else:
			var from := bag.find(Items.code(want))
			if from >= 0: items = bag.move_stack(from,Bag.socket(place),false)
		if not items.is_empty(): bag.slots = items
	var main: String = gear.worn.get("main","")
	if main != "" and main != body.main:
		var from := bag.find(Items.code(main))
		if from >= 0 and from < Bag.BAR: bag.selected = from
		elif from >= 0: bag.slots = bag.move_stack(from,bag.selected,false)


## Thay tệp nguyên tử. Không ghi đè khi phát hiện bản lưu hỏng.
func _write(items: Array, cell := Vector3i.ZERO, id := -1) -> bool:
	if locked or not Bag.valid(items): return false
	if path.is_empty(): return true
	if DirAccess.make_dir_recursive_absolute(world.store.folder)!=OK: return false
	var cfg := ConfigFile.new()
	cfg.set_value("bag","version",VERSION)
	cfg.set_value("bag","slots",bag.slots if id>=0 else items)
	cfg.set_value("bag","selected",bag.selected)
	if id>=0:
		cfg.set_value("pending","cell",cell)
		cfg.set_value("pending","id",id)
		cfg.set_value("pending","slots",items)
	return cfg.save(path+".tmp")==OK and DirAccess.rename_absolute(path+".tmp",path)==OK


func rearrange(items: Array) -> bool:
	if items.is_empty() or not _write(items): return false
	bag.slots = items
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
func exchange(cell: Vector3i, id: int, items: Array) -> bool:
	if id==World.AIR and not world.can_break(cell): return false
	if world.get_block(cell)==id or not _write(items,cell,id): return false
	if not world.edit(cell,id): return false
	bag.slots = items
	changed.emit()
	return true

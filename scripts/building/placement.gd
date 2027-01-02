extends RefCounted
## Cùng một bộ luật cho bóng xem trước và lệnh xác nhận.
const Catalog = preload("res://scripts/building/catalog.gd")
const Materials = preload("res://scripts/building/materials.gd")
const Modes = preload("res://scripts/modes/modes.gd")
const Store = preload("res://scripts/save/inventory_store.gd")
const World = preload("res://scripts/world/the_gioi_lon.gd")
const REACH := 6.5
var store: Store
var world: World
var player: CharacterBody3D

## Nhận kho của thế giới và thân nhân vật thật từ Builder để dùng chung khi kiểm tra.
func _init(storage: Store, actor: CharacterBody3D):
	store = storage
	world = store.world
	player = actor

## Trả chuỗi rỗng nếu ô nằm trong tầm và cho sửa. Lỗi được chuyển tới HUD.
func access(p: Vector3i) -> String:
	if not Modes.current().edits_blocks(): return Modes.current().refusal()
	if store.locked: return "Kho đang khóa"
	if not world.valid(p) or p.y == 0: return "Ngoài giới hạn xây"
	if not world.visible_columns.has(Vector2i(p.x,p.z)/World.CHUNK): return "Vùng chưa tải"
	var chunk = world.loaded.get(World.Chunk.address(p))
	if not chunk or not chunk.readable: return "Vùng chưa sẵn sàng"
	if (player.global_position+Vector3.UP).distance_to(Vector3(p)+Vector3.ONE*0.5)>REACH: return "Đứng gần hơn"
	return ""

## Trả ID cho phép trừ kho. Khi hết ván, dùng gỗ làm sàn và ghi đúng giá để tháo.
func material(kind: String) -> int:
	if kind == "plank" and store.bag.find(World.PLANK)<0: return World.WOOD
	return Catalog.LIST[kind][1]

## Kiểm tra toàn bộ vùng chiếm chỗ mà không sửa dữ liệu. Chuỗi lỗi quyết định màu bóng.
func check(kind: String, cell: Vector3i, turn: int, moving := 0, draft := {}) -> String:
	if not Catalog.LIST.has(kind) or turn not in range(4): return "Mẫu không hợp lệ"
	var spec: Array = Catalog.LIST[kind]
	if moving:
		# Đồ cũ vẫn nằm trong Plot cho đến khi kho xác nhận vị trí mới.
		var old: Dictionary = world.plot.objects.get(moving,{})
		if old.is_empty() or old.kind != kind or access(old.cell)!="": return "Ngoài tầm chuyển đồ"
	for p in Catalog.footprint(kind,cell,turn):
		# Giường có hai chân cần đỡ, mỗi chân phải nằm trong vùng đã tải.
		var reason := access(p)
		if reason != "": return reason
		if player.occupies(p): return "Vướng nhân vật"
		if world.get_block(p)!=World.AIR: return "Vướng khối"
		if world.plot.occupied.has(p) and world.plot.occupied[p]!=moving: return "Vướng vật thể"
		if spec[3]==0 and p.y==cell.y:
			if world.get_block(p+Vector3i.DOWN)==World.AIR: return "Thiếu sàn đỡ"
			if not world.loaded[World.Chunk.address(p+Vector3i.DOWN)].readable: return "Sàn bị khóa"
	if spec[3]!=0:
		# Voxel có thể nối ngang và nhô khỏi tường để tạo mái hiên.
		var attached := false
		for side in [Vector3i.UP,Vector3i.DOWN,Vector3i.LEFT,Vector3i.RIGHT,Vector3i.BACK,Vector3i.FORWARD]:
			if world.get_block(cell+side)!=World.AIR: attached = true
		if not attached: return "Cần một mặt khối để đặt"
	# Thành phẩm đã trả nguyên liệu tại xưởng. Chỉ đặt đúng món ở ô tay chính.
	if not moving and draft.has("item"):
		var id := store.bag.held()
		if id!=draft.item or Store.Items.Furniture.kind(id)!=kind: return "Cần cầm đúng vật phẩm"
		if id>=Store.Items.Furniture.CUSTOM and not store.furniture.designs.has(id): return "Thiếu dữ liệu mẫu"
		return ""
	# Kiểm tra bản đục trực tiếp khi nhập bố trí cũ.
	if not moving and not draft.is_empty():
		if kind not in Catalog.CARVABLE or not preload("res://scripts/building/carving.gd").valid(draft.get("carving")): return "Mẫu đục lỗi"
		if store.bag.at("off")!=Store.Items.code("chisel"): return "Cần đục tay trái"
		if store.bag.held()!=draft.stock or draft.stock not in [World.WOOD,World.PLANK]: return "Cầm lại phôi gỗ"
		return ""
	if not moving and kind=="solid": return "Cần phôi từ xưởng đục"
	if not moving and Modes.current().uses_items() and Materials.count(store.bag,material(kind)) < spec[2]:
		return "Thiếu vật liệu"
	return ""

## Kiểm tra lại, dự tính kho rồi chuyển cho exchange (voxel) hoặc furnish (vật thể). Thành công trả chuỗi rỗng.
func put(kind: String, cell: Vector3i, turn: int, moving := 0, draft := {}) -> String:
	var reason := check(kind,cell,turn,moving,draft)
	if reason != "": return reason
	var spec: Array = Catalog.LIST[kind]
	var paid: bool = moving == 0 and Modes.current().uses_items()
	var cost := material(kind)
	var items := Materials.change(store.bag,cost,-spec[2] if paid else 0)
	if paid and not draft.is_empty(): items = store.bag.consume()
	# Nhánh A thay đúng một ô voxel, đồng thời lưu vật liệu để hoàn trả.
	if spec[3]!=0:
		if store.exchange(cell,spec[3],items,cost if paid else 0): return ""
	else:
		# Nhánh B giữ ID và trạng thái cũ khi dời. Chỉ vật mới làm tăng serial.
		var next := world.plot.serial
		var records := world.plot.objects.duplicate()
		if moving:
			var old: Dictionary = records[moving]
			records[moving] = old.merged({"cell":cell,"turn":turn},true)
		else:
			records[next] = dict_for(kind,cell,turn,kind in ["lamp","forge"],paid)
			if draft.has("item"): records[next].inventory_item = true
			var design: Dictionary = store.furniture.designs.get(draft.item,{}) if draft.has("item") else draft
			if design.has("carving"):
				records[next].carving = design.carving.duplicate()
				records[next].stock = design.stock
				records[next].decorated = design.get("decorated",false)
			next += 1
		if store.furnish(records,next,items): return ""
	return "Không lưu được công trình"

## Đóng gói dữ liệu của một vật thể để Plot lưu và Furniture dựng lại khi nạp cột.
static func dict_for(kind: String, cell: Vector3i, turn: int, on: bool, paid: bool) -> Dictionary:
	return {"kind":kind,"cell":cell,"turn":turn,"on":on,"paid":paid}

## Từ ô bị trỏ, tra ID hoặc biên lai. Kho đầy thì giữ nguyên cả công trình lẫn vật liệu.
func remove(cell: Vector3i) -> String:
	var reason := access(cell)
	if reason!="": return reason
	var uid: int = world.plot.occupied.get(cell,0)
	if uid:
		var records := world.plot.objects.duplicate()
		var old: Dictionary = records[uid]
		if old.kind=="chest" and store.cargo.bins.has(uid): return "Lấy hết đồ trong rương trước"
		# Đồ lấy từ kho trở về đúng dạng thành phẩm, giữ cả những ô đã đục.
		if old.get("inventory_item",false) and old.paid:
			records.erase(uid)
			return _recover(old,records)
		var spec: Array = Catalog.LIST[old.kind]
		# Một phôi đục chỉ tốn một khối, kể cả khi mẫu xây sẵn tốn hai.
		var amount: int = 1 if old.has("carving") else spec[2]
		var items := Materials.change(store.bag,old.stock if old.has("carving") else spec[1],amount if old.paid else 0)
		if items.is_empty(): return "Kho đầy"
		records.erase(uid)
		return "" if store.furnish(records,world.plot.serial,items) else "Không lưu được kho"
	if world.plot.supports.has(cell): return "Dời đồ bên trên trước"
	# Không cấp vật liệu cho ô tự nhiên hay khối đặt miễn phí ở Sáng tạo.
	if not world.plot.receipts.has(cell): return "Chỉ tháo khối đã xây"
	var cost: int = world.plot.receipts[cell]
	var refund := Materials.change(store.bag,cost,1 if cost else 0)
	if refund.is_empty(): return "Kho đầy"
	return "" if store.exchange(cell,World.AIR,refund,-1,true) else "Không tháo được khối"

## Hoàn thành phẩm trong cùng giao dịch tháo đồ. Kho đầy hoặc lỗi ghi thì giữ vật tại chỗ.
func _recover(old: Dictionary, records: Dictionary) -> String:
	var id := Store.Items.Furniture.standard(old.kind)
	if old.has("carving"):
		var design := {"model":old.kind,"stock":old.stock,"carving":old.carving,"decorated":old.get("decorated",false)}
		id = store.furniture.code_for(design)
		store.furniture.designs[id] = design
	var items := store.bag.collect(id)
	if not items.is_empty() and store.furnish(records,world.plot.serial,items): return ""
	store.furniture.retain(store.bag.slots+store.cargo.references())
	return "Kho đầy" if items.is_empty() else "Không lưu được kho"

## Đổi trạng thái theo ID và ghi vào kho. Builder.sync nhận tín hiệu để thay hình và va chạm.
func toggle(uid: int) -> String:
	var records := world.plot.objects.duplicate()
	if not records.has(uid) or not Modes.current().uses_objects(): return "Không thể dùng"
	var r: Dictionary = records[uid].duplicate()
	if r.kind not in ["door","lamp","forge"]: return Catalog.LIST[r.kind][0]
	if (player.global_position+Vector3.UP).distance_to(Vector3(r.cell)+Vector3.ONE*0.5)>4.5: return "Đứng gần hơn"
	if r.kind=="door" and (player.occupies(r.cell) or player.occupies(r.cell+Vector3i.UP)): return "Vướng lối đi"
	r.on = not r.on
	records[uid] = r
	return "" if store.furnish(records,world.plot.serial,store.bag.slots) else "Không lưu được trạng thái"

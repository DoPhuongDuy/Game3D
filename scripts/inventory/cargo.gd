extends RefCounted
## Kho ngoài túi người chơi. Rương theo ID vật thể, NPC và dungeon theo ID thực thể của bên gọi.
const Stacks = preload("res://scripts/inventory/stacks.gd")
const Bag = preload("res://scripts/inventory/backpack.gd")
const Modes = preload("res://scripts/modes/modes.gd")
const CAPACITY := 18
var bins := {}
var drops := []

## Sao chép danh sách ngoài. Các ô hoặc bản ghi thay đổi luôn được thay bằng bản mới.
func copy():
	var result = get_script().new()
	result.bins = bins.duplicate()
	result.drops = drops.duplicate()
	return result

## Lấy bản sao để UI hay NPC không sửa trực tiếp dữ liệu đã lưu.
func contents(owner: Variant) -> Array:
	return bins[owner].duplicate() if bins.has(owner) else Stacks.empty(CAPACITY)

## Chỉ ID rương tồn tại hoặc khóa của một thực thể có tên miền mới được giữ kho.
static func owner_valid(owner: Variant, records: Dictionary) -> bool:
	if owner is int: return records.get(owner,{}).get("kind")=="chest"
	if not owner is String or owner.length()>120: return false
	return owner.get_slice(":",0) in ["npc","dungeon","house"] and owner.get_slice(":",1)!=""

## Danh sách tham chiếu để giữ hình đục khi món cuối đã rời túi.
func references() -> Array:
	var result := []
	for slots in bins.values(): result.append_array(slots)
	for drop in drops: result.append(drop.stack)
	return result

## Kiểm tra dữ liệu trước khi nạp hoặc ghi. Không cho xóa rương vẫn còn đồ.
func valid(world, records: Dictionary, library) -> bool:
	for owner in bins:
		if not owner_valid(owner,records): return false
		var slots = bins[owner]
		if not slots is Array or slots.size()!=CAPACITY: return false
		for stack in slots:
			if not Stacks.valid(stack): return false
	for drop in drops:
		if not drop is Dictionary or not drop.get("pos") is Vector3 or not drop.pos.is_finite(): return false
		if not world.valid(Vector3i(drop.pos.floor())): return false
		if not Stacks.valid(drop.get("stack")) or drop.stack==Vector2i.ZERO: return false
	return library.valid(references())

## Di chuyển một phần hoặc cả chồng giữa túi và chủ kho. Không nhận trực tiếp ô đang đeo.
func transfer(store, owner: Variant, deposit: bool, index: int, count: int) -> bool:
	if store.cargo!=self or not Modes.current().uses_objects() or not owner_valid(owner,store.world.plot.objects): return false
	var pack: Array = store.bag.slots
	var other := contents(owner)
	if deposit and index>=Bag.PACK: return false
	var moved := Stacks.transfer(pack,other,index,count,CAPACITY) if deposit else Stacks.transfer(other,pack,index,count,Bag.PACK)
	if moved.is_empty(): return false
	var next = copy()
	var slots: Array = moved.dest if deposit else moved.source
	if slots.count(Vector2i.ZERO)==CAPACITY: next.bins.erase(owner)
	else: next.bins[owner] = slots
	return store.commit_cargo(moved.source if deposit else moved.dest,next)

## Thả món trong túi ra thế giới. Bản ghi có vị trí và chồng đồ, không giữ tham chiếu node.
func release(store, index: int, count: int, pos: Vector3) -> bool:
	if store.cargo!=self or not Modes.current().uses_objects() or index<0 or index>=Bag.PACK: return false
	var moved := Stacks.transfer(store.bag.slots,Stacks.empty(1),index,count,1)
	if moved.is_empty(): return false
	var next = copy()
	next.drops.append({"pos":pos,"stack":moved.dest[0]})
	return store.commit_cargo(moved.source,next)

## NPC hoặc dungeon tạo chiến lợi phẩm theo mã tại vị trí thế giới. Trả false khi dữ liệu sai hoặc ghi thất bại.
func spawn_loot(store, stack: Vector2i, pos: Vector3) -> bool:
	if store.cargo!=self or not Modes.current().uses_objects(): return false
	if stack==Vector2i.ZERO or not Stacks.valid(stack): return false
	var next = copy()
	next.drops.append({"pos":pos,"stack":stack})
	return store.commit_cargo(store.bag.slots,next)

## Nhận cả chồng nếu đủ chỗ. Kho đầy giữ nguyên món dưới đất.
func pickup(store, index: int, pos: Vector3) -> bool:
	if store.cargo!=self or not Modes.current().uses_objects() or index<0 or index>=drops.size(): return false
	if pos.distance_to(drops[index].pos)>2.5: return false
	var stack: Vector2i = drops[index].stack
	var slots: Array = store.bag.slots.duplicate()
	if not Stacks.add(slots,stack.x,stack.y,Bag.PACK): return false
	var next = copy()
	next.drops.remove_at(index)
	return store.commit_cargo(slots,next)

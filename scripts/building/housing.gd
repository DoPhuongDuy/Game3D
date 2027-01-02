extends RefCounted
## Dò phòng phẳng ở hai phía cửa. Mép chưa tải, lỗ sàn và tường hụt đều làm phòng hở.
const World = preload("res://scripts/world/the_gioi_lon.gd")
const Catalog = preload("res://scripts/building/catalog.gd")
const SIDES := [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.BACK,Vector3i.FORWARD]
const MAX_AREA := 512
var min_area := 6
var houses := {}
var reason := "Cần cửa ra vào"
signal changed(homes: Dictionary)
var world: World

## Giữ nguồn ô và vật thể của Valley để tra cùng một thế giới khi dò nhà.
func _init(data: World):
	world = data

## Trả true khi cột đã hiển thị và chunk đọc tốt. Ô ngoài vùng không được tính như sàn trống.
func _loaded(p: Vector3i) -> bool:
	if not world.valid(p) or not world.visible_columns.has(Vector2i(p.x,p.z)/World.CHUNK): return false
	var chunk = world.loaded.get(World.Chunk.address(p))
	return chunk != null and chunk.readable

## Tra loại vật thể từ chỉ mục Plot. Ô không có đồ trả chuỗi rỗng.
func _kind(p: Vector3i) -> String:
	var uid: int = world.plot.occupied.get(p,0)
	return world.plot.objects[uid].kind if uid else ""

## Dùng cho tường bao. Cửa mở vẫn là ranh giới phòng, đồ rời không thay tường.
func _solid(p: Vector3i) -> bool:
	return world.get_block(p)!=World.AIR or _kind(p) in ["window","door","solid"]

## Kiểm tra khoảng trống hai ô theo chiều cao để refresh chọn hướng vào phòng.
func _passage(p: Vector3i) -> bool:
	if not _loaded(p) or not _loaded(p+Vector3i.UP): return false
	# Chân cửa có thể bước xuống một bậc. Vực sâu ngay sát ngưỡng không phải lối ra.
	var under := p+Vector3i.DOWN
	if not _loaded(under): return false
	if world.get_block(under)==World.AIR and world.get_block(under+Vector3i.DOWN)==World.AIR: return false
	return not _solid(p) and not _solid(p+Vector3i.UP) and _kind(p) in ["","stairs"] and _kind(p+Vector3i.UP)==""

## Duyệt bốn hướng từ ngưỡng cửa. Trả dữ liệu diện tích và chất lượng, hoặc {} nếu hở.
func _room(start: Vector3i) -> Dictionary:
	var queue: Array[Vector3i] = [start]
	var seen := {start:true}
	var furniture := {}
	var roof := 0
	var cursor := 0
	var clear := 0
	while cursor < queue.size():
		var p := queue[cursor]
		cursor += 1
		if not _loaded(p+Vector3i.DOWN) or world.get_block(p+Vector3i.DOWN)==World.AIR: return {}
		if _kind(p)=="": clear += 1
		elif _kind(p) not in ["fence","stairs"]: furniture[world.plot.occupied[p]] = true
		# Mỗi ô có mái chỉ tính một lần dù trên đó có nhiều tầng.
		for y in range(p.y+2,mini(p.y+9,World.HEIGHT)):
			if world.get_block(Vector3i(p.x,y,p.z)) in [World.WOOD,World.PLANK,World.ROCK,Catalog.TILE,Catalog.LIME]:
				roof += 1
				break
		# Tường phải kín cả chân lẫn đầu. Khe nửa tường chỉ hợp lệ khi đã lắp cửa sổ.
		for side in SIDES:
			var q: Vector3i = p+side
			if seen.has(q): continue
			if not _loaded(q) or not _loaded(q+Vector3i.UP): return {}
			if _solid(q) or _solid(q+Vector3i.UP):
				if not (_solid(q) and _solid(q+Vector3i.UP)): return {}
				continue
			seen[q] = true
			if seen.size()>MAX_AREA: return {}
			queue.append(q)
	if seen.size()<min_area or clear<2:
		reason = "Cần %d ô sàn và 2 ô trống" % min_area
		return {}
	var covered := roof==seen.size()
	return {"tiles":seen,"area":seen.size(),"roof":covered,"furniture":furniture.size(),
		"quality":1+int(covered)+int(not furniture.is_empty())}

## Cập nhật houses cho HUD và phát changed cho hệ thống cư trú khi kết quả khác trước.
func refresh() -> void:
	var next := {}
	var claimed := {}
	reason = "Cần cửa ra vào"
	# Cửa có ID nhỏ hơn được xét trước để một phòng nhiều cửa chỉ cấp một mã.
	var ids := world.plot.objects.keys()
	ids.sort()
	for uid in ids:
		var door: Dictionary = world.plot.objects[uid]
		if door.kind!="door" or not _loaded(door.cell): continue
		var step: Vector3i = Catalog.DIRECTIONS[door.turn]
		var front: Vector3i = door.cell+step
		var back: Vector3i = door.cell-step
		reason = "Kiểm tra hai phía cửa"
		if not _passage(front) or not _passage(back): continue
		reason = "Cần sàn liền và tường kín cao 2 ô"
		for start in [front,back]:
			if claimed.has(start): continue
			var room := _room(start)
			if room.is_empty(): continue
			var other: Vector3i = front if start==back else back
			if room.tiles.has(other): continue
			var code := "BT-%d" % uid
			room.id = code
			room.door = door.cell
			claimed.merge(room.tiles)
			next[code] = room
			break
	if next!=houses:
		houses = next
		changed.emit(houses.duplicate(true))

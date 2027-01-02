extends "res://scripts/world/world_spec.gd"
## Nguồn dữ liệu duy nhất. Không xử lý phím, không tạo hình hay điều khiển người.
const Chunk = preload("res://scripts/world/chunk.gd")
const Terrain = preload("res://scripts/world/dia_hinh.gd")
const Store = preload("res://scripts/save/luu_chunk.gd")
signal changed(cell: Vector3i)
signal storage_issue(message: String)

var width := WIDTH
var spawn_xz := Vector2i(Terrain.CENTER-1,Terrain.CENTER)
var terrain: Terrain
var store: Store
var loaded := {}
var visible_columns := {}
## Plot lập chỉ mục vật thể trong thế giới, kể cả khi cột chưa có mesh.
var plot := preload("res://scripts/building/plot.gd").new()


## Đường dẫn rỗng là thế giới tạm của menu và bài kiểm tra.
func _init(world_seed: int, path := "", atlas: Terrain.Atlas = null):
	terrain = Terrain.new(world_seed)
	terrain.atlas = atlas
	if atlas:
		width = atlas.SIZE
		# Điểm xuất phát trên dải cát gần eo biển giữa lục địa 3 và 4.
		spawn_xz = Terrain.Atlas.project(Vector2i(309,290))
	store = Store.new(path,world_seed)


## Kiểm tra trước khi chia chỉ số để ô âm không vô tình trỏ vào chunk đầu tiên.
func valid(p: Vector3i) -> bool:
	return p.x >= 0 and p.z >= 0 and p.y >= 0 and p.x < width and p.z < width and p.y < HEIGHT


## Sinh nền, chụp bản gốc, rồi mới áp thay đổi lưu trên đĩa. Nếu tệp lỗi,
## vẫn cho xem địa hình gốc nhưng khóa sửa chunk đó để bảo toàn tệp.
func load_column(column: Vector2i) -> void:
	if not Rect2i(0,0,width/CHUNK,width/CHUNK).has_point(column): return
	if loaded.has(Vector3i(column.x,0,column.y)): return
	for chunk: Chunk in terrain.generate(column,true):
		chunk.original = chunk.cells.duplicate()
		chunk.readable = store.read(chunk)
		if not chunk.readable:
			storage_issue.emit("Không đọc được chunk %s. Đã khóa sửa vùng này." % chunk.key)
		loaded[chunk.key] = chunk


## Sau khi chuyển cửa sổ hoặc bỏ lô đang chuẩn bị, chỉ giữ dữ liệu còn cần.
func retain(columns: Dictionary) -> void:
	for key: Vector3i in loaded.keys():
		if not columns.has(Vector2i(key.x,key.z)):
			loaded.erase(key)


## Truy vấn thuần túy, không nạp thêm chunk từ một tia chuột hay phép dò va chạm.
func get_block(p: Vector3i) -> int:
	if not valid(p): return AIR
	var chunk: Chunk = loaded.get(Chunk.address(p))
	return chunk.cells[Chunk.offset(p)] if chunk else AIR


## Tìm ô trống ngay trên đỉnh cột, kể cả khi người chơi đã sửa cầu và mở lại.
func surface(x: int, z: int) -> int:
	for y in range(HEIGHT-1,-1,-1):
		if get_block(Vector3i(x,y,z)) != AIR:
			return y + 1
	return 0


## Dùng chung cho lúc nhắm, lúc cuốc chạm và khi sửa trực tiếp.
## Kiểm tra cờ trước điều kiện riêng để lớp con không mở nhầm khối bị khóa.
## Bật khi chế độ chơi cho phá cả khối khóa đập. Valley giữ cờ này khớp với chế độ.
var ignore_locks := false

func can_break(p: Vector3i) -> bool:
	if plot.supports.has(p): return false
	if not valid(p) or p.y==0: return false
	var chunk: Chunk = loaded.get(Chunk.address(p))
	if not chunk or not chunk.readable: return false
	var i := Chunk.offset(p)
	var id := chunk.cells[i]
	if id==AIR: return false
	var kind := Blocks.find(id)
	# Chế độ như Sáng tạo phá được mọi khối trừ tầng đáy, bỏ qua cờ khóa đập.
	if ignore_locks: return true
	return kind.breakable and kind.can_remove(chunk.original[i]==AIR)


## Đào hoặc đặt một ô. Không thay trực tiếp từ vật liệu đặc này sang loại đặc khác.
## Nếu không ghi được, hoàn tác ngay trong RAM trước khi thông báo cho bộ vẽ.
func edit(p: Vector3i, id: int, dismantle := false) -> bool:
	if not valid(p) or p.y == 0 or not Blocks.known(id): return false
	# Chặn cả chỉnh sửa trực tiếp lẫn công cụ cũ nếu sửa ô sẽ làm đồ mất sàn.
	if plot.occupied.has(p) or plot.supports.has(p): return false
	if not visible_columns.has(Vector2i(p.x,p.z) / CHUNK): return false
	var chunk: Chunk = loaded.get(Chunk.address(p))
	if not chunk or not chunk.readable: return false
	var i := Chunk.offset(p)
	var old := chunk.cells[i]
	var kind := Blocks.find(old)
	if id == AIR:
		# Tháo dỡ chỉ được vượt khóa khi có bằng chứng người chơi đã xây ô này.
		var constructed := dismantle and plot.receipts.has(p)
		if old == AIR or (not constructed and not can_break(p)): return false
	elif not kind.can_receive(): return false
	chunk.change(i,id)
	if not store.folder.is_empty() and not store.write(chunk):
		chunk.change(i,old)
		storage_issue.emit("Không lưu được. Đã hoàn tác thao tác vừa rồi.")
		return false
	if id == AIR: plot.receipts.erase(p)
	changed.emit(p)
	return true


## Tại một góc có tối đa ba chunk kề cần vẽ lại. Vùng chéo không chung mặt.
func affected(cell: Vector3i) -> Array[Vector3i]:
	var keys: Array[Vector3i] = []
	for delta in [Vector3i.ZERO,Vector3i.RIGHT,Vector3i.LEFT,Vector3i.UP,Vector3i.DOWN,Vector3i.BACK,Vector3i.FORWARD]:
		var p: Vector3i = cell + delta
		var key := Chunk.address(p)
		if valid(p) and loaded.has(key) and not keys.has(key):
			keys.append(key)
	return keys

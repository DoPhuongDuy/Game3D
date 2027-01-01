extends RefCounted
## Chuẩn bị cửa sổ mới trong nhiều khung hình. Cửa sổ hiện tại vẫn còn nguyên
## cho tới khi có đủ mesh thay thế. Không cần truy cập SceneTree từ luồng phụ.
const Large = preload("res://scripts/world/the_gioi_lon.gd")
const Builder = preload("res://scripts/world/luoi_chunk.gd")
const SIDES := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const BUDGET_US := 5500
var target: Vector2i
var radius: int
var columns: Array[Vector2i] = []
var wanted := {}
var pending: Array[Vector3i] = []
var meshes := {}


## Trước tiên lấy địa hình. Đưa vào hàng đợi các chunk mới và các chunk
## phải thêm hoặc bỏ mặt biên do láng giềng của chúng đã thay đổi.
func _init(map: Large, active: Dictionary, next_center: Vector2i, next_radius: int):
	target = next_center
	radius = next_radius
	var count := map.width / Large.CHUNK
	var bounds := Rect2i(0,0,count,count)
	for z in range(-radius,radius+1):
		for x in range(-radius,radius+1):
			var column := target + Vector2i(x,z)
			if bounds.has_point(column):
				wanted[column] = true
	for column: Vector2i in wanted:
		if not active.has(column):
			columns.append(column)
		var changed := not active.has(column)
		for d in SIDES:
			if active.has(column+d) != wanted.has(column+d):
				changed = true
		if changed:
			for y in Large.LEVELS:
				pending.append(Vector3i(column.x,y,column.y))


## Ngân sách mềm, luôn hoàn tất một mesh đang làm. Lúc vào game hoặc nhảy
## tới vùng không giao nhau phải dựng ngay để có nền đỡ, không để rơi nhân vật.
func advance(map: Large, immediate: bool) -> bool:
	var deadline := Time.get_ticks_usec() + BUDGET_US
	# Cần có đầy đủ dữ liệu lân cận trước khi ghép mặt. Chia cả bước sinh
	# địa hình qua nhiều khung hình khi người chơi mở rộng tầm nhìn.
	while not columns.is_empty():
		map.load_column(columns.pop_back())
		if not immediate and Time.get_ticks_usec() >= deadline:
			return false
	while not pending.is_empty():
		var key := pending.pop_back() as Vector3i
		meshes[key] = Builder.make(map,key,wanted)
		if not immediate and Time.get_ticks_usec() >= deadline:
			break
	return pending.is_empty()

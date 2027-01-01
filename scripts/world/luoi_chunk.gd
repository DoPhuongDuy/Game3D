extends RefCounted
## Đầu vào của greedy meshing. Sao chép vùng 16³ vào giữa mảng 18³.
## Vành ngoài chỉ để đọc hàng xóm, không tạo thêm block hoặc lưu xuống đĩa.
const Chunk = preload("res://scripts/world/chunk.gd")
const Large = preload("res://scripts/world/the_gioi_lon.gd")
const Mesher = preload("res://scripts/voxel/greedy_mesh.gd")
const STRIDE := [1,324,18]
const FIRST := 343 # 1 + 18 + 18²


static func make(map: Large, key: Vector3i, wanted := {}) -> ArrayMesh:
	var center: Chunk = map.loaded[key]
	if center.cells.count(0) == Chunk.COUNT:
		return null
	var data := PackedByteArray()
	data.resize(18*18*18)
	# Mỗi hàng theo X liên tục, hai đầu hàng chừa một ô cho chunk trái và phải.
	for y in 16:
		for z in 16:
			var dest := FIRST + y*324 + z*18
			var src := y*256 + z*16
			for x in 16:
				data[dest+x] = center.cells[src+x]
	# Sáu mặt biên dùng đúng dữ liệu của chunk lân cận đã sửa, kể cả trục Y.
	for axis in 3:
		for sign_dir in [-1,1]:
			var adjacent := key
			adjacent[axis] += sign_dir
			# Tránh lấy nhầm ô của vùng cũ đang chờ dỡ làm láng giềng của vùng mới.
			if not wanted.is_empty() and not wanted.has(Vector2i(adjacent.x,adjacent.z)): continue
			if not map.loaded.has(adjacent): continue
			var other: Chunk = map.loaded[adjacent]
			var u := (axis+1)%3
			var v := (axis+2)%3
			var dest: int = FIRST + STRIDE[axis] * (-1 if sign_dir < 0 else 16)
			var local := Vector3i.ZERO
			local[axis] = 15 if sign_dir < 0 else 0
			for j in 16:
				local[v] = j
				for i in 16:
					local[u] = i
					data[dest + STRIDE[u]*i + STRIDE[v]*j] = other.cells[Chunk.offset(local)]
	return Mesher.build(data,FIRST,key*Chunk.SIDE,STRIDE)

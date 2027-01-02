extends RefCounted
## Địa hình liên tục theo tọa độ toàn thế giới. Không lấy biên chunk làm bờ đảo.
const Land = preload("res://scripts/world/world_spec.gd")
const Chunk = preload("res://scripts/world/chunk.gd")
const CENTER := 520
const Ground = preload("res://scripts/world/biome_ground.gd")
var hills := FastNoiseLite.new()
var detail := FastNoiseLite.new()
var seed_value: int
## Bản đồ năm lục địa được cấp bởi Valley. Bản lưu thung lũng cũ không dùng lớp này.
const Atlas = preload("res://scripts/world/continents.gd")
var atlas: Atlas


## Mỗi thế giới có seed riêng. Không phụ thuộc thứ tự đi đến từng chunk.
func _init(world_seed: int):
	seed_value = world_seed
	hills.seed = world_seed
	hills.frequency = 0.021
	hills.fractal_octaves = 3
	detail.seed = world_seed ^ 7329
	detail.frequency = 0.075
	detail.fractal_octaves = 2


## Sông cắt qua nhiều vùng. Giữ đoạn dưới cầu thẳng để hai đầu cầu chạm bờ.
func river(z: float) -> float:
	var dz := z - CENTER
	return CENTER + (sin(dz * 0.102) * 9.0 + sin(dz * 0.037) * 7.0) * smoothstep(3.0, 15.0, absf(dz))


## Trả số lớp đất đặc. Bản đồ toàn cảnh cũng dùng hàm này, không cần nạp block.
func elevation(x: int, z: int) -> int:
	if atlas: return atlas.sample(x,z).y
	var dx := absf(x + 0.5 - CENTER)
	var dz := absf(z - CENTER)
	var bank := absf(x + 0.5 - river(z)) - 3.4
	if dz <= 2 and dx <= 9:
		return 4 if dx < 5 else 7
	if bank < 0:
		return maxi(2, 5 + floori(bank * 0.68))
	if bank < 1.6:
		return 6
	var n := hills.get_noise_2d(x, z)
	var height := 9.0 + 10.5 * n + 2.4 * detail.get_noise_2d(x, z)
	# Gần điểm xuất hiện, san dốc nhẹ và dành lối đi dọc cầu.
	var slope := smoothstep(1.6, 10.0, bank) * smoothstep(2.0, 6.0, dz + maxf(0, dx - 17))
	return clampi(roundi(lerpf(7.0, height, slope)), 3, 23)


## Chọn vật liệu bề mặt độc lập với chiều cao để dễ sửa quy luật sinh cảnh.
func cap(x: int, z: int, height: int) -> int:
	if atlas: return Ground.surface(atlas.sample(x,z).x,height)
	if height <= 6: return Land.SAND
	if height >= 17: return Land.SNOW
	if height >= 14: return Land.ROCK
	if absi(z - CENTER) <= 1 and absi(x - CENTER) <= 17: return Land.PATH
	return Land.GRASS


## Sinh đồng thời hai tầng 16 ô để không tính lại độ cao của cùng một cột.
func generate(column: Vector2i, scenery: bool) -> Array:
	var chunks := []
	for y in Land.HEIGHT / Chunk.SIDE:
		chunks.append(Chunk.new(Vector3i(column.x, y, column.y)))
	var origin := column * Chunk.SIDE
	for z in Chunk.SIDE:
		for x in Chunk.SIDE:
			var wx := origin.x + x
			var wz := origin.y + z
			# Tính khí hậu một lần cho cả cột rồi chuyển cho bộ xếp lớp vật liệu.
			var data := atlas.sample(wx,wz) if atlas else Vector2i(0,elevation(wx,wz))
			var height := data.y
			var surface := Ground.surface(data.x,height) if atlas else cap(wx,wz,height)
			for y in height:
				var id := surface
				if y<height-1:
					id = Ground.below(data.x,height-y-1) if atlas else (Land.ROCK if y < height-3 else Land.SOIL)
				chunks[y / 16].cells[x + z * 16 + (y % 16) * 256] = id
	if scenery and not atlas:
		_decorate(origin, chunks)
	return chunks


## Cây được chọn theo lưới 8 ô, tán rộng tối đa hai ô. Khoảng lùi bảo đảm
## gốc và tán ở cùng cột chunk, kể cả khi cây vươn qua tầng Y=16.
func _decorate(origin: Vector2i, chunks: Array):
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(origin.x, seed_value, origin.y))
	for gz in 2:
		for gx in 2:
			var x := gx * 8 + rng.randi_range(2, 5)
			var z := gz * 8 + rng.randi_range(2, 5)
			var wx := origin.x + x
			var wz := origin.y + z
			var h := elevation(wx,wz)
			if cap(wx,wz,h) != Land.GRASS or (absi(wz-CENTER) < 5 and absi(wx-CENTER) < 20):
				continue
			if rng.randf() < 0.23:
				_put(chunks, Vector3i(x,h,z), Land.MOSS)
				continue
			var root := Vector3i(x,h,z)
			var leaf: int = [Land.LEAVES,Land.PINE,Land.LEAVES,Land.AMBER][rng.randi_range(0,3)]
			for y in 3:
				_put(chunks, root + Vector3i.UP * y, Land.WOOD)
			for layer in 3:
				var r := 0 if layer == 2 else 1
				for a in range(-r,r+1):
					for b in range(-r,r+1):
						_put(chunks, root + Vector3i(a,3+layer,b), leaf)
	# Ván cầu nằm trên tọa độ thế giới nên hai nửa khớp nhau khi tải riêng.
	for wx in range(CENTER-6,CENTER+6):
		for wz in range(CENTER-1,CENTER+2):
			var local := Vector2i(wx,wz) - origin
			if not Rect2i(0,0,16,16).has_point(local): continue
			_put(chunks, Vector3i(local.x,7,local.y), Land.PLANK)
			if wx in [CENTER-5,CENTER+4]:
				for y in range(4,8 if wz == CENTER else 9):
					if y != 7:
						_put(chunks, Vector3i(local.x,y,local.y), Land.WOOD)


## Không thay đất sườn dốc bằng lá. Phần ghi luôn thuộc đúng một tầng.
func _put(chunks: Array, p: Vector3i, id: int):
	var chunk: Chunk = chunks[p.y / Chunk.SIDE]
	var i := Chunk.offset(p)
	if chunk.cells[i] == Land.AIR:
		chunk.cells[i] = id

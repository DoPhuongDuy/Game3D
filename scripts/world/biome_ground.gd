extends RefCounted
## Chuyển mã vùng và độ cao thành vật liệu nền, chưa sinh cây, hoa hoặc công trình.
const Land = preload("res://scripts/world/world_spec.gd")
const B = preload("res://scripts/world/biomes.gd").Kind

## Trả block mặt đất cho bộ ghép địa hình. Vùng rừng chỉ mang tên và màu trên bản đồ.
static func surface(id: int, height: int) -> int:
	match id:
		B.DEEP, B.ROCKY: return Land.ROCK
		B.BEACH, B.SHALLOW, B.DESERT: return Land.SAND
		B.SAVANNA: return Land.SAVANNA
		B.OASIS: return Land.SAND if height<Land.SEA else Land.GRASS
		B.SWAMP, B.MANGROVE: return Land.SOIL if height<Land.SEA else Land.MOSS
		B.GLACIER: return Land.ICE
		B.SNOW_FOREST: return Land.SNOW
		B.TUNDRA: return Land.ROCK if height>=11 else Land.SOIL
	return Land.GRASS

## Xác định khối dưới mặt. Giữ cát xuyên suốt lõi sa mạc và tạo tầng băng trên nền đá.
static func below(id: int, depth: int) -> int:
	if id==B.DESERT: return Land.SAND
	if id==B.GLACIER and depth<5: return Land.ICE
	if id in [B.GLACIER,B.DEEP,B.ROCKY] or depth>=3: return Land.ROCK
	return Land.SOIL

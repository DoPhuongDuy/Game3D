extends RefCounted
## Phân vùng từ vĩ độ, mưa, nhiệt độ và vị trí so với biển. Không tạo khối hay node.
const B = preload("res://scripts/world/biomes.gd").Kind
const Dry = preload("res://scripts/world/dry_belt.gd")
var rain := FastNoiseLite.new()
var wind := FastNoiseLite.new()
var pools := FastNoiseLite.new()

## Trường khí hậu biến thiên chậm hơn các mảng đất ngập nước.
func _init(seed_value: int) -> void:
	rain.seed = seed_value ^ 813
	rain.frequency = 0.0026
	rain.fractal_octaves = 3
	wind.seed = seed_value ^ 1221
	wind.frequency = 0.0017
	wind.fractal_octaves = 2
	pools.seed = seed_value ^ 705
	pools.frequency = 0.009
	pools.fractal_octaves = 2

## Trả loại khí hậu trên đất liền trước khi xét các đỉnh núi. Vùng phía đông
## đón gió biển ẩm, còn vành khô sẵn có vẫn bao quanh điểm xuất phát.
func classify(x: int, z: int, coast: float, dry: int, beach: bool) -> Vector2:
	var latitude := absf(z-5120.0)
	var cold := latitude+wind.get_noise_2d(x,z)*350.0
	var wet := rain.get_noise_2d(x,z)
	var east := smoothstep(5100.0,6050.0,x)
	var humidity := wet+east*0.38
	var heat := cold<1800
	# X là mã vùng, Y là cường độ chuyển địa hình trong vùng đó.
	# Rừng ngập mặn chỉ nằm ở bờ nóng ẩm, các bãi còn lại vẫn là cát.
	if coast<68 and heat and humidity>0.26 and dry!=Dry.Zone.DESERT: return Vector2(B.MANGROVE, smoothstep(0.0,25.0,68.0-coast))
	if beach: return Vector2(B.BEACH, 0.0)
	if dry==Dry.Zone.DESERT:
		# Một số túi nước ngầm nằm sâu trong cát. Tránh cả điểm xuất phát lẫn mép biển.
		if coast>68 and Vector2(x-5097,z-5354).length_squared()>15000 and pools.get_noise_2d(x,z)>0.51:
			return Vector2(B.OASIS, pools.get_noise_2d(x,z))
		return Vector2(B.DESERT, 0.0)
	if dry==Dry.Zone.SAVANNA and humidity<0.60: return Vector2(B.SAVANNA, 0.0)
	if cold>3760: return Vector2(B.GLACIER, smoothstep(3760.0,3880.0,cold))
	if cold>3370: return Vector2(B.TUNDRA, 0.0)
	if cold>2950: return Vector2(B.SNOW_FOREST, 0.0)
	if cold>2420: return Vector2(B.PINE, 0.0)
	if coast<190 and humidity>0.34: return Vector2(B.SWAMP, smoothstep(0.34,0.48,humidity)*smoothstep(0.0,65.0,190.0-coast)*smoothstep(0.0,120.0,2420.0-cold))
	if heat:
		if humidity>0.48: return Vector2(B.JUNGLE, 0.0)
		if humidity>0.18: return Vector2(B.BAMBOO, 0.0)
		if humidity< -0.29: return Vector2(B.SAVANNA, 0.0)
	else:
		if wet>0.32: return Vector2(B.ANCIENT, 0.0)
		if wet> -0.05: return Vector2(B.TEMPERATE, 0.0)
	if pools.get_noise_2d(x,z)>0.12 or wet< -0.36: return Vector2(B.FLOWERS, 0.0)
	return Vector2(B.PLAINS, 0.0)

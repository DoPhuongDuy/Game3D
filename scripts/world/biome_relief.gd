extends RefCounted
## Bộ tạo cao độ. Mực nước thực ở 5,75 nên cột cao 5 trở xuống luôn ngập nước.
const B = preload("res://scripts/world/biomes.gd").Kind
const Spec = preload("res://scripts/world/world_spec.gd")
var ranges := FastNoiseLite.new()
var hills := FastNoiseLite.new()
var detail := FastNoiseLite.new()

## Ba tỉ lệ độc lập cho sống núi dài, đồi và bề mặt.
func _init(seed_value: int) -> void:
	ranges.seed = seed_value ^ 3821
	ranges.frequency = 0.0021
	ranges.fractal_octaves = 2
	hills.seed = seed_value ^ 983
	hills.frequency = 0.013
	hills.fractal_octaves = 3
	detail.seed = seed_value ^ 470
	detail.frequency = 0.048
	detail.fractal_octaves = 2

## Trả Vector2i(mã biome, chiều cao cột). Độ cao tăng liên tục qua đường
## phân loại đồng cỏ núi cao và núi đá, chừa khoảng trống trên đỉnh để xây.
func land(x: int, z: int, coast: float, zone: int, strength: float) -> Vector2i:
	var rolling := hills.get_noise_2d(x,z)
	var fine := detail.get_noise_2d(x,z)
	var inland := smoothstep(16.0,180.0,coast)
	var level := Spec.SEA
	match zone:
		B.BEACH: pass
		B.OASIS:
			level = 4 if strength>0.65 else (5 if strength>0.575 else 6)
		B.DESERT:
			# Gợn cát thoải theo hướng gió. Khu vực hồi sinh luôn bằng phẳng.
			var safe := smoothstep(16.0,62.0,Vector2(x-5097,z-5354).length())
			var dune := 1.1+1.15*sin(0.10*x+0.032*z+rolling*3.0)+fine*0.6
			level += maxi(0,roundi(dune*inland*safe))
		_:
			# Rặng núi ở nội địa, thưa dần khi xuống bờ và tới vành cát.
			var ridge := 1.0-smoothstep(0.02,0.29,absf(ranges.get_noise_2d(x,z)))
			var temperate := smoothstep(950.0,1760.0,absf(z-5120.0))
			var relief := (2.6+rolling*3.8+fine*0.7)*inland
			relief += ridge*inland*inland*temperate*(11.5+3.8*rolling+1.6*fine)
			# Hạ dần sườn núi vào đầm và nối mặt băng với địa hình lân cận.
			if zone==B.GLACIER:
				relief = lerpf(relief,inland*(7.0+rolling*6.0+fine*1.7),strength)
			elif zone in [B.SWAMP,B.MANGROVE]:
				relief = lerpf(relief,clampf(-0.45+rolling*2.1+fine*0.8,-2.0,1.0),strength)
			level += roundi(relief)
			if zone not in [B.SWAMP,B.MANGROVE]: level = maxi(level,Spec.SEA)
			if zone!=B.GLACIER:
				if level>=18: zone = B.ROCKY
				elif level>=14: zone = B.ALPINE
	return Vector2i(zone,clampi(level,1,Spec.HEIGHT-6))

## Vùng nước ven bờ nông, chuyển xuống tầng đá đáy ở xa bờ.
func ocean(x: int, z: int, coast: float) -> Vector2i:
	var depth := coast+24.0*hills.get_noise_2d(x,z)
	if depth<170: return Vector2i(B.SHALLOW,4 if depth<76 else 3)
	return Vector2i(B.DEEP,2 if depth<250 else 1)

extends RefCounted
## Độ khô của hai bờ eo biển. Mọi mẫu dùng tọa độ thế giới nên không có đường nối giữa chunk.
enum Zone { GRASS, SAVANNA, DESERT }
const CENTER := 5180
const CORE := 500
var contour := FastNoiseLite.new()
var patches := FastNoiseLite.new()
var fringe := FastNoiseLite.new()

## Giữ mẫu khí hậu cố định cho bản đồ năm lục địa, độc lập với thứ tự nạp vùng.
func _init() -> void:
	contour.seed = 7411
	contour.frequency = 0.0024
	contour.fractal_octaves = 3
	patches.seed = 8531
	patches.frequency = 0.018
	patches.fractal_octaves = 3
	fringe.seed = 6409
	fringe.frequency = 0.17
	fringe.fractal_octaves = 2

## Lõi là cát. Dải savan rộng hẹp theo độ ẩm, lẫn mảng cỏ xanh và cát gần hai mép.
func zone(x: int, z: int) -> int:
	var latitude := absi(z-CENTER)
	if latitude<170: return Zone.DESERT
	if latitude>1500: return Zone.GRASS
	var bend := contour.get_noise_2d(x,z)*210.0+sin(x*0.007+z*0.002)*52.0
	var dry := patches.get_noise_2d(x,z)*67.0+fringe.get_noise_2d(x,z)*20.0
	var edge := latitude-CORE+clampf(bend+dry,-214.0,214.0)
	if edge<=0: return Zone.DESERT
	var width := 350.0+contour.get_noise_2d(x+950,z-420)*190.0
	return Zone.SAVANNA if edge<width else Zone.GRASS

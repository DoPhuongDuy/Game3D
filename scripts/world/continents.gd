extends RefCounted
## Đường bờ gốc của năm lục địa. X tăng về đông, Z tăng về nam.
## Các điểm dùng tọa độ bản phác thảo, cùng một tỉ lệ cho hai trục.
const Spec = preload("res://scripts/world/world_spec.gd")
const SCALE := 10
const SIZE := Spec.WIDTH*SCALE
const LAND := Spec.SEA
const Biomes = preload("res://scripts/world/biomes.gd")
const Coast = preload("res://scripts/world/coast_distance.gd")
const Weather = preload("res://scripts/world/biome_climate.gd")
const Relief = preload("res://scripts/world/biome_relief.gd")
var coast: Coast
var weather: Weather
var relief: Relief
const Belt = preload("res://scripts/world/dry_belt.gd")
var climate := Belt.new()
const NAMES := ["Đại dương","Tam Đảo","Cánh Cung","Bến Thông","Mũi Đông","Vịnh Nam"]
const ANCHORS := [Vector2i.ZERO,Vector2i(168,156),Vector2i(419,164),Vector2i(305,251),Vector2i(326,323),Vector2i(237,418)]
const SHAPES := [
	[1,[168,130,168,124,177,117,178,105,187,105,198,109,196,117,189,117,188,127,182,131]],
	[1,[149,151,154,144,169,141,172,147,177,151,181,164,177,172,168,169,156,168,155,162,149,158]],
	[1,[185,149,194,146,198,134,203,131,213,134,213,148,210,149,206,160,194,164,186,161]],
	[2,[364,151,366,137,372,128,387,121,396,121,404,133,413,139,435,139,449,132,460,116,468,116,473,121,472,132,464,146,457,151,444,151,442,160,443,170,452,192,447,199,432,205,419,205,405,200,399,192,397,171,391,169,373,168,365,163,363,156]],
	[3,[288,239,290,226,298,211,303,205,309,205,311,220,318,233,333,240,348,244,352,249,352,263,338,275,332,273,326,266,317,266,315,288,310,294,298,293,283,291,273,285,273,275,278,270,297,264,296,254]],
	[4,[299,298,312,299,320,290,320,271,326,271,333,279,341,280,348,274,356,281,348,291,348,301,367,311,376,321,374,331,358,332,350,339,350,345,356,350,352,356,332,362,312,355,292,351,292,346,302,339,296,331,296,311]],
	[5,[222,380,236,363,244,366,248,371,264,376,269,385,270,396,255,410,255,417,267,427,266,437,251,453,243,454,238,450,234,439,202,439,180,435,180,420,186,410,198,409,206,405,224,404,229,401,228,395,221,388]]
]
## Mỗi hàng chỉ lưu các đoạn đất [đầu, cuối, mã vùng], tránh cấp 100 MiB cho mặt biển.
var rows: Array[PackedInt32Array] = []
var area := [0,0,0,0,0,0]

## Đổi điểm trên giấy thành ô thật. Dùng chung cho đường bờ, điểm xuất phát và nhãn.
static func project(point: Vector2i) -> Vector2i:
	return Vector2i(((Vector2(point)-Vector2(310,280))*2.34*SCALE+Vector2.ONE*SIZE*0.5).round())

## Cắt đường bờ một lần ở độ phân giải thế giới, dùng chung khi sinh chunk và mở bản đồ.
func _init(seed_value := 3508) -> void:
	rows.resize(SIZE)
	area[0] = SIZE*SIZE
	for shape in SHAPES:
		var points := PackedVector2Array()
		var coords: Array = shape[1]
		for i in range(0,coords.size(),2):
			points.append(project(Vector2i(coords[i],coords[i+1])))
		_fill(shape[0],points)
	coast = Coast.new(self)
	weather = Weather.new(seed_value)
	relief = Relief.new(seed_value)

## Cắt đa giác theo tâm hàng voxel. Mỗi cặp giao điểm giới hạn một đoạn đất.
func _fill(id: int, points: PackedVector2Array) -> void:
	var bounds := Rect2(points[0],Vector2.ZERO)
	for pt in points: bounds = bounds.expand(pt)
	for z in range(int(bounds.position.y),int(bounds.end.y)):
		var cuts := PackedFloat32Array()
		var y := z+0.5
		for i in points.size():
			var a := points[i-1]
			var b := points[i]
			if (a.y>y)!=(b.y>y):
				cuts.append(lerpf(a.x,b.x,(y-a.y)/(b.y-a.y)))
		cuts.sort()
		for j in range(0,cuts.size(),2):
			var left := ceili(cuts[j]-0.5)
			var right := ceili(cuts[j+1]-0.5)
			rows[z].append_array(PackedInt32Array([left,right,id]))
			area[id] += right-left
			area[0] -= right-left

## Trả mã lục địa hoặc 0 nếu là biển hay ngoài biên.
func region(x: int, z: int) -> int:
	if x<0 or x>=SIZE or z<0 or z>=SIZE: return 0
	var row := rows[z]
	for i in range(0,row.size(),3):
		if x>=row[i] and x<row[i+1]: return row[i+2]
	return 0

## Điểm đọc chung của bản đồ, HUD và chunk. X là mã biome, Y là mặt trên.
func sample(x: int, z: int) -> Vector2i:
	var id := region(x,z)
	var distance := coast.distance_at(x,z)
	if id==0: return relief.ocean(x,z,distance)
	var dry := climate.zone(x,z) if id in [3,4] else Belt.Zone.GRASS
	var climate_data := weather.classify(x,z,distance,dry,shore(x,z))
	return relief.land(x,z,distance,int(climate_data.x),climate_data.y)

## Cả cột chỉ gồm cát tại vùng sa mạc, không áp dụng cho đáy biển.
func is_desert(x: int, z: int) -> bool:
	return sample(x,z).x==Biomes.Kind.DESERT

## Viền cát rộng hai mươi ô, có cùng độ cao với cỏ.
func shore(x: int, z: int) -> bool:
	var d := 2*SCALE
	return not (region(x-d,z) and region(x+d,z) and region(x,z-d) and region(x,z+d))

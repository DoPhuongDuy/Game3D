extends RefCounted
## Khoảng cách gần đúng tới đường bờ, tính riêng cho đất và biển.
## Mỗi mẫu cách 20 khối. Đường bờ chính xác vẫn lấy từ đa giác lục địa.
const STEP := 20
const DIAGONAL := 1.414214
var side: int
var values := PackedFloat32Array()

## Chuẩn bị trường khoảng cách một lần cho cả hải đồ và các chunk.
func _init(atlas) -> void:
	side = atlas.SIZE/STEP
	var mask := PackedByteArray()
	mask.resize(side*side)
	for z in side:
		for x in side:
			if atlas.region(x*STEP,z*STEP)!=0: mask[z*side+x] = 1
	values.resize(side*side)
	values.fill(1000.0)
	# Hai lượt quét truyền khoảng cách từ mép đất liền theo tám hướng.
	for z in range(1,side-1):
		for x in range(1,side-1):
			var i := z*side+x
			if mask[i]!=mask[i-1] or mask[i]!=mask[i+1] or mask[i]!=mask[i-side] or mask[i]!=mask[i+side]:
				values[i] = 0.5
			else:
				values[i] = minf(1.0+minf(values[i-1],values[i-side]),DIAGONAL+minf(values[i-side-1],values[i-side+1]))
	for z in range(side-2,0,-1):
		for x in range(side-2,0,-1):
			var i := z*side+x
			values[i] = minf(values[i],minf(1.0+minf(values[i+1],values[i+side]),DIAGONAL+minf(values[i+side-1],values[i+side+1])))

## Nội suy theo X, Z để địa hình dốc dần về biển, không bậc theo cạnh chunk.
func distance_at(x: int, z: int) -> float:
	var u := clampi(x/STEP,0,side-2)
	var v := clampi(z/STEP,0,side-2)
	var i := u+v*side
	var t := float(x%STEP)/STEP
	return STEP*lerpf(lerpf(values[i],values[i+1],t),lerpf(values[i+side],values[i+side+1],t),float(z%STEP)/STEP)

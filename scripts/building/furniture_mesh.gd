extends RefCounted
## Mô hình gốc trên lưới 16 phần/ô. Gộp các hộp màu thành một mesh dùng chung.
const DARK := "4d2c25"
const OAK := "935033"
const HONEY := "c47c43"
const GOLD := "efae4d"
const IRON := "343344"
const LINEN := "fff1cb"
const TEAL := "1d7c78"
const TILE := "aa4330"
static var meshes := {}
static var material: StandardMaterial3D
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
static var cube := BoxMesh.new().get_mesh_arrays()

## Trả mesh theo loại và trạng thái cho Furniture, bóng xem trước và biểu tượng trong bảng.
static func get_mesh(kind: String, on := false) -> ArrayMesh:
	var key := kind+str(on)
	if not meshes.has(key):
		var model = load("res://scripts/building/furniture_mesh.gd").new()
		model._draw(kind,on)
		meshes[key] = model.finish()
	return meshes[key]

## Đổi tọa độ hộp từ đơn vị 1/16 sang đơn vị game, nối đỉnh, màu và chỉ số vào bộ đệm.
func box(x:float,y:float,z:float,w:float,h:float,d:float,hex:String) -> void:
	var start := vertices.size()
	var center := Vector3(x+w/2-8,y+h/2,z+d/2-8)/16.0
	var dims := Vector3(w,h,d)/16.0
	# Forward+ đọc màu đỉnh tuyến tính. Chuyển từ sRGB một lần trước khi gộp mesh.
	var color := Color(hex).srgb_to_linear()
	for v in cube[Mesh.ARRAY_VERTEX]:
		vertices.append(center+v*dims)
		colors.append(color)
	normals.append_array(cube[Mesh.ARRAY_NORMAL])
	for i in cube[Mesh.ARRAY_INDEX]: indices.append(start+i)

## Ghép bộ đệm thành một ArrayMesh có màu đỉnh rồi chuyển cho bộ nhớ đệm get_mesh.
func finish() -> ArrayMesh:
	if material==null:
		material = StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.89
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,material)
	return mesh

## Tạo từng phần của mẫu theo trục +Z. Trạng thái on điều khiển cánh cửa, lửa và đèn.
func _draw(kind: String,on: bool) -> void:
	match kind:
		"door":
			# Khung cố định. Cánh mở nằm dọc cạnh trái, trùng hộp va chạm của Furniture.
			for x in [0,15]: box(x,0,0,1,32,4,DARK)
			if on:
				box(1,0,1,1,31,14,OAK)
				for y in [3,23]: box(2,y,1,0.5,2,14,DARK)
				box(2,13,12,1,2,2,GOLD)
			else:
				for i in 7: box(1+i*2,0,1,2,32,2,OAK if i%2 else "85422e")
				for z in [0.5,3]:
					for y in [2,17,29]: box(1,y,z,14,1.5,0.5,DARK)
					for x in [2,13]: box(x,19,z,1,9,0.5,HONEY)
					box(12,12,z-0.5,2,3,1.5,IRON)
					box(12.5,13,z-1,1,1,2.5,GOLD)
		"window":
			# Đố dọc và ngang để hở bốn ô nhìn, nhưng thân nhân vật vẫn bị chặn.
			for x in [0,14]: box(x,0,6,2,16,4,DARK)
			for y in [0,14]: box(0,y,5,16,2,6,OAK)
			box(7.4,2,7,1.2,12,2,HONEY)
			box(2,7.4,7,12,1.2,2,HONEY)
			box(0,0,4,16,1,8,HONEY)
		"stairs":
			# Mẫu gỗ mặc định bám sát hai hộp. Mẫu đục dùng lưới riêng.
			for i in 2:
				box(0,0,i*8,16,7+i*8,8,OAK)
				box(0,7+i*8,i*8,16,1,8,HONEY)
				for x in [1,14]: box(x,5+i*8,i*8,1,1,1,IRON)
		"fence":
			# Hai thanh ngang chạy hết ô để các đoạn ghép liền theo cùng hướng.
			for y in [5,13]: box(0,y,7,16,3,2,OAK)
			box(6,0,6,4,19,4,DARK)
			box(5,18,5,6,2,6,HONEY)
			for y in [6,14]: box(7.5,y,5.6,1,1,4.8,GOLD)
		"bed":
			# Gối ở ô neo, chăn trải sang ô kế tiếp theo hướng Catalog.DIRECTIONS.
			for x in [0,14]:
				for z in [0,30]:
					box(x,0,z,2,14 if z==0 else 9,2,DARK)
					box(x,14 if z==0 else 9,z,2,1,2,GOLD)
			box(1,4,0,14,9,2,OAK)
			box(0,3,2,16,3,28,HONEY)
			box(1,6,2,14,3,28,LINEN)
			box(3,9,3,10,2,5,"fffce9")
			box(0.6,6.5,10,14.8,3,19,TEAL)
			for z in [11,25,27]: box(0.6,6.6,z,14.8,3,0.8,"84d9c0")
			box(1,4,30,14,4,2,OAK)
		"chair","table":
			# Dùng chung bốn chân và mặt ván, thêm lưng ghế hoặc khăn trải bàn.
			var chair := kind=="chair"
			var h := 7 if chair else 12
			var margin := 3 if chair else 1
			for x in [margin,14-margin]:
				for z in [margin,14-margin]:
					box(x,0,z,2,h,2,DARK)
					box(x,1,z,2,1,2,HONEY)
			for i in 4:
				var w := 3 if chair else 4
				box(8-w*2,h,8-w*2+w*i,w*4,2,w,HONEY if i%2 else "ae6839")
			if chair:
				for x in [3,11]: box(x,9,3,2,10,2,DARK)
				box(3,15,3,10,4,2,OAK)
				box(3,18,3,10,1,2.2,HONEY)
				box(3,9,5,10,1,8,TILE)
			else:
				box(5,14,0,6,0.2,16,"963e31")
				for z in [1,14]: box(5,14.2,z,6,0.1,0.6,GOLD)
				box(6,14.2,5,4,3,4,TEAL)
				box(6.5,17.2,5.5,3,0.2,3,IRON)
		"lamp":
			# Màu kính thể hiện trạng thái ngay cả khi người chơi tắt bóng đổ.
			box(4,0,4,8,2,8,DARK)
			box(6.5,2,6.5,3,14,3,OAK)
			for y in [3,13,24]: box(6,y,6,4,1,4,GOLD)
			for y in [15,23]: box(3, y,3,10,1,10,IRON)
			box(5,16,5,6,7,6,"ffdf71" if on else "796354")
			for x in [4,11]:
				for z in [4,11]: box(x,16,z,1,7,1,DARK)
		"forge":
			# Xây thân lò từ đá. Chỉ gắn các dải lửa khi trạng thái được bật.
			box(0,0,0,16,4,16,"514a51")
			for i in 4:
				var c := "716671" if i%2 else "938389"
				for x in [0,12]: box(x,4+i*3,0,4,2.92,15,c)
				box(4,4+i*3,0,8,3,4,c)
			box(4,4,4,8,1,11,IRON)
			if on:
				for x in 4:
					box(4+2*x,5,9,2,3+x%3*2,4,"ed5324")
					box(4+2*x,5,12,2,2+x%2*2,2,"ffcc44")
			box(0,16,0,16,3,16,IRON)
			box(1,19,1,14,2,13,"9e7770")
			for i in 3: box(4,21+3*i,2,8,2.9,8,"855148" if i%2 else "ab6246")
			box(3,30,1,10,2,10,IRON)
		"shelf":
			# Màu gáy sách phụ thuộc vị trí nên mở lại thế giới vẫn giống nhau.
			box(1,1,2,14,28,1,DARK)
			for x in [0,14]: box(x,0,2,2,30,11,OAK)
			for i in 4:
				box(0,1+i*9,2,16,2,12,HONEY)
				if i==3: break
				for j in 6:
					var col: String = [TEAL,TILE,"473549","719553",GOLD,"4c6a8d"][(j+i*2)%6]
					box(2+j*2,3+i*9,4,1.9,4+(i+j)%3,8,col)
					box(2+j*2,4+i*9,12,1.9,0.5,0.2,LINEN)
		_: box(0,0,0,16,16,16,"ffffff")

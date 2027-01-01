extends RefCounted
## Vẽ các hộp trên lưới nguyên. Mỗi khớp tạo đúng một mesh, các ô bên
## trong bị bỏ qua. Khối thêm sau thay màu ô cũ để khắc hoa văn lên áo.
const DIRS := [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.UP,Vector3i.DOWN,Vector3i.BACK,Vector3i.FORWARD]
var cells := {}
static var cache := {}


func b(x:int,y:int,z:int,w:int,h:int,d:int,c:Color) -> void:
	for i in range(x,x+w):
		for j in range(y,y+h):
			for k in range(z,z+d):
				cells[Vector3i(i,j,k)] = c


## Dùng lại hình học của cùng một bộ phận giữa phòng thử, game và kiểm thử.
## Số mục có giới hạn để đổi màu nhiều lần không làm tăng bộ nhớ mãi.
static func attach(parent: Node3D, key: String, draw: Callable, at:=Vector3.ZERO) -> MeshInstance3D:
	if not cache.has(key):
		var builder = load("res://scripts/player/model/voxel_part.gd").new()
		draw.call(builder)
		if cache.size() >= 72: cache.erase(cache.keys()[0])
		cache[key] = builder.finish()
	var part := MeshInstance3D.new()
	part.mesh = cache[key]
	part.position = at
	parent.add_child(part)
	return part


## Cắt một chi thành hai đoạn tại mặt Y=cut để gập gối hoặc khuỷu. Đoạn
## dưới được dời lên để gốc của nó nằm đúng khớp. Trả về [đoạn trên, khớp,
## đoạn dưới]. Đồ cầm tay nên gắn vào khớp để đi theo cẳng tay.
static func attach_limb(parent: Node3D, key: String, draw: Callable, cut: int, at:=Vector3.ZERO) -> Array:
	var top_key := key+"|top"
	var low_key := key+"|low"
	if not (cache.has(top_key) and cache.has(low_key)):
		var script = load("res://scripts/player/model/voxel_part.gd")
		var whole = script.new()
		draw.call(whole)
		var top = script.new()
		var low = script.new()
		for cell: Vector3i in whole.cells:
			if cell.y >= cut: top.cells[cell] = whole.cells[cell]
			else: low.cells[cell - Vector3i(0,cut,0)] = whole.cells[cell]
		while cache.size() >= 70: cache.erase(cache.keys()[0])
		cache[top_key] = top.finish()
		cache[low_key] = low.finish()
	var upper := MeshInstance3D.new()
	upper.mesh = cache[top_key]
	upper.position = at
	parent.add_child(upper)
	var joint := Node3D.new()
	joint.position = at + Vector3(0,cut,0)
	parent.add_child(joint)
	var lower := MeshInstance3D.new()
	lower.mesh = cache[low_key]
	joint.add_child(lower)
	return [upper,joint,lower]


func finish() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector3i in cells:
		var tone: Color = cells[cell]
		var variation := 0.947 + float(hash(cell)%97)*0.001
		for n: Vector3i in DIRS:
			var near := cell+n
			if cells.has(near): continue
			var u := Vector3i(n.z,n.x,n.y)
			var v := Vector3i(Vector3(n).cross(Vector3(u)))
			var p := Vector3(cell)+Vector3.ONE*0.5+Vector3(n-u-v)*0.5
			# Tối nhẹ các hốc giữa tóc, nan khiên và nếp áo.
			var ao := 1.0
			for adjacent in [near+u,near-u,near+v,near-v]:
				if cells.has(adjacent): ao *= 0.85
			var shade := tone * variation * ao
			shade.a = 1.0
			st.set_color(shade)
			st.set_normal(Vector3(n))
			var a := Vector3(u)
			var b_axis := Vector3(v)
			for point in [p,p+b_axis,p+a+b_axis,p,p+a+b_axis,p+a]:
				st.add_vertex(point)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.86
	st.set_material(mat)
	return st.commit()

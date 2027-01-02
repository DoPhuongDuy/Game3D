extends RefCounted
## Thành phần vẽ chung cho thư viện, thanh nhanh và kho. Chỉ chiếu tam giác một lần mỗi cỡ.
const Models = preload("res://scripts/building/furniture_mesh.gd")
static var cache := {}

## Chiếu chính các mặt màu của mô hình lên thẻ chọn, không cần viewport phụ.
## Sắp tam giác từ xa tới gần rồi vẽ lên ô theo màu đỉnh gốc.
static func paint(canvas: Control, kind: String, center: Vector2, size: float, custom: ArrayMesh = null) -> void:
	var key := str(kind,"/",size)
	if custom!=null or not cache.has(key):
		var mesh := custom if custom!=null else Models.get_mesh(kind,true)
		var tag := "icon_"+str(roundi(size*100))
		if not mesh.has_meta(tag): mesh.set_meta(tag,project(mesh,size,kind))
		var faces: Array = mesh.get_meta(tag)
		if custom==null: cache[key] = faces
		else:
			for face in faces: canvas.draw_colored_polygon(Transform2D(0,center)*face[1],face[2])
			return
	for face in cache[key]: canvas.draw_colored_polygon(Transform2D(0,center)*face[1],face[2])

## Nhận mesh có hoặc không có chỉ mục, trả đa giác theo thứ tự xa đến gần.
static func project(mesh: ArrayMesh, size: float, kind: String) -> Array:
	var arrays := mesh.surface_get_arrays(0)
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
	if idx.is_empty(): idx = PackedInt32Array(range(arrays[Mesh.ARRAY_VERTEX].size()))
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	# Nhìn từ mép thấp của cầu thang để thấy đủ số bậc trong kho.
	var front := -1.0 if kind=="stairs" else 1.0
	var light := Vector3(0.55,0.55,front)
	var faces := []
	var bounds := mesh.get_aabb()
	var scale_factor := size/maxf(bounds.size.y+0.42*bounds.size.z,bounds.size.x+0.55*bounds.size.z)
	for i in range(0,idx.size(),3):
		# Bỏ mặt khuất rồi chiếu các đỉnh 3D vào khung 40 px.
		var normal: Vector3 = arrays[Mesh.ARRAY_NORMAL][idx[i]]
		if normal.dot(light)<=0: continue
		var poly := PackedVector2Array()
		var depth := 0.0
		for j in 3:
			var v := verts[idx[i+j]]-bounds.get_center()
			poly.append(Vector2(front*v.x-0.55*v.z,0.24*v.x+front*0.42*v.z-v.y)*scale_factor)
			depth += v.dot(light)
		var c := colors[idx[i]].linear_to_srgb().darkened(0.22 if normal.x>0 else 0.0)
		faces.append([depth,poly,c])
	faces.sort_custom(func(a,b): return a[0]<b[0])
	return faces

extends RefCounted
## Greedy meshing. Mỗi lát cắt có một mặt nạ 16 × 16, chứa ID có dấu.
## Dấu chỉ hướng pháp tuyến, số 0 là không vẽ. Chỉ gộp ô cùng ID và hướng.
const Blocks = preload("res://scripts/voxel/blocks/danh_muc.gd")
const N := 16


## Lớp đệm bên ngoài do luoi_chunk cung cấp. Đọc ô trước và sau mặt phẳng
## để loại mặt khuất, kể cả ở biên. Chỉ xuất mặt của ô thuộc chính chunk này.
static func build(data: PackedByteArray, first: int, origin: Vector3i, stride: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mask := PackedInt32Array()
	mask.resize(N*N)
	var count := 0
	for axis in 3:
		var u := (axis+1)%3
		var v := (axis+2)%3
		var step: int = stride[axis]
		for plane in N+1:
			for y in N:
				var at: int = first + step*plane + y*stride[v]
				for x in N:
					var a := data[at-step]
					var b := data[at]
					var code := 0
					if plane > 0 and b == 0: code = a
					elif plane < N and a == 0: code = -b
					mask[y*N+x] = code
					at += stride[u]
			# Tách các hình chữ nhật. Mặt nạ được dùng lại ở lát cắt kế.
			for k in N*N:
				var code := mask[k]
				if code == 0: continue
				var size := _take(mask,k,code)
				var p := Vector3(origin)
				p[axis] += plane
				p[u] += k % N
				p[v] += k / N
				_emit(st,p,axis,code,size)
				count += 1
	return st.commit() if count > 0 else null


## Kéo dài hàng đầu tiên rồi mở rộng xuống nếu cả hàng kế tiếp trùng khớp.
## Đánh dấu những ô đã xử lý để không sinh hai mặt trùng nhau.
static func _take(mask: PackedInt32Array, start: int, code: int) -> Vector2i:
	var w := 1
	while start % N + w < N and mask[start+w] == code:
		w += 1
	var h := 1
	while start + h*N < N*N:
		var x := 0
		while x < w and mask[start+h*N+x] == code: x += 1
		if x < w: break
		h += 1
	for row in h:
		for col in w:
			mask[start+row*N+col] = 0
	return Vector2i(w,h)


## Mỗi hình chữ nhật dùng hai tam giác. Đổi chiều đỉnh khi pháp tuyến âm để
## cả hình hiển thị lẫn va chạm đều quay về phía không khí.
static func _emit(st: SurfaceTool, p: Vector3, axis: int, code: int, size: Vector2i) -> void:
	var u := Vector3.ZERO
	var v := Vector3.ZERO
	var normal := Vector3i.ZERO
	u[(axis+1)%3] = size.x
	v[(axis+2)%3] = size.y
	normal[axis] = signi(code)
	st.set_color(Blocks.find(absi(code)).face_color(normal))
	st.set_normal(Vector3(normal))
	# UV.x mang ID vật liệu. Shader tự trải vân theo ô thế giới để một mặt
	# gộp lớn vẫn có chi tiết riêng trên từng block, kể cả ở biên chunk.
	st.set_uv(Vector2(absi(code),0))
	var points := [p,p+v,p+v+u,p,p+v+u,p+u] if code > 0 else [p,p+u,p+u+v,p,p+u+v,p+v]
	for point in points:
		st.add_vertex(point)

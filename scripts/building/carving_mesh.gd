extends RefCounted
## Chuyển từ Xưởng đá của Đảo Mây. Đọc từng bit của khối, gộp các mặt nhỏ trước khi tạo hình vẽ.
static func build_mesh(bits: PackedByteArray, N: int, tint: Color, pose: Transform3D, colors: PackedColorArray) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mask := PackedInt32Array()
	mask.resize(N*N)
	# Chọn trục cắt và hai trục trải trên mặt phẳng.
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		var step := [1, N, N*N]
		var normal := Vector3.ZERO
		normal[axis] = 1
		for plane in range(N+1):
			for j in N:
				for i in N:
					var k: int = plane*step[axis] + i*step[u] + j*step[v]
					# Hai ô ở hai phía đều đặc hoặc đều rỗng thì không có mặt để vẽ.
					var prev: int = k - step[axis]
					var a := plane > 0 and (bits[prev >> 3] & (1 << (prev & 7))) != 0
					var b := plane < N and (bits[k >> 3] & (1 << (k & 7))) != 0
					# Mã có dấu giữ cả hướng mặt lẫn màu để không gộp hai dải khác màu.
					var color := tint
					if a!=b and not colors.is_empty():
						var sampled := colors[prev if a else k]
						if sampled.a>0: color = sampled
					mask[j*N+i] = (int(a)-int(b))*(color.to_rgba32()>>8 | 0x1000000)
			for j in N:
				for i in N:
					var sign_face := mask[j*N+i]
					if sign_face == 0:
						continue
					# Nới chiều rộng trước, sau đó thử thêm từng hàng cùng hướng.
					var w := 1
					while i+w < N and mask[j*N+i+w] == sign_face:
						w += 1
					var h := 1
					while j+h < N:
						var match_row := true
						for x in w:
							if mask[(j+h)*N+i+x] != sign_face:
								match_row = false
								break
						if not match_row:
							break
						h += 1
					# Xóa vùng đã gộp trên mặt nạ tạm để không sinh mặt trùng.
					for y in h:
						for x in w:
							mask[(j+y)*N+i+x] = 0
					var p := Vector3.ZERO
					p[axis] = plane
					p[u] = i
					p[v] = j
					var du := Vector3.ZERO
					var dv := Vector3.ZERO
					du[u] = w
					dv[v] = h
					# Đổi chiều tam giác theo pháp tuyến, chia cho N để khối chiếm đúng một ô.
					st.set_color(Color.hex(((absi(sign_face)&0xffffff)<<8)|255).srgb_to_linear())
					st.set_normal((pose.basis * normal).normalized() * signi(sign_face))
					for pt in ([p,p+dv,p+du+dv,p,p+du+dv,p+du] if sign_face > 0 else [p,p+du,p+du+dv,p,p+du+dv,p+dv]):
						st.add_vertex(pose * (pt / float(N) - Vector3(0.5,0,0.5)))
	# Gốc ở giữa đáy để bóng và vật thể cùng nằm trên sàn.
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	st.set_material(mat)
	return st.commit()

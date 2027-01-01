extends MeshInstance3D
## Nét đứt chỉ minh họa vùng chưa nạp, tuyệt đối không tạo dữ liệu hay va chạm ở đó.
var lines := ImmediateMesh.new()


func _ready():
	mesh = lines
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color("bdc9c7")
	material_override = ink


## Vẽ vành ngoài của cửa sổ tải. Bỏ ô ngoài giới hạn hữu hạn ở bốn cạnh bản đồ.
func redraw(center: Vector2i, side_count: int, radius: int):
	lines.clear_surfaces()
	lines.surface_begin(Mesh.PRIMITIVE_LINES)
	var bounds := Rect2i(0,0,side_count,side_count)
	var ring := radius + 1
	for z in range(-ring,ring+1):
		for x in range(-ring,ring+1):
			if absi(x) <= radius and absi(z) <= radius: continue
			var p := center + Vector2i(x,z)
			if not bounds.has_point(p): continue
			var start := Vector3(p.x*16,6,p.y*16)
			# Lưới trên cách nhau bốn ô để dễ phân biệt với các ô địa hình thật.
			for i in 5:
				_dash(start + Vector3.RIGHT*i*4,Vector3.BACK,16)
				_dash(start + Vector3.BACK*i*4,Vector3.RIGHT,16)
			for corner in [Vector3.ZERO,Vector3.RIGHT,Vector3.BACK,Vector3(1,0,1)]:
				_dash(start + corner*16,Vector3.DOWN,6)
			for i in [0,16]:
				_dash(start + Vector3.DOWN*6 + Vector3.RIGHT*i,Vector3.BACK,16)
				_dash(start + Vector3.DOWN*6 + Vector3.BACK*i,Vector3.RIGHT,16)
	lines.surface_end()


func _dash(start: Vector3, direction: Vector3, length: int):
	for i in length:
		lines.surface_add_vertex(start + direction*i)
		lines.surface_add_vertex(start + direction*(i+0.58))

extends MeshInstance3D
## Dải sáng đi theo lưỡi kiếm thật. Mỗi mẫu giữ hai điểm dọc lưỡi và thời
## lượng còn lại. Đòn ngang giữ đuôi vệt lâu hơn để nhìn rõ cả cung chém.
const LIFE := 0.12
const SWEEP_LIFE := 0.20
var ribbon := ImmediateMesh.new()
var samples := []


func _ready() -> void:
	custom_aabb = AABB(Vector3(-45,-15,-45),Vector3(90,100,90))
	mesh = ribbon
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat


## Ghi vị trí thật của kiếm trong hệ tọa độ nhân vật. Nội suy theo cung tròn
## ở tốc độ khung hình thấp để dải sáng không nối tắt qua người.
func trace(blade: MeshInstance3D, dt: float, heavy: bool, length := 21.0, wide := false) -> void:
	if samples.is_empty() and not blade: return
	for sample in samples: sample.life-=dt
	while not samples.is_empty() and samples.front().life<=0: samples.pop_front()
	if blade:
		var local := global_transform.affine_inverse()*blade.global_transform
		var duration := SWEEP_LIFE if wide else LIFE
		var inner := local*(Vector3.DOWN*6)
		var tip := local*(Vector3.DOWN*length)
		if wide and not samples.is_empty():
			var prev: Dictionary = samples.back()
			var steps := ceili(Vector3(prev.tip).angle_to(tip)/0.18)
			for j in range(1,steps):
				var u := float(j)/steps
				samples.append({"life":duration-dt*(1.0-u),"duration":duration,
					"inner":prev.inner.slerp(inner,u),"tip":prev.tip.slerp(tip,u)})
		samples.append({"life":duration,"duration":duration,"inner":inner,"tip":tip})
	ribbon.clear_surfaces()
	if samples.size()<2: return
	var edge := Color("ffcf72") if heavy else Color("b0f4ff")
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,samples.size()):
		var a: Dictionary = samples[i-1]
		var b: Dictionary = samples[i]
		# Hai tam giác giữa hai vị trí kiếm. Mép ngoài sáng hơn phần gần chuôi.
		_point(a,false,edge)
		_point(a,true,edge)
		_point(b,true,edge)
		_point(b,true,edge)
		_point(b,false,edge)
		_point(a,false,edge)
	ribbon.surface_end()


func _point(sample: Dictionary, tip: bool, edge: Color) -> void:
	var alpha: float = sample.life/sample.duration*(0.93 if tip else 0.07)
	ribbon.surface_set_color(Color(edge,alpha))
	ribbon.surface_add_vertex(sample.tip if tip else sample.inner)

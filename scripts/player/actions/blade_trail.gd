extends MeshInstance3D
## Dải sáng đi theo lưỡi kiếm thật. Mỗi mẫu giữ hai điểm dọc lưỡi và thời
## lượng còn lại. Khi thu kiếm, đuôi vệt biến mất trong 0,12 giây.
const LIFE := 0.12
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


func trace(blade: MeshInstance3D, dt: float, heavy: bool, length := 21.0) -> void:
	if samples.is_empty() and not blade: return
	for sample in samples: sample.life-=dt
	while not samples.is_empty() and samples.front().life<=0: samples.pop_front()
	if blade:
		var local := global_transform.affine_inverse()*blade.global_transform
		samples.append({"life":LIFE,"inner":local*(Vector3.DOWN*6),"tip":local*(Vector3.DOWN*length)})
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
	var alpha: float = sample.life/LIFE*(0.93 if tip else 0.07)
	ribbon.surface_set_color(Color(edge,alpha))
	ribbon.surface_add_vertex(sample.tip if tip else sample.inner)

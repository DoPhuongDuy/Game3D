extends StaticBody3D
## Một thực thể riêng có hình học, va chạm và nguồn sáng tùy loại.
const Models = preload("res://scripts/building/furniture_mesh.gd")
var record: Dictionary
var uid: int

## Nhận ID và dữ liệu Plot từ Builder.sync. Tạo node có thể bị tia chuột chọn bằng metadata furniture.
func setup(id: int, r: Dictionary) -> void:
	uid = id
	record = r
	position = Vector3(r.cell)+Vector3(0.5,0,0.5)
	rotation.y = r.turn*PI/2
	var view := MeshInstance3D.new()
	view.mesh = preload("res://scripts/building/carving.gd").mesh_for(r.carving,r.kind,r.on,r.get("decorated",false)) if r.has("carving") else Models.get_mesh(r.kind,r.on)
	add_child(view)
	set_meta("furniture",uid)
	# Hộp của cửa mở chỉ chiếm mép bản lề. Thang luôn dùng hai hộp, kể cả khi đục hình khác.
	match r.kind:
		"door":
			if r.on: _shape(Vector3(-0.436,1,0),Vector3(0.126,2,1))
			else: _shape(Vector3(0,1,-0.375),Vector3(1,2,0.25))
		"chest": _shape(Vector3(0,0.40625,0),Vector3(0.94,0.8125,0.875))
		"window": _shape(Vector3(0,0.5,0),Vector3(1,1,0.28))
		"stairs":
			_shape(Vector3(0,0.25,0),Vector3(1,0.5,1))
			_shape(Vector3(0,0.75,0.25),Vector3(1,0.5,0.5))
		"fence": _shape(Vector3(0,0.62,0),Vector3(1,1.24,0.23))
		"bed": _shape(Vector3(0,0.31,0.5),Vector3(1,0.62,2))
		"chair","shelf","forge","solid":
			# Một hộp nguyên ô tính từ sàn, kể cả ghế tự đục và lò đã tắt.
			_shape(Vector3(0,0.5,0),Vector3.ONE)
		"table": _shape(Vector3(0,0.44,0),Vector3(1,0.88,1))
		"lamp": _shape(Vector3(0,0.78,0),Vector3(0.45,1.56,0.45))
	if r.kind in ["lamp","forge"] and r.on:
		# Nguồn sáng thuộc node vật thể, tự được gỡ khi dỡ cột hoặc tắt đèn.
		var glow := OmniLight3D.new()
		glow.position = Vector3(0,1.19,0) if r.kind=="lamp" else Vector3(0,0.5,0.58)
		glow.light_color = Color("ffb84b" if r.kind=="lamp" else "ff732c")
		glow.light_energy = 0.85
		glow.omni_range = 4.0
		add_child(glow)

## Gắn hộp va chạm theo tọa độ cục bộ. Thân người và tia chọn cùng dùng lớp vật lý 1.
func _shape(at: Vector3, dimensions: Vector3) -> void:
	var collider := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = dimensions
	collider.shape = bounds
	collider.position = at
	add_child(collider)

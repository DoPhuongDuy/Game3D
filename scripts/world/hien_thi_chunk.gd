extends Node3D
## Cửa sổ có cạnh 2 × bán kính + 1 cột. Một thân va chạm cho mỗi chunk có mặt.
## Chỉ cập nhật khi qua biên hoặc sửa block, không quét lại toàn thế giới mỗi frame.
const Large = preload("res://scripts/world/the_gioi_lon.gd")
const Builder = preload("res://scripts/world/luoi_chunk.gd")
const Batch = preload("res://scripts/world/hang_doi.gd")
var batch: Batch
var map: Large
var ground := ShaderMaterial.new()
var chunks := {}
var center := Vector2i(-1,-1)
## radius là vùng đã vẽ xong. requested_radius là lựa chọn trong Cài đặt.
var radius := 1
var requested_radius := 1
var active := {}
var block_count := 0
var quad_count := 0
signal window_changed


func setup(data: Large):
	map = data
	ground.shader = preload("res://shaders/terrain/ground.gdshader")
	var start := map.spawn_xz / Large.CHUNK
	focus(start)
	map.changed.connect(on_change)


## Theo chân người thử nghiệm. Không thay cột hiện tại cho tới khi cột kế đã sẵn sàng.
func focus(target: Vector2i):
	# Dựng 3 × 3 trước để có chỗ đứng ngay khi vào game. Mở rộng từng vành
	# để vẫn có thể di chuyển trong lúc máy chuẩn bị các vùng ở xa.
	var next_radius := mini(requested_radius, radius + 1)
	if active.is_empty(): next_radius = 1
	# Hủy lô đang chuẩn bị nếu người chơi đi ngược lại hoặc rẽ giữa chừng.
	if batch and (batch.target != target or batch.radius != next_radius):
		batch = null
		map.retain(active)
	if target == center and radius == requested_radius:
		return
	var delta := (target - center).abs()
	var immediate := active.is_empty() or maxi(delta.x,delta.y) > 1
	if not batch:
		batch = Batch.new(map,active,target,next_radius)
		if not immediate and not batch.pending.is_empty():
			return
	if not batch.advance(map,immediate):
		return
	_commit()


## Hoán đổi một lần để mặt ngoài và nước thay đổi cùng lúc, không lộ khe trống.
func _commit():
	center = batch.target
	radius = batch.radius
	active = batch.wanted
	map.visible_columns = active
	map.retain(active)
	for key: Vector3i in chunks.keys():
		if not map.loaded.has(key):
			chunks[key].body.queue_free()
			chunks.erase(key)
	for key: Vector3i in batch.meshes:
		_install(key,batch.meshes[key])
	batch = null
	_recount()
	window_changed.emit()


## Gỡ một ô tại mép cũng cập nhật collider bên kia, tránh bước lên không khí.
func on_change(p: Vector3i):
	# Không tái sử dụng mesh chuẩn bị trước cú nhấp. Lô mới sẽ đọc dữ liệu vừa sửa.
	batch = null
	map.retain(active)
	for key in map.affected(p):
		if chunks.has(key): _install(key,Builder.make(map,key))
	_recount()


## Mesh và collider lấy từ cùng bộ tam giác. Vùng rỗng không tạo hình va chạm.
func _install(key: Vector3i, mesh: ArrayMesh):
	if not chunks.has(key):
		var body := StaticBody3D.new()
		body.name = "Chunk_%d_%d_%d" % [key.x,key.y,key.z]
		add_child(body)
		var model := MeshInstance3D.new()
		model.material_override = ground
		body.add_child(model)
		var collider := CollisionShape3D.new()
		body.add_child(collider)
		chunks[key] = {"body":body,"model":model,"collider":collider,"quads":0,"blocks":0}
	var entry: Dictionary = chunks[key]
	entry.model.mesh = mesh
	entry.collider.shape = mesh.create_trimesh_shape() if mesh else null
	entry.quads = mesh.surface_get_array_len(0) / 6 if mesh else 0
	entry.blocks = 4096 - map.loaded[key].cells.count(0)


## Thống kê khối đặc và số hình chữ nhật sau khi ghép, không đếm tam giác hai lần.
func _recount():
	block_count = 0
	quad_count = 0
	for entry in chunks.values():
		if entry.body.visible:
			block_count += entry.blocks
			quad_count += entry.quads

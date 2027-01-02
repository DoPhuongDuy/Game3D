extends Node3D
## Hiển thị đồ rơi trong vùng đang tải. Cargo giữ dữ liệu để có thể dỡ và dựng lại node.
const Store = preload("res://scripts/save/inventory_store.gd")
const Items = Store.Items
const Modes = preload("res://scripts/modes/modes.gd")
var tool
var store: Store
var nearby := -1
var prompt := ""
var pending := 0
var shown := {}
var clock := 0.0

## Valley gắn vào kho sau khi tạo người chơi. Dữ liệu trên đĩa được dựng ở nhịp đầu.
func setup(source) -> void:
	tool = source
	store = tool.storage
	store.cargo_changed.connect(clear)

## Đổi chỉ mục sau khi nhận hoặc thả. Bỏ toàn bộ hình cũ trước lần đồng bộ kế.
func clear() -> void:
	for node in shown.values(): node.queue_free()
	shown.clear()
	nearby = -1
	prompt = ""

## Dùng phím khi đang chơi. Chờ nhịp vật lý để kiểm tra tia nhìn và sàn.
func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if not Modes.current().uses_objects(): return
	if Settings.is_key(event,"drop_item"): pending = 2 if event.shift_pressed else 1
	elif Settings.is_key(event,"collect_item"): pending = 3
	else: return
	get_viewport().set_input_as_handled()

## Thả xuống mặt đỡ gần phía trước. Nếu vướng tường thì thả dưới chân.
func drop(all: bool) -> bool:
	var actor = tool.player
	var start: Vector3 = actor.position+Vector3.UP*0.9
	var goal: Vector3 = start+Vector3.BACK.rotated(Vector3.UP,actor.avatar.rotation.y)*1.15
	var physics := get_world_3d().direct_space_state
	if not physics.intersect_ray(PhysicsRayQueryParameters3D.create(start,goal,1)).is_empty(): goal = start
	var floor_hit := physics.intersect_ray(PhysicsRayQueryParameters3D.create(goal,goal+Vector3.DOWN*1.5,1))
	if floor_hit.is_empty():
		floor_hit = physics.intersect_ray(PhysicsRayQueryParameters3D.create(start,start+Vector3.DOWN*1.5,1))
	if floor_hit.is_empty(): return false
	var stack: Vector2i = store.bag.slots[store.bag.selected]
	return store.cargo.release(store,store.bag.selected,stack.y if all else 1,floor_hit.position+Vector3.UP*0.33)

## Thu nhỏ mô hình gốc hoặc tạo khối màu kèm tên. Không có collider chặn di chuyển.
func spawn_drop(record: Dictionary) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	var view := MeshInstance3D.new()
	var item: int = record.stack.x
	var mesh: Mesh = store.furniture.mesh(item)
	if not mesh: mesh = preload("res://scripts/rendering/item_mesh.gd").icon(item)
	if not mesh:
		mesh = BoxMesh.new()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Items.Blocks.find(item).tint if Items.is_block(item) else Color("ffbe54")
		view.material_override = mat
	view.mesh = mesh
	view.scale = Vector3.ONE*0.38
	view.position = -mesh.get_aabb().get_center()*0.38
	node.add_child(view)
	var label := Label3D.new()
	label.text = "%s ×%d" % [Items.title(item),record.stack.y]
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 0.38
	label.pixel_size = 0.005
	label.outline_size = 8
	node.add_child(label)
	return node

## Chỉ nhặt món gần nhất không bị che. Đổi vùng không làm mất dữ liệu còn ngoài tầm.
func _physics_process(delta: float) -> void:
	clock+=delta
	var actor: Vector3 = tool.player.position
	var best := 2.5
	nearby = -1
	prompt = ""
	var records := store.cargo.drops
	for i in records.size():
		var pos: Vector3 = records[i].pos
		var dist := actor.distance_to(pos)
		if dist>32 or not store.world.visible_columns.has(Vector2i(int(pos.x),int(pos.z))/Store.World.CHUNK):
			if shown.has(i):
				shown[i].queue_free()
				shown.erase(i)
			continue
		if not shown.has(i): shown[i] = spawn_drop(records[i])
		shown[i].position = pos+Vector3.UP*sin(clock*2.5+i)*0.04
		shown[i].rotation.y = clock
		if dist>=best: continue
		var ray := PhysicsRayQueryParameters3D.create(actor+Vector3.UP,pos,1)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			nearby = i
			best = dist
	if not Modes.current().uses_objects():
		pending = 0
		return
	if nearby>=0:
		prompt = Settings.key_name(Settings.key("collect_item"))+"  Nhặt "+Items.title(records[nearby].stack.x)
	if pending==3:
		if nearby<0: tool.feedback.emit("Không có vật phẩm trong tầm")
		elif not store.cargo.pickup(store,nearby,actor): tool.feedback.emit("Kho đầy hoặc đang khóa")
	elif pending>0 and not drop(pending==2): tool.feedback.emit("Cầm vật phẩm và đứng gần mặt đất")
	pending = 0

extends Node3D
## Điều phối các thành phần. BlockTool chuyển input vào đây trước khi đào.
const Catalog = preload("res://scripts/building/catalog.gd")
const Placement = preload("res://scripts/building/placement.gd")
const Housing = preload("res://scripts/building/housing.gd")
const Furniture = preload("res://scripts/building/furniture.gd")
const Models = preload("res://scripts/building/furniture_mesh.gd")
const Modes = preload("res://scripts/modes/modes.gd")
const World = preload("res://scripts/world/the_gioi_lon.gd")
var tool
var world: World
var rules: Placement
var housing: Housing
var instances := {}
var enabled := false
var index := 0
var kind: String:
	get: return Catalog.LIST.keys()[index]
var turn := 0
var moving := 0
var action := ""
var pixel := Vector2.ZERO
var status := ""
var ghost := MeshInstance3D.new()
var tint := StandardMaterial3D.new()
var dirty := true
var target_id := 0
var draft := {}
var carved_mesh: ArrayMesh

## K cấp đục nếu kho cũ chưa có. Hoán đổi tay trái qua kho và báo lỗi về HUD.
func equip_chisel() -> String:
	if not Modes.current().edits_blocks(): return Modes.current().refusal()
	var bag: Placement.Store.Bag = tool.storage.bag
	if bag.held() not in [World.WOOD,World.PLANK]: return "Cầm gỗ hoặc ván ở tay chính rồi nhấn K"
	var id := Placement.Store.Items.code("chisel")
	var off := Placement.Store.Bag.socket("off")
	if bag.at("off")==id: return ""
	var slot := bag.find(id)
	var items := bag.slots.duplicate()
	# Khi cả hai chỗ đều có đồ, cất món cũ vào đúng chỗ lấy đục ra.
	if slot<0: slot = bag.find(0)
	if slot<0 and items[off].x!=0: return "Cần một ô trống để cất đồ tay trái"
	if slot>=0: items[slot] = items[off]
	items[off] = Vector2i(id,1)
	return "" if tool.storage.rearrange(items) else "Không lưu được kho"

## Nhận bản sao từ bàn đục. Xem trước ngay, chỉ trừ phôi sau khi đặt thành công.
func preview_carving(model: String, bits: PackedByteArray) -> void:
	if not enabled: toggle_build()
	select(Catalog.LIST.keys().find(model))
	draft = {"carving":bits.duplicate(),"stock":tool.bag.held()}
	carved_mesh = preload("res://scripts/building/carving.gd").mesh_for(bits)

## Nhận BlockTool và bộ nạp cột từ Valley. Nối thay đổi dữ liệu với mô hình và bộ dò nhà.
func setup(block_tool, renderer) -> void:
	tool = block_tool
	world = tool.map
	rules = Placement.new(tool.storage,tool.player)
	housing = Housing.new(world)
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost.material_override = tint
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.hide()
	add_child(ghost)
	# Chỉnh voxel chỉ cần dò lại nhà. Sửa vật thể hoặc chuyển vùng còn phải ghép lại node.
	world.changed.connect(_edited)
	tool.storage.structures_changed.connect(sync)
	renderer.window_changed.connect(sync)
	tool.player.cancelled.connect(cancel)
	sync()

## Đánh dấu khi World thay voxel. Gộp nhiều lần sửa vào một lần dò nhà ở nhịp vật lý sau.
func _edited(_p: Vector3i) -> void:
	dirty = true

## Đối chiếu dữ liệu Plot với cột đang hiển thị. Chỉ giữ node tương ứng trong instances.
func sync() -> void:
	dirty = true
	var records := world.plot.objects
	# Gỡ ngay collider cũ trước khi đặt lại node cùng ID ở vị trí mới.
	for uid in instances.keys():
		var node: Furniture = instances[uid]
		var p: Vector3i = node.record.cell
		if records.get(uid)!=node.record or not world.visible_columns.has(Vector2i(p.x,p.z)/World.CHUNK):
			remove_child(node)
			node.queue_free()
			instances.erase(uid)
	for uid in records:
		# Không tạo mô hình và đèn ở những cột đã rời tầm nhìn.
		if instances.has(uid): continue
		var p: Vector3i = records[uid].cell
		if not world.visible_columns.has(Vector2i(p.x,p.z)/World.CHUNK): continue
		var node := Furniture.new()
		node.setup(uid,records[uid])
		add_child(node)
		instances[uid] = node

## Bỏ lệnh và bóng xem trước. Đồ đang dời vẫn ở chỗ cũ đến khi xác nhận.
func cancel() -> void:
	action = ""
	moving = 0
	ghost.hide()

## Bật hoặc tắt công cụ. HUD đọc enabled để hoán đổi thanh kho và bảng xây.
func toggle_build() -> void:
	if not enabled and not Modes.current().edits_blocks():
		tool.feedback.emit(Modes.current().refusal())
		return
	tool.cancel()
	cancel()
	draft.clear()
	carved_mesh = null
	enabled = not enabled
	tool.outline.hide()

## Chọn theo thứ tự Catalog, cuộn vòng ở hai đầu và hủy thao tác dời chưa xác nhận.
func select(i: int) -> void:
	cancel()
	draft.clear()
	carved_mesh = null
	index = posmod(i,Catalog.LIST.size())

## Nhận sự kiện từ BlockTool, trả true nếu đã nhận để tránh đồng thời đào hoặc đánh.
func handle(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		if Settings.is_key(event,"build"):
			toggle_build()
			return true
		if not enabled: return false
		if Settings.is_key(event,"rotate_piece"): turn = (turn+1)%4
		elif Settings.is_key(event,"move_piece"):
			action = "move"
			pixel = get_viewport().get_mouse_position()
		elif Settings.is_key(event,"build_page"): select(index+8)
		elif event.keycode>=KEY_1 and event.keycode<=KEY_8: select(index/8*8+event.keycode-KEY_1)
		else: return false
		return true
	if not enabled or not event is InputEventMouseButton or event.ctrl_pressed: return false
	if event.pressed and not tool.camera.dragging:
		# Ghi yêu cầu trước, đợi tới _physics_process mới bắn tia vào thế giới.
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: select(index-1)
			MOUSE_BUTTON_WHEEL_DOWN: select(index+1)
			MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT:
				pixel = event.position
				action = "place" if event.button_index==MOUSE_BUTTON_LEFT else "remove"
	return true

## Trỏ vào chính đồ đang dời để xoay tại chỗ. Bóng và thao tác thật dùng chung ô neo.
func _anchor(hit: Dictionary) -> Vector3i:
	if moving and hit.get("uid")==moving: return world.plot.objects[moving].cell
	return hit.cell+hit.normal

## Nhận kết quả raycast, chuyển cho Placement. Các lỗi đi qua tool.feedback tới HUD.
func _execute(hit: Dictionary) -> void:
	var op := action
	action = ""
	if op=="remove" and moving:
		cancel()
		return
	if hit.is_empty(): return
	var msg := ""
	var uid: int = hit.get("uid",0)
	if op=="move":
		# Chỉ chọn ID ở đây. Khối lượng vật liệu không đổi cho tới khi kết thúc dời.
		if not uid:
			msg = "Trỏ vào vật thể để di chuyển"
		else:
			var obj: Dictionary = world.plot.objects[uid]
			msg = rules.access(obj.cell)
			if msg=="":
				select(Catalog.LIST.keys().find(obj.kind))
				moving = uid
				turn = obj.turn
	elif op=="remove":
		msg = rules.remove(world.plot.objects[uid].cell if uid else hit.cell)
		if msg=="": tool.feedback.emit("Đã tháo dỡ")
	elif op=="place":
		msg = rules.put(kind,_anchor(hit),turn,moving,draft)
		if msg=="":
			moving = 0
			if not draft.is_empty(): toggle_build()
	if msg!="": tool.feedback.emit(msg)

## Xử lý lệnh đã chờ bằng tia vật lý. Cập nhật bóng 3D, status cho bảng và danh sách nhà.
func _physics_process(_delta: float) -> void:
	if dirty:
		dirty = false
		housing.refresh()
	if enabled and not Modes.current().edits_blocks(): toggle_build()
	if not enabled: return
	if tool.camera.dragging:
		action = ""
		ghost.hide()
		return
	if action!="": _execute(tool.pick(pixel))
	if not enabled: return
	# Không chiếu bóng xuyên qua bảng chọn. Ở góc thứ nhất chỉ cần tâm ngắm.
	if not tool.camera.first_person and get_viewport().gui_get_hovered_control()!=null:
		ghost.hide()
		status = "Chọn mẫu"
		return
	var hit: Dictionary = tool.pick(get_viewport().get_mouse_position())
	target_id = hit.get("uid",0)
	ghost.visible = not hit.is_empty()
	if hit.is_empty():
		status = "Trỏ vào mặt khối"
		return
	var p := _anchor(hit)
	status = rules.check(kind,p,turn,moving,draft)
	# Bóng chỉ có mesh nên tia chuột tiếp theo không bao giờ trúng chính nó.
	ghost.position = Vector3(p)+Vector3(0.5,0,0.5)
	ghost.rotation.y = turn * PI/2
	ghost.mesh = carved_mesh if carved_mesh else Models.get_mesh(kind)
	if moving and instances.has(moving): ghost.mesh = instances[moving].get_child(0).mesh
	tint.albedo_color = Color("4cfccd95") if status=="" else Color("ff443b94")

## Nhận tia chuột phải ngoài chế độ xây. Chỉ gọi toggle khi ở gần và không bị che.
func use(hit: Dictionary) -> void:
	var uid: int = hit.uid
	var origin: Vector3 = tool.player.global_position+Vector3.UP*1.25
	# Tia thứ hai xuất phát từ ngực để camera chéo không giúp dùng đồ xuyên tường.
	var end: Vector3 = hit.point
	var ray := PhysicsRayQueryParameters3D.create(origin,end+(end-origin).normalized()*0.03,1)
	var barrier := get_world_3d().direct_space_state.intersect_ray(ray)
	if origin.distance_to(end)>4.5 or (not barrier.is_empty() and barrier.collider!=instances.get(uid)):
		tool.feedback.emit("Đến gần hơn hoặc chọn vật không bị che")
		return
	var msg := rules.toggle(uid)
	if msg!="": tool.feedback.emit(msg)
	else: tool.player.avatar.reach()

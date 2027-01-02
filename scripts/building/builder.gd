extends Node3D
## Điều phối các thành phần. BlockTool chuyển input vào đây trước khi đào.
const Catalog = preload("res://scripts/building/catalog.gd")
const Placement = preload("res://scripts/building/placement.gd")
const Housing = preload("res://scripts/building/housing.gd")
const Furniture = preload("res://scripts/building/furniture.gd")
const Models = preload("res://scripts/building/furniture_mesh.gd")
const Modes = preload("res://scripts/modes/modes.gd")
const World = preload("res://scripts/world/the_gioi_lon.gd")
## Showcase mở kho theo ID sau khi tia kiểm tra tầm với thành công.
signal chest_requested(uid: int)
var tool
var world: World
var rules: Placement
var housing: Housing
var instances := {}
const Items = preload("res://scripts/inventory/items.gd")
var kind := ""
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
	if bag.held() not in [World.WOOD,World.PLANK]: return "Cầm gỗ hoặc ván ở tay chính để mở xưởng"
	var id := Placement.Store.Items.code("chisel")
	var off := Placement.Store.Bag.socket("off")
	if bag.at("off")==id: return ""
	var slot := bag.find(id)
	# Đục đã rời túi vẫn thuộc thế giới. Không phát thêm khi mở xưởng.
	if slot<0 and tool.storage.cargo.references().has(Vector2i(id,1)):
		return "Đục đang trong kho khác hoặc dưới đất"
	var items := bag.slots.duplicate()
	# Khi cả hai chỗ đều có đồ, cất món cũ vào đúng chỗ lấy đục ra.
	if slot<0: slot = bag.find(0)
	if slot<0 and items[off].x!=0: return "Cần một ô trống để cất đồ tay trái"
	if slot>=0: items[slot] = items[off]
	items[off] = Vector2i(id,1)
	return "" if tool.storage.rearrange(items) else "Không lưu được kho"

## Khi đổi ô, lấy lại hình từ chính kho thế giới để dùng làm bóng xem trước.
func held_changed() -> void:
	cancel()
	var id: int = tool.bag.held()
	kind = Items.Furniture.kind(id)
	draft = {} if kind=="" else {"item":id}
	carved_mesh = null
	if id>=Items.Furniture.CUSTOM and tool.storage.furniture.designs.has(id):
		carved_mesh = tool.storage.furniture.mesh(id)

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
	tool.player.cancelled.connect(held_changed)
	tool.storage.changed.connect(held_changed)
	held_changed()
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

## B chuyển thẳng sang góc nhìn thứ nhất, không thay ô đang cầm.
func toggle_build() -> void:
	Settings.change("perspective",1)

## Nhận phím xây và xoay, trả chuột và phím chọn ô cho BlockTool.
func handle(event: InputEvent) -> bool:
	if not event is InputEventKey or not event.pressed or event.echo: return false
	if Settings.is_key(event,"build"):
		toggle_build()
		return true
	if Settings.is_key(event,"move_piece"):
		action = "move"
		pixel = get_viewport().get_mouse_position()
		return true
	if kind!="" and Settings.is_key(event,"rotate_piece"):
		turn = (turn+1)%4
		return true
	return false

## Trỏ vào chính đồ đang dời để xoay tại chỗ. Bóng và thao tác thật dùng chung ô neo.
func _anchor(hit: Dictionary) -> Vector3i:
	if moving and hit.get("uid")==moving: return world.plot.objects[moving].cell
	return hit.cell+hit.normal

## Dời món hiện có mà không trừ kho. M chọn vật, chuột phải xác nhận.
func start_move(hit: Dictionary) -> void:
	action = ""
	var uid: int = hit.get("uid",0)
	if not uid: return
	var obj: Dictionary = world.plot.objects[uid]
	var msg := rules.access(obj.cell)
	if msg!="":
		tool.feedback.emit(msg)
		return
	moving = uid
	kind = obj.kind
	turn = obj.turn
	draft = {}

## Chuột phải đặt vật cầm hoặc hoàn tất lệnh dời. Kho đổi sẽ tự cập nhật bóng.
func place(hit: Dictionary) -> bool:
	if hit.is_empty() or kind=="": return false
	var msg := rules.put(kind,_anchor(hit),turn,moving,draft)
	if msg!="":
		tool.feedback.emit(msg)
		return false
	tool.player.avatar.reach()
	return true

## Xử lý lệnh đã chờ bằng tia vật lý. Cập nhật bóng 3D, status cho bảng và danh sách nhà.
func _physics_process(_delta: float) -> void:
	if dirty:
		dirty = false
		housing.refresh()
	if action=="move": start_move(tool.pick(pixel))
	if kind=="" or not Modes.current().edits_blocks() or tool.camera.dragging:
		ghost.hide()
		return
	# Không chiếu bóng xuyên qua bảng chọn. Ở góc thứ nhất chỉ cần tâm ngắm.
	if not tool.camera.first_person and get_viewport().gui_get_hovered_control()!=null:
		ghost.hide()
		status = "Chọn mẫu"
		return
	var hit: Dictionary = tool.pick(get_viewport().get_mouse_position())
	target_id = hit.get("uid",0)
	ghost.visible = not hit.is_empty() and (moving!=0 or not hit.has("uid"))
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
	if world.plot.objects[uid].kind=="chest":
		chest_requested.emit(uid)
		return
	var msg := rules.toggle(uid)
	if msg!="": tool.feedback.emit(msg)
	else: tool.player.avatar.reach()

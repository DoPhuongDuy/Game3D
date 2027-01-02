extends Node3D
## Tia chuột chỉ chọn collider đất. Công cụ gọi World.edit, không tự ghi tệp hay thay mesh.
const World = preload("res://scripts/world/the_gioi_lon.gd")
const Player = preload("res://scripts/player/player.gd")
const Blocks = preload("res://scripts/voxel/blocks/danh_muc.gd")
const CameraRig = preload("res://scripts/rendering/iso_camera.gd")
signal feedback(message: String)
var map: World
var player: Player
var camera: CameraRig
const Storage = preload("res://scripts/save/inventory_store.gd")
const Bag = preload("res://scripts/inventory/backpack.gd")
const Items = preload("res://scripts/inventory/items.gd")
const Modes = preload("res://scripts/modes/modes.gd")
const REACH := 3.5
var storage: Storage
var builder
var bag: Bag
var slot: int:
	get: return bag.selected+1
	set(value):
		if value>=1 and value<=Bag.BAR: storage.select(value-1)
var pending := {}
const Interaction = preload("res://scripts/player/player_interaction.gd")
## Tay không cần vài cú đấm mới vỡ một khối, cuốc chỉ cần một nhát.
const HAND_HITS := 3
const Actions = preload("res://scripts/inventory/item_actions.gd")
## Dấu nứt mất dần nếu ngừng đấm quá lâu, giống cách Minecraft hồi khối.
const CRACK_FADE := 1.6
## Giữ chuột phải thì đặt hoặc dùng lặp lại sau mỗi khoảng này.
const USE_REPEAT := 0.22
const LEFT_REPEAT := 0.2
const PLACE_REACH := 5.0
var interaction: Interaction
var held := {MOUSE_BUTTON_LEFT:false,MOUSE_BUTTON_RIGHT:false}
var use_wait := 0.0
var left_wait := 0.0
var damage := {}

var outline := MeshInstance3D.new()
var clicks: Array[InputEventMouseButton] = []


## Khung chọn lớn hơn một ô rất nhẹ để không bị nhấp nháy trên mặt phẳng.
func setup(data: World, actor: Player, cam: CameraRig) -> void:
	map = data
	player = actor
	camera = cam
	storage = Storage.new(map)
	bag = storage.bag
	player.use_inventory(storage)
	player.avatar.contact.connect(_contact)
	player.cancelled.connect(cancel)
	player.hint.connect(feedback.emit)
	map.changed.connect(_on_edit)
	var wire := ImmediateMesh.new()
	wire.surface_begin(Mesh.PRIMITIVE_LINES)
	for axis in 3:
		for i in 2:
			for j in 2:
				var p := Vector3.ZERO
				p[(axis+1)%3] = i
				p[(axis+2)%3] = j
				wire.surface_add_vertex(p)
				p[axis] = 1
				wire.surface_add_vertex(p)
	wire.surface_end()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("fffcca")
	outline.mesh = wire
	outline.scale = Vector3.ONE*1.014
	outline.material_override = mat
	outline.hide()
	add_child(outline)


## Phím 1–9 chọn ô trên thanh công cụ. Chuột chỉ ghi yêu cầu, raycast ở bước vật lý kế.
func _unhandled_input(event: InputEvent) -> void:
	# Khi Builder nhận chuột, không đưa cùng cú nhấp vào hàng đợi đào/đánh.
	if builder and builder.handle(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := int(event.keycode)-int(KEY_0)
		if key>=1 and key<=Bag.BAR:
			slot = key
	if event is InputEventMouseButton and event.pressed and not event.ctrl_pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		# Lăn xuống sang ô bên phải như Minecraft, có thể đảo chiều trong cài đặt.
		var step := 1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
		if Settings.read("scroll_invert"): step = -step
		storage.select(posmod(bag.selected+step,Bag.BAR))
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		if not event.pressed:
			held[event.button_index] = false
			return
		# Godot có thể chuyển sự kiện tới công cụ trước camera. Dành riêng
		# Ctrl + trái cho góc nhìn ngay từ lúc bấm, kể cả khi chưa kéo.
		if camera.dragging or (event.ctrl_pressed and event.button_index == MOUSE_BUTTON_LEFT):
			return
		held[event.button_index] = true
		clicks.append(event)


## Lùi nhẹ theo pháp tuyến để lấy ô đặc phía trong. Cộng lại pháp tuyến
## khi đặt để tìm ô kề, kể cả khi ô đó thuộc chunk khác.
func pick(pixel: Vector2) -> Dictionary:
	pixel = camera.aim_pixel(pixel)
	var origin := camera.project_ray_origin(pixel)
	var ray := camera.project_ray_normal(pixel)
	var query := PhysicsRayQueryParameters3D.create(origin,origin+ray*camera.far,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty(): return {}
	var normal: Vector3 = hit.normal
	var point: Vector3 = hit.position
	var result := {"cell":Vector3i((point-normal*0.001).floor()),"normal":Vector3i(normal.round())}
	if hit.collider.has_meta("furniture"):
		# Trả thêm ID để Builder chọn đúng đồ cùng điểm chạm để kiểm tra đường nhìn.
		result.uid = hit.collider.get_meta("furniture")
		result.point = point
	return result


## Một nhát cuốc gắn với đúng một ô. Đổi cảnh, mất focus hoặc sửa ô
## trong khi đang lấy đà đều hủy lệnh, kể cả khi đặt lại cùng vật liệu.
func cancel() -> void:
	clicks.clear()
	pending.clear()
	damage.clear()
	for button in held: held[button] = false


func _on_edit(cell: Vector3i) -> void:
	if pending.get("cell")==cell: pending.clear()


func _direction(cell: Vector3i) -> float:
	var offset := Vector3(cell)+Vector3.ONE*0.5-player.position
	if Vector2(offset.x,offset.z).length()<0.05: return player.avatar.rotation.y
	return atan2(offset.x,offset.z)


## Dò từ người tới tâm block, tránh đào xuyên tường dù camera ở trên cao.
func _reachable(cell: Vector3i) -> bool:
	var origin := player.global_position+Vector3.UP*1.25
	var target := Vector3(cell)+Vector3.ONE*0.5
	if origin.distance_to(target)>REACH: return false
	var ray := PhysicsRayQueryParameters3D.create(origin,target,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty(): return false
	return Vector3i((hit.position-hit.normal*0.001).floor())==cell


## Phải đặt từ ô đang chọn. Trái chỉ khởi động nhát cuốc hoặc cú đấm, chưa
## thay đổi thế giới. Vũ khí chỉ chém theo hướng khối, không phá địa hình.
func apply_hit(hit: Dictionary, place: bool) -> bool:
	if hit.has("uid"):
		if place or not builder or builder.moving: return false
		held[MOUSE_BUTTON_LEFT] = false
		var error: String = builder.rules.remove(map.plot.objects[hit.uid].cell)
		if error!="": feedback.emit(error)
		return error==""
	if not place and Player.Gear.weapon(player.hand()):
		player.attack(_direction(hit.cell) if not hit.is_empty() else player.avatar.rotation.y)
		return false
	var mode = Modes.current()
	# Chế độ không cho sửa khối: không đặt, không phá. Chuột trái vẫn vung tay nếu được đánh.
	if not mode.edits_blocks():
		if place: feedback.emit(mode.refusal())
		elif not hit.is_empty() and mode.can_attack(): player.attack(_direction(hit.cell))
		return false
	if hit.is_empty() or player.avatar.swing_time>0: return false
	if storage.locked:
		feedback.emit("Lỗi đọc kho đồ. Đã khóa thay đổi để giữ bản lưu.")
		return false
	var cell: Vector3i = hit.cell
	if place: cell += hit.normal
	if cell.y<=0 or not map.valid(cell):
		feedback.emit("Đã tới giới hạn thế giới")
		return false
	if not map.visible_columns.has(Vector2i(cell.x,cell.z)/World.CHUNK):
		feedback.emit("Hãy đến gần hơn để nạp vùng này")
		return false
	if place:
		var chest := player.global_position+Vector3.UP*1.25
		if chest.distance_to(Vector3(cell)+Vector3.ONE*0.5)>PLACE_REACH:
			feedback.emit("Quá xa để đặt khối")
			return false
		if player.occupies(cell):
			feedback.emit("Nhân vật đang đứng ở đây")
			return false
		var source := _place_source()
		if source<0:
			feedback.emit("Tay không cầm khối  ·  chọn khối trên thanh công cụ")
			return false
		var block: int = bag.slots[source].x
		var items := bag.consume(source) if mode.uses_items() else bag.slots.duplicate()
		if items.is_empty():
			feedback.emit("Ô trống  ·  I mở kho đồ")
			return false
		# Đặt bình thường cũng để lại biên lai cho công cụ tháo dỡ ở chế độ B.
		if not storage.exchange(cell,block,items,block if mode.uses_items() else 0):
			feedback.emit("Không thể đặt hoặc lưu block ở đây")
			return false
		player.avatar.reach()
		return true
	var id := map.get_block(cell)
	if id==World.AIR: return false
	# Ván, vôi và ngói do người chơi đặt vẫn tháo được sau khi bỏ bảng xây.
	if builder and map.plot.receipts.has(cell) and not map.can_break(cell):
		var msg: String = builder.rules.remove(cell)
		if msg!="": feedback.emit(msg)
		return msg==""
	if not map.can_break(cell):
		feedback.emit("%s  ·  Không được phép đập" % Blocks.find(id).title)
		return false
	if not _reachable(cell):
		feedback.emit("Đến gần hơn hoặc chọn khối không bị che")
		return false
	if mode.instant_break(): return _break_now(cell,id)
	if mode.uses_items() and bag.collect(id).is_empty():
		feedback.emit("Kho đã đầy  ·  I sắp xếp")
		return false
	var lift := clampf((cell.y+0.5-player.position.y+0.5)*38.0,0,90)
	if not player.attack(_direction(cell),false,lift): return false
	pending = {"cell":cell,"id":id}
	return true


## Phá ngay lập tức, không vung tay, không mảnh vỡ, không thông báo. Dùng cho
## chế độ phá tức thì như Sáng tạo. Công trình có biên lai đi qua cùng phép hoàn kho.
func _break_now(cell: Vector3i, id: int) -> bool:
	if builder and map.plot.receipts.has(cell):
		return builder.rules.remove(cell)==""
	var loot: Array = bag.collect(id) if Modes.current().uses_items() else bag.slots.duplicate()
	if loot.is_empty() or not storage.exchange(cell,World.AIR,loot):
		feedback.emit("Không thể phá hoặc lưu khối này")
		return false
	return true


## Xác nhận lại tay cầm và tầm với ngay tại thời điểm tiếp xúc. Tiêu thụ
## yêu cầu trước khi ghi để tín hiệu cập nhật lưới không thể nhân đôi vật phẩm.
func _contact(hand: String) -> void:
	if pending.is_empty(): return
	var cell: Vector3i = pending.cell
	var id: int = pending.id
	pending.clear()
	var required := Actions.hits(hand,HAND_HITS)
	if required==0 or player.hand()!=hand or map.get_block(cell)!=id: return
	if not map.can_break(cell): return
	if not _reachable(cell):
		feedback.emit("Mục tiêu ngoài tầm với")
		return
	# Tay không cộng dồn vết nứt trên cùng một khối, chỉ cú cuối mới lấy được.
	if required>1:
		var hits: int = damage.hits+1 if damage.get("cell")==cell else 1
		if hits<required:
			damage = {"cell":cell,"hits":hits,"time":0.0}
			feedback.emit("%s  ·  nứt %d/%d" % [Blocks.find(id).title,hits,required])
			_chips(cell,Blocks.find(id).tint,4)
			return
	damage.clear()
	if builder and map.plot.receipts.has(cell):
		var error: String = builder.rules.remove(cell)
		if error!="": feedback.emit(error)
		else: _chips(cell,Blocks.find(id).tint)
		return
	var loot: Array = bag.collect(id) if Modes.current().uses_items() else bag.slots.duplicate()
	if not storage.exchange(cell,World.AIR,loot):
		feedback.emit("Không thể đào hoặc lưu khối này")
		return
	feedback.emit("+1  "+Blocks.find(id).title)
	_chips(cell,Blocks.find(id).tint)


## Mảnh vỡ ngắn, cùng màu vật liệu. Chỉ phát khi lấy được block thật.
func _chips(cell: Vector3i, tint: Color, amount := 12) -> void:
	if not Settings.read("particles"): return
	var chips := CPUParticles3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE*0.105
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	cube.material = mat
	chips.mesh = cube
	chips.one_shot = true
	chips.amount = amount
	chips.explosiveness = 1.0
	chips.lifetime = 0.42
	chips.direction = Vector3.UP
	chips.spread = 70
	chips.initial_velocity_min = 1.4
	chips.initial_velocity_max = 3.1
	chips.gravity = Vector3.DOWN*10
	chips.position = Vector3(cell)+Vector3(0.5,0.89,0.5)
	chips.finished.connect(chips.queue_free)
	add_child(chips)
	chips.emitting = true


## Chuột phải kiểu Minecraft: dùng vật đang trỏ nếu có, nếu không mới đặt khối.
func use_or_place(pixel: Vector2) -> bool:
	use_wait = USE_REPEAT
	if not Modes.current().uses_objects(): return false
	var hit := pick(pixel)
	if builder and builder.kind!="" and (builder.moving or not hit.has("uid")):
		held[MOUSE_BUTTON_RIGHT] = false
		return builder.place(hit)
	if hit.has("uid") and builder:
		# Không lặp chuột phải trên công tắc, tránh đóng mở liên tục.
		held[MOUSE_BUTTON_RIGHT] = false
		builder.use(hit)
		return true
	var item = interaction.at_cell(hit.cell) if interaction and not hit.is_empty() else null
	if item:
		if not interaction.reachable(item):
			feedback.emit("Đến gần hơn để "+item.prompt().to_lower())
			return false
		item.use()
		player.avatar.reach()
		return true
	# Cầm giáp hay trang sức thì chuột phải để mặc vào, kể cả khi trỏ vào khoảng trống.
	if Items.DB.GOODS.get(bag.held(),{}).get("type")=="food":
		held[MOUSE_BUTTON_RIGHT] = false
		feedback.emit(Actions.eat(storage,player.stats))
		return true
	var place := Items.socket(bag.held())
	if place!="" and place!="main" and place!="off":
		if storage.rearrange(bag.wear(bag.selected)):
			feedback.emit("Đã mặc  "+Items.title(bag.at(place)))
			player.avatar.reach()
			return true
		return false
	if hit.is_empty() or _place_source()<0: return false
	return apply_hit(hit,true)


## Đặt khối ở tay chính trước. Tay chính cầm đồ thì lấy khối ở tay phụ.
func _place_source() -> int:
	if Items.is_block(bag.held()): return bag.selected
	if Items.is_block(bag.at("off")): return Bag.socket("off")
	return -1


## Giữ chuột trái để đào hoặc đánh liên tục, giữ chuột phải để đặt liên tục.
## Chỉ tạo lần bấm mới khi động tác trước đã xong để không dồn lệnh.
func _repeat_held() -> void:
	if camera.dragging or get_viewport().gui_get_hovered_control() != null: return
	if Input.is_key_pressed(KEY_CTRL): return
	var button := MOUSE_BUTTON_NONE
	if held[MOUSE_BUTTON_LEFT] and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if left_wait<=0.0 and player.avatar.swing_time<=0 and pending.is_empty():
			button = MOUSE_BUTTON_LEFT
	elif held[MOUSE_BUTTON_RIGHT] and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		if use_wait<=0.0:
			button = MOUSE_BUTTON_RIGHT
	if button == MOUSE_BUTTON_NONE: return
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.position = get_viewport().get_mouse_position()
	clicks.append(event)


func _physics_process(delta: float) -> void:
	use_wait = maxf(0.0,use_wait-delta)
	left_wait = maxf(0.0,left_wait-delta)
	if not damage.is_empty():
		damage.time += delta
		if damage.time>CRACK_FADE: damage.clear()
	if clicks.is_empty(): _repeat_held()
	# Xử lý tối đa một cú nhấp mỗi bước để collider kịp đổi sau lần sửa trước.
	if not clicks.is_empty():
		var event: InputEventMouseButton = clicks.pop_front()
		if event.button_index==MOUSE_BUTTON_LEFT:
			left_wait = LEFT_REPEAT
			# Trỏ trúng bia hay mob thì đánh vào đó với bất kỳ tay cầm nào.
			if not player.melee.aim_target(camera,camera.aim_pixel(event.position)):
				apply_hit(pick(event.position),false)
		else:
			use_or_place(event.position)
	# Không vẽ khung chọn xuyên qua nút tạm dừng hoặc thanh chọn vật liệu.
	if camera.dragging or get_viewport().gui_get_hovered_control() != null:
		outline.hide()
		return
	if not pending.is_empty():
		outline.visible = true
		outline.position = Vector3(pending.cell)-Vector3.ONE*0.007
		return
	var hit := pick(get_viewport().get_mouse_position())
	outline.visible = not hit.is_empty() and (not builder or not builder.ghost.visible)
	if outline.visible: outline.position = Vector3(hit.cell)-Vector3.ONE*0.007

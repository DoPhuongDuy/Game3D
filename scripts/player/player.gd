extends CharacterBody3D
## Nhân vật chính. Nhận ý định di chuyển rồi áp dụng vật lý trước khi đổi dáng.
const Spec = preload("res://scripts/world/world_spec.gd")
const Model = preload("res://scripts/player/traveler_model.gd")
const Controls = preload("res://scripts/player/player_input.gd")
const Jump = preload("res://scripts/player/jump_window.gd")
const Motion = preload("res://scripts/player/locomotion.gd")
const Stats = preload("res://scripts/player/character_stats.gd")
var stats: Stats
const GRAVITY := 22.0
const JUMP_SPEED := 8.4
const FLOAT_LEVEL := Spec.SEA - 1.0
signal motion_changed(previous: int, current: int)
var state := Motion.State.IDLE
var jump := Jump.new()
const RADIUS := 0.34
const HEIGHT := 2.0
## Chừa khe nhỏ cho bộ giải va chạm. Nếu hộp vừa khít cả sàn lẫn trần,
## hai mặt có thể cùng đẩy nhân vật khi đi vào lối cao đúng hai block.
const HEAD_CLEARANCE := 0.03
const STEP_CLEARANCE := 0.006
var avatar := Model.new()
var yaw := PI / 4.0
var spawn := Vector3.ZERO
var jump_requested := false
signal cancelled
signal hint(text: String)
const Gear = preload("res://scripts/player/equipment.gd")
var melee := preload("res://scripts/combat/melee.gd").new()
const Items = preload("res://scripts/inventory/items.gd")
const Inventory = preload("res://scripts/inventory/backpack.gd")
const Storage = preload("res://scripts/save/inventory_store.gd")
## Kho của thế giới, gán bởi BlockTool. Cảnh không có kho thì nhân vật giữ đồ của hồ sơ.
var inventory: Storage


## Đặt chân tại gốc cục bộ. Chỉ lớp 1 của địa hình cản chuyển động.
func _ready() -> void:
	# Cập nhật chân trước các tia tương tác và vệt tiếp đất cùng nhịp.
	process_physics_priority = -1
	spawn = position
	collision_layer = 2
	collision_mask = 1
	var shape := BoxShape3D.new()
	shape.size = Vector3(RADIUS*2,HEIGHT-HEAD_CLEARANCE,RADIUS*2)
	shape.margin = 0.001
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = shape.size.y/2
	add_child(collider)
	floor_snap_length = 0.15
	safe_margin = 0.001
	# Thu đồng đều cả mũ, áo và chân. Đế giày luôn ở gốc của nhân vật.
	avatar.scale = Vector3.ONE * (HEIGHT / Model.MODEL_HEIGHT)
	add_child(avatar)
	stats = Stats.new(avatar.profile.gear)
	add_child(melee)
	melee.setup(self)
	avatar.rotation.y = 0.35
	get_window().focus_exited.connect(clear_input)


## Tạm dừng hay chuyển cửa sổ đều bỏ lệnh đang đợi, không nhảy ngoài ý muốn.
func clear_input() -> void:
	jump_requested = false
	jump.clear()
	avatar.action.cancel()
	cancelled.emit()


## Chặn đặt block vào thân người, cho phép đặt ngay dưới chân khi đang nhảy.
func occupies(cell: Vector3i) -> bool:
	var box := AABB(position + Vector3(-RADIUS,0.01,-RADIUS),Vector3(2*RADIUS,HEIGHT-0.02,2*RADIUS))
	return box.intersects(AABB(Vector3(cell),Vector3.ONE))


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode == KEY_SPACE: jump_requested = true
	if event.keycode == KEY_X: attack(avatar.rotation.y)
	if event.keycode == KEY_C: attack(avatar.rotation.y,true)
	if event.keycode == KEY_V:
		swap_hands()


## Kho của thế giới là nơi giữ đồ thật. Nhân vật chỉ đọc ô đang chọn làm
## tay chính, ô tay phụ và các ô đeo, rồi dựng lại hình và chỉ số.
func use_inventory(store: Storage) -> void:
	inventory = store
	inventory.changed.connect(sync_gear)
	sync_gear()


## Phản chiếu kho lên người. Chỉ lưu hồ sơ khi đồ trên người thực sự đổi để
## màn Nhân vật ở Home hiện đúng món đang mặc.
func sync_gear() -> void:
	if not inventory: return
	var bag := inventory.bag
	var blocks := {"main":0,"off":0}
	if Items.is_block(bag.held()): blocks.main = bag.held()
	if Items.is_block(bag.at("off")): blocks.off = bag.at("off")
	var gear := avatar.profile.gear
	var before := gear.worn.duplicate()
	var changed := gear.mirror(bag.worn(),bag.spare())
	for slot in ["main","off"]:
		if blocks[slot]!=avatar.held[slot]:
			avatar.held[slot] = blocks[slot]
			if not slot in changed: changed.append(slot)
	if changed.is_empty(): return
	var rebuild := false
	for slot in changed:
		if slot!="main" and slot!="off": rebuild = true
	if rebuild: avatar.refresh_gear("body")
	else:
		for slot in changed: avatar.refresh_gear(slot)
	stats.refresh(gear)
	if before!=gear.worn and not avatar.profile.save():
		hint.emit("Không lưu được hồ sơ nhân vật")


## Như phím F của Minecraft: đổi đồ giữa tay chính và tay phụ.
func swap_hands() -> bool:
	if not inventory or avatar.swing_time>0: return false
	return inventory.rearrange(inventory.bag.swap_hands())


func hand() -> String:
	return avatar.profile.gear.worn.main


## Cầm một món theo id. Nếu món nằm trên thanh công cụ thì chọn ô đó, nếu
## nằm trong ô chứa thì tráo vào ô đang chọn. "" là tay không: chọn ô trống.
func equip_hand(id: String) -> bool:
	if avatar.swing_time>0 or not inventory: return false
	var bag := inventory.bag
	if id=="":
		for i in Inventory.BAR:
			if bag.slots[i]==Vector2i.ZERO: return inventory.select(i)
		# Thanh đầy thì cất món đang cầm vào ô chứa trống để rảnh tay.
		for i in range(Inventory.BAR,Inventory.PACK):
			if bag.slots[i]==Vector2i.ZERO: return inventory.rearrange(bag.move_stack(bag.selected,i,false))
		return false
	var from := bag.find(Items.code(id))
	if from<0: return false
	if from<Inventory.BAR:
		inventory.select(from)
		return hand()==id
	# Như Minecraft: đưa lên ô trống đầu tiên của thanh, hết chỗ mới tráo ô đang chọn.
	var dest := bag.selected
	for i in Inventory.BAR:
		if bag.slots[i]==Vector2i.ZERO:
			dest = i
			break
	if not inventory.rearrange(bag.move_stack(from,dest,false)): return false
	inventory.select(dest)
	return hand()==id


## Đeo một món vào ô trên người hoặc tháo ra với id "". Tay chính đi qua
## thanh công cụ như equip_hand.
func equip_item(slot: String, id: String) -> bool:
	if slot=="main": return equip_hand(id)
	if avatar.swing_time>0 or not inventory or not slot in Inventory.SOCKETS: return false
	var bag := inventory.bag
	if id=="": return bag.at(slot)==0 or inventory.rearrange(bag.take_off(slot))
	var item := Items.code(id)
	if not Items.fits(item,slot): return false
	if bag.at(slot)==item: return true
	var from := bag.find(item)
	return from>=0 and inventory.rearrange(bag.move_stack(from,Inventory.socket(slot),false))


## Chỉ xếp hàng một đòn sau khi lưỡi kiếm đi qua điểm chạm.
func attack(direction: float, heavy := false, lift := 0.0) -> bool:
	var track := avatar.action
	var weapon := Gear.weapon(hand())
	if heavy and (not weapon or weapon.heavy_index<0): return false
	if avatar.swing_time>0:
		if weapon and not heavy and track.progress>=track.contact and track.index+1<weapon.moves.size():
			track.queued = true
		return false
	var number := 0
	if weapon:
		if heavy: number=weapon.heavy_index
		elif track.chain_time>0: number=track.index+1
	var cost: int = weapon.costs[number] if weapon else 6
	if stats.stamina<cost:
		hint.emit("Chưa đủ thể lực")
		return false
	stats.spend(cost)
	avatar.strike(number,direction,lift)
	if weapon: melee.show_arc(weapon,direction)
	# Chỉ hồi sau khi thu vũ khí, không hồi giữa các nhát của cùng combo.
	stats.rest = avatar.action.duration+0.25
	return true


func _physics_process(delta: float) -> void:
	advance(Controls.read_motion(yaw),delta)


## Tách mô phỏng khỏi việc đọc phím để test có thể kiểm tra từng nhịp.
func advance(wish: Vector3, delta: float) -> void:
	var before := position
	# Hãm bước trong pha phát lực. Xoay người bằng nội suy, không dịch chuyển collider.
	if avatar.swing_time>0:
		wish *= 0.16 if avatar.action.progress<0.72 else 0.55
		avatar.rotation.y = lerp_angle(avatar.rotation.y,avatar.action.aim,1-exp(-21*delta))
	if stats.exhausted: wish = wish.limit_length(Controls.WALK_SPEED)
	# Hai ngưỡng khác nhau giúp trạng thái bơi ổn định khi nhấp nhô mặt nước.
	var swimming := position.y < FLOAT_LEVEL + (0.16 if state == Motion.State.SWIM else -0.05)
	var factor := 0.6 if swimming else 1.0
	velocity.x = wish.x*factor
	velocity.z = wish.z*factor
	if wish.length_squared() > 0.01 and avatar.swing_time<=0:
		avatar.rotation.y = lerp_angle(avatar.rotation.y,atan2(wish.x,wish.z),1-exp(-16*delta))
	if jump.consume(jump_requested,is_on_floor(),swimming,delta):
		velocity.y = JUMP_SPEED
	elif swimming:
		velocity.y += ((FLOAT_LEVEL-position.y)*52.0 - velocity.y*10.0)*delta
	else:
		velocity.y = maxf(-25.0,velocity.y-GRAVITY*delta)
		if is_on_floor() and _step(wish*delta):
			avatar.begin_step(position.y - before.y)
			# Bước đã tính cả quãng ngang. Chỉ còn cho trọng lực bám sàn
			# để move_and_slide cập nhật is_on_floor cho lần nhảy tiếp theo.
			velocity.x = 0.0
			velocity.z = 0.0
	jump_requested = false
	var drop_speed := -velocity.y
	move_and_slide()
	if is_on_floor() and not swimming:
		stats.land(drop_speed)
	# Chặn mép thế giới kể cả khi đang nhảy ở góc bản đồ.
	position.x = clampf(position.x,RADIUS,Spec.WIDTH-RADIUS)
	position.z = clampf(position.z,RADIUS,Spec.WIDTH-RADIUS)
	# Hỏi thế giới về mặt sàn hiện tại ở điểm xuất phát. Cầu có thể đã
	# bị chỉnh sửa hoặc chunk chứa cầu đã được dỡ khỏi bộ nhớ.
	if position.y < -2 or stats.hp <= 0:
		position = spawn
		if get_parent().has_method("respawn_point"): position = get_parent().respawn_point()
		velocity = Vector3.ZERO
		stats = Stats.new(avatar.profile.gear)
		clear_input()
	var speed := Vector2(position.x-before.x,position.z-before.z).length()/delta
	var next := Motion.classify(speed,velocity.y,is_on_floor(),swimming and velocity.y < 4.0)
	# Chạy là mặc định nên không tốn thể lực. Thể lực chỉ dành cho đòn đánh.
	stats.tick(false,delta)
	if next != state:
		var previous := state
		state = next
		motion_changed.emit(previous,state)
	avatar.animate(speed,delta,state)
	if avatar.swing_time<=0 and avatar.action.queued:
		avatar.action.queued = false
		attack(avatar.rotation.y)


## Thử cả đường lên, tiến và hạ chân trước khi thay đổi tọa độ. Nếu chỉ nâng
## theo Y ở mép bậc, trọng lực có thể kéo chân xuống lại trước khi qua mép.
func _step(motion: Vector3) -> bool:
	if motion.is_zero_approx() or not test_move(global_transform,motion): return false
	var up := Vector3.UP * (1.0 + STEP_CLEARANCE)
	if test_move(global_transform,up): return false
	var lifted := global_transform.translated(up)
	if test_move(lifted,motion): return false
	var ahead := lifted.translated(motion)
	var hit := KinematicCollision3D.new()
	if not test_move(ahead,-up,hit): return false
	var rise := up.y + hit.get_travel().y
	if rise < 0.98 or hit.get_normal().y < 0.9: return false
	global_position = ahead.origin + hit.get_travel()
	return true

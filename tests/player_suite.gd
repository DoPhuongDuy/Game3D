extends RefCounted
## Nghiệm thu giai đoạn 3 trên cảnh thật. Mọi thay đổi chỉ nằm trong bản đồ
## thử nghiệm do Valley tách khỏi thư mục lưu ngay lúc khởi tạo.
const World = preload("res://scripts/world/the_gioi_lon.gd")
const Controls = preload("res://scripts/player/player_input.gd")
const Motion = preload("res://scripts/player/locomotion.gd")
const Jump = preload("res://scripts/player/jump_window.gd")
const Player = preload("res://scripts/player/player.gd")
const Rig = preload("res://scripts/rendering/iso_camera.gd")
const Items = preload("res://scripts/inventory/items.gd")
const Modes = preload("res://scripts/modes/modes.gd")
const DT := 1.0/60.0
var root: Window
var check: Callable


func run(suite: Node, level: Node3D) -> void:
	root = suite.get_tree().root
	check = suite.check
	_directions()
	_jump_window()
	for i in 4: await suite.get_tree().physics_frame
	await _interaction(suite,level)
	await _movement(suite,level)
	await _silhouette(suite,level)
	await _mouse_rules(suite,level)
	_soft_rig()
	await _wheel_and_keys(suite,level)
	await _modes_and_view(suite,level)


## Phát sự kiện qua Viewport để cả UI và nhánh vật lý tham gia như khi chơi.
func _key(code: Key, repeat := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.echo = repeat
	root.push_input(event,true)
	event.echo = false
	event.pressed = false
	root.push_input(event,true)


func _directions() -> void:
	for turn in 4:
		var yaw := Rig.HOME_YAW + turn*PI/2
		var forward := Vector3.FORWARD.rotated(Vector3.UP,yaw)
		var right := Vector3.RIGHT.rotated(Vector3.UP,yaw)
		var walk := Controls.motion(Vector2.UP,yaw,false)
		var run := Controls.motion(Vector2(1,-1),yaw,true)
		check.call(walk.is_equal_approx(forward * Controls.WALK_SPEED),"W follows camera %d" % turn)
		check.call(run.is_equal_approx((right+forward).normalized()*Controls.RUN_SPEED),"diagonal speed %d" % turn)


## Bấm sớm, bấm trễ, hết hạn và chặn nhảy thêm giữa không trung.
func _jump_window() -> void:
	var jump := Jump.new()
	check.call(not jump.consume(true,false,false,DT),"buffer before landing")
	check.call(jump.consume(false,true,false,0.07),"consume on landing")
	check.call(not jump.consume(true,false,false,DT),"no double jump")
	check.call(not jump.consume(false,true,false,0.15),"expire old press")
	jump.consume(false,true,false,DT)
	check.call(jump.consume(true,false,false,0.06),"grace after edge")
	jump.consume(false,true,false,DT)
	check.call(not jump.consume(true,false,false,0.13),"expire edge grace")
	jump.clear()
	check.call(not jump.consume(false,true,false,DT),"clear pending input")


## Chuột phải vào cọc đèn để bật hoặc tắt. Không còn phím tương tác riêng.
func _use_lamp(level: Node3D, lamp: Node3D) -> bool:
	var pixel: Vector2 = level.camera.unproject_position(Vector3(lamp.anchor)+Vector3(0.5,1.0,0.5))
	return level.tool.use_or_place(pixel)


func _interaction(suite: Node, level: Node3D) -> void:
	var tree := suite.get_tree()
	var interaction = level.interaction
	var west = level.lamps[0]
	var east = level.lamps[1]
	check.call(interaction.current == west and not west.lit and east.lit,"closest lamp at spawn")
	check.call(_use_lamp(level,west) and west.lit and west.light.visible and east.lit,"right click lights west lamp")
	_key(KEY_F)
	for i in 2: await tree.physics_frame
	check.call(west.lit,"F key no longer interacts")
	suite.key(KEY_ESCAPE)
	check.call(tree.paused,"pause from world")
	suite.key(KEY_ESCAPE)
	for i in 3: await tree.physics_frame
	check.call(west.lit and level.player.is_on_floor(),"pause keeps lamp state")
	check.call(not tree.paused and interaction.current == west,"resume interaction")
	# Khi chặn giữa ngực và đèn, chuột phải không được xuyên khối đá.
	var wall := Vector3i(517,8,520)
	check.call(level.map.edit(wall,World.ROCK),"add sight blocker")
	for i in 3: await tree.physics_frame
	var through: bool = _use_lamp(level,west)
	check.call(not through and interaction.current == null and west.lit,"cannot activate through wall")
	level.map.edit(wall,World.AIR)
	level.map.edit(west.anchor,World.AIR)
	for i in 2: await tree.physics_frame
	check.call(not west.visible and interaction.current == null,"remove lamp support")
	level.map.edit(west.anchor,World.WOOD)
	for i in 3: await tree.physics_frame
	check.call(west.visible and interaction.current == west,"restore support")
	check.call(_use_lamp(level,west) and not west.lit and east.lit,"independent switches")
	level.player.position = Vector3(522.5,8.01,520.5)
	for i in 3: await tree.physics_frame
	check.call(interaction.current == east,"select east bank")
	# Cách cọc phía tây sáu block, xa hơn tầm với 4,5 block.
	level.player.position = Vector3(509.5,7.01,520.5)
	for i in 3: await tree.physics_frame
	check.call(not _use_lamp(level,west) and interaction.current == null and not west.lit,"out of range")
	level.player.position = level.player.spawn
	level.player.velocity = Vector3.ZERO
	for i in 6: await tree.physics_frame


## Chạy qua cầu, lấy đà, nhảy rồi bơi ra khỏi đoạn sông dưới cầu.
func _movement(suite: Node, level: Node3D) -> void:
	var tree := suite.get_tree()
	var player: Player = level.player
	var cam: Rig = level.camera
	player.set_physics_process(false)
	var origin := player.position
	player.advance(Controls.motion(Vector2.RIGHT,0,false),DT)
	check.call(player.state == Motion.State.WALK,"walk pose")
	for i in 8:
		await tree.physics_frame
		player.advance(Controls.motion(Vector2.RIGHT,0,true),DT)
	check.call(player.state == Motion.State.RUN and player.position.x > origin.x+0.85,"sprint pose")
	_key(KEY_SPACE)
	var peak := origin.y
	var fell := false
	for tick in 56:
		await tree.physics_frame
		player.advance(Vector3.ZERO,DT)
		peak = maxf(peak,player.position.y)
		if tick == 0: check.call(player.state==Motion.State.RISE,"space launches player")
		if tick == 18:
			cam.track(level.view.center,player.position,1.0)
			check.call(level.landing.visible and absf(level.landing.position.y-origin.y)<0.05,"shadow stays on bridge during jump")
			await suite.capture("jump")
		if player.state==Motion.State.FALL: fell = true
	check.call(fell and peak-origin.y > 1.3 and peak-origin.y < 1.8,"jump apex then fall")
	check.call(player.is_on_floor() and player.state==Motion.State.IDLE,"return to idle")
	# Đoạn giữa lòng sông có nền ở Y=4. Hai ngưỡng bơi tránh nhấp nháy khi nổi.
	player.position = Vector3(520.5,4.3,522.5)
	player.velocity = Vector3.ZERO
	for i in 35:
		await tree.physics_frame
		player.advance(Vector3.ZERO,DT)
	check.call(player.state==Motion.State.SWIM and absf(player.position.y-Player.FLOAT_LEVEL)<0.12,"floating at surface")
	check.call(not level.landing.visible,"no projected shadow below river")
	var water_start := player.position
	for i in 8:
		await tree.physics_frame
		player.advance(Vector3.LEFT*Controls.WALK_SPEED,DT)
	check.call(player.position.x < water_start.x-0.28,"swim movement")
	_key(KEY_SPACE)
	await tree.physics_frame
	player.advance(Vector3.ZERO,DT)
	check.call(player.velocity.y > 0 and player.state==Motion.State.RISE,"water jump")
	player.position = origin
	player.velocity = Vector3.ZERO
	player.set_physics_process(true)
	for i in 8: await tree.physics_frame
	cam.track(level.view.center,player.position,1.0)


## Che tầm nhìn bằng tán lá tạm giữa camera và nhân vật, sau đó dọn lại
## trước khi chạy các phép đo đào, đặt và ghép mặt của giai đoạn 2.
func _silhouette(suite: Node, level: Node3D) -> void:
	var cells: Array[Vector3i] = []
	for x in range(520,524):
		for y in range(10,14):
			var cell := Vector3i(x,y,522)
			if level.map.get_block(cell)==World.AIR and level.map.edit(cell,World.LEAVES):
				cells.append(cell)
	for i in 3: await suite.get_tree().physics_frame
	var center: Vector3 = level.player.position + Vector3.UP
	var pixel: Vector2 = level.camera.unproject_position(center)
	check.call(cells.has(level.tool.pick(pixel).get("cell",Vector3i.ZERO)),"canopy still blocks picking")
	check.call(level.player.avatar.silhouette.get_shader_parameter("actor_center").is_equal_approx(center),"silhouette follows actor")
	await suite.capture("canopy")
	for cell in cells: level.map.edit(cell,World.AIR)
	for i in 3: await suite.get_tree().physics_frame


## Chuột phải dùng vật đang trỏ trước khi đặt. Tay không cần ba cú mới vỡ.
func _mouse_rules(suite: Node, level: Node3D) -> void:
	var tree := suite.get_tree()
	var tool = level.tool
	var west = level.lamps[0]
	var before: bool = west.lit
	var stock: Array = tool.bag.slots.duplicate()
	var pixel: Vector2 = level.camera.unproject_position(Vector3(west.anchor)+Vector3(0.5,1.0,0.5))
	check.call(tool.pick(pixel).get("cell")==west.anchor,"cursor on lamp post")
	check.call(tool.use_or_place(pixel) and west.lit!=before,"right click uses lamp first")
	check.call(tool.bag.slots==stock and level.map.get_block(west.anchor+Vector3i.UP)==World.AIR,"using places nothing")
	tool.use_or_place(pixel)
	check.call(west.lit==before,"right click toggles back")
	var player: Player = level.player
	var cell := Vector3i(520,7,520)
	var id: int = level.map.get_block(cell)
	var kind = World.Blocks.find(id)
	var hand := player.hand()
	var allowed: bool = kind.breakable
	player.equip_hand("")
	kind.breakable = true
	var survived := true
	for hit in 3:
		player.stats.stamina = 100
		check.call(tool.apply_hit({"cell":cell,"normal":Vector3i.UP},false),"bare punch %d" % hit)
		for i in 34: await tree.physics_frame
		if hit<2: survived = survived and level.map.get_block(cell)==id
	check.call(survived and level.map.get_block(cell)==World.AIR,"third punch breaks block")
	level.map.edit(cell,id)
	kind.breakable = allowed
	# Cầm nhẫn trên tay chính, chuột phải xuống đất để đeo như Minecraft.
	player.equip_item("finger","")
	var ring := Items.code("ring")
	player.equip_hand("ring")
	var ground: Vector2 = level.camera.unproject_position(Vector3(521.5,8.0,520.5))
	check.call(tool.bag.held()==ring,"ring held in main hand")
	check.call(tool.use_or_place(ground) and tool.bag.at("finger")==ring and player.avatar.profile.gear.worn.finger=="ring","right click wears held jewelry")
	tool.bag.slots = stock
	player.equip_hand(hand)
	for i in 4: await tree.physics_frame


## Khung khớp mềm dùng cho cả mob: gối gập khi chạy, nhún khi chạm đất,
## rồi trở về dáng đứng mà không vọt quá.
func _soft_rig() -> void:
	const BendRig = preload("res://scripts/animation/bend_rig.gd")
	const Gait = preload("res://scripts/animation/biped_gait.gd")
	var rig := BendRig.new()
	var nodes: Array[Node3D] = []
	for joint in ["torso","head","arm_r","fore_r","arm_l","fore_l","leg_r","shin_r","leg_l","shin_l"]:
		var node := Node3D.new()
		nodes.append(node)
		rig.add(joint,[node])
	# Đo góc thật sau lò xo cả khi cầm kiếm, cùng quãng đường ở ba tốc độ khung hình.
	for fps: int in [30,60,120]:
		var sprint := Gait.new()
		var dt := 1.0/float(fps)
		var reach := 0.0
		var front := 0.0
		var back := 0.0
		var min_z := INF
		var max_z := -INF
		var back_range := Vector2(INF,-INF)
		var head_range := Vector2(INF,-INF)
		var delay := 0.0
		for frame in fps*2:
			sprint.update(0.0,Controls.RUN_SPEED,Motion.State.RUN,dt)
			sprint.pose(rig,true)
			rig.settle(dt)
			if frame<fps: continue
			# Ghép hai khớp như mô hình thật để đo góc đầu theo thế giới, sau lò xo.
			var spine := nodes[0].rotation.x
			var face := (nodes[0].basis*nodes[1].basis).get_euler().x
			back_range = Vector2(minf(back_range.x,spine),maxf(back_range.y,spine))
			head_range = Vector2(minf(head_range.x,face),maxf(head_range.y,face))
			if absf(spine-0.49)<0.02: delay = maxf(delay,absf(face-0.316))
			var thigh := nodes[6].rotation.x
			var shin := thigh+nodes[7].rotation.x
			var arm := nodes[2].rotation.x+nodes[0].rotation.x
			reach = maxf(reach,absf(thigh-nodes[8].rotation.x))
			front = maxf(front,-arm)
			back = maxf(back,arm)
			# Theo dõi tâm đế giày trụ khi đùi quét qua phương thẳng đứng.
			if absf(thigh)<0.36 and nodes[7].rotation.x<0.2 and frame>fps*1.6:
				var z: float = frame*dt*Controls.RUN_SPEED-9.0*(sin(thigh)+sin(shin))*Player.HEIGHT/Player.Model.MODEL_HEIGHT
				min_z = minf(min_z,z)
				max_z = maxf(max_z,z)
		# Giữ dáng đổ trước suốt sải, kể cả khi cả hai chân rời đất.
		check.call(back_range.x>deg_to_rad(22) and back_range.y<deg_to_rad(36),"forward trunk "+str(fps))
		check.call(head_range.x>deg_to_rad(13) and head_range.y<deg_to_rad(24),"forward head "+str(fps))
		check.call(back_range.y-back_range.x>0.08,"spine flex "+str(fps))
		check.call(head_range.y-head_range.x>0.04 and head_range.y-head_range.x<0.12 and delay>0.014,"head follows stride "+str(fps))
		check.call(absf(sprint.phase-22.1)<0.001 and reach>1.7,"long stride "+str(fps))
		check.call(front>0.88 and back>1.18,"sword arm swing "+str(fps))
		check.call(is_finite(min_z) and max_z-min_z<0.11,"support foot drift "+str(fps))
	var gait := Gait.new()
	var knee := 0.0
	var lean := 0.0
	for i in 90:
		gait.update(0.0,6.5,Motion.State.RUN,DT)
		gait.pose(rig)
		rig.settle(DT)
		knee = maxf(knee,nodes[7].rotation.x)
		lean = nodes[0].rotation.x
	check.call(knee>0.9 and lean>0.15,"running bends knees and leans")
	for i in 36:
		gait.update(0.0,0.0,Motion.State.FALL,DT)
		gait.pose(rig)
		rig.settle(DT)
	gait.update(0.0,0.0,Motion.State.IDLE,DT)
	check.call(gait.land>0.5,"landing after a fall")
	var lowest := 0.0
	for i in 12:
		gait.update(0.0,0.0,Motion.State.IDLE,DT)
		gait.pose(rig)
		rig.settle(DT)
		lowest = minf(lowest,nodes[6].position.y)
	check.call(lowest < -0.5,"knees absorb landing")
	var overshoot := false
	for i in 150:
		gait.update(0.0,0.0,Motion.State.IDLE,DT)
		gait.pose(rig)
		rig.settle(DT)
		if nodes[6].position.y > 0.05: overshoot = true
	check.call(not overshoot and absf(nodes[6].rotation.x)<0.05 and absf(nodes[7].rotation.x)<0.05,"settle to stance without overshoot")
	rig.aim("leg_r",Vector3(0.4,0,0))
	rig.aim("missing_joint",Vector3.ONE)
	rig.snap()
	check.call(is_equal_approx(nodes[6].rotation.x,0.4),"missing joints ignored for other creatures")
	for node in nodes: node.free()


func _wheel(button: MouseButton, ctrl: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = Vector2(640,300)
	event.ctrl_pressed = ctrl
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)


## Như Minecraft: lăn chuột đổi ô trên thanh công cụ, Ctrl + lăn mới thu phóng.
## Đổi phím trùng thì hai thao tác tráo phím cho nhau.
func _wheel_and_keys(suite: Node, level: Node3D) -> void:
	var tool = level.tool
	var cam = level.camera
	var start: int = tool.bag.selected
	var zoom: float = cam.zoom
	_wheel(MOUSE_BUTTON_WHEEL_DOWN,false)
	check.call(tool.bag.selected==(start+1)%9 and cam.zoom==zoom,"wheel scrolls hotbar")
	_wheel(MOUSE_BUTTON_WHEEL_UP,false)
	check.call(tool.bag.selected==start,"wheel scrolls back")
	_wheel(MOUSE_BUTTON_WHEEL_UP,true)
	check.call(cam.zoom<zoom and tool.bag.selected==start,"ctrl wheel zooms")
	cam.zoom = zoom
	check.call(Settings.bind("attack",KEY_J) and Settings.key("attack")==KEY_J,"rebind attack")
	check.call(Settings.bind("attack",KEY_C) and Settings.key("heavy")==KEY_J,"duplicate key swaps actions")
	check.call(not Settings.bind("jump",KEY_ESCAPE) and Settings.key("jump")==KEY_SPACE,"system keys stay reserved")
	check.call(Settings.bind("practice",0) and Settings.key("practice")==0 and Settings.key_name(0)=="Trống","leave a key empty")
	var tap := InputEventKey.new()
	tap.keycode = KEY_NONE
	tap.pressed = true
	check.call(not Settings.is_key(tap,"practice") and not Settings.held("practice"),"empty key never fires")
	check.call(Settings.bind("heavy",0) and Settings.key("practice")==0,"second empty key does not swap")
	Settings.reset("keys")
	check.call(Settings.key("attack")==KEY_X and Settings.key("heavy")==KEY_C,"reset key bindings")
	await suite.get_tree().physics_frame


## Ba chế độ như Minecraft và góc nhìn thứ nhất.
func _modes_and_view(suite: Node, level: Node3D) -> void:
	var tree := suite.get_tree()
	var tool = level.tool
	var player: Player = level.player
	var cell := Vector3i(520,8,520)
	var under := {"cell":cell-Vector3i.UP,"normal":Vector3i.UP}
	var hand := player.hand()
	check.call(level.map.get_block(cell)==World.AIR,"free cell for mode tests")
	# Sáng tạo: đặt không tốn, phá ngay cả khối khóa đập, không mất máu, bay được.
	Settings.change("game_mode",Modes.CREATIVE)
	check.call(level.map.ignore_locks,"world follows creative mode")
	tool.slot = 1
	var count: int = tool.bag.slots[0].y
	check.call(tool.apply_hit(under,true) and level.map.get_block(cell)==World.GRASS and tool.bag.slots[0].y==count,"creative places without using blocks")
	for i in 3: await tree.physics_frame
	var grass_flag: bool = World.Blocks.find(World.GRASS).breakable
	World.Blocks.find(World.GRASS).breakable = false
	player.stats.stamina = 100
	check.call(tool.apply_hit({"cell":cell,"normal":Vector3i.UP},false),"creative breaks locked block")
	check.call(level.map.get_block(cell)==World.AIR and player.avatar.swing_time==0 and tool.pending.is_empty(),"creative breaks at once with no swing")
	check.call(tool.bag.slots[0].y==count,"creative collects nothing")
	check.call(player.stats.stamina==100,"creative costs no stamina")
	World.Blocks.find(World.GRASS).breakable = grass_flag
	player.stats.hp = 5
	await tree.physics_frame
	check.call(player.stats.hp==player.stats.max_hp,"creative takes no damage")
	player._press_jump()
	player._press_jump()
	check.call(player.flying,"double jump starts flying")
	player._press_jump()
	player._press_jump()
	check.call(not player.flying,"double jump lands")
	# Bảng Sáng tạo: tự có mọi khối và đồ đã đăng ký, lấy vô hạn, thả vào để vứt.
	var gear_count := 0
	for id: String in Items.Gear.ITEMS:
		if id!="": gear_count+=1
	var catalog := Items.catalog()
	check.call(catalog.size()==Items.Blocks.ids().size()-1+gear_count+4+Items.DB.GOODS.size() and not catalog.has(World.AIR),"creative catalog has supplies and storage")
	for kind in Items.Furniture.TYPES:
		check.call(catalog.has(Items.Furniture.standard(kind))==(kind in ["lamp","forge","bed","chest"]),"creative filter "+kind)
	var before: Array = tool.bag.slots.duplicate()
	var panel = preload("res://scenes/ui/inventory_panel.gd").new()
	panel.tool = tool
	level.add_child(panel)
	check.call(panel.shelf!=null and panel.shelf.items==catalog,"creative inventory opens the catalog")
	tool.storage.rearrange(tool.bag.clear(tool.bag.selected) if tool.bag.held() else tool.bag.slots.duplicate())
	check.call(panel.grab(3) and tool.bag.slots[tool.bag.selected]==Vector2i(3,64),"catalog gives a full stack")
	var sword := Items.code("sword")
	check.call(panel.grab(sword,8) and tool.bag.slots[8]==Vector2i(sword,1),"catalog gives gear to a chosen slot")
	tool.storage.rearrange(tool.bag.clear(8))
	check.call(tool.bag.slots[8]==Vector2i.ZERO,"dropping into catalog deletes")
	panel.queue_free()
	tool.storage.rearrange(before)
	Settings.change("game_mode",Modes.SURVIVAL)
	var plain = preload("res://scenes/ui/inventory_panel.gd").new()
	plain.tool = tool
	level.add_child(plain)
	check.call(plain.shelf==null,"survival inventory has no catalog")
	plain.queue_free()
	# Phiêu lưu: không đặt, không phá, nhưng vẫn dùng được đèn.
	Settings.change("game_mode",Modes.ADVENTURE)
	tool.slot = 1
	check.call(not tool.apply_hit(under,true) and level.map.get_block(cell)==World.AIR,"adventure cannot place")
	check.call(not level.map.ignore_locks,"adventure keeps block locks")
	# Quan sát: luôn bay, đi xuyên tường, thân ẩn, không đụng vào gì.
	Settings.change("game_mode",Modes.SPECTATOR)
	for i in 2: await tree.physics_frame
	check.call(player.flying and player.collision_mask==0,"spectator flies through walls")
	check.call(not tool.use_or_place(level.camera.unproject_position(Vector3(level.lamps[0].anchor)+Vector3(0.5,1.0,0.5))),"spectator cannot use objects")
	check.call(not player.attack(0.0) and not tool.apply_hit(under,true),"spectator cannot attack or build")
	await tree.process_frame
	await tree.process_frame
	check.call(not player.avatar.visible,"spectator body hidden")
	Settings.change("game_mode",Modes.SURVIVAL)
	player.avatar.action.cancel()
	player.equip_hand(hand)
	for i in 40: await tree.physics_frame
	check.call(player.collision_mask==1 and not player.flying,"survival restores collision and landing")
	# Góc nhìn thứ nhất: camera phối cảnh ở tầm mắt, nhắm bằng tâm màn hình.
	var cam = level.camera
	Settings.change("perspective",1)
	for i in 2: await tree.process_frame
	var center: Vector2 = level.get_viewport().get_visible_rect().size*0.5
	check.call(cam.first_person and cam.projection==Camera3D.PROJECTION_PERSPECTIVE,"first person camera")
	check.call(cam.aim_pixel(Vector2(10,10))==center and not player.avatar.visible,"aim from crosshair and hide own body")
	check.call(absf(cam.global_position.y-(player.global_position.y+cam.EYE))<0.3,"camera at eye height")
	_key(KEY_F5)
	for i in 2: await tree.process_frame
	check.call(not cam.first_person and Settings.read("perspective")==0 and player.avatar.visible,"F5 returns to overhead view")
	cam.track(level.view.center,player.position,1.0)

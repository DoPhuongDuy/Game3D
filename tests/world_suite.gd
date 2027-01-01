extends RefCounted
## Các phép kiểm tra chạy được cả trên EXE Release. Không dùng assert làm điều kiện
## thực thi vì Godot có thể bỏ qua assert khi xuất bản.
const World = preload("res://scripts/world/the_gioi_lon.gd")
const Chunk = preload("res://scripts/world/chunk.gd")
const Builder = preload("res://scripts/world/luoi_chunk.gd")
const Blocks = preload("res://scripts/voxel/blocks/danh_muc.gd")


func run(suite: Node, level: Node3D) -> void:
	var test: Callable = suite.check
	_test_data(test)
	_test_faces(test)
	_test_disk(test)
	await _test_scene(test,suite,level)


## Biên thế giới và ánh xạ X,Y,Z, đặc biệt phía âm vì phép chia số nguyên làm tròn về 0.
func _test_data(check: Callable) -> void:
	var map := World.new(3508)
	check.call(map.loaded.is_empty(),"world starts sparse")
	check.call(map.valid(Vector3i(1023,31,1023)),"last valid cell")
	for p in [Vector3i(-1,3,4),Vector3i(1024,2,1),Vector3i(0,32,0),Vector3i(1,1,1024),Vector3i(0,-1,0)]:
		check.call(not map.valid(p) and not map.edit(p,World.WOOD),"bounds " + str(p))
	check.call(Chunk.address(Vector3i(16,16,16)) == Vector3i.ONE,"chunk address")
	check.call(Chunk.offset(Vector3i(15,15,15)) == 4095,"chunk offset")
	var grass := Blocks.find(World.GRASS)
	check.call(grass.face_color(Vector3i.UP) != grass.face_color(Vector3i.DOWN),"grass override")
	check.call(Blocks.find(0).can_receive() and not grass.can_receive(),"block inheritance")
	check.call(Blocks.slots().size()==7 and Blocks.for_slot(5)==World.WOOD,"slot lookup")


## Xóa địa hình của bản đồ tạm để chỉ đếm mặt của hai khối đang xét.
func _test_faces(check: Callable) -> void:
	var map := World.new(3508)
	var start := Vector2i(32,32)
	for column in [start,start+Vector2i.RIGHT,start+Vector2i.DOWN]:
		map.load_column(column)
	for c in map.loaded.values(): c.cells.fill(0)
	var a := Vector3i(527,15,527)
	var base: Chunk = map.loaded[Chunk.address(a)]
	base.cells[Chunk.offset(a)] = World.ROCK
	check.call(map.affected(a).size()==4,"three neighbors at a corner")
	check.call(Builder.make(map,base.key).get_faces().size()==36,"six exposed faces")
	for d in [Vector3i.RIGHT,Vector3i.UP,Vector3i.BACK]:
		var b: Vector3i = a + d
		var near: Chunk = map.loaded[Chunk.address(b)]
		near.cells[Chunk.offset(b)] = World.GRASS
		check.call(Builder.make(map,base.key).get_faces().size()==30 and Builder.make(map,near.key).get_faces().size()==30,"hidden seam "+str(d))
		near.cells[Chunk.offset(b)] = World.AIR
	base.cells[Chunk.offset(a+Vector3i.LEFT)] = World.ROCK
	check.call(Builder.make(map,base.key).get_faces().size()==36,"greedy merge")
	base.cells[Chunk.offset(a+Vector3i.LEFT)] = World.WOOD
	check.call(Builder.make(map,base.key).get_faces().size()==60,"material separation")


## Lưu khối đã đặt và cả ID 0 khi đào. Dùng thư mục tạm riêng, không đọc save chơi.
func _test_disk(check: Callable) -> void:
	var dir := "user://test_chunks_%d" % Time.get_ticks_usec()
	var map := World.new(3508,dir)
	var center := Vector2i(32,32)
	map.load_column(center)
	map.visible_columns[center] = true
	var bridge := Vector3i(521,7,520)
	var tall := Vector3i(521,16,520)
	check.call(map.get_block(bridge) == World.PLANK,"bridge seed")
	check.call(not map.edit(Vector3i(521,0,520),World.AIR),"locked bedrock")
	check.call(not map.edit(tall,255),"unknown block")
	check.call(map.edit(bridge,0) and map.edit(tall,World.ROCK),"write separate layers")
	map.retain({})
	check.call(map.loaded.is_empty(),"release memory")
	var restored := World.new(3508,dir)
	restored.load_column(center)
	restored.visible_columns[center] = true
	check.call(restored.get_block(bridge)==World.AIR and restored.get_block(tall)==World.ROCK,"restore air and solid")
	check.call(restored.edit(bridge,World.PLANK) and restored.edit(tall,0),"restore seed")
	check.call(restored.loaded[Chunk.address(bridge)].edits.is_empty(),"discard redundant changes")
	# Ghi lỗi có chủ ý vào tệp thử. Kiểm tra không cho sửa đè dữ liệu hỏng.
	var path := restored.store.path_for(Chunk.address(tall))
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file:
		file.store_8(1)
		file.close()
		restored.retain({})
		restored.load_column(center)
		check.call(not restored.edit(tall,World.WOOD) and FileAccess.get_file_as_bytes(path).size()==1,"preserve corrupt chunk")
	else:
		check.call(false,"open test chunk")
	for p in [path,restored.store.path_for(Chunk.address(bridge)),dir]:
		DirAccess.remove_absolute(p)


## Chọn mặt cầu bằng camera, kiểm tra vật lý, tải biên và quay lại qua lưới thật.
func _test_scene(check: Callable, suite: Node, level: Node3D) -> void:
	var view = level.view
	var map = level.map
	var tree := suite.get_tree()
	for i in 6: await tree.physics_frame
	check.call(map.loaded.size()==18 and view.active.size()==9,"3x3 window with two layers")
	check.call(level.player.is_on_floor(),"spawn on collider")
	check.call(view.block_count>0 and view.quad_count>0,"mesh statistics")
	# Rê và nhấn tại ô đá trên HUD. Không đẩy cú nhấp xuống bộ sửa địa hình.
	var bar = level.get_parent().hud
	var click := InputEventMouseButton.new()
	click.position = bar.position + Vector2(10+bar.OFF_GAP+2*bar.CELL+20,36)
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	tree.root.push_input(click,true)
	click.pressed = false
	tree.root.push_input(click,true)
	check.call(level.tool.slot == 3 and level.tool.clicks.is_empty(),"select slot via HUD")
	level.tool.slot = 1
	var pixel: Vector2 = level.camera.unproject_position(Vector3(521.5,8.0,520.5))
	var hit: Dictionary = level.tool.pick(pixel)
	check.call(hit.get("cell")==Vector3i(521,7,520) and hit.get("normal")==Vector3i.UP,"pick bridge")
	check.call(level.tool.apply_hit(hit,true),"right click")
	check.call(map.get_block(Vector3i(521,8,520)) == World.GRASS,"new cell")
	for i in 2: await tree.physics_frame
	var top: Vector2 = level.camera.unproject_position(Vector3(521.5,9,520.5))
	var target: Dictionary = level.tool.pick(top)
	check.call(level.tool.bag.slots[0].y==15,"placement consumes grass")
	level.player.equip_hand("sword")
	check.call(not level.tool.apply_hit(target,false),"sword never edits")
	level.player.clear_input()
	level.player.equip_hand("")
	check.call(level.tool.apply_hit(target,false) and map.get_block(Vector3i(521,8,520))==World.GRASS,"bare hand punches without instant break")
	level.player.clear_input()
	level.player.equip_hand("pick")
	check.call(level.tool.apply_hit(target,false),"pick starts mining")
	check.call(map.get_block(Vector3i(521,8,520))==World.GRASS,"wait until contact")
	for i in 51: await tree.physics_frame
	check.call(level.tool.bag.slots[0].y==16,"one item recovered at impact")
	level.player.equip_hand("sword")
	check.call(map.get_block(Vector3i(521,8,520)) == World.AIR,"removed")
	# Chụp góc gần rồi cho người thử chạy dọc theo cầu qua X=528.
	level.camera.zoom = 18.0
	level.camera.track(view.center,level.player.position,1.0)
	await suite.capture("close")
	check.call(not level.tool.apply_hit({"cell":Vector3i(519,7,520),"normal":Vector3i.UP},true),"cannot entomb player")
	level.player.set_physics_process(false)
	var stayed := true
	for i in 115:
		await tree.physics_frame
		level.player.advance(Vector3.RIGHT*6.5,1.0/60.0)
		if level.player.position.y < 6.9: stayed = false
	for i in 35: await tree.process_frame
	check.call(stayed and level.player.position.x>529,"walk across X=528")
	check.call(view.center==Vector2i(33,32) and map.loaded.size()==18,"stream after walking")
	check.call(not map.loaded.has(Vector3i(31,0,32)),"evict old column")
	view.focus(Vector2i(63,63))
	check.call(view.active.size()==4 and map.loaded.size()==8,"world corner clipped")
	view.focus(Vector2i(32,32))
	check.call(view.active.size()==9 and map.loaded.size()==18,"return to spawn")
	level.player.position = level.player.spawn
	level.player.velocity = Vector3.ZERO
	level.player.set_physics_process(true)
	level.camera.zoom = 71.0
	level.camera.track(view.center,level.player.position,1.0)

extends RefCounted
## Đường thử trên cao trong bản đồ tạm. Mỗi làn dùng cùng lưới tam giác và
## cùng nhân vật với lúc chơi. Không ghi các khối thử vào bản lưu của người chơi.
const Chunk = preload("res://scripts/world/chunk.gd")
const World = preload("res://scripts/world/the_gioi_lon.gd")
const Player = preload("res://scripts/player/player.gd")
const STEP := 1.0 / 60.0
const LANES := [513,515,517,519,521,523,525,527]
const SPEEDS := [4.2,4.2,4.2,6.5,4.2,4.2,6.5,4.2]


## Sàn ở Y=25. Đặt bậc trùng ranh giới X=528 để đồng thời thử hai chunk.
func _course(level: Node3D) -> void:
	for x in range(522,540):
		for lane in LANES:
			var height := 25
			if x >= 528 and lane in [513,517,519,523,525]:
				height += 1
			if x >= 528 and lane == 521: height += 2
			if lane == 525 and x >= 530: height += 1
			if lane == 525 and x >= 532: height += 1
			for y in range(24,height):
				_put(level.map,Vector3i(x,y,lane),World.ROCK)
			# Khoảng hở hai ô ở đường bằng, trên bậc và trong hầm cụt.
			if lane in [515,523] and x >= 527 and x <= 532:
				_put(level.map,Vector3i(x,27,lane),World.LEAVES)
			if lane == 517 and x >= 527 and x <= 532:
				_put(level.map,Vector3i(x,28,lane),World.LEAVES)
			if lane == 527 and x >= 528:
				_put(level.map,Vector3i(x,27,lane),World.LEAVES)
	_rebuild(level)


func _put(map: World, cell: Vector3i, id: int) -> void:
	map.loaded[Chunk.address(cell)].cells[Chunk.offset(cell)] = id


func _rebuild(level: Node3D) -> void:
	level.view.on_change(Vector3i(527,25,519))
	level.view.on_change(Vector3i(527,25,535))


## Đo hình thật của tất cả các bộ phận, gồm cả mũ và giày khi đứng yên.
func _model_height(actor: Player) -> float:
	var low := INF
	var high := -INF
	for part: MeshInstance3D in actor.avatar.find_children("*","MeshInstance3D",true,false):
		var bounds := part.global_transform * part.get_aabb()
		low = minf(low,bounds.position.y)
		high = maxf(high,bounds.end.y)
	return high - low


func run(suite: Node, level: Node3D) -> void:
	var check: Callable = suite.check
	var tree := suite.get_tree()
	var original := {}
	for column in [32,33]:
		for row in [32,33]:
			var key := Vector3i(column,1,row)
			original[key] = level.map.loaded[key].cells.duplicate()
	# Sân thứ hai rộng hơn để thử đi chéo và các vị trí chạm bậc khác nhau.
	for x in range(520,541):
		for z in range(528,544):
			_put(level.map,Vector3i(x,24,z),World.PLANK)
			if x >= 528: _put(level.map,Vector3i(x,25,z),World.GRASS)
	_course(level)
	# Dùng vật thể thật ngay trước mép sàn cao. Thử đi bộ và chạy với hai hình khác nhau.
	var stairs := []
	var half := [false,false]
	for lane in [513,519]:
		var stair := preload("res://scripts/building/furniture.gd").new()
		var record := {"cell":Vector3i(527,25,lane),"kind":"stairs","turn":1,"on":false}
		if lane==519:
			var carved := preload("res://scripts/building/carving.gd").new()
			carved.preset("stairs",5)
			record.carving = carved.bits
		stair.setup(1,record)
		level.add_child(stair)
		stairs.append(stair)
		check.call(stair.get_child_count()==3,"one mesh and two stair boxes")
	var actors: Array[Player] = []
	for lane in LANES:
		var actor := Player.new()
		actor.position = Vector3(525.5,25.02,lane+0.5)
		level.add_child(actor)
		actor.set_physics_process(false)
		actors.append(actor)
	check.call(is_equal_approx(_model_height(actors[0]),2.0),"two blocks from sole to hat")
	var samples: Array[Player] = []
	for i in 24:
		var actor := Player.new()
		actor.position = Vector3(525.5 + (i % 12)*0.009,25.02,535.5)
		level.add_child(actor)
		actor.set_physics_process(false)
		samples.append(actor)
	var rollback := false
	var steady := true
	var stuck := false
	var clearance := true
	var eased := false
	# So sánh từng nhịp, vì chỉ kiểm tra đích sẽ bỏ sót giật lùi giữa đường.
	for tick in 110:
		await tree.physics_frame
		for index in samples.size():
			var actor := samples[index]
			var before := actor.position
			var dir := Vector3.RIGHT if index < 12 else Vector3(1,0,1).normalized()
			actor.advance(Vector3.ZERO if tick < 6 else dir*4.2,STEP)
			if tick >= 6 and (actor.position.y < before.y-0.02 or actor.position.x < before.x-0.001):
				rollback = true
		for i in actors.size():
			var actor := actors[i]
			var before := actor.position
			var dir := Vector3.ZERO if tick < 6 else Vector3.RIGHT
			if i in [4,5] and tick >= 72: dir = Vector3.LEFT
			if i == 7 and tick == 52: actor.jump_requested = true
			actor.advance(dir*SPEEDS[i],STEP)
			if i in [0,3] and absf(actor.position.y-25.5)<0.02: half[i/3] = true
			if i == 0 and actor.position.y - before.y > 0.45:
				var visual_rise := actor.avatar.global_position.y - before.y
				eased = visual_rise > 0.0 and visual_rise < 0.5
			if i in [0,1,2,3,6,7] and tick >= 6:
				if actor.position.x < before.x - 0.001 or actor.position.y < before.y - 0.02: steady = false
				if actor.position.x < before.x + 0.01: stuck = true
			if i in [4,5] and (actor.position.x > 527.67 or actor.position.y > 25.05): clearance = false
	for i in samples.size():
		check.call(samples[i].position.x > 530 and samples[i].position.y > 25.99,"approach step %d" % i)
		samples[i].queue_free()
	check.call(not rollback,"no rollback on oblique approaches")
	check.call(actors[0].position.x > 532 and actors[0].position.y > 25.99,"walk up one block")
	for stair in stairs: stair.queue_free()
	check.call(half[0] and half[1],"walk and run through half-step "+str(half))
	check.call(eased and is_zero_approx(actors[0].avatar.position.y),"ease feet onto step")
	check.call(actors[1].position.x > 532,"two-block tunnel")
	check.call(actors[2].position.x > 532 and actors[2].position.y > 25.99,"step below canopy")
	check.call(actors[3].position.x > 536 and actors[3].position.y > 25.99,"run over seam")
	check.call(actors[6].position.y > 27.99,"climb three consecutive steps")
	check.call(actors[7].position.x > 532,"move after jump under leaves")
	check.call(clearance and actors[4].position.x < 526 and actors[5].position.x < 526,"retreat from tall wall and low ceiling")
	check.call(steady and not stuck,"no rollback or stall during step")
	for actor in actors: actor.queue_free()
	for key in original: level.map.loaded[key].cells = original[key]
	_rebuild(level)
	await tree.physics_frame

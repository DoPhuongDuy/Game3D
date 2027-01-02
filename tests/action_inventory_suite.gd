extends RefCounted
## Kịch bản độc lập trên cầu, chạy cả bản nguồn và bản đóng gói.
const World = preload("res://scripts/world/the_gioi_lon.gd")
const Store = preload("res://scripts/save/inventory_store.gd")
const Bag = preload("res://scripts/inventory/backpack.gd")
const Items = preload("res://scripts/inventory/items.gd")
const Model = preload("res://scripts/player/traveler_model.gd")
var root: Window


func _click(pos: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.button_index = button
	mouse.position = pos
	mouse.pressed = true
	root.push_input(mouse,true)
	mouse.pressed = false
	root.push_input(mouse,true)


## Kiểm tra lưỡi từ chắn tay đến mũi, cộng bề rộng hai ô nhỏ vào hộp thân.
## Đưa đoạn kiếm về tọa độ từng phần cơ thể sau khi khớp mềm đã cập nhật.
func _blade_clear(parts: Array, base: Vector3, tip: Vector3) -> bool:
	for part: MeshInstance3D in parts:
		var box := part.get_aabb().grow(2.0)
		if box.intersects_segment(part.to_local(base),part.to_local(tip))!=null:
			print("collision ",part.get_path()," ",base," ",tip)
			return false
	return true


## Chạy đủ combo trên mô hình có mũ và khiên, không thay đổi nhân vật hoặc kho thật.
func _sword_paths(suite: Node, check: Callable) -> void:
	var actor := Model.new()
	actor.profile = Model.Look.new()
	actor.profile.gear.worn.main = "sword"
	actor.profile.gear.worn.off = "shield"
	actor.profile.gear.worn.head = "steel_helm"
	suite.add_child(actor)
	var parts := [actor.upper.get_node("Torso"),actor.upper.get_node("Waist/Belt"),actor.upper.get_node("Face"),actor.upper.get_node("Headgear"),actor.off_item]
	for limb in actor.legs+actor.shins+[actor.arms[1],actor.forearms[1]]:
		parts.append(limb.get_child(0))
	_check_swings(actor,parts,check,"shield")
	# Tháo khiên, đo lại cả biên độ tay trống và khoảng hở với lưỡi kiếm.
	parts.erase(actor.off_item)
	actor.profile.gear.worn.off = ""
	actor.refresh_gear("off")
	_check_swings(actor,parts,check,"free")
	actor.free()


## Đo riêng khớp trái so với ngực để xoay toàn thân không làm sai kết quả.
func _check_swings(actor: Model, parts: Array, check: Callable, hand: String) -> void:
	for fps: int in [30,60,120]:
		var dt := 1.0/fps
		for i in fps: actor.animate(6.5,dt,Model.Motion.State.RUN)
		for cut in 3:
			var clear := true
			var impact := false
			var flex := 0.0
			var twist := 0.0
			var sweep := Vector2(INF,-INF)
			var arc := Vector2(INF,-INF)
			var forward := 0.0
			var back := 0.0
			var elbow := Vector2(INF,-INF)
			actor.strike(cut)
			while actor.swing_time>0:
				var before := actor.action.progress
				actor.animate(0,dt,Model.Motion.State.IDLE)
				# Đo góc gập và xoắn thật giữa đai và ngực sau khi khớp ổn định.
				forward = maxf(forward,-actor.arms[1].rotation.x)
				back = maxf(back,actor.arms[1].rotation.x)
				var bend := actor.forearms[1].rotation.x
				elbow = Vector2(minf(elbow.x,bend),maxf(elbow.y,bend))
				var waist: Vector3 = actor.upper.get_node("Waist").rotation
				sweep = Vector2(minf(sweep.x,actor.upper.rotation.y),maxf(sweep.y,actor.upper.rotation.y))
				flex = maxf(flex,absf(waist.x))
				twist = maxf(twist,absf(waist.y))
				var base := actor.hand_item.to_global(Vector3.DOWN*5)
				var tip := actor.hand_item.to_global(Vector3.DOWN*21)
				# Đo cung mũi kiếm thật, độc lập với góc ngực và vệt sáng.
				var yaw := atan2(tip.x,tip.z)
				arc = Vector2(minf(arc.x,yaw),maxf(arc.y,yaw))
				if clear and not _blade_clear(parts,base,tip):
					print("phase ",actor.action.progress)
					clear = false
				if before<actor.action.contact and actor.action.progress>=actor.action.contact:
					impact = tip.z>29 and absf(tip.x)<10
			var label := hand+" "+str(cut)+" @ "+str(fps)
			var scale := 0.6 if hand=="shield" else 1.0
			check.call(forward>0.72*scale and back>0.42*scale,"left shoulder counter swing "+label)
			check.call(elbow.y-elbow.x>0.24*scale,"left elbow bends "+label)
			if cut<2: check.call(arc.y-arc.x>deg_to_rad(245),"deep blade arc "+label)
			check.call(sweep.y-sweep.x>deg_to_rad(90 if cut==2 else 145),"chest rotation "+label)
			check.call(flex>0.24 and twist>0.20,"sword waist bend "+label)
			check.call(clear,"sword outside body "+label)
			check.call(impact,"sword forward at contact "+label)


func _storage(check: Callable) -> void:
	var path := "user://test_bag_%d" % Time.get_ticks_usec()
	var world := World.new(3508,path)
	var column := Vector2i(32,32)
	world.load_column(column)
	world.visible_columns[column]=true
	var store := Store.new(world)
	var bag := store.bag
	var spot := Vector3i(520,8,520)
	check.call(store.exchange(spot,World.GRASS,bag.consume()),"place and store")
	var fresh := World.new(3508,path)
	var loaded := Store.new(fresh)
	check.call(not loaded.locked and loaded.bag.slots[0].y==15 and fresh.loaded.is_empty(),"recover placed stack outside loaded columns")
	check.call(not store.exchange(spot,World.ROCK,bag.consume()),"occupied placement refused")
	check.call(Store.new(fresh).bag.slots[0].y==15,"failed exchange does not consume")
	check.call(store.exchange(spot,World.AIR,bag.collect(World.GRASS)),"harvest and store")
	check.call(Store.new(fresh).bag.slots[0].y==16,"reload after harvest")
	check.call(store.rearrange(bag.move_stack(0,9,true)),"split stack")
	check.call(Store.new(fresh).bag.slots[9]==Vector2i(World.GRASS,1),"split stored")
	bag.slots=bag.move_stack(9,0,false)
	check.call(bag.slots[0].y==16 and bag.slots[9]==Vector2i.ZERO,"merge")
	bag.slots.fill(Vector2i(World.ROCK,64))
	check.call(bag.collect(World.ROCK).is_empty() and bag.collect(World.GRASS).is_empty(),"full bag")
	bag.slots[0]=Vector2i(World.ROCK,1)
	bag.slots=bag.consume()
	check.call(bag.slots[0]==Vector2i.ZERO and bag.consume().is_empty(),"zero stack")
	var cfg := ConfigFile.new()
	cfg.set_value("bag","version",1)
	cfg.set_value("bag","slots",[Vector2i(999,333)])
	cfg.save(store.path)
	var broken := Store.new(fresh)
	check.call(broken.locked and not broken.rearrange(broken.bag.slots),"preserve invalid inventory")
	for file in DirAccess.get_files_at(path): DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
	_minecraft_bag(check)


## Kho chung cho mọi vật phẩm: chuyển bản lưu cũ, đưa đồ của hồ sơ vào kho,
## ô đeo chỉ nhận đúng loại, đồ không chồng và đổi đồ giữa hai tay.
func _minecraft_bag(check: Callable) -> void:
	const Gear = preload("res://scripts/player/equipment.gd")
	var path := "user://test_bag_v1_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(path)
	var old := []
	old.resize(Bag.OLD_SIZE)
	old.fill(Vector2i.ZERO)
	old[0] = Vector2i(World.GRASS,12)
	old[7] = Vector2i(World.ROCK,40)
	var cfg := ConfigFile.new()
	cfg.set_value("bag","version",1)
	cfg.set_value("bag","slots",old)
	cfg.save(path.path_join("inventory.cfg"))
	var gear := Gear.new({"chest":"steel","main":"sword","off":"shield","neck":"jade"})
	var land := World.new(3508,path)
	land.load_column(Vector2i(32,32))
	land.visible_columns[Vector2i(32,32)]=true
	var store := Store.new(land)
	check.call(Items.is_block(store.bag.slots[0].x) and store.bag.find(Items.code("sword"))<0,"no free gear in world")
	store.bring(gear)
	store.rearrange(store.bag.slots)
	var bag := store.bag
	check.call(not store.locked and bag.slots[0]==Vector2i(World.GRASS,12) and bag.slots[Bag.BAR]==Vector2i(World.ROCK,40),"upgrade version 1 layout")
	check.call(bag.at("chest")==Items.code("steel") and bag.at("off")==Items.code("shield") and bag.at("neck")==Items.code("jade"),"bring worn gear into sockets")
	check.call(Items.gear_id(bag.held())=="sword" and bag.worn().main=="sword","main hand on hotbar and selected")
	check.call(bag.find(Items.code("pick"))>=Bag.BAR and bag.find(Items.code("ring"))>=0,"spare gear stored once")
	var again := ConfigFile.new()
	again.load(path.path_join("inventory.cfg"))
	check.call(again.get_value("bag","version")==2 and Bag.valid(again.get_value("bag","slots")),"saved as version 2")
	var reloaded := Store.new(World.new(3508,path))
	check.call(reloaded.bag.slots==bag.slots and reloaded.bag.selected==bag.selected,"reload keeps items and selection")
	var jade := Bag.socket("neck")
	var pick := bag.find(Items.code("pick"))
	check.call(bag.move_stack(pick,jade,false).is_empty() and bag.move_stack(jade,pick,false).is_empty(),"sockets refuse wrong type")
	check.call(bag.move_stack(pick,Bag.socket("off"),false).size()==Bag.SIZE,"off hand takes anything")
	var dagger := bag.find(Items.code("dagger"))
	var swap := bag.move_stack(pick,dagger,false)
	check.call(swap[dagger].x==Items.code("pick") and swap[pick].x==Items.code("dagger"),"gear swaps instead of stacking")
	check.call(bag.move_stack(bag.selected,Bag.BAR-1,true).is_empty() or Items.limit(bag.held())==1,"gear never splits")
	var hands := bag.swap_hands()
	check.call(hands[bag.selected].x==Items.code("shield") and hands[Bag.socket("off")].x==Items.code("sword"),"swap main and off hand")
	bag.slots = hands
	var body := bag.worn()
	check.call(body.main=="" and body.off=="sword","sword in off hand only carried")
	var stats := Gear.new()
	stats.mirror(body,bag.spare())
	check.call(stats.bonus("attack")==Gear.ITEMS.jade.bonuses.get("attack",0),"off hand weapon adds no attack")
	bag.slots[Bag.socket("off")] = Vector2i(World.GRASS,3)
	check.call(store.exchange(Vector3i(520,8,520),World.GRASS,bag.consume(Bag.socket("off"))) and bag.slots[Bag.socket("off")].y==2,"place block from off hand")
	for file in DirAccess.get_files_at(path): DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)


func run(suite: Node, scene: Node) -> void:
	var check: Callable = suite.check
	_storage(check)
	_sword_paths(suite,check)
	var level = scene.valley
	var player = level.player
	var tool = level.tool
	var bag = tool.bag
	root = suite.get_tree().root
	for n in 4: await suite.get_tree().physics_frame
	suite.key(KEY_I)
	check.call(scene.inventory_open and suite.get_tree().paused,"I pauses world for inventory")
	var ui: Control = scene.ui.get_node("Inventory")
	_drag(ui._cell(bag.find(Items.code("pick"))),ui._cell(bag.selected))
	check.call(player.hand()=="pick" and player.stats.attack==8,"choose pick in inventory")
	var spare := -1
	for i in range(Bag.BAR,Bag.PACK):
		if bag.slots[i]==Vector2i.ZERO and spare<0: spare=i
	_drag(ui._cell(0),ui._cell(spare),MOUSE_BUTTON_RIGHT)
	check.call(bag.slots[spare].y==1 and bag.slots[0].y==15,"right drag moves one")
	await suite.capture("inventory")
	_drag(ui._cell(spare),ui._cell(0))
	check.call(bag.slots[spare].y==0 and bag.slots[0].y==16,"merge from storage")
	suite.key(KEY_ESCAPE)
	check.call(not suite.get_tree().paused and not scene.inventory_open and tool.clicks.is_empty(),"Esc closes bag safely")
	var target := Vector3i(520,7,520)
	var hit := {"cell":target,"normal":Vector3i.UP}
	var original: int = level.map.get_block(target)
	check.call(tool.apply_hit(hit,false),"target bridge")
	check.call(not player.equip_hand("sword"),"cannot change hand mid-animation")
	suite.key(KEY_I)
	suite.key(KEY_I)
	check.call(tool.pending.is_empty() and player.avatar.swing_time==0,"inventory cancels mining")
	player.set_physics_process(false)
	level.camera.zoom=8
	level.camera.track(level.view.center,player.position,1.0)
	player.advance(Vector3.ZERO,0.017)
	check.call(tool.apply_hit(hit,false),"resume mining")
	for i in 18: player.advance(Vector3.ZERO,1.0/60)
	await suite.capture("mining")
	check.call(level.map.get_block(target)==original,"windup intact")
	player.advance(Vector3.ZERO,0.26)
	check.call(level.map.get_block(target)==World.AIR and bag.slots[5].y==17,"delayed pick contact crosses large frame")
	tool._contact("pick")
	check.call(bag.slots[5].y==17,"no duplicate on second signal")
	player.advance(Vector3.ZERO,0.35)
	tool.slot=6
	check.call(tool.apply_hit({"cell":target+Vector3i.RIGHT,"normal":Vector3i.LEFT},true),"replace harvested plank")
	tool.slot=1
	player.equip_hand("sword")
	player.stats.stamina=100
	scene.hud.time_left=0
	player.attack(-0.1)
	for i in 21: player.advance(Vector3.ZERO,1.0/60)
	check.call(player.avatar.trail.samples.size()>=2,"blade trail follows swing")
	await suite.capture("attack")
	player.attack(1.48)
	for i in 24: player.advance(Vector3.ZERO,1.0/60)
	check.call(player.avatar.action.index==1 and player.stats.stamina==76,"second hit from buffer")
	for i in 20: player.advance(Vector3.ZERO,1.0/60)
	player.attack(1.48)
	for i in 22: player.advance(Vector3.ZERO,1.0/60)
	check.call(player.avatar.action.index==2 and player.stats.stamina==54,"heavy finisher")
	for i in 90: player.advance(Vector3.ZERO,1.0/60)
	check.call(player.avatar.upper.rotation.length()<0.05 and player.avatar.trail.samples.is_empty(),"recover idle pose")
	player.stats.stamina=2
	check.call(not player.attack(1.48,true),"heavy requires stamina")
	player.stats.stamina=100
	player.avatar.rotation.y=0.35
	level.camera.zoom=13
	level.camera.track(level.view.center,player.position,1.0)
	player.set_physics_process(true)
	if "--reel" in OS.get_cmdline_user_args():
		await _reel(level)


## Ghi hình trực tiếp từ viewport để kiểm tra các pha vung vũ khí ở tốc độ cố định.
func _reel(level: Node) -> void:
	var player = level.player
	level.camera.zoom=6.5
	level.camera.track(level.view.center,player.position,1.0)
	player.set_physics_process(false)
	level.get_parent().hud.hide()
	level.tool.set_physics_process(false)
	level.tool.outline.hide()
	DirAccess.make_dir_recursive_absolute("user://reel")
	for debris in level.tool.get_children():
		if debris is CPUParticles3D: debris.queue_free()
	for i in 132:
		if i==5 or i==20 or i==37: player.attack(-0.16)
		if i==78: player.equip_hand("pick")
		if i==85: level.tool.apply_hit({"cell":Vector3i(520,7,520),"normal":Vector3i.UP},false)
		for step in 2: player.advance(Vector3.ZERO,1.0/60)
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		var origin := frame.get_size()/2-Vector2i(208,180)
		frame.get_region(Rect2i(origin,Vector2i(416,360))).save_png("user://reel/%03d.png" % i)
	# Khôi phục cảnh để bộ kiểm tra còn lại tiếp tục chạy.
	level.map.edit(Vector3i(520,7,520),World.PLANK)
	level.tool.bag.slots=Bag.new().slots
	level.tool.set_physics_process(true)
	level.get_parent().hud.show()
	level.camera.zoom=13
	level.camera.track(level.view.center,player.position,1.0)
	player.equip_hand("sword")
	player.stats.stamina=100
	player.avatar.rotation.y=0.35
	player.set_physics_process(true)


## Nhấn ở ô nguồn, rê sang ô đích rồi thả, như người chơi kéo thả thật.
func _drag(from: Rect2, to: Rect2, button := MOUSE_BUTTON_LEFT) -> void:
	var mouse:=InputEventMouseButton.new()
	mouse.button_index=button
	mouse.position=from.get_center()
	mouse.pressed=true
	root.push_input(mouse,true)
	var move:=InputEventMouseMotion.new()
	move.position=to.get_center()
	root.push_input(move,true)
	mouse.position=to.get_center()
	mouse.pressed=false
	root.push_input(mouse,true)

extends Node

var checks := 0
var failures := 0
var scenes: Array[String] = []
var states: Array[int] = []
var config_events: Array[String] = []

func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + title)

func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Chạy riêng thế giới phẳng, không chuyển sang thung lũng hoặc các bài thử khác.
	if "--flat-only" in OS.get_cmdline_user_args():
		click_button("Start")
		var page = get_parent().get_node("SceneHost").get_child(0)
		await _continents(page)
		_flat_storage(page.valley.map.terrain.atlas)
		print("CONTINENT CHECKS=",checks," FAILURES=",failures)
		get_tree().quit(1 if failures else 0)
		return
	EventBus.scene_changed.connect(func(id): scenes.append(id))
	EventBus.state_changed.connect(func(_from, to): states.append(to))
	EventBus.setting_changed.connect(func(key, _value): config_events.append(key))
	check(Settings.path.ends_with("test_settings.cfg"), "test isolation")
	check(not Settings.change("fps", 45), "bad fps")
	check(not Settings.change("shadows", 0), "bad type")
	check(not Settings.change("unknown", true), "bad option")
	check(Settings.change("fps", 30) and Engine.max_fps == 30, "apply")
	check(Settings.change("shadows", false), "save second value")
	Settings.reload()
	check(not Settings.read("shadows") and Settings.read("fps") == 30, "persistence")
	check(config_events.size() == 2 + Settings.DEFAULTS.size(), "event count")
	check(not Settings.change("radius",0) and not Settings.change("radius",Settings.MAX_RADIUS+1),"reject render extremes")
	check(not Settings.change("invert_y",1) and not Settings.change("sensitivity",12),"reject invalid controls")
	var cfg := ConfigFile.new()
	cfg.set_value("video","fps",-1)
	cfg.save(Settings.path)
	Settings.reload()
	check(Engine.max_fps == 60 and Settings.read("shadows"), "fallback")
	Settings.change("fps",60)
	GameLog.info("check-disk")
	check(GameLog.disk_ok and "check-disk" in FileAccess.get_file_as_string(GameLog.path), "log persisted")
	for i in 82:
		GameLog.info("ring %d" % i)
	check(GameLog.lines.size() == 80 and GameLog.lines.front().ends_with("ring 2"), "log buffer")

	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Registry.SOURCE))
	check(Registry.replace_catalog(doc), "load catalog")
	var original_count := Registry.count()
	for bad in [{"id":"item.pine"}, {"id":"BAD"}, {"id":"test.ref","refs":["npc.missing"]}, {"id":"test.path","path":"res://nope.tscn"}, {"id":"test.bad","fields":false}]:
		var copy := doc.duplicate(true)
		copy.records.append(bad)
		check(not Registry.replace_catalog(copy), "reject %s" % str(bad))
	doc.version = 2
	check(not Registry.replace_catalog(doc) and Registry.count() == original_count, "atomic registry")
	var item := Registry.get_record("item.pine")
	item.fields.stack = 0
	check(Registry.get_record("item.pine").fields.stack == 64, "deep copy")
	check(Registry.get_record("item.bad").is_empty() and Registry.asset("item.bad") == null, "missing")
	check(Registry.new_instance("npc.smith","n1").instance_id == "n1", "instance")
	check(Registry.new_instance("npc.missing","n1").is_empty(), "missing definition")

	var host := get_parent().get_node("SceneHost")
	check(GameManager.state == GameManager.State.MENU and host.get_child_count() == 1, "boot")
	check(get_viewport().get_camera_3d() != null, "3D view initialized")
	check(not GameManager.toggle_pause(), "menu cannot pause")
	check(not GameManager.switch_scene("scene.menu"), "no duplicate")
	check(GameManager.switch_scene("scene.preview"), "play")
	await get_tree().process_frame
	await get_tree().process_frame
	check(GameManager.elapsed > 0.0, "running clock")
	check(GameManager.toggle_pause() and get_tree().paused, "pause")
	var stamp := GameManager.elapsed
	await get_tree().process_frame
	check(stamp == GameManager.elapsed and not host.can_process(), "clock paused")
	var old := host.get_child(0)
	var errors := GameLog.errors
	check(not GameManager.switch_scene("scene.missing"), "bad scene")
	check(GameLog.errors == errors + 1 and "scene.missing" in FileAccess.get_file_as_string(GameLog.path), "error recorded")
	check(get_tree().paused and host.get_child(0) == old, "failed transition rollback")
	check(GameManager.toggle_pause() and not get_tree().paused, "resume")
	GameManager.toggle_pause()
	check(GameManager.switch_scene("scene.menu") and not get_tree().paused, "leave paused")
	check(scenes == ["scene.preview","scene.menu"] and states == [2,3,2,3,1], "event order")
	check(host.get_child_count() == 1 and GameManager.elapsed == 0.0, "session reset")
	await get_tree().process_frame
	await capture("menu")
	var wardrobe := preload("res://tests/wardrobe_suite.gd").new()
	await wardrobe.run(self,host.get_child(0))
	click_button("Options")
	await capture("options")
	click_button("Graphics")
	click_button("FPS")
	click_button("Shadow")
	check(Engine.max_fps == 120 and not Settings.read("shadows"), "settings buttons")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	click_button("Start")
	check(GameManager.scene_id == "scene.preview", "start button")
	await _continents(host.get_child(0))
	click_button("Pause")
	click_button("Menu")
	click_button("Legacy")
	check(host.get_child(0).valley.map.terrain.atlas==null,"bridge world still available")
	await capture("preview")
	await preload("res://tests/building_suite.gd").new().run(self,host.get_child(0).valley)
	await preload("res://tests/items_suite.gd").new().run(self,host.get_child(0))
	# Game không tặng đồ. Phát một bộ đồ thử nghiệm để kiểm tra chiến đấu và kho.
	var kit = preload("res://scripts/player/equipment.gd").new({"chest":"steel","main":"sword","off":"shield"})
	host.get_child(0).valley.tool.storage.bring(kit)
	host.get_child(0).valley.player.sync_gear()
	await wardrobe.in_world(self,host.get_child(0).valley.player)
	# Kiểm tra cấu hình khóa rồi cấu hình mở riêng, độc lập với cờ người dùng.
	var world_types=preload("res://scripts/world/the_gioi_lon.gd")
	var initial_flags := {}
	for kind in world_types.Blocks.TYPES:
		var spec = world_types.Blocks.find(kind.ID)
		initial_flags[kind.ID]=spec.breakable
		spec.breakable=false
	await preload("res://tests/equipment_suite.gd").new().run(self,host.get_child(0))
	var allow=[world_types.GRASS,world_types.PLANK,world_types.ROCK,world_types.WOOD,world_types.LEAVES]
	for id in allow: world_types.Blocks.find(id).breakable=true
	await preload("res://tests/action_inventory_suite.gd").new().run(self,host.get_child(0))
	var player_suite := preload("res://tests/player_suite.gd").new()
	await player_suite.run(self,host.get_child(0).valley)
	var controls := preload("res://tests/camera_suite.gd").new()
	await controls.run(self,host.get_child(0).valley)
	# Chạy bài kiểm tra trên đúng cảnh được tạo qua nút Vào thế giới.
	var phase_two := preload("res://tests/world_suite.gd").new()
	await phase_two.run(self,host.get_child(0).valley)
	var movement := preload("res://tests/movement_suite.gd").new()
	await movement.run(self,host.get_child(0).valley)
	for id in initial_flags: world_types.Blocks.find(id).breakable=initial_flags[id]
	key(KEY_ESCAPE)
	check(get_tree().paused, "escape")
	await capture("pause")
	click_button("Resume")
	check(not get_tree().paused, "resume button")
	# Dùng cảnh tạm của --test để chụp nhà mẫu, không chạm vào dữ liệu người chơi.
	if "--capture" in OS.get_cmdline_user_args():
		await preload("res://tests/building_suite.gd").new().showroom(self,host.get_child(0).valley)
	click_button("Pause")
	click_button("Menu")
	check(GameManager.scene_id == "scene.menu", "return button")
	key(KEY_F3)
	key(KEY_F8)
	check(get_parent().debug_ui.visible and GameLog.errors == errors + 2, "debug overlay")
	key(KEY_ESCAPE)
	check(not get_parent().debug_ui.visible, "dismiss")
	print("CHECKS=", checks, " FAILURES=", failures)
	get_tree().quit(1 if failures else 0)

## Đặt khối hai bên giới hạn một byte và kiểm tra rương ngoài vùng 1.024 cũ.
## Thư mục riêng chỉ chứa các tệp vừa tạo cho thế giới phẳng thử nghiệm.
func _flat_storage(atlas) -> void:
	const World = preload("res://scripts/world/the_gioi_lon.gd")
	const Store = preload("res://scripts/save/inventory_store.gd")
	var path := "user://flat_test_%d" % Time.get_ticks_usec()
	var world := World.new(3508,path,atlas)
	check(world.width==10240 and world.valid(Vector3i(10239,31,10239)),"last cell")
	check(not world.valid(Vector3i(10240,1,0)) and not world.valid(Vector3i(0,1,10240)),"bounds")
	var cells := [Vector3i(4095,7,4095),Vector3i(4096,7,4095),Vector3i(4095,7,4096),Vector3i(10239,7,10239)]
	for cell: Vector3i in cells:
		var key := Vector2i(cell.x,cell.z)/16
		world.load_column(key)
		world.visible_columns[key] = true
		check(world.edit(cell,World.ROCK),"save cell "+str(cell))
	var store := Store.new(world)
	var chest := Vector3i(world.spawn_xz.x,atlas.LAND,world.spawn_xz.y)
	var objects := {1:{"kind":"chest","cell":chest,"turn":0,"on":false,"paid":false}}
	check(store.furnish(objects,2,store.bag.slots),"far chest")
	var restored := World.new(3508,path,atlas)
	var loaded := Store.new(restored)
	check(not loaded.locked and restored.plot.occupied.has(chest),"reload chest")
	for cell: Vector3i in cells:
		restored.load_column(Vector2i(cell.x,cell.z)/16)
		check(restored.get_block(cell)==World.ROCK,"reload cell "+str(cell))
	for file in DirAccess.get_files_at(path): DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)


## Đối chiếu bản đồ, vật liệu và va chạm trên địa hình thực.
func _continents(page) -> void:
	const Atlas = preload("res://scripts/world/continents.gd")
	var level = page.valley
	var world = level.map
	var atlas: Atlas = world.terrain.atlas
	check(atlas!=null and level.lamps.is_empty(),"empty continent world")
	if not atlas: return
	for id in range(1,6):
		var pos := Atlas.project(Atlas.ANCHORS[id])
		check(atlas.region(pos.x,pos.y)==id and atlas.area[id]>1000,"region "+str(id))
		world.load_column(pos/16)
		check(world.surface(pos.x,pos.y)==atlas.sample(pos.x,pos.y).y,"land "+str(id))
	for point in [Vector2i(181,116),Vector2i(199,152)]:
		var island := Atlas.project(point)
		check(atlas.region(island.x,island.y)==1,"northwest islands")
	var gap := Atlas.project(Vector2i(306,296))
	check(world.terrain.elevation(gap.x,gap.y)<Atlas.LAND,"channel between central regions")
	check(atlas.is_desert(5500,5550) and atlas.sample(5000,4784).x==Atlas.Biomes.Kind.SAVANNA,"dry belt")
	var spawn: Vector2i = world.spawn_xz
	check(atlas.region(spawn.x,spawn.y)==3 and world.surface(spawn.x,spawn.y)==Atlas.LAND,"dry flat spawn")
	for tick in 8: await get_tree().physics_frame
	check(level.player.position.x>4096 and level.player.position.z>4096,"player beyond old bounds")
	check(level.player.is_on_floor() and absf(level.player.position.y-Atlas.LAND)<0.1,"player stands on sand")
	# Kiểm tra đặt rồi tháo một khối thật gần điểm xuất phát trên nền mới.
	var build := Vector3i(spawn.x-2,Atlas.LAND,spawn.y)
	var store = level.tool.storage
	check(store.exchange(build,world.PLANK,store.bag.slots,0) and world.surface(build.x,build.z)==Atlas.LAND+1,"place on flat land")
	check(store.exchange(build,world.AIR,store.bag.slots,-1,true) and world.surface(build.x,build.z)==Atlas.LAND,"restore flat land")
	await capture("continents")
	key(KEY_P)
	check(page.item_page!=null and get_tree().paused,"open atlas")
	await capture("atlas")
	var hover := InputEventMouseMotion.new()
	hover.position = page.item_page._point(spawn)
	page.item_page._gui_input(hover)
	check(page.item_page.cursor==spawn,"map coordinates match player")
	# Đảo thứ tự sinh hai cột sát nhau, đối chiếu cả tầng trên và tầng dưới.
	var left := Vector2i(7020,1660)/16
	var right := left+Vector2i.RIGHT
	var first: Array = world.terrain.generate(left,true)
	var second: Array = world.terrain.generate(right,true)
	var again_right: Array = world.terrain.generate(right,false)
	var again_left: Array = world.terrain.generate(left,false)
	for layer in first.size():
		check(first[layer].cells==again_left[layer].cells and second[layer].cells==again_right[layer].cells,"stable columns without scenery")
	# Kiểm tra đáy biển và phần ngập nước của các hồ trên lưới bản đồ.
	for wet in [Atlas.Biomes.Kind.OASIS,Atlas.Biomes.Kind.SWAMP,Atlas.Biomes.Kind.MANGROVE]:
		var flooded := false
		for point: Vector2 in page.item_page.chart.sites[wet]:
			if atlas.sample(int(point.x),int(point.y)).y<Atlas.LAND:
				flooded = true
				break
		check(flooded,"water in "+str(wet))
	check(atlas.sample(2000,960).y>atlas.sample(2020,780).y,"ocean depth")
	# Mở từng nút rồi đọc cột voxel tại chính mốc bản đồ vừa chọn.
	const Ground = preload("res://scripts/world/biome_ground.gd")
	for id in range(1,21):
		click_button("Biome"+str(id))
		var cell: Vector2i = page.item_page.target
		var data := atlas.sample(cell.x,cell.y)
		check(data.x==id and page.item_page.selected==id,"biome marker "+str(id))
		world.load_column(cell/16)
		check(world.surface(cell.x,cell.y)==data.y,"height "+str(id))
		check(world.get_block(Vector3i(cell.x,data.y-1,cell.y))==Ground.surface(id,data.y),"surface "+str(id))
		if id==10: await capture("oasis")
	click_button("RegionTab")
	click_button("Region2")
	check(page.item_page.selected==2,"find second continent")
	key(KEY_P)
	check(not get_tree().paused and not page.item_page,"close atlas")
	if "--flat-only" in OS.get_cmdline_user_args():
		# Đặt nhân vật trên các bề mặt đại diện để kiểm tra collider sau khi đổi chunk.
		for pos: Vector2i in [Vector2i(5000,4784),Vector2i(7020,1660),Vector2i(2160,1200)]:
			var data := atlas.sample(pos.x,pos.y)
			level.player.position = Vector3(pos.x+0.5,data.y+0.02,pos.y+0.5)
			level.view.focus(pos/16)
			level.camera.track(level.view.center,level.player.position,1.0)
			for tick in 10: await get_tree().physics_frame
			check(level.player.is_on_floor(),"footing "+str(pos))
			await capture("terrain_"+str(data.x))

func key(code: int) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = code
	get_parent()._input(e)

func click_button(id: String) -> void:
	var scene = get_parent().get_node("SceneHost").get_child(0)
	var button = scene.ui.get_node_or_null(id)
	check(button != null, id)
	if button != null:
		button.pressed.emit()

func capture(id: String) -> void:
	if "--capture" not in OS.get_cmdline_user_args():
		return
	for i in 4:
		await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	check(image.save_png("user://test_" + id + ".png") == OK,"capture " + id)

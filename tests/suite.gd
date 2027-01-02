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
	await capture("preview")
	await preload("res://tests/building_suite.gd").new().run(self,host.get_child(0).valley)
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

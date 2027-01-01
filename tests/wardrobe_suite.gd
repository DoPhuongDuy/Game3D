extends RefCounted
## Thao tác bằng tọa độ thật trong khung 1280×720. Khi có --test, mọi hồ sơ
## dùng tiền tố test_ nên các phép thử không sửa nhân vật người chơi.
const Look = preload("res://scripts/player/appearance.gd")
const Gear = preload("res://scripts/player/equipment.gd")
const Stats = preload("res://scripts/player/character_stats.gd")
const Player = preload("res://scripts/player/player.gd")
var root: Window


func _click(pos:Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.position = pos
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)


func run(suite:Node, menu:Node) -> void:
	root = suite.get_tree().root
	var check:Callable = suite.check
	var profile := Look.new()
	check.call(EventBus.local_file("appearance.cfg").ends_with("test_appearance.cfg"),"test profile isolated")
	check.call(profile.save(),"write default profile")
	_click(Vector2(245,455))
	check.call(menu.wardrobe_open,"open wardrobe from Home")
	if not menu.wardrobe_open: return
	var room = menu.ui.get_node("Wardrobe")
	await suite.capture("wardrobe")
	# Kéo trên bệ thật qua Viewport và kiểm tra thu phóng tách biệt với menu.
	var move := InputEventMouseMotion.new()
	var press := InputEventMouseButton.new()
	press.position = Vector2(288,310)
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	root.push_input(press,true)
	move.position = Vector2(342,310)
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	move.relative = Vector2(54,0)
	root.push_input(move,true)
	press.position = move.position
	press.pressed = false
	root.push_input(press,true)
	check.call(absf(room.stage.turntable.rotation.y)>0.2,"rotate preview")
	room.stage.turntable.rotation.y = 0
	var wheel := InputEventMouseButton.new()
	wheel.pressed = true
	wheel.position = move.position
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	root.push_input(wheel,true)
	wheel.pressed = false
	root.push_input(wheel,true)
	check.call(room.stage.camera.size<63.0,"zoom preview")
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	root.push_input(wheel,true)
	wheel.pressed = false
	root.push_input(wheel,true)
	_click(Vector2(1060,129))
	check.call(room.equipment_tab,"equipment tab")
	await suite.capture("outfit")
	_click(Vector2(492,587))
	check.call(room.draft.look.style==1,"ranger selected")
	await suite.capture("ranger")
	_click(Vector2(492,587))
	check.call(room.draft.gear.worn.main=="pick","traveler has pick")
	await suite.capture("traveler")
	suite.key(KEY_ESCAPE)
	var saved: Look = Look.read_profile()
	check.call(not menu.wardrobe_open and saved.look.style==0,"cancel discards changes")
	# Chỉnh cả đặc điểm cơ thể lẫn đồ đeo, xác nhận một lần.
	suite.click_button("Appearance")
	room = menu.ui.get_node("Wardrobe")
	_click(Vector2(1000,284))
	_click(Vector2(936,360))
	_click(Vector2(1070,432))
	_click(Vector2(900,510))
	check.call(room.draft.look.hair==2 and room.draft.look.skin==1 and room.draft.look.cloth==3 and room.draft.look.beard==0,"palette and beard")
	_click(Vector2(1110,120))
	for row in 4:
		for x in [750,1030]: _click(Vector2(x,249+row*84))
	var outfit: Dictionary = room.draft.gear.worn.duplicate()
	check.call(outfit.main=="pick" and outfit.off=="" and outfit.chest=="hide" and outfit.head=="sun_hat","change armor and hands")
	check.call(outfit.neck=="jade" and outfit.ears=="earrings" and outfit.wrist=="bangle" and outfit.finger=="ring","four jewelry slots")
	await suite.capture("jewelry")
	_click(Vector2(311,675))
	check.call(room.stage.model.swing_time>0.0,"try strike")
	_click(Vector2(1062,656))
	saved = Look.read_profile()
	check.call(not menu.wardrobe_open and saved.look.cloth==3 and saved.gear.worn==outfit,"save and reload gear")
	# Dùng lớp nhân vật của game để kiểm tra cả việc khởi tạo mô hình từ đĩa.
	var actor := Player.new()
	menu.add_child(actor)
	check.call(actor.avatar.profile.gear.worn==outfit and actor.avatar.profile.look==saved.look,"custom character in game")
	check.call(actor.stats.max_hp==120 and actor.avatar.hand_item!=null,"stats and tool applied")
	var bounds := AABB()
	for part:MeshInstance3D in actor.avatar.find_children("*","MeshInstance3D",true,false):
		bounds = bounds.merge(part.global_transform * part.get_aabb())
	check.call(is_equal_approx(bounds.size.y,2.0),"hat and pick stay within two blocks")
	menu.remove_child(actor)
	actor.queue_free()
	var stats := Stats.new(saved.gear)
	check.call(stats.max_hp==120 and stats.max_stamina==115 and stats.armor==4 and stats.attack==8,"stat bonuses")
	check.call(not saved.gear.equip("head","ring") and not saved.gear.equip("bad","shield"),"reject incompatible slot")
	stats.tick(true,10.0)
	check.call(stats.exhausted and stats.stamina==0.0,"sprint exhausts")
	stats.tick(false,0.2)
	check.call(stats.stamina==0.0,"regen delay")
	for i in 120: stats.tick(false,1.0/60)
	check.call(not stats.exhausted and stats.stamina>20.0,"recover stamina")
	stats.land(9)
	check.call(stats.hp==120,"short drop safe")
	stats.land(16)
	check.call(stats.hp<120 and stats.hp>0,"long drop damage")
	# Trả về mẫu Vệ binh để kiểm tra cùng bộ hình khi vào thế giới.
	check.call(profile.save(),"reset test profile")


func in_world(suite:Node, player:Node) -> void:
	var check:Callable = suite.check
	check.call(player.avatar.profile.gear.worn.main=="sword" and player.stats.armor==13,"profile in world")
	var key := InputEventKey.new()
	key.keycode = KEY_X
	key.pressed = true
	root.push_input(key,true)
	key.pressed = false
	root.push_input(key,true)
	check.call(player.avatar.swing_time>0 and player.stats.stamina==88,"X uses weapon and stamina")
	for i in 48: await suite.get_tree().physics_frame
	check.call(player.avatar.swing_time<=0,"return to idle after strike")
	# Giả lập một lần hết máu và xác nhận điểm xuất phát, chỉ số cùng đồ mặc.
	player.stats.hp = 0
	for i in 8: await suite.get_tree().physics_frame
	check.call(player.position.distance_to(player.spawn)<0.05 and player.stats.hp==player.stats.max_hp,"respawn after zero hp")
	check.call(player.stats.armor==13 and player.stats.attack==12,"equipment retained on respawn")

extends RefCounted
## Đưa sự kiện thật qua Viewport để phát hiện tranh chấp chuột giữa HUD,
## camera và công cụ đào. Các thay đổi cài đặt chỉ ghi vào hồ sơ kiểm thử.
const Rig = preload("res://scripts/rendering/iso_camera.gd")
var root: Window


func _left(pos: Vector2, pressed: bool, ctrl: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = pos
	event.ctrl_pressed = ctrl
	root.push_input(event,true)


func _move(delta: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.ctrl_pressed = true
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.relative = delta
	event.position = Vector2(640,360) + delta
	root.push_input(event,true)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	root.push_input(event,true)


func run(suite: Node, level: Node3D) -> void:
	root = suite.get_tree().root
	var cam: Rig = level.camera
	var point := Vector2(640,360)
	var start: Vector3 = level.player.position
	var check: Callable = suite.check
	check.call(not cam.wide and cam.zoom == Rig.NEAR_ZOOM,"start on player")
	cam.zoom = 18.0
	_key(KEY_G,true)
	_key(KEY_G,false)
	check.call(cam.zoom == cam.overview,"G opens overview")
	_left(point,true,true)
	_move(Vector2(100,50))
	check.call(cam.dragging and cam.yaw < Rig.HOME_YAW and cam.pitch > Rig.HOME_PITCH,"orbit two axes")
	check.call(level.tool.clicks.is_empty(),"ctrl drag never mines")
	_move(Vector2(0,500))
	check.call(is_equal_approx(cam.pitch,Rig.MAX_PITCH),"clamp pitch")
	_key(KEY_CTRL,false)
	var angle := cam.yaw
	_move(Vector2(55,-50))
	check.call(not cam.dragging and angle == cam.yaw,"release ctrl first")
	_left(point,false,false)
	# Chọn zoom gần bằng phím thật. Kiểm tra cả kích thước hiển thị sau
	# bước track để bắt trường hợp camera tự bật lại góc rộng ở frame sau.
	_key(KEY_G,true)
	_key(KEY_G,false)
	cam.track(level.view.center,level.player.position,2.0)
	var previous_size := cam.size
	var previous_pivot := cam.pivot
	var previous_pitch := cam.pitch
	_key(KEY_R,true)
	_key(KEY_R,false)
	check.call(cam.pitch == previous_pitch,"R starts without a snap")
	cam.track(level.view.center,level.player.position,Rig.RETURN_SECONDS/2)
	check.call(is_equal_approx(cam.pitch,(previous_pitch+Rig.HOME_PITCH)/2),"smooth halfway pitch")
	cam.track(level.view.center,level.player.position,Rig.RETURN_SECONDS/2)
	check.call(cam.pitch == Rig.HOME_PITCH and cam.zoom == 18.0 and cam.yaw == angle and cam.target_yaw == angle,"R restores only pitch")
	check.call(not cam.wide and is_equal_approx(cam.size,previous_size) and cam.pivot.is_equal_approx(previous_pivot),"R keeps framing")
	_left(point,true,true)
	_move(Vector2(40,-50))
	_left(Vector2(1100,120),false,true)
	check.call(not cam.dragging and cam.pitch < Rig.HOME_PITCH,"release over UI")
	angle = cam.yaw
	cam.zoom = 37.0
	_left(Vector2(1100,120),true,false)
	_left(Vector2(1100,120),false,false)
	cam.track(level.view.center,level.player.position,Rig.RETURN_SECONDS)
	check.call(cam.pitch == Rig.HOME_PITCH and level.tool.clicks.is_empty(),"reset HUD button")
	check.call(cam.yaw == angle and cam.target_yaw == angle and cam.zoom == 37.0,"HUD preserves yaw and custom zoom")
	_left(point,true,true)
	_move(Vector2(120,40))
	angle = cam.yaw
	suite.key(KEY_ESCAPE)
	check.call(not cam.dragging and suite.get_tree().paused,"pause cancels drag")
	_left(point,false,false)
	suite.click_button("Options")
	suite.click_button("Graphics")
	var page = level.get_parent()
	page.ui.get_node("Radius").value = 3
	await suite.capture("graphics")
	suite.click_button("Back")
	suite.click_button("Controls")
	page = level.get_parent()
	page.ui.get_node("Speed").value = 125
	suite.click_button("Invert")
	previous_pitch = cam.pitch
	suite.click_button("Restore")
	await suite.capture("controls")
	check.call(cam.pitch == previous_pitch,"hold pitch while paused")
	Settings.reload()
	check.call(Settings.read("radius")==3 and Settings.read("sensitivity")==125 and Settings.read("invert_y"),"restore saved settings")
	check.call(level.view.active.size()==9,"defer loading until resume")
	suite.key(KEY_ESCAPE)
	suite.key(KEY_ESCAPE)
	suite.click_button("Resume")
	cam.track(level.view.center,level.player.position,Rig.RETURN_SECONDS)
	check.call(cam.pitch == Rig.HOME_PITCH and cam.yaw == angle and cam.target_yaw == angle and cam.zoom == 37.0,"settings restore only pitch")
	_left(point,true,true)
	_move(Vector2(100,40))
	_left(point,false,true)
	check.call(is_equal_approx(cam.yaw,angle - 125*Rig.DRAG_SPEED) and cam.pitch<Rig.HOME_PITCH,"inversion and drag speed")
	_key(KEY_E,true)
	_key(KEY_E,false)
	var pending_yaw := cam.target_yaw
	cam.reset_pitch()
	check.call(cam.target_yaw==pending_yaw and cam.zoom==37.0,"pitch reset keeps pending turn")
	cam.track(level.view.center,level.player.position,0.1)
	_left(point,true,true)
	_move(Vector2(20,10))
	_left(point,false,true)
	previous_pitch = cam.pitch
	cam.track(level.view.center,level.player.position,1.0)
	check.call(cam.pitch==previous_pitch and cam.pitch!=Rig.HOME_PITCH,"drag interrupts pitch reset")
	cam.reset_pitch()
	cam.track(level.view.center,level.player.position,Rig.RETURN_SECONDS)
	check.call(level.player.position==start,"reset preserves player position")
	# Chuẩn bị riêng góc chụp toàn cảnh cho bài kiểm tra tầm render.
	cam.yaw = Rig.HOME_YAW
	cam.target_yaw = Rig.HOME_YAW
	cam.zoom = cam.overview
	await _settle(suite,level,3)
	check.call(level.view.active.size()==49 and level.map.loaded.size()==98,"7x7 in game")
	check.call(level.water.mesh.size==Vector2(112,112) and cam.zoom>Rig.HOME_ZOOM,"water and overview adapt")
	cam.track(level.view.center,level.player.position,1.0)
	await suite.capture("expanded")
	# Dùng mức xa nhất và kiểm tra di chuyển tâm một cột với góc nhìn gần.
	# Cả số cột và số chunk thật trong RAM đều phải khớp sau khi dỡ vành cũ.
	cam.zoom = 18.0
	Settings.change("radius",Settings.MAX_RADIUS)
	await _settle(suite,level,Settings.MAX_RADIUS)
	var width := 2 * Settings.MAX_RADIUS + 1
	check.call(level.view.active.size()==width*width and level.map.loaded.size()==width*width*2,"maximum render distance")
	check.call(cam.zoom==18.0 and cam.overview>300.0,"preserve close view during expansion")
	var original: Vector2i = level.view.center
	for target in [original+Vector2i.RIGHT,original]:
		for i in 500:
			level.view.focus(target)
			if level.view.center == target: break
		check.call(level.view.center==target and level.map.loaded.size()==width*width*2,"stream at maximum radius")
	cam.zoom = cam.overview
	cam.track(level.view.center,level.player.position,1.0)
	await suite.capture("maximum")
	Settings.change("radius",3)
	await _settle(suite,level,3)
	# Kiểm tra thu nhỏ và hủy lượt nạp cũ trước khi di chuyển.
	Settings.change("radius",4)
	level.view.focus(level.view.center)
	check.call(level.view.batch!=null,"queued expansion")
	Settings.change("radius",1)
	Settings.change("sensitivity",100)
	Settings.change("invert_y",false)
	await _settle(suite,level,1)
	check.call(level.map.loaded.size()==18 and level.view.chunks.size()==18 and level.view.active.size()==9,"release excess chunks")
	check.call(cam.zoom==Rig.HOME_ZOOM and level.water.mesh.size==Vector2(48,48),"restore default overview")
	cam.track(level.view.center,level.player.position,1.0)


## Không phụ thuộc tốc độ dựng hình của GPU. Mỗi lần focus xử lý một phần hàng đợi.
func _settle(suite: Node, level: Node3D, radius: int) -> void:
	for i in 800:
		level.view.focus(level.view.center)
		if level.view.radius == radius and not level.view.batch: return
		if i % 8 == 7:
			await suite.get_tree().process_frame
	suite.check(false,"render distance timeout")

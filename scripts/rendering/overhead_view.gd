extends RefCounted
## Góc nhìn chéo từ trên cao, là một thành phần ghép vào IsoCamera. Góc
## rộng dùng tâm cả cụm, góc gần bám vị trí người chơi. Giữ Ctrl và kéo chuột
## trái để xoay, Q/E xoay 90°, G đổi gần xa, R về độ nghiêng gốc, Ctrl + lăn
## chuột để thu phóng. Trạng thái (yaw, pitch, zoom) nằm trên camera để các
## màn khác và phép thử đọc được.
var cam


func _init(camera) -> void:
	cam = camera


func enter() -> void:
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL


func captures_mouse() -> bool:
	return false


func aim_pixel(pixel: Vector2) -> Vector2:
	return pixel


## Sau khi bắt đầu trên địa hình, vẫn theo dõi cú kéo khi đi qua giao diện.
## Dừng khi nhả một trong hai phím hoặc khi hệ điều hành bỏ lỡ sự kiện nhả.
func input(event: InputEvent) -> void:
	if not cam.dragging: return
	if event is InputEventKey and event.keycode == KEY_CTRL and not event.pressed:
		cam.cancel_drag()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		cam.cancel_drag()
		if not event.pressed: cam.get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		if not event.ctrl_pressed or not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			cam.cancel_drag()
			return
		# Kéo ngang xoay quanh trục đứng, kéo dọc đổi độ cao của camera.
		# Giới hạn góc để không lật hình hoặc chui xuống dưới mặt đất.
		var speed: float = cam.DRAG_SPEED * float(Settings.read("sensitivity")) / 100.0
		var vertical := -1.0 if Settings.read("invert_y") else 1.0
		cam.yaw = wrapf(cam.yaw - event.relative.x * speed, -PI, PI)
		cam.target_yaw = cam.yaw
		cam.pitch = clampf(cam.pitch + event.relative.y * speed * vertical, cam.MIN_PITCH, cam.MAX_PITCH)
		cam.get_viewport().set_input_as_handled()


func unhandled(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if Settings.is_key(event,"turn_left"): cam.target_yaw -= PI / 2.0
		elif Settings.is_key(event,"turn_right"): cam.target_yaw += PI / 2.0
		elif Settings.is_key(event,"view"): cam.toggle_view()
		elif Settings.is_key(event,"reset_view"): cam.reset_pitch()
	if event is InputEventMouseButton and event.pressed:
		# Chỉ bắt đầu nếu nút và thanh công cụ chưa xử lý cú nhấp.
		if event.button_index == MOUSE_BUTTON_LEFT and event.ctrl_pressed:
			# Người chơi có thể kéo tiếp từ góc đang thấy ngay giữa hiệu ứng.
			cam.return_elapsed = cam.RETURN_SECONDS
			cam.dragging = true
			cam.target_yaw = cam.yaw
			cam.get_viewport().set_input_as_handled()
		# Như Minecraft: lăn chuột đổi ô trên thanh công cụ, giữ Ctrl mới thu phóng.
		# Hai chiều dùng cùng hệ số để lăn lên rồi xuống trở về mức cũ.
		if event.ctrl_pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP: cam.zoom = maxf(8.0,cam.zoom/1.15)
		if event.ctrl_pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN: cam.zoom = minf(cam.overview,cam.zoom*1.15)
		if cam.zoom < cam.WIDE_THRESHOLD: cam.near_zoom = cam.zoom


## Trong menu, dịch tâm sang trái để chừa chỗ cho tên game và các nút.
func track(column: Vector2i, feet: Vector3, dt: float) -> void:
	var t := 1.0-exp(-12.0*dt) if cam.initialized else 1.0
	cam.initialized = true
	cam._advance_pitch(dt)
	cam.yaw = lerpf(cam.yaw,cam.target_yaw,t)
	cam.wide = cam.zoom >= cam.WIDE_THRESHOLD
	var center := Vector3(column.x*16+8,4.8,column.y*16+8)
	var facing := Vector3(0,sin(cam.pitch),cos(cam.pitch)).rotated(Vector3.UP,cam.yaw)
	var right := Vector3.UP.cross(facing).normalized()
	var aim: Vector3 = center if cam.wide else feet+Vector3.UP
	if cam.menu: aim -= right*26.2
	cam.pivot = cam.pivot.lerp(aim,t)
	cam.size = lerpf(cam.size,cam.zoom,t)
	cam.position = cam.pivot + facing*cam.distance
	cam.look_at(cam.pivot)

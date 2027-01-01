extends Camera3D
## Góc rộng dùng tâm cả cụm, góc gần bám vị trí người chơi.
## Góc nhìn khi vào thế giới. Phím R chỉ dùng lại độ nghiêng HOME_PITCH.
const HOME_YAW := PI / 4.0
const HOME_PITCH := atan(0.78)
const RETURN_SECONDS := 0.42
const HOME_ZOOM := 71.0
const NEAR_ZOOM := 13.0
const WIDE_THRESHOLD := 48.0
const DRAG_SPEED := PI / 600.0 # 300 pixel tương ứng một phần tư vòng.
const MIN_PITCH := deg_to_rad(12.0)
const MAX_PITCH := deg_to_rad(85.0)
var yaw := HOME_YAW
var target_yaw := HOME_YAW
var pitch := HOME_PITCH
var return_from := HOME_PITCH
var return_elapsed := RETURN_SECONDS
var zoom := NEAR_ZOOM
var near_zoom := NEAR_ZOOM
var overview := HOME_ZOOM
var distance := 150.0
var dragging := false
var menu := false
var wide := true
var pivot := Vector3.ZERO
var initialized := false


func _ready() -> void:
	if menu: zoom = 76.0
	projection = Camera3D.PROJECTION_ORTHOGONAL
	far = 350
	current = true
	# Thả chuột ngoài cửa sổ có thể làm mất sự kiện nhả nút.
	if not menu:
		get_window().focus_exited.connect(cancel_drag)


func cancel_drag() -> void:
	dragging = false


## Nhớ mức gần đã chỉnh bằng con lăn để xem bản đồ xong có thể quay
## lại đúng độ phóng đại trước đó. Không đổi hướng và độ nghiêng.
func toggle_view() -> void:
	if zoom >= WIDE_THRESHOLD:
		zoom = near_zoom
	else:
		near_zoom = zoom
		zoom = overview


## Nới giới hạn thu phóng và mặt cắt xa theo vùng đã nạp. Giữ nguyên
## mức zoom tự chọn nếu người chơi đang nhìn gần để xây dựng.
func set_radius(radius: int) -> void:
	var at_overview := is_equal_approx(zoom,overview)
	overview = HOME_ZOOM * (2 * radius + 1) / 3.0
	distance = 150.0 + (radius - 1) * 24.0
	far = distance * 2.0 + 50.0
	zoom = overview if at_overview else minf(zoom,overview)


## Trở về góc chéo. Giữ hướng xoay ngang, mức zoom và tâm đang theo dõi.
## Nếu Q/E đang xoay dở, camera vẫn tiếp tục đến hướng người chơi đã chọn.
func reset_pitch() -> void:
	cancel_drag()
	if return_elapsed < RETURN_SECONDS or is_equal_approx(pitch,HOME_PITCH): return
	return_from = pitch
	return_elapsed = 0.0


## Tăng tốc và giảm tốc nhẹ ở hai đầu. Dùng thời gian mô phỏng để tốc độ
## giống nhau ở 30 và 120 FPS. Khi tạm dừng, track cũng dừng theo.
func _advance_pitch(dt: float) -> void:
	if return_elapsed >= RETURN_SECONDS: return
	return_elapsed = minf(return_elapsed + dt,RETURN_SECONDS)
	var t := smoothstep(0.0,RETURN_SECONDS,return_elapsed)
	pitch = lerpf(return_from,HOME_PITCH,t) if return_elapsed < RETURN_SECONDS else HOME_PITCH


## Sau khi bắt đầu trên địa hình, vẫn theo dõi cú kéo khi đi qua giao diện.
## Dừng khi nhả một trong hai phím hoặc khi hệ điều hành bỏ lỡ sự kiện nhả.
func _input(event: InputEvent) -> void:
	if not dragging: return
	if event is InputEventKey and event.keycode == KEY_CTRL and not event.pressed:
		cancel_drag()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		cancel_drag()
		if not event.pressed: get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		if not event.ctrl_pressed or not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			cancel_drag()
			return
		# Kéo ngang xoay quanh trục đứng, kéo dọc đổi độ cao của camera.
		# Giới hạn góc để không lật hình hoặc chui xuống dưới mặt đất.
		var speed := DRAG_SPEED * float(Settings.read("sensitivity")) / 100.0
		var vertical := -1.0 if Settings.read("invert_y") else 1.0
		yaw = wrapf(yaw - event.relative.x * speed, -PI, PI)
		target_yaw = yaw
		pitch = clampf(pitch + event.relative.y * speed * vertical, MIN_PITCH, MAX_PITCH)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if menu: return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_Q: target_yaw -= PI / 2.0
			KEY_E: target_yaw += PI / 2.0
			KEY_G: toggle_view()
			KEY_R: reset_pitch()
	if event is InputEventMouseButton and event.pressed:
		# Chỉ bắt đầu nếu nút và thanh vật liệu chưa xử lý cú nhấp.
		if event.button_index == MOUSE_BUTTON_LEFT and event.ctrl_pressed:
			# Người chơi có thể kéo tiếp từ góc đang thấy ngay giữa hiệu ứng.
			return_elapsed = RETURN_SECONDS
			dragging = true
			target_yaw = yaw
			get_viewport().set_input_as_handled()
		# Hai chiều dùng cùng hệ số để lăn lên rồi xuống trở về mức cũ.
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(8.0,zoom/1.15)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(overview,zoom*1.15)
		if zoom < WIDE_THRESHOLD: near_zoom = zoom


## Trong menu, dịch tâm sang trái để chừa chỗ cho tên game và các nút.
func track(column: Vector2i, feet: Vector3, dt: float) -> void:
	var t := 1.0-exp(-12.0*dt) if initialized else 1.0
	initialized = true
	_advance_pitch(dt)
	yaw = lerpf(yaw,target_yaw,t)
	wide = zoom >= WIDE_THRESHOLD
	var center := Vector3(column.x*16+8,4.8,column.y*16+8)
	var facing := Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)
	var right := Vector3.UP.cross(facing).normalized()
	var aim := center if wide else feet+Vector3.UP
	if menu: aim -= right*26.2
	pivot = pivot.lerp(aim,t)
	size = lerpf(size,zoom,t)
	position = pivot + facing*distance
	look_at(pivot)

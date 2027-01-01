extends Camera3D
## Camera của thế giới. Cách nhìn được ghép từ một thành phần góc nhìn:
## OverheadView (chéo từ trên cao) hoặc FirstPersonView (thứ nhất). Camera
## giữ trạng thái chung và chuyển input, theo dõi và nhắm sang thành phần
## đang dùng. Góc nhìn khi vào thế giới. Phím R chỉ dùng lại độ nghiêng HOME_PITCH.
const Overhead = preload("res://scripts/rendering/overhead_view.gd")
const FirstPerson = preload("res://scripts/rendering/first_person_view.gd")
const HOME_YAW := PI / 4.0
const HOME_PITCH := atan(0.78)
const RETURN_SECONDS := 0.42
const HOME_ZOOM := 71.0
const NEAR_ZOOM := 13.0
const WIDE_THRESHOLD := 48.0
const DRAG_SPEED := PI / 600.0 # 300 pixel tương ứng một phần tư vòng.
const MIN_PITCH := deg_to_rad(12.0)
const MAX_PITCH := deg_to_rad(85.0)
const EYE := FirstPerson.EYE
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
var overhead_view := Overhead.new(self)
var first_person_view := FirstPerson.new(self)
## Thành phần góc nhìn đang dùng.
var view = overhead_view
var first_person: bool:
	get: return view == first_person_view


func _ready() -> void:
	if menu: zoom = 76.0
	projection = Camera3D.PROJECTION_ORTHOGONAL
	far = 350
	current = true
	# Thả chuột ngoài cửa sổ có thể làm mất sự kiện nhả nút.
	if not menu:
		get_window().focus_exited.connect(cancel_drag)
		EventBus.setting_changed.connect(_setting_changed)
		EventBus.state_changed.connect(func(_a,_b): _update_mouse())
		set_first_person(Settings.read("perspective")==1)


func _setting_changed(key: String, value: Variant) -> void:
	if key == "perspective": set_first_person(value == 1)
	if key == "fov" and first_person: fov = value


## Đổi thành phần góc nhìn. Hướng nhìn ngang giữ nguyên nên W vẫn đi về
## cùng một phía sau khi đổi.
func set_first_person(on: bool) -> void:
	if menu: return
	view = first_person_view if on else overhead_view
	cancel_drag()
	target_yaw = yaw
	view.enter()
	_update_mouse()


## Rời thế giới thì luôn trả lại con trỏ chuột.
func _exit_tree() -> void:
	if not menu: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Chỉ khóa chuột khi góc nhìn cần và đang chơi. Tạm dừng hay mở kho thì trả
## chuột để bấm giao diện.
func _update_mouse() -> void:
	if menu or not is_inside_tree(): return
	var capture: bool = view.captures_mouse() and GameManager.state == GameManager.State.PLAYING
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE


## Vị trí trên màn hình dùng để nhắm: con trỏ ở góc chéo, tâm ngắm ở góc nhìn thứ nhất.
func aim_pixel(pixel: Vector2) -> Vector2:
	return view.aim_pixel(pixel)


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


func _input(event: InputEvent) -> void:
	view.input(event)


## F5 đổi góc nhìn ở mọi lúc, phần còn lại do thành phần góc nhìn xử lý.
func _unhandled_input(event: InputEvent) -> void:
	if menu: return
	if Settings.is_key(event,"perspective") and event.pressed and not event.echo:
		Settings.change("perspective",0 if first_person else 1)
		get_viewport().set_input_as_handled()
		return
	view.unhandled(event)


func track(column: Vector2i, feet: Vector3, dt: float) -> void:
	view.track(column,feet,dt)

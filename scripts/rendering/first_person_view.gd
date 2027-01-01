extends RefCounted
## Góc nhìn thứ nhất, là một thành phần ghép vào IsoCamera. Camera phối
## cảnh đặt ở tầm mắt, chuột bị khóa giữa màn hình để nhìn quanh, mọi thao
## tác nhắm theo tâm ngắm. Không có xoay 90°, toàn cảnh hay thu phóng.
const EYE := 1.62
const LOOK_SPEED := 0.0026
const LOOK_LIMIT := deg_to_rad(89.0)
var cam
var look_pitch := 0.0


func _init(camera) -> void:
	cam = camera


func enter() -> void:
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = Settings.read("fov")
	cam.near = 0.05


func captures_mouse() -> bool:
	return true


func aim_pixel(_pixel: Vector2) -> Vector2:
	return cam.get_viewport().get_visible_rect().size*0.5


func input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var speed := LOOK_SPEED * float(Settings.read("sensitivity")) / 100.0
		var vertical := -1.0 if Settings.read("invert_y") else 1.0
		cam.yaw = wrapf(cam.yaw - event.relative.x * speed, -PI, PI)
		cam.target_yaw = cam.yaw
		look_pitch = clampf(look_pitch - event.relative.y * speed * vertical, -LOOK_LIMIT, LOOK_LIMIT)
		cam.get_viewport().set_input_as_handled()


func unhandled(_event: InputEvent) -> void:
	pass


## Đặt thẳng ở tầm mắt, không trễ, để nhắm chính xác theo tâm ngắm.
func track(_column: Vector2i, feet: Vector3, _dt: float) -> void:
	cam.initialized = true
	cam.wide = false
	cam.position = feet + Vector3.UP*EYE
	cam.rotation = Vector3(look_pitch,cam.yaw,0)

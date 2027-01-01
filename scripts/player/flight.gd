extends RefCounted
## Bay của nhân vật. Chế độ quyết định có được bay, có luôn bay và tốc độ.
## Nhấn nhảy hai lần liền để cất cánh hoặc đáp; khi bay, giữ nhảy để lên và
## giữ phím đi bộ để xuống. Không có trọng lực khi đang bay.
const DOUBLE_TAP := 0.3
var flying := false
var _last := -10.0


## Khớp trạng thái với chế độ hiện tại: chế độ luôn bay thì bật, chế độ
## không cho bay thì tắt.
func follow(mode) -> void:
	if mode.always_flying(): flying = true
	elif not mode.can_fly(): flying = false


## Gọi khi nhấn phím nhảy. Trả true nếu lần nhấn thuộc về việc bay, khi đó
## nhân vật không nhảy như bình thường.
func press(mode) -> bool:
	if mode.always_flying(): return true
	if not mode.can_fly(): return false
	var now := Time.get_ticks_msec()/1000.0
	if now-_last < DOUBLE_TAP:
		flying = not flying
		_last = -10.0
		return true
	_last = now
	return flying


## Vận tốc khi bay từ hướng muốn đi. Chạy thì bay ở tốc độ của chế độ, giữ
## phím đi bộ thì vừa đi chậm vừa hạ xuống.
func velocity(mode, wish: Vector3, walk_speed: float, run_speed: float) -> Vector3:
	var lift := int(Settings.held("jump")) - int(Settings.held("walk"))
	var flat: Vector3 = wish/run_speed*mode.fly_speed() if wish.length() > walk_speed+0.1 else wish
	return Vector3(flat.x,lift*mode.fly_speed(),flat.z)


## Chạm đất khi đang hạ xuống thì đáp, trừ chế độ luôn bay.
func landed(mode, on_floor: bool, vertical: float) -> void:
	if flying and on_floor and vertical < 0.0 and not mode.always_flying(): flying = false

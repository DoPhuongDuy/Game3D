extends RefCounted
## Tách cử chỉ xoay khỏi công cụ đục. Chỉ giữ nút khởi đầu và độ dịch chuột.
var button := MOUSE_BUTTON_NONE
var delta := Vector2.ZERO

## Hủy kéo khi thả nút hoặc cửa sổ mất tiêu điểm.
func stop() -> void:
	button = MOUSE_BUTTON_NONE
	delta = Vector2.ZERO

## Trả true khi sự kiện thuộc thao tác xoay. Panel nhận delta để đặt camera quanh tâm phôi.
func consume(event: InputEvent, area: Vector2) -> bool:
	delta = Vector2.ZERO
	if event is InputEventMouseButton:
		if button!=MOUSE_BUTTON_NONE:
			# Nhả Alt/Ctrl trước nút chuột cũng không được biến cú kéo thành nét đục.
			if event.button_index==button and not event.pressed: stop()
			return true
		if not event.pressed: return false
		if event.button_index==MOUSE_BUTTON_MIDDLE or (event.button_index==MOUSE_BUTTON_LEFT and (event.alt_pressed or event.ctrl_pressed)):
			button = event.button_index
			return true
	if event is InputEventMouseMotion and button!=MOUSE_BUTTON_NONE:
		# Nếu mất sự kiện nhả ngoài cửa sổ, tự kết thúc ở lần di chuột kế tiếp.
		var mask := MOUSE_BUTTON_MASK_MIDDLE if button==MOUSE_BUTTON_MIDDLE else MOUSE_BUTTON_MASK_LEFT
		if (event.button_mask & mask)==0:
			stop()
			return false
		# Kéo ngang hết khung quay một vòng. Kéo dọc hết khung đi từ đỉnh đến đáy.
		delta = event.relative / area * Vector2(TAU,PI)
		return true
	return false

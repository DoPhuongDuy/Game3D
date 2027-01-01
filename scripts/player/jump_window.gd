extends RefCounted
## Nhớ một lần bấm hơi sớm trước khi chạm đất và cho phép nhảy ngay sau
## khi rời mép. Mỗi lần rời đất chỉ dùng được quyền nhảy một lần.
const BUFFER := 0.12
const GRACE := 0.10
var buffered := 0.0
var grace := 0.0


func clear() -> void:
	buffered = 0.0
	grace = 0.0


## Trong nước, bấm Space để đạp lên mặt nước. Không mang thời gian
## hỗ trợ từ lần đứng trên bờ sang lúc bơi.
func consume(pressed: bool, grounded: bool, swimming: bool, dt: float) -> bool:
	if swimming:
		clear()
		return pressed
	grace = GRACE if grounded else maxf(0.0,grace-dt)
	buffered = BUFFER if pressed else maxf(0.0,buffered-dt)
	if buffered <= 0.0 or grace <= 0.0: return false
	clear()
	return true

extends RefCounted
## Trạng thái thực sau khi giải va chạm. Hoạt ảnh và HUD cùng đọc kết quả
## này để khi người chơi đẩy vào tường, nhân vật không chạy tại chỗ.
enum State { IDLE, WALK, RUN, RISE, FALL, SWIM }
const NAMES := ["Đứng", "Đi bộ", "Chạy", "Nhảy", "Rơi", "Bơi"]


static func classify(speed: float, vertical: float, grounded: bool, swimming: bool) -> State:
	if swimming: return State.SWIM
	if not grounded: return State.RISE if vertical > 0.0 else State.FALL
	if speed < 0.08: return State.IDLE
	return State.RUN if speed > 5.0 else State.WALK

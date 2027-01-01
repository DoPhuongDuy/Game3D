extends RefCounted
## Đọc đầu vào và đổi từ hướng trên màn hình sang trục X,Z của thế giới.
## Không thay đổi tọa độ ở đây. Va chạm và trọng lực thuộc về Player.
const WALK_SPEED := 4.2
const RUN_SPEED := 6.5


static func read_motion(yaw: float) -> Vector3:
	var x := int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A))
	var z := int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))
	# Mặc định chạy, giữ Shift để đi bộ chậm.
	return motion(Vector2(x,z),yaw,not Input.is_physical_key_pressed(KEY_SHIFT))


## Giới hạn chiều dài để W+D không chạy nhanh hơn W. Dùng góc đang hiển
## thị, kể cả lúc camera đang xoay dở giữa hai nấc Q và E.
static func motion(axis: Vector2, yaw: float, sprint: bool) -> Vector3:
	var direction := Vector3(axis.x,0,axis.y).limit_length(1.0)
	return direction.rotated(Vector3.UP,yaw) * (RUN_SPEED if sprint else WALK_SPEED)

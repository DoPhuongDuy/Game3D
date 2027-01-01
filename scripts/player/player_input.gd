extends RefCounted
## Đọc đầu vào và đổi từ hướng trên màn hình sang trục X,Z của thế giới.
## Không thay đổi tọa độ ở đây. Va chạm và trọng lực thuộc về Player.
const WALK_SPEED := 4.2
const RUN_SPEED := 6.5


static func read_motion(yaw: float) -> Vector3:
	var x := int(Settings.held("right")) - int(Settings.held("left"))
	var z := int(Settings.held("back")) - int(Settings.held("forward"))
	# Mặc định chạy, giữ phím đi bộ để đi chậm. Tắt "Chạy mặc định" thì ngược lại.
	var walk_key := Settings.held("walk")
	var sprint: bool = not walk_key if Settings.read("auto_run") else walk_key
	return motion(Vector2(x,z),yaw,sprint)


## Giới hạn chiều dài để W+D không chạy nhanh hơn W. Dùng góc đang hiển
## thị, kể cả lúc camera đang xoay dở giữa hai nấc Q và E.
static func motion(axis: Vector2, yaw: float, sprint: bool) -> Vector3:
	var direction := Vector3(axis.x,0,axis.y).limit_length(1.0)
	return direction.rotated(Vector3.UP,yaw) * (RUN_SPEED if sprint else WALK_SPEED)

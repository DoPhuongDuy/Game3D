extends "res://scripts/voxel/blocks/khoi.gd"
## Mã lưu cố định cho lớp cỏ khô trên đất ở vành savan.
const ID := 16

## Đăng ký vật liệu tự nhiên, không chiếm phím tắt của người chơi.
func _init() -> void:
	super("Cỏ savan","bdab50")
	breakable = true

## Trả màu cho bộ ghép mặt voxel. Đáy vẫn là đất, ngọn có màu rơm.
func face_color(normal: Vector3i) -> Color:
	return Color("976340") if normal.y<0 else tint

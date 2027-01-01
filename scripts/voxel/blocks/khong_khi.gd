extends "res://scripts/voxel/blocks/khoi.gd"
## Không khí. ID đã ghi vào bản lưu nên luôn giữ nguyên, kể cả khi đổi tên hay màu.
const ID := 0

## Truyền tên và màu cho lớp cha.
func _init():
	super("Không khí", "000000")

## Chỉ có ô trống nhận được khối mới. Không thể đào một ô vốn đã rỗng.
func can_receive() -> bool:
	return true


func can_remove(_placed_by_player: bool) -> bool:
	return false

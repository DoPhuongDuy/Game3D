extends "res://scripts/voxel/blocks/khoi.gd"
## Ván. ID đã ghi vào bản lưu nên luôn giữ nguyên, kể cả khi đổi tên hay màu.
const ID := 6

## Truyền tên và màu cùng số phím chọn cho lớp cha.
func _init():
	super("Ván", "c88647", 6)
	# Đổi thành true để cho phép đập loại khối này, kể cả khối đã đặt.
	breakable = false

extends "res://scripts/voxel/blocks/khoi.gd"
## Đất. ID đã ghi vào bản lưu nên luôn giữ nguyên, kể cả khi đổi tên hay màu.
const ID := 2

## Truyền tên và màu cùng số phím chọn cho lớp cha.
func _init():
	super("Đất", "976340", 2)
	# Đổi thành true để cho phép đập loại khối này, kể cả khối đã đặt.
	breakable = false

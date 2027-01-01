extends "res://scripts/voxel/blocks/khoi.gd"
## Lá thông. ID đã ghi vào bản lưu nên luôn giữ nguyên, kể cả khi đổi tên hay màu.
const ID := 8

## Truyền tên và màu cho lớp cha.
func _init():
	super("Lá thông", "27755a")
	# Đổi thành true để cho phép đập loại khối này, kể cả khối đã đặt.
	breakable = false

extends "res://scripts/voxel/blocks/khoi.gd"
## Lá vàng. ID đã ghi vào bản lưu nên luôn giữ nguyên, kể cả khi đổi tên hay màu.
const ID := 9

## Truyền tên và màu cho lớp cha.
func _init():
	super("Lá vàng", "eca931")
	# Đổi thành true để cho phép đập loại khối này, kể cả khối đã đặt.
	breakable = false

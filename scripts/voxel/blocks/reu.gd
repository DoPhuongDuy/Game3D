extends "res://scripts/voxel/blocks/khoi.gd"
## Rêu. ID đã ghi vào bản lưu nên luôn giữ nguyên, kể cả khi đổi tên hay màu.
const ID := 13

## Truyền tên và màu cho lớp cha.
func _init():
	super("Rêu", "467e3b")
	# Đổi thành true để cho phép đập loại khối này, kể cả khối đã đặt.
	breakable = false

extends "res://scripts/voxel/blocks/khoi.gd"
## Tuyết. ID đã ghi vào bản lưu nên luôn giữ nguyên, kể cả khi đổi tên hay màu.
const ID := 12

## Truyền tên và màu cho lớp cha.
func _init():
	super("Tuyết", "f2f6ed")
	# Đổi thành true để cho phép đập loại khối này, kể cả khối đã đặt.
	breakable = false

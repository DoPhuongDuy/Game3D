extends "res://scripts/voxel/blocks/khoi.gd"
## Đường mòn. ID đã ghi vào bản lưu nên luôn giữ nguyên, kể cả khi đổi tên hay màu.
const ID := 11

## Truyền tên và màu cho lớp cha.
func _init():
	super("Đường mòn", "dda75a")
	# Đổi thành true để cho phép đập loại khối này, kể cả khối đã đặt.
	breakable = false

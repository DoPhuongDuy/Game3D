extends "res://scripts/voxel/blocks/khoi.gd"
## Gỗ. ID đã ghi vào bản lưu nên luôn giữ nguyên, kể cả khi đổi tên hay màu.
const ID := 5

## Truyền tên và màu cùng số phím chọn cho lớp cha.
func _init():
	super("Gỗ", "774131", 5)
	# Đổi thành true để cho phép đập loại khối này, kể cả khối đã đặt.
	breakable = false

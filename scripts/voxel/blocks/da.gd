extends "res://scripts/voxel/blocks/khoi.gd"
## Đá. ID đã ghi vào bản lưu nên luôn giữ nguyên, kể cả khi đổi tên hay màu.
const ID := 3

## Truyền tên và màu cùng số phím chọn cho lớp cha.
func _init():
	super("Đá", "9695a0", 3)
	# Đổi thành true để cho phép đập loại khối này, kể cả khối đã đặt.
	breakable = false

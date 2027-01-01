extends "res://scripts/voxel/blocks/khoi.gd"
## Lá. ID đã ghi vào bản lưu nên luôn giữ nguyên, kể cả khi đổi tên hay màu.
const ID := 7

## Truyền tên và màu cùng số phím chọn cho lớp cha.
func _init():
	super("Lá", "559b41", 7)
	# Đổi thành true để cho phép đập loại khối này, kể cả khối đã đặt.
	breakable = false

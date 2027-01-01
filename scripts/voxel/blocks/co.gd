extends "res://scripts/voxel/blocks/khoi.gd"
## Cỏ. ID đã ghi vào bản lưu nên luôn giữ nguyên, kể cả khi đổi tên hay màu.
const ID := 1

## Truyền tên và màu cùng số phím chọn cho lớp cha.
func _init():
	super("Cỏ", "91bd54", 1)
	# Đổi thành true để cho phép đập loại khối này, kể cả khối đã đặt.
	breakable = false

## Mặt trên dùng màu lá, đáy là đất, các cạnh là lớp rễ màu xanh sẫm.
func face_color(normal: Vector3i) -> Color:
	if normal.y < 0:
		return Color("976340")
	return tint if normal.y > 0 else tint.darkened(0.16)

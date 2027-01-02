extends "res://scripts/voxel/blocks/khoi.gd"
## Băng đặc trên vùng cực. ID mới giữ nguyên mã các vật liệu trước.
const ID := 17

## Cấp màu mặt băng cho mesh địa hình và biểu tượng kho.
func _init() -> void:
	super("Băng","91d2eb")
	breakable = true

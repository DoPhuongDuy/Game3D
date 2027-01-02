extends RefCounted
## Cổng tra cứu loại khối cho công cụ xây, bộ ghép mặt và bộ lưu.
## Thêm một file con vào TYPES. ID và phím tắt nằm trong chính file của loại đó.
const Block = preload("res://scripts/voxel/blocks/khoi.gd")
const TYPES := [
	preload("res://scripts/voxel/blocks/khong_khi.gd"),
	preload("res://scripts/voxel/blocks/co.gd"),
	preload("res://scripts/voxel/blocks/dat.gd"),
	preload("res://scripts/voxel/blocks/da.gd"),
	preload("res://scripts/voxel/blocks/cat.gd"),
	preload("res://scripts/voxel/blocks/go.gd"),
	preload("res://scripts/voxel/blocks/van.gd"),
	preload("res://scripts/voxel/blocks/la.gd"),
	preload("res://scripts/voxel/blocks/la_thong.gd"),
	preload("res://scripts/voxel/blocks/la_vang.gd"),
	preload("res://scripts/voxel/blocks/la_do.gd"),
	preload("res://scripts/voxel/blocks/duong_mon.gd"),
	preload("res://scripts/voxel/blocks/tuyet.gd"),
	preload("res://scripts/voxel/blocks/reu.gd"),
	# Hai ID mới 14 và 15, không thay thứ tự phím tắt của kho cũ.
	preload("res://scripts/voxel/blocks/voi.gd"),
	preload("res://scripts/voxel/blocks/ngoi.gd"),
	preload("res://scripts/voxel/blocks/co_savan.gd"),
	preload("res://scripts/voxel/blocks/bang.gd"),
]
static var _by_id := {}
static var _by_slot := {}

## Khởi tạo đúng một lần. Đảo thứ tự TYPES không đổi nghĩa các bản lưu.
static func _static_init():
	for kind in TYPES:
		var spec: Block = kind.new()
		assert(kind.ID >= 0 and kind.ID < 256 and not _by_id.has(kind.ID), "ID khối trùng hoặc ngoài một byte")
		_by_id[kind.ID] = spec
		if spec.slot > 0:
			assert(not _by_slot.has(spec.slot), "Hai khối trùng phím tắt")
			_by_slot[spec.slot] = kind.ID


## Không suy luận ID từ vị trí trong mảng vì một số mã có thể đã ngừng dùng.
static func known(id: int) -> bool:
	return _by_id.has(id)


static func find(id: int) -> Block:
	return _by_id.get(id)


## Công cụ dùng số phím 1–7. ID vật liệu không cần trùng với số phím.
static func for_slot(slot: int) -> int:
	return _by_slot.get(slot, 0)


## Mọi ID khối đã đăng ký, tăng dần, kể cả không khí.
static func ids() -> Array:
	var result := _by_id.keys()
	result.sort()
	return result


static func slots() -> Array:
	return _by_slot.keys()

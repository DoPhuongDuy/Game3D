extends RefCounted
## Mỗi chunk đã sửa có một tệp riêng. Tên dựa trên tọa độ nên không phụ thuộc tên hiển thị.
const Chunk = preload("res://scripts/world/chunk.gd")
const Blocks = preload("res://scripts/voxel/blocks/danh_muc.gd")
## CHK2 dùng hai byte cho X và Z khi vượt 255, Y vẫn chỉ cần một byte.
const WIDE := 0x324b4843
const MAGIC := 0x314b4843 # CHK1
var folder := ""
var seed_value: int


func _init(path: String, world_seed: int):
	folder = path
	seed_value = world_seed


## Chỉ nhận tọa độ nguyên nội bộ. Tên gồm đủ X,Y,Z để không lẫn tầng trên và dưới.
func path_for(key: Vector3i) -> String:
	return folder.path_join("%d_%d_%d.vxc" % [key.x,key.y,key.z])


## Kiểm tra toàn bộ trước khi áp dụng. Tệp hỏng không được ghi đè bằng địa hình mới.
func read(chunk: Chunk) -> bool:
	var path := path_for(chunk.key)
	if folder.is_empty() or not FileAccess.file_exists(path):
		return true
	var f := FileAccess.open(path, FileAccess.READ)
	if not f or f.get_length() < 13: return false
	var tag := f.get_32()
	if tag not in [MAGIC,WIDE] or f.get_32()!=seed_value: return false
	var header := 15 if tag==WIDE else 13
	if f.get_length()<header: return false
	var key := Vector3i(f.get_16(),f.get_8(),f.get_16()) if tag==WIDE else Vector3i(f.get_8(),f.get_8(),f.get_8())
	var count := f.get_16()
	if key != chunk.key or count > Chunk.COUNT or f.get_length() != header + count * 3:
		return false
	var changes := {}
	for n in count:
		var i := f.get_16()
		var id := f.get_8()
		if i >= Chunk.COUNT or changes.has(i) or not Blocks.known(id):
			return false
		if key.y == 0 and i < 256:
			return false
		changes[i] = id
	for i in changes:
		chunk.change(i, changes[i])
	return true


## Ghi ra tệp tạm rồi đổi tên. Nếu hết chỗ, vẫn giữ được bản lưu lần trước.
func write(chunk: Chunk) -> bool:
	if folder.is_empty() or not chunk.readable:
		return false
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return false
	var path := path_for(chunk.key)
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not f: return false
	var wide := chunk.key.x>255 or chunk.key.z>255
	f.store_32(WIDE if wide else MAGIC)
	f.store_32(seed_value)
	for axis in 3:
		if wide and axis!=1: f.store_16(chunk.key[axis])
		else: f.store_8(chunk.key[axis])
	f.store_16(chunk.edits.size())
	for i in chunk.edits:
		f.store_16(i)
		f.store_8(chunk.edits[i])
	f.flush()
	var ok := f.get_error() == OK and f.get_length() == (15 if wide else 13) + chunk.edits.size() * 3
	f.close()
	return ok and DirAccess.rename_absolute(path + ".tmp",path) == OK

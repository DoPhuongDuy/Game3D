extends RefCounted
## Thư viện dùng chung giữa các thế giới. Mẫu chỉ là dữ liệu JSON, không nạp scene hay script.
const Catalog = preload("res://scripts/building/catalog.gd")
const Block = preload("res://scripts/building/carving.gd")
const ROOT := "user://mau-duc"
## Bài thử thư viện dùng thư mục tạm riêng của lượt chạy.
static var directory := ROOT
const FORMAT := "ben-thong-shape-1"

## Kiểm tra cấu trúc trước khi đưa phôi vào trình đục hoặc ghi ra tệp.
static func valid(shape: Dictionary) -> bool:
	return shape.get("kind") in Catalog.CARVABLE and shape.get("name") is String and shape.name.length() in range(1,33) and not shape.name.strip_edges().is_empty() and shape.get("colored") is bool and Block.valid(shape.get("bits"))

## Đọc 16 lớp từ dưới lên, mỗi lớp 16 hàng theo Z. Mỗi ký tự ứng với một ô theo X.
static func read(path: String) -> Dictionary:
	if path.get_extension().to_lower()!="json": return {}
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()>32768: return {}
	var data = JSON.parse_string(file.get_as_text())
	if not data is Dictionary or data.get("format")!=FORMAT: return {}
	if not data.get("layers") is Array or data.layers.size()!=16: return {}
	var bits := PackedByteArray()
	bits.resize(Block.BYTES)
	for y in 16:
		var layer = data.layers[y]
		if not layer is Array or layer.size()!=16: return {}
		for z in 16:
			var row = layer[z]
			if not row is String or row.length()!=16: return {}
			for x in 16:
				if row[x]==".": continue
				if row[x]!="#": return {}
				var i := x+16*y+256*z
				bits[i>>3] |= 1<<(i&7)
	var result := {"kind":data.get("kind"),"name":data.get("name"),"colored":data.get("colored"),"bits":bits}
	return result if valid(result) else {}

## Xuất bản sao độc lập, chỉ thay tệp đích khi tệp tạm đã ghi đủ và đọc lại được.
static func write(path: String, shape: Dictionary) -> bool:
	if not valid(shape) or path.get_extension().to_lower()!="json": return false
	var layers := []
	for y in 16:
		var layer := []
		for z in 16:
			var row := ""
			for x in 16:
				var i := x+16*y+256*z
				row += "#" if shape.bits[i>>3] & (1<<(i&7)) else "."
			layer.append(row)
		layers.append(layer)
	var temp := path+".%d.json" % Time.get_ticks_usec()
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if not file: return false
	file.store_string(JSON.stringify({"format":FORMAT,"kind":shape.kind,"name":shape.name,"colored":shape.colored,"layers":layers},"  "))
	file.close()
	if read(temp)==shape and DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))==OK: return true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
	return false

## Tạo thư mục theo loại, tự cấp tên tệp để người dùng không ghi đè hình cũ trùng tên.
static func save(shape: Dictionary) -> bool:
	if not valid(shape): return false
	var folder := directory.path_join(shape.kind)
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK: return false
	var name := "%d-%d.json" % [int(Time.get_unix_time_from_system()),Time.get_ticks_usec()]
	return write(folder.path_join(name),shape)

## Trả phôi hợp lệ theo đúng loại đang chọn, mẫu mới nhất đứng trước.
static func list_for(kind: String) -> Array:
	var found := []
	if kind not in Catalog.CARVABLE: return found
	var folder := directory.path_join(kind)
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(folder)): return found
	var names := DirAccess.get_files_at(folder)
	names.sort()
	names.reverse()
	for name in names:
		var shape := read(folder.path_join(name))
		if shape.get("kind")==kind: found.append(shape)
	return found

extends FileDialog
## Hộp chọn tệp gắn với trang đang mở. Dừng nghe kéo thả khi trang rời cây.
signal imported(shape: Dictionary)
signal report(message: String)
const Files = preload("res://scripts/building/pattern_files.gd")
var exporting := {}

## Dùng hộp thoại của Godot, kể cả khi thế giới đang tạm dừng.
func _ready() -> void:
	access = FileDialog.ACCESS_FILESYSTEM
	filters = PackedStringArray(["*.json ; Mẫu đục Bến Thông"])
	current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	file_selected.connect(_selected)
	get_tree().root.files_dropped.connect(_dropped)

## Ngắt liên kết ngay khi Showcase dựng lại trang.
func _exit_tree() -> void:
	var root := get_tree().root
	if root.files_dropped.is_connected(_dropped): root.files_dropped.disconnect(_dropped)

## Mở hộp nhập ở thư viện hoặc lưu bản sao tại màn đục.
func show_picker(shape := {}) -> void:
	exporting = shape
	title = "Nhập mẫu đục" if shape.is_empty() else "Xuất mẫu đục"
	file_mode = FILE_MODE_OPEN_FILE if shape.is_empty() else FILE_MODE_SAVE_FILE
	if not shape.is_empty(): current_file = shape.name.validate_filename()+".json"
	popup_centered(Vector2i(850,520))

## Kéo một tệp vào thư viện có cùng hiệu lực như nhấn Nhập tệp.
func _dropped(paths: PackedStringArray) -> void:
	if imported.get_connections().is_empty() or visible or paths.is_empty(): return
	if paths.size()!=1:
		report.emit("Mỗi lần chỉ thả một tệp JSON.")
		return
	_selected(paths[0])

## Chỉ nhập sau khi kiểm tra dữ liệu. Giữ nguyên bản đang đục khi xuất.
func _selected(path: String) -> void:
	if not exporting.is_empty():
		if path.get_extension()=="": path+=".json"
		report.emit("Đã xuất tệp JSON" if Files.write(path,exporting) else "Không ghi được tệp JSON")
		return
	var shape := Files.read(path)
	if shape.is_empty():
		report.emit("Tệp không hợp lệ. Chọn JSON mẫu đục Bến Thông.")
	elif not Files.save(shape):
		report.emit("Không lưu được mẫu vào thư viện.")
	else:
		imported.emit(shape)

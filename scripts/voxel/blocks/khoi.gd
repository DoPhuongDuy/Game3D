extends RefCounted
## Lớp cha của mọi loại block. Một đối tượng mô tả cả loại, không tạo Node cho từng ô.
## Đây là dữ liệu dùng chung. Vị trí và ID đang đặt thuộc về chunk, không đặt ở đây.

var title: String
var tint: Color
var slot: int
## Mặc định khóa. Chỉ lớp con đặt breakable = true mới cho phép phá.
var breakable := false

## Số 0 dành cho vật liệu chỉ có trong tự nhiên, không hiện trên thanh phím tắt.
func _init(label: String, hex: String, shortcut := 0):
	title = label
	tint = Color(hex)
	slot = shortcut


## Hai mặt có thể khác màu. Lớp con chỉ cần ghi đè hàm này nếu có quy tắc riêng.
func face_color(_normal: Vector3i) -> Color:
	return tint


## Lớp con có thể đặt thêm điều kiện sau khi World kiểm tra cờ chung.
func can_remove(_placed_by_player: bool) -> bool:
	return breakable


## Mặc định không cho xây chồng lên một khối đặc. Không khí ghi đè hàm này.
func can_receive() -> bool:
	return false

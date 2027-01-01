extends Node3D
## Lớp cha của đồ vật tương tác. Vị trí gốc là điểm mà người chơi cần với tới.
## Mỗi loại tự cung cấp lời nhắc và hành động, không tự đọc phím F.
var reach := 4.5


func prompt() -> String:
	return "Tương tác"


func use() -> void:
	pass


## Ô block mà chuột phải có thể trỏ vào để dùng vật này. Mặc định là ô
## chứa gốc của vật, ví dụ đèn bọc quanh ô gỗ trên cọc cầu.
func claims(cell: Vector3i) -> bool:
	return Vector3i(global_position.floor()) == cell


## Mặc định vật phải ở trước tường. Vật gắn vào một block có thể chấp nhận
## tia dừng ngay mặt block chủ bằng cách ghi đè hàm này.
func accepts_hit(hit: Dictionary) -> bool:
	return hit.is_empty()

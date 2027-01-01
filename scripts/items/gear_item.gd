extends RefCounted
## Một mẫu đồ dùng lại cho Home, nhân vật và kho. Mã id phải ổn định khi đổi tên.
var id: String
var title: String
var slot: String
var bonuses: Dictionary
var sprite: Array
## Tư thế cầm khi đứng và đi, tương đối với cẳng tay: X dựng lưỡi lên
## phía trước, Y xoay cán để lưỡi hoặc mũi cuốc chĩa theo hướng đánh,
## Z nghiêng nhẹ ra ngoài. Chỉ dùng cho đồ cầm tay.
var hold := Vector3(-1.45,PI/2,-0.15)


func _init(code: String, label: String, socket: String, stats: Dictionary, pixels: Array) -> void:
	id = code
	title = label
	slot = socket
	bonuses = stats
	sprite = pixels


## Mỗi vật phẩm nằm trong đúng một thẻ của kho, độc lập với các chồng block.
func group() -> int:
	if slot=="main": return 1
	return 2 if slot in ["head","chest","off"] else 3


func description() -> String:
	var labels := {"hp":"máu tối đa","attack":"công","armor":"giáp","stamina":"thể lực"}
	var parts := PackedStringArray()
	for key in bonuses: parts.append("+%d %s" % [bonuses[key],labels[key]])
	return "   ".join(parts) if not parts.is_empty() else "Trang phục"

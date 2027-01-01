extends RefCounted
## Một khối dữ liệu 16 × 16 × 16. Không chứa Node, camera hay kiến thức về tệp.
const SIDE := 16
const COUNT := SIDE * SIDE * SIDE
var key: Vector3i
var cells := PackedByteArray()
# Giữ trạng thái gốc để xóa chênh lệch nếu người chơi đặt lại đúng loại cũ.
var original := PackedByteArray()
var edits := {}
var readable := true


func _init(chunk_key: Vector3i):
	key = chunk_key
	cells.resize(COUNT)


## Tọa độ thế giới phải được kiểm tra biên trước khi chia. Mỗi trục chia riêng,
## nên (15,15,15) và (16,16,16) thuộc hai chunk khác nhau trên cả ba trục.
static func address(cell: Vector3i) -> Vector3i:
	return cell / SIDE


## X thay đổi nhanh nhất, sau đó Z rồi Y. Tệp lưu dùng đúng thứ tự này.
static func offset(cell: Vector3i) -> int:
	return cell.x % SIDE + SIDE * (cell.z % SIDE + SIDE * (cell.y % SIDE))


## ID 0 cũng là một thay đổi hợp lệ khi người chơi đào khối tự nhiên.
func change(i: int, id: int):
	cells[i] = id
	if id == original[i]:
		edits.erase(i)
	else:
		edits[i] = id

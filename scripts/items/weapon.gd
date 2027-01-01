extends "res://scripts/items/gear_item.gd"
## Lớp cha của vũ khí cận chiến. Kho, hiệu ứng và bộ xét trúng cùng dùng
## tầm tính bằng block, góc quét tính bằng độ và bộ tư thế của từng lớp con.
var reach := 1.0
var arc := 90.0
var contact := 0.53
var grip := -0.72
var trail_length := 0.0
var heavy_index := -1
var preview_yaw := 0.0
var moves: Array
var costs: Array
var seconds: Array
var names: Array
## Góc xoay cán của từng đòn: 0 khi chém ngang để lưỡi dẫn đường, PI/2 khi
## bổ hoặc đâm dọc. Thiếu giá trị thì dùng góc cầm của tư thế đứng.
var rolls: Array = []


## Đo từ trục cơ thể người đánh tới tâm mục tiêu. Chặn cả chênh cao quá lớn.
func contains(offset: Vector3, yaw: float) -> bool:
	if absf(offset.y)>1.25: return false
	var delta := Vector2(offset.x,offset.z)
	if delta.length_squared()>reach*reach: return false
	if delta.is_zero_approx(): return true
	var facing := Vector2(sin(yaw),cos(yaw))
	return facing.dot(delta.normalized())>=cos(deg_to_rad(arc*0.5))-0.00001


func group() -> int:
	return 4


func draw(_part: RefCounted) -> void:
	pass

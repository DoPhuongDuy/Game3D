extends RefCounted
## Khung khớp mềm dùng chung cho người chơi và mob sau này. Mỗi khớp đi tới
## tư thế đích bằng lò xo giảm chấn tới hạn nên không vọt quá và không giật
## khi đổi từ chạy sang đánh, từ nhảy sang tiếp đất. Góc tính bằng radian,
## độ dời tính theo đơn vị lưới của mô hình, cộng vào vị trí gốc của nút.
##
## Cách dùng cho mob: tạo các Node3D làm khớp, gọi add("leg_r",[nút]) rồi mỗi
## khung gọi aim(...) cho từng khớp và settle(delta) một lần. Khớp nào mob
## không có thì aim bỏ qua, nên cùng một dáng đi dùng được cho nhiều loài.
class Joint:
	var nodes: Array[Node3D] = []
	var rests: Array[Vector3] = []
	var rot := Vector3.ZERO
	var rot_v := Vector3.ZERO
	var pos := Vector3.ZERO
	var pos_v := Vector3.ZERO
	var target_rot := Vector3.ZERO
	var target_pos := Vector3.ZERO

var joints := {}
## Tần số góc của lò xo. Càng lớn khớp càng bám sát đích.
var omega := 32.0


## Một khớp có thể điều khiển nhiều nút cùng xoay quanh gốc riêng, ví dụ
## mặt và mũ cùng quay theo cổ.
func add(joint_name: String, nodes: Array) -> void:
	var joint := Joint.new()
	for node: Node3D in nodes:
		joint.nodes.append(node)
		joint.rests.append(node.position)
	joint.rot = joint.nodes[0].rotation
	joint.target_rot = joint.rot
	joints[joint_name] = joint


func has(joint_name: String) -> bool:
	return joints.has(joint_name)


func aim(joint_name: String, rotation: Vector3, offset := Vector3.ZERO) -> void:
	var joint: Joint = joints.get(joint_name)
	if joint:
		joint.target_rot = rotation
		joint.target_pos = offset


func target(joint_name: String) -> Vector3:
	var joint: Joint = joints.get(joint_name)
	return joint.target_rot if joint else Vector3.ZERO


## Cộng thêm vào đích đã đặt trong khung này, dùng cho lớp cử chỉ phụ.
func nudge(joint_name: String, rotation: Vector3, offset := Vector3.ZERO) -> void:
	var joint: Joint = joints.get(joint_name)
	if joint:
		joint.target_rot += rotation
		joint.target_pos += offset


## Tích phân chính xác cho lò xo tới hạn, ổn định ở mọi độ dài khung hình.
func settle(delta: float) -> void:
	for joint: Joint in joints.values():
		var r := _damp(joint.rot,joint.rot_v,joint.target_rot,omega,delta)
		joint.rot = r[0]
		joint.rot_v = r[1]
		var p := _damp(joint.pos,joint.pos_v,joint.target_pos,omega,delta)
		joint.pos = p[0]
		joint.pos_v = p[1]
		_apply(joint)


## Nhảy thẳng tới đích, dùng khi dựng lại mô hình hoặc dịch chuyển tức thời.
func snap() -> void:
	for joint: Joint in joints.values():
		joint.rot = joint.target_rot
		joint.pos = joint.target_pos
		joint.rot_v = Vector3.ZERO
		joint.pos_v = Vector3.ZERO
		_apply(joint)


func _apply(joint: Joint) -> void:
	for i in joint.nodes.size():
		var node := joint.nodes[i]
		if not is_instance_valid(node): continue
		node.rotation = joint.rot
		node.position = joint.rests[i] + joint.pos


static func _damp(x: Vector3, v: Vector3, goal: Vector3, w: float, dt: float) -> Array:
	var decay := exp(-w*dt)
	var change := x - goal
	var temp := (v + change*w)*dt
	return [goal + (change + temp)*decay, (v - temp*w)*decay]

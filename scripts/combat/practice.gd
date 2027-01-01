extends Node3D
## T bật ba bia cách vị trí ban đầu 1, 2, 3 block dọc cầu. T lần nữa để dọn.
const Dummy = preload("res://scripts/combat/practice_dummy.gd")
var targets: Array[Node3D] = []


func toggle(player: CharacterBody3D) -> void:
	if not targets.is_empty():
		for target in targets: target.free()
		targets.clear()
		return
	if player.avatar.swing_time>0: return
	for i in range(1,4):
		var dummy := Dummy.new()
		dummy.distance_label = "%d" % i
		dummy.position=player.position+Vector3.RIGHT*i
		add_child(dummy)
		targets.append(dummy)
	player.avatar.rotation.y=PI*0.5
	player.hint.emit("X đánh thử   ·   V đổi tay   ·   T cất bia")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and Settings.is_key(event,"practice"):
		toggle(get_parent().player)

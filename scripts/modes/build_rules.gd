extends RefCounted
## Luật xây dựng của một chế độ: được sửa khối không, có bỏ qua khóa đập,
## có tốn và nhặt khối, có phá tức thì không vung tay.
var edits := true
var ignores_locks := false
var uses_items := true
var instant := false


func _init(can_edit := true, no_locks := false, items := true, instant_break := false) -> void:
	edits = can_edit
	ignores_locks = no_locks
	uses_items = items
	instant = instant_break

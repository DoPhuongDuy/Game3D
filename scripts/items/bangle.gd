extends "res://scripts/items/gear_item.gd"
## Vòng đồng. Thứ tự gồm mã lưu, tên, ô đeo, chỉ số và biểu tượng pixel.
func _init() -> void:
	super("bangle","Vòng đồng","wrist",{"stamina":10},[
		"....########....",
		"..##ottoottt##..",
		".#otttbbbbbbbo#.",
		"#otbbd######bot#",
		"#otd##......#bt#",
		"#ob#........#bt#",
		"#ot#........#bt#",
		"#otb##....##btt#",
		"#towtt####bttoo#",
		".#ottbooyootto#.",
		".#bottbywyottb#.",
		"..##bbbooybb##..",
		"....########...."
	])

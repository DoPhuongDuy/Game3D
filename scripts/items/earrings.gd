extends "res://scripts/items/gear_item.gd"
## Hoa tai vàng. Thứ tự gồm mã lưu, tên, ô đeo, chỉ số và biểu tượng pixel.
func _init() -> void:
	super("earrings","Hoa tai vàng","ears",{"hp":5},[
		"..###......###..",
		".#wyy#....#wyy#.",
		".#yyo#....#yyo#.",
		"..#o#......#o#..",
		"..#y#......#y#..",
		".#wyz#....#wyz#.",
		"#wy#yo#..#wy#yo#",
		"#y#.#o#..#y#.#o#",
		"#y#.#o#..#y#.#o#",
		"#y#.#o#..#y#.#o#",
		"#wy#yo#..#wy#yo#",
		".#yyo#....#yyo#.",
		"..#o#......#o#.."
	])

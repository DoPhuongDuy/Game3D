extends "res://scripts/items/gear_item.gd"
## Cuốc chim. Thứ tự gồm mã lưu, tên, ô đeo, chỉ số và biểu tượng pixel.
func _init() -> void:
	super("pick","Cuốc chim","main",{"attack":3},[
		".....#####...##.",
		"....#wwwss###to#",
		".....##sssgg#tb#",
		".......##sggob#.",
		".........#yobg#.",
		"........#tobsgg#",
		".......#tob##sg#",
		"......#tob#.#sg#",
		".....#tob#...#g#",
		"....#tob#....#g#",
		"...#tob#......##",
		"..#tob#.........",
		".#tob#..........",
		"#tob#...........",
		"#bb#............",
		"###............."
	])

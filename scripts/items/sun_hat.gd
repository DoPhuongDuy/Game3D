extends "res://scripts/items/gear_item.gd"
## Mũ nắng. Thứ tự gồm mã lưu, tên, ô đeo, chỉ số và biểu tượng pixel.
func _init() -> void:
	super("sun_hat","Mũ nắng","head",{},[
		".....######.....",
		"....#yyyyyo#....",
		"...#ywwyyyoo#...",
		"...#ywyyyooo#...",
		"...#yyyyoooo#...",
		"...#rrrrrrrd#...",
		"..#yddddddddo#..",
		".#yyyyyyyyyyoo#.",
		"#ywwyyyyyyyyooo#",
		"#yyyyooooooobbb#",
		".##oobbbbbbbb##.",
		"...##########..."
	])

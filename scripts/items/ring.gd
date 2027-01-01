extends "res://scripts/items/gear_item.gd"
## Nhẫn lam. Thứ tự gồm mã lưu, tên, ô đeo, chỉ số và biểu tượng pixel.
func _init() -> void:
	super("ring","Nhẫn lam","finger",{"stamina":5},[
		"......####......",
		"....##wcll##....",
		"...#ywccllny#...",
		"...#yclllnny#...",
		"..#yy#lnnn#yo#..",
		".#wyoy####yoyo#.",
		".#yo##....##yo#.",
		".#yo#......#yo#.",
		".#yo#......#yo#.",
		".#yo#......#yo#.",
		"..#yo#....#yo#..",
		"..#wyo####yoo#..",
		"...#wyoooooz#...",
		"....##yyoo##....",
		"......####......"
	])

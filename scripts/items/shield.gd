extends "res://scripts/items/gear_item.gd"
## Khiên gỗ. Thứ tự gồm mã lưu, tên, ô đeo, chỉ số và biểu tượng pixel.
func _init() -> void:
	super("shield","Khiên gỗ","off",{"armor":5},[
		"......####......",
		"...###wwss###...",
		".##wssggggsss##.",
		".#ssggbbbbggsg#.",
		".#sgbttbdttbgg#.",
		".#sgbttbbttbgg#.",
		".#sgbt#yy#tbgg#.",
		".#sgb#ywwy#bgg#.",
		"..#sgb#yo#bgg#..",
		"..#sgbtbbtbgg#..",
		"...#sgtbbtgg#...",
		"...#sgtbbggg#...",
		"....#sgbbgg#....",
		".....#sggg#.....",
		"......#gg#......",
		".......##......."
	])

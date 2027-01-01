extends "res://scripts/items/gear_item.gd"
## Hồng ngọc. Thứ tự gồm mã lưu, tên, ô đeo, chỉ số và biểu tượng pixel.
func _init() -> void:
	super("ruby","Hồng ngọc","neck",{"attack":2},[
		"..##........##..",
		".#wy#......#wy#.",
		".#yo#......#yo#.",
		"..#yo#....#yo#..",
		"...#yo#..#yo#...",
		"....#y####y#....",
		".....#wyyz#.....",
		"....##yppy##....",
		"...#yppwprry#...",
		"..#ywppprrrmz#..",
		"..#yppprrrmmz#..",
		"...#yprrrmmz#...",
		"....#yrrmmz#....",
		".....#yrmz#.....",
		"......#yz#......",
		".......##......."
	])

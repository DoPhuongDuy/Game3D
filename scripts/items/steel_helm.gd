extends "res://scripts/items/gear_item.gd"
## Mũ thép. Thứ tự gồm mã lưu, tên, ô đeo, chỉ số và biểu tượng pixel.
func _init() -> void:
	super("steel_helm","Mũ thép","head",{"armor":3},[
		".....######.....",
		"...##sswwss##...",
		"..#swwswgssgg#..",
		"..#swsswgssgg#..",
		".#swssswgssggk#.",
		".#ssssswgsgggk#.",
		".#yyyyyyyyyyyo#.",
		".#oooooyyooooo#.",
		".#sg###wg###gg#.",
		".#ssg##wg##sgk#.",
		"..#sgk#gg#sgk#..",
		"..#sgk####sgk#..",
		"...#g#....#k#...",
		"....#......#...."
	])

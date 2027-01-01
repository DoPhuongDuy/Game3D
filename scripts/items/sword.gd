extends "res://scripts/items/weapon.gd"
## Kiếm bạc. Thứ tự gồm mã lưu, tên, ô đeo, chỉ số và biểu tượng pixel.
func _init() -> void:
	super("sword","Kiếm bạc","main",{"attack":7},[
		".............###",
		"............#ww#",
		"...........#wsg#",
		"..........#wsg#.",
		".........#wsg#..",
		"........#wsg#...",
		".......#wsg#....",
		"..##..#wsg#.....",
		".#yo##wsg#......",
		".#yyo#sg#.......",
		"..#yycy#........",
		"...#cyyy#.......",
		"..#tb##yo#......",
		".#tb#..##.......",
		"#yo#............",
		"###............."
	])

	var cuts = preload("res://scripts/player/actions/sword.gd")
	reach = 2.25
	arc = 115
	heavy_index = 2
	trail_length = 21
	moves = cuts.CUTS
	costs = cuts.COSTS
	seconds = cuts.DURATIONS
	names = cuts.TITLES
	contact = cuts.CONTACT
	rolls = [0.0,0.0,PI/2]


func draw(part: RefCounted) -> void:
	preload("res://scripts/player/model/sword.gd").draw(part)

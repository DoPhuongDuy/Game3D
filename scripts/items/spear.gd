extends "res://scripts/items/weapon.gd"
## Thương dài. Thứ tự gồm mã lưu, tên, ô đeo, chỉ số và biểu tượng pixel.
func _init() -> void:
	super("spear","Thương dài","main",{"attack":9},[
		".............###",
		"...........##ww#",
		"..........#wwsg#",
		"..........#wsgg#",
		".........#wsgg#.",
		".........#sg##..",
		"........#yo#....",
		".......#ry#.....",
		"......#rrr#.....",
		".....#tr#r#.....",
		"....#tb#.#......",
		"...#tb#.........",
		"..#tb#..........",
		".#tb#...........",
		"#yo#............",
		"###............."
	])

	reach = 3.5
	arc = 38
	grip = -1.39
	preview_yaw = 1.22
	contact = 0.55
	costs = [16]
	seconds = [0.84]
	names = ["Đâm thương"]
	hold = Vector3(-1.24,PI/2,-0.1)
	rolls = [PI/2]
	# Rút vai thật sâu, giữ một nhịp rồi lao cả người đẩy mũi thương ra trước.
	moves = [[
		[0.34,Vector3(-10,-38,2),Vector3(28,0,-10),-112,-40,2.0,-12],
		[0.46,Vector3(-12,-42,2),Vector3(34,0,-10),-116,-42,2.2,-14],
		[0.55,Vector3(24,14,0),Vector3(-100,-8,-4),-6,-23,2.9,32],
		[0.64,Vector3(27,16,0),Vector3(-106,-8,-4),-4,-20,3.1,35],
		[0.78,Vector3(24,14,0),Vector3(-102,-8,-4),-6,-22,2.8,30]
	]]


func draw(p: RefCounted) -> void:
	p.b(-1,-46,-1,2,55,2,Color("804225"))
	p.b(-1,-6,-1,2,13,2,Color("382439"))
	p.b(-1,-48,-1,2,5,2,Color("fabe55"))
	p.b(-2,-52,-1,4,6,2,Color("85a9bb"))
	p.b(-1,-56,-1,2,6,2,Color("c4e3ea"))
	p.b(-1,-57,0,1,10,1,Color("f5ffff"))
	p.b(1,-45,-1,3,6,1,Color("d43e32"))
	p.b(3,-40,-1,2,4,1,Color("a02733"))

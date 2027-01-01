extends "res://scripts/items/weapon.gd"
## Dao găm. Thứ tự gồm mã lưu, tên, ô đeo, chỉ số và biểu tượng pixel.
func _init() -> void:
	super("dagger","Dao găm","main",{"attack":4},[
		"............####",
		"..........##wws#",
		".........#wwsg#.",
		"........#wwsgg#.",
		"....##.#wssgg#..",
		"....#y#wsggg#...",
		"....#yyssgg#....",
		".....#ycgg#.....",
		"....#tb#yy##....",
		"...#tb#.###.....",
		"..#yo#..........",
		"..###..........."
	])

	reach = 1.25
	arc = 78
	contact = 0.48
	trail_length = 12
	costs = [7,8]
	seconds = [0.42,0.48]
	names = ["Cắt nhanh","Đâm dao"]
	rolls = [0.0,PI/2]
	# Bước ngắn, đảo cổ tay rồi đâm thẳng khi nối đòn.
	moves = [
		[
			[0.30,Vector3(-6,-40,4),Vector3(-92,-62,-14),-40,-34,1.5,-6],
			[0.40,Vector3(-7,-44,5),Vector3(-95,-68,-16),-44,-34,1.7,-8],
			[0.48,Vector3(8,10,-3),Vector3(-84,4,-2),-22,-34,2.0,14],
			[0.58,Vector3(14,48,-7),Vector3(-70,60,6),-10,-28,2.2,20],
			[0.72,Vector3(13,50,-7),Vector3(-68,62,6),-8,-26,2.0,18]
		],[
			[0.30,Vector3(-8,-30,5),Vector3(14,-12,-16),-106,-36,1.6,-8],
			[0.40,Vector3(-9,-33,5),Vector3(18,-12,-16),-108,-38,1.8,-10],
			[0.48,Vector3(20,18,0),Vector3(-104,-9,-6),-9,-16,2.4,24],
			[0.58,Vector3(22,20,0),Vector3(-108,-9,-6),-7,-14,2.6,27],
			[0.72,Vector3(19,17,0),Vector3(-100,-9,-7),-10,-18,2.2,22]
		]
	]


func draw(p: RefCounted) -> void:
	p.b(-1,-3,-1,2,7,2,Color("583332"))
	p.b(-3,-4,-1,6,1,2,Color("efb252"))
	p.b(-1,-5,1,2,2,1,Color("29c3cd"))
	p.b(-2,-9,-1,4,5,2,Color("8daabb"))
	p.b(-1,-11,-1,2,3,2,Color("c8e1ea"))
	p.b(-1,-12,0,1,8,1,Color("f7fbff"))

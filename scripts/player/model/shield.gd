extends RefCounted
## Khiên tròn bậc thang ghép từ nan gỗ, hai vòng thép và đinh tán.
const Part = preload("res://scripts/player/model/voxel_part.gd")


static func draw(p:Part) -> void:
	var rim := Color("596176")
	var edge := Color("b4ac9e")
	for x in range(-9,9):
		for y in range(-9,9):
			var r := Vector2(x+0.5,y+0.5).length()
			if r>9.0: continue
			var wood := Color("704635") if (x+9)%3==0 else Color("90624e")
			p.b(x,y,-1,1,1,2,wood)
			if r>7.1:
				p.b(x,y,-1,1,1,3,edge if r>8.25 else rim)
			elif r<4.2 or absf(x+0.5)<1 or absf(y+0.5)<1:
				p.b(x,y,1,1,1,1,rim)
			if r<3.0: p.b(x,y,2,1,1,1,Color("89929e"))
			if r<1.6: p.b(x,y,3,1,1,1,Color("d9b572"))
	for x in [-5,4]:
		for y in [-5,4]: p.b(x,y,2,1,1,1,edge)

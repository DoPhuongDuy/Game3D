extends RefCounted
## Trục dọc của lưỡi kiếm hướng xuống -Y khi nghỉ. Gốc ở lòng bàn tay.
const Part = preload("res://scripts/player/model/voxel_part.gd")


static func draw(p:Part) -> void:
	p.b(-1,-5,-1,2,10,2,Color("533639"))
	p.b(-1,4,-1,2,2,2,Color("b4c3c5"))
	p.b(-4,-4,-1,8,1,2,Color("5a6475"))
	for x in [-4,3]: p.b(x,-5,-1,1,2,2,Color("cec3a7"))
	p.b(-2,-5,-1,4,2,2,Color("8b95a4"))
	p.b(-1,-4,1,2,1,1,Color("e4b04f"))
	p.b(-2,-18,-1,4,13,2,Color("99acbc"))
	p.b(-2,-18,0,1,13,1,Color("e3e8e8"))
	p.b(1,-18,0,1,13,1,Color("656e83"))
	p.b(-1,-20,-1,2,15,2,Color("bbc7d2"))
	p.b(-1,-21,0,1,1,1,Color("ecf7fc"))
